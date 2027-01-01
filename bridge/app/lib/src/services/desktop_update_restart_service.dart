import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/control_channel_client.dart";
import "restart_impact_service.dart";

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
/// ([handleUpdateAvailability]); the Orchestrator tells when sessions start or
/// stop working ([handleActivityChanged]) and maps [changes] to
/// `desktopUpdate.changed`.
///
/// A pending request lives only in memory: a bridge restart drops it, and the
/// offer reads plain "ready" again.
class DesktopUpdateRestartService({required final ControlChannelClient _client}) {
  /// How long a harness that can't tell about its commands must not work before
  /// a "when idle" request restarts Desktop.
  static const Duration idleWindow = Duration(minutes: 15);

  /// How often a waiting request looks again: a command that ends changes no
  /// session.
  static const Duration checkInterval = Duration(seconds: 15);

  final BehaviorSubject<DesktopUpdateOffer> _offer = BehaviorSubject.seeded(const DesktopUpdateOffer.none());
  final PublishSubject<DesktopUpdateVersion> _idleRestarts = PublishSubject();
  Timer? _checkTimer;
  bool _checking = false;

  /// Set while a check is reading if activity changed meanwhile, so the check
  /// reads again before acting on a snapshot that is already stale.
  bool _recheckWanted = false;

  /// Since when each harness that can't tell about its commands is quiet.
  final Map<String, DateTime> _quietSince = {};

  /// Works out what a restart stops; null until the bridge is composed.
  Future<RestartHold> Function()? _restartHold;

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
      _stopWaiting();
      _emit(const DesktopUpdateOffer.none());
      return;
    }
    _emit(switch (_offer.value) {
      DesktopUpdateOfferRestartWhenIdle(:final waitingFor) => DesktopUpdateOffer.restartWhenIdle(
        update: ready,
        waitingFor: waitingFor,
      ),
      DesktopUpdateOfferNone() || DesktopUpdateOfferReady() => DesktopUpdateOffer.ready(update: ready),
    });
  }

  /// Looks at once when sessions start or stop working while a request waits.
  void handleActivityChanged() {
    if (_checkTimer == null) return;
    // A check already reading must read again: its snapshot predates this
    // change and could otherwise restart into a turn that just started.
    _recheckWanted = true;
    unawaited(_check());
  }

  /// Restarts Desktop into its ready update now, or once the restart loses
  /// nothing, and returns the resulting offer.
  ///
  /// Throws [DesktopUpdateNotReadyException] when no update is ready. A "now"
  /// request that can't reach Desktop throws [ControlChannelNotConnectedException]
  /// and leaves the offer, and any pending request, unchanged.
  /// A "when idle" request looks once before it answers, so the answer already
  /// says what it waits for.
  Future<DesktopUpdateOffer> requestRestart({required DesktopRestartTiming timing}) async {
    final DesktopUpdateVersion update = switch (_offer.value) {
      DesktopUpdateOfferNone() => throw const DesktopUpdateNotReadyException(),
      DesktopUpdateOfferReady(:final update) || DesktopUpdateOfferRestartWhenIdle(:final update) => update,
    };
    switch (timing) {
      case DesktopRestartTiming.now:
        _sendRestart();
        _stopWaiting();
        _emit(DesktopUpdateOffer.ready(update: update));
      case DesktopRestartTiming.whenIdle:
        if (_checkTimer == null) {
          _emit(DesktopUpdateOffer.restartWhenIdle(update: update, waitingFor: null));
          _checkTimer = Timer.periodic(checkInterval, (_) => unawaited(_check()));
          await _check();
        }
    }
    return _offer.value;
  }

  /// Cancels a pending "when idle" request and returns the resulting offer.
  DesktopUpdateOffer cancelPendingRestart() {
    _stopWaiting();
    if (_offer.value case DesktopUpdateOfferRestartWhenIdle(:final update)) {
      _emit(DesktopUpdateOffer.ready(update: update));
    }
    return _offer.value;
  }

  Future<void> dispose() async {
    _stopWaiting();
    await _idleRestarts.close();
    await _offer.close();
  }

  void _stopWaiting() {
    _checkTimer?.cancel();
    _checkTimer = null;
    _quietSince.clear();
  }

  /// Restarts once nothing holds the restart up, otherwise says what does. A
  /// check that fails keeps the request waiting.
  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    try {
      while (true) {
        _recheckWanted = false;
        final hold = await _restartHold?.call().timeout(checkInterval);
        // Canceled or restarted meanwhile.
        if (hold == null || _checkTimer == null) return;
        // Activity changed while reading, so this snapshot is stale: read again
        // before it can restart into a turn that started during the read.
        if (_recheckWanted) continue;
        final wait = _waitFor(hold: hold);
        if (wait == null) {
          _onIdle();
        } else if (_offer.value case DesktopUpdateOfferRestartWhenIdle(:final update)) {
          _emit(DesktopUpdateOffer.restartWhenIdle(update: update, waitingFor: wait));
        }
        return;
      }
    } on Object catch (error, stackTrace) {
      Log.w("[desktop-update] could not work out what a waiting restart would stop", error, stackTrace);
    } finally {
      _checking = false;
    }
  }

  /// What still holds the restart up; null when nothing does.
  RestartWait? _waitFor({required RestartHold hold}) {
    final (:impact, :sessionCount, :silentPluginIds, :activityIncomplete) = hold;
    final now = clock.now();
    final workingPluginIds = impact.unseenPluginIds;
    _quietSince.removeWhere(
      (pluginId, _) => !silentPluginIds.contains(pluginId) || workingPluginIds.contains(pluginId),
    );
    final quietPluginIds = [
      for (final pluginId in silentPluginIds)
        if (workingPluginIds.contains(pluginId) ||
            now.difference(_quietSince.putIfAbsent(pluginId, () => now)) < idleWindow)
          pluginId,
    ];
    // A secret kept until a restart would hold it up for good, so it doesn't.
    // An activity read that couldn't be established keeps waiting: the snapshot
    // may be missing a running turn, so it is never treated as "loses nothing".
    final losesNothing =
        !activityIncomplete &&
        impact.copyWith(secretCount: 0).stopsNothing &&
        sessionCount == 0 &&
        quietPluginIds.isEmpty;
    return losesNothing
        ? null
        : RestartWait(impact: impact, sessionCount: sessionCount, quietPluginIds: quietPluginIds);
  }

  /// Always returns to "ready", so a restart Desktop drops or never receives
  /// can't leave a stuck pending request.
  void _onIdle() {
    _stopWaiting();
    final offer = _offer.value;
    if (offer is! DesktopUpdateOfferRestartWhenIdle) return;
    try {
      _sendRestart();
      _idleRestarts.add(offer.update);
    } on Object catch (error, stackTrace) {
      Log.w("[desktop-update] failed to ask Desktop to restart once nothing held the restart up", error, stackTrace);
    }
    _emit(DesktopUpdateOffer.ready(update: offer.update));
  }

  /// The Orchestrator hands over [hold] once its services exist, which is
  /// after Desktop can ask.
  void provideRestartHold({required Future<RestartHold> Function() hold}) => _restartHold = hold;

  /// Answers Desktop, which asks before it restarts into its update.
  Future<void> handleRestartImpactRequest({required String id}) async {
    RestartImpact? impact;
    try {
      impact = (await _restartHold?.call())?.impact;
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
