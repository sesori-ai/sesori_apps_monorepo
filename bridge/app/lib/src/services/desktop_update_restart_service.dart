import "dart:async";
import "dart:convert";

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_client.dart";

/// Thrown by [DesktopUpdateRestartService.requestRestart] when Desktop has not
/// reported a verified update it could restart into.
class const DesktopUpdateNotReadyException() implements Exception {
  @override
  String toString() => "DesktopUpdateNotReadyException: Sesori Desktop has no verified update ready";
}

/// Supervised mode only: owns what this bridge offers clients about Desktop's
/// ready update, and a client's pending "restart when idle" request.
///
/// Desktop reports its ready update over the control channel
/// ([handleUpdateAvailability]); the Orchestrator feeds every projects summary
/// ([handleProjectsSummary]) and maps [changes] to `desktopUpdate.changed`.
///
/// A pending request lives only in memory: a bridge restart drops it, and the
/// offer reads plain "ready" again.
class DesktopUpdateRestartService({required final ControlChannelClient _client}) {
  /// How long no session may run before a "when idle" request restarts Desktop.
  static const Duration idleWindow = Duration(minutes: 15);

  static const ActiveSessionRunningCalculator _runningCalculator = ActiveSessionRunningCalculator();

  final BehaviorSubject<DesktopUpdateOffer> _offer = BehaviorSubject.seeded(const DesktopUpdateOffer.none());
  final PublishSubject<DesktopUpdateVersion> _idleRestarts = PublishSubject();
  Timer? _idleTimer;
  int _runningSessionCount = 0;

  /// Works out what a restart stops; null until the bridge is composed.
  Future<RestartImpact> Function()? _restartImpact;

  DesktopUpdateOffer get currentOffer => _offer.value;

  /// Every offer change after subscribing. The current offer is not replayed:
  /// clients read it from `GET /desktop-update` when they connect.
  Stream<DesktopUpdateOffer> get changes => _offer.stream.skip(1);

  /// Each update a "when idle" request restarted Desktop into, once the
  /// restart was sent; the Orchestrator maps it to
  /// `desktopUpdate.restartStarted`. Comes before the offer reads ready again.
  Stream<DesktopUpdateVersion> get idleRestarts => _idleRestarts.stream;

  /// Desktop's ready update, or null when it has none. A pending request keeps
  /// waiting with the new version.
  void handleUpdateAvailability({required DesktopUpdateVersion? ready}) {
    if (ready == null) {
      _cancelIdleTimer();
      _emit(const DesktopUpdateOffer.none());
      return;
    }
    _emit(switch (_offer.value) {
      DesktopUpdateOfferRestartWhenIdle() => DesktopUpdateOffer.restartWhenIdle(update: ready),
      DesktopUpdateOfferNone() || DesktopUpdateOfferReady() => DesktopUpdateOffer.ready(update: ready),
    });
  }

  /// While a request waits, a session with work, a background command
  /// included, stops the idle clock and the last one finishing starts a fresh
  /// [idleWindow].
  void handleProjectsSummary({required SesoriProjectsSummary summary}) {
    _runningSessionCount = summary.projects
        .expand((project) => project.activeSessions)
        .where((session) => _runningCalculator.hasWork(session: session))
        .length;
    if (_offer.value is! DesktopUpdateOfferRestartWhenIdle) return;
    if (_runningSessionCount > 0) {
      _cancelIdleTimer();
    } else {
      _startIdleTimer();
    }
  }

  /// Restarts Desktop into its ready update now, or once no session has run
  /// for [idleWindow], and returns the resulting offer.
  ///
  /// Throws [DesktopUpdateNotReadyException] when no update is ready. A "now"
  /// request that can't reach Desktop throws [ControlChannelNotConnectedException]
  /// and leaves the offer, and any pending request, unchanged.
  DesktopUpdateOffer requestRestart({required DesktopRestartTiming timing}) {
    final DesktopUpdateVersion update = switch (_offer.value) {
      DesktopUpdateOfferNone() => throw const DesktopUpdateNotReadyException(),
      DesktopUpdateOfferReady(:final update) || DesktopUpdateOfferRestartWhenIdle(:final update) => update,
    };
    switch (timing) {
      case DesktopRestartTiming.now:
        _sendRestart();
        _cancelIdleTimer();
        _emit(DesktopUpdateOffer.ready(update: update));
      case DesktopRestartTiming.whenIdle:
        _emit(DesktopUpdateOffer.restartWhenIdle(update: update));
        if (_runningSessionCount == 0) _startIdleTimer();
    }
    return _offer.value;
  }

  /// Cancels a pending "when idle" request and returns the resulting offer.
  DesktopUpdateOffer cancelPendingRestart() {
    _cancelIdleTimer();
    if (_offer.value case DesktopUpdateOfferRestartWhenIdle(:final update)) {
      _emit(DesktopUpdateOffer.ready(update: update));
    }
    return _offer.value;
  }

  Future<void> dispose() async {
    _cancelIdleTimer();
    await _idleRestarts.close();
    await _offer.close();
  }

  /// Keeps a running clock: only a running session resets it.
  void _startIdleTimer() {
    _idleTimer ??= Timer(idleWindow, _onIdle);
  }

  void _cancelIdleTimer() {
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  /// Always returns to "ready", so a restart Desktop drops or never receives
  /// can't leave a stuck pending request.
  void _onIdle() {
    _idleTimer = null;
    final offer = _offer.value;
    if (offer is! DesktopUpdateOfferRestartWhenIdle) return;
    try {
      _sendRestart();
      _idleRestarts.add(offer.update);
    } on Object catch (error, stackTrace) {
      Log.w("[desktop-update] failed to ask Desktop to restart after the idle window", error, stackTrace);
    }
    _emit(DesktopUpdateOffer.ready(update: offer.update));
  }

  /// The Orchestrator hands over [impact] once its services exist, which is
  /// after Desktop can ask.
  void provideRestartImpact({required Future<RestartImpact> Function() impact}) => _restartImpact = impact;

  /// Answers Desktop, which asks before it restarts into its update.
  Future<void> handleRestartImpactRequest({required String id}) async {
    RestartImpact? impact;
    try {
      impact = await _restartImpact?.call();
    } on Object catch (error, stackTrace) {
      Log.w("Could not work out what a restart stops", error, stackTrace);
    }
    try {
      _client.send(
        frame: jsonEncode(ControlMessage.restartImpactResponse(id: id, impact: impact).toJson()),
      );
    } on ControlChannelNotConnectedException catch (error, stackTrace) {
      Log.w("Sesori Desktop is gone before it heard what a restart stops", error, stackTrace);
    }
  }

  void _sendRestart() {
    _client.send(frame: jsonEncode(const ControlMessage.restartToUpdate().toJson()));
  }

  void _emit(DesktopUpdateOffer offer) {
    if (_offer.isClosed || offer == _offer.value) return;
    _offer.add(offer);
  }
}
