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
/// `desktopUpdate.changed`. This service keeps the restart-policy decisions;
/// the recurring re-check while a request waits is a Layer-4 trigger owned by
/// `DesktopUpdateRestartPollListener`, which calls [checkWhileWaiting].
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

  /// How long a restart waits at most for the record that a turn ended. A
  /// harness goes quiet before its idle event is stored, and a record that was
  /// lost must not hold the restart for good.
  static const Duration turnEndLimit = Duration(seconds: 5);
  static const Duration _turnEndInterval = Duration(milliseconds: 100);

  final BehaviorSubject<DesktopUpdateOffer> _offer = BehaviorSubject.seeded(const DesktopUpdateOffer.none());
  final PublishSubject<DesktopUpdateVersion> _idleRestarts = PublishSubject();
  // Seeded so a late subscriber (e.g. the control-layer notifier attaching
  // after Desktop's connection-time availability report) immediately gets the
  // current offer instead of missing it.
  final BehaviorSubject<DesktopUpdateOffer> _offerBroadcasts = BehaviorSubject.seeded(const DesktopUpdateOffer.none());
  bool _checking = false;

  /// Set while a check is reading if activity changed meanwhile, so the check
  /// reads again before acting on a snapshot that is already stale.
  bool _recheckWanted = false;

  /// Since when each harness that can't tell about its commands is quiet.
  final Map<String, DateTime> _quietSince = {};

  /// Works out what a restart stops; null until the bridge is composed.
  Future<RestartHold> Function()? _restartHold;

  DesktopUpdateOffer get currentOffer => _offer.value;

  /// True while a "when idle" request is pending, so the recurring re-check
  /// (owned by `DesktopUpdateRestartPollListener`) should keep running. A
  /// disposed service is never waiting, so a late poll tick after dispose does
  /// nothing.
  bool get _waiting => !_offer.isClosed && _offer.value is DesktopUpdateOfferRestartWhenIdle;

  /// Every offer change after subscribing. The current offer is not replayed:
  /// clients read it from `GET /desktop-update` when they connect.
  Stream<DesktopUpdateOffer> get changes => _offer.stream.skip(1);

  /// Each update a "when idle" request restarted Desktop into, once the
  /// restart was sent; the Orchestrator maps it to
  /// `desktopUpdate.restartStarted`. Comes before the offer reads ready again.
  Stream<DesktopUpdateVersion> get idleRestarts => _idleRestarts.stream;

  /// The offer to push to Desktop's GUI over the control channel, emitted on
  /// every [_emit] — including an unchanged re-report after Desktop reports its
  /// update, so the GUI reconverges. Replays the current offer to a late
  /// subscriber so the push is never missed. The control layer
  /// (`ControlStatusNotifier`) owns the actual send and re-sends the latest on a
  /// control-channel reconnect; this service keeps no control-channel transport
  /// for the offer.
  Stream<DesktopUpdateOffer> get offerBroadcasts => _offerBroadcasts.stream;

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
    if (!_waiting) return;
    // A check already reading must read again: its snapshot predates this
    // change and could otherwise restart into a turn that just started.
    _recheckWanted = true;
    unawaited(_check());
  }

  /// Looks again while a request waits; the recurring trigger is owned by
  /// `DesktopUpdateRestartPollListener`, which calls this every [checkInterval].
  Future<void> checkWhileWaiting() => _check();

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
        if (!_waiting) {
          // Emitting the pending offer starts the poll listener's timer; the
          // first look here means the returned offer already says what it waits
          // for.
          _emit(DesktopUpdateOffer.restartWhenIdle(update: update, waitingFor: null));
          await _check();
        }
    }
    return _offer.value;
  }

  /// Desktop's own "when idle" request. Its answer is the offer's change.
  Future<void> handleRestartWhenIdle() async {
    try {
      await requestRestart(timing: DesktopRestartTiming.whenIdle);
    } on DesktopUpdateNotReadyException catch (error, stackTrace) {
      Log.w("Sesori Desktop asked to restart without a ready update", error, stackTrace);
    }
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
    await _offerBroadcasts.close();
    await _offer.close();
  }

  /// Drops the state a waiting request kept; the poll listener stops its timer
  /// on its own once the offer leaves [DesktopUpdateOfferRestartWhenIdle].
  void _stopWaiting() {
    _quietSince.clear();
  }

  /// Restarts once nothing holds the restart up, otherwise says what does. A
  /// check that fails keeps the request waiting.
  Future<void> _check() async {
    if (_checking) return;
    _checking = true;
    final turnEndWait = clock.stopwatch();
    try {
      while (true) {
        _recheckWanted = false;
        final hold = await _restartHold?.call().timeout(checkInterval);
        // Canceled or restarted meanwhile.
        if (hold == null || !_waiting) return;
        // Activity changed while reading, so this snapshot is stale: read again
        // before it can restart into a turn that started during the read.
        if (_recheckWanted) continue;
        _trackQuiet(hold: hold);
        final wait = _waitFor(hold: hold);
        if (wait.holdsNothing) {
          if (hold.turnEndUnrecorded) {
            if (turnEndWait.elapsed < turnEndLimit) {
              turnEndWait.start();
              await Future<void>.delayed(_turnEndInterval);
              continue;
            }
            Log.w("[desktop-update] restarting although the end of a turn was never recorded");
          }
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

  /// Keeps since when each harness that can't tell about its commands is quiet,
  /// for the request that waits.
  void _trackQuiet({required RestartHold hold}) {
    final now = clock.now();
    _quietSince.removeWhere(
      (pluginId, _) => !hold.silentPluginIds.contains(pluginId) || hold.impact.unseenPluginIds.contains(pluginId),
    );
    for (final pluginId in hold.silentPluginIds) {
      if (!hold.impact.unseenPluginIds.contains(pluginId)) _quietSince.putIfAbsent(pluginId, () => now);
    }
  }

  /// What a waiting restart waits for, or would if it was asked for now.
  RestartWait _waitFor({required RestartHold hold}) {
    final (:impact, :sessionCount, :silentPluginIds, :activityIncomplete, turnEndUnrecorded: _) = hold;
    final now = clock.now();
    bool wasQuiet({required String pluginId}) => switch (_quietSince[pluginId]) {
      final since? => !impact.unseenPluginIds.contains(pluginId) && now.difference(since) >= idleWindow,
      null => false,
    };
    return RestartWait(
      impact: impact,
      sessionCount: sessionCount,
      quietPluginIds: [
        for (final pluginId in silentPluginIds)
          if (!wasQuiet(pluginId: pluginId)) pluginId,
      ],
      activityUnavailable: activityIncomplete,
    );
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
    RestartWait? wait;
    try {
      wait = switch (await _restartHold?.call()) {
        final hold? => _waitFor(hold: hold),
        null => null,
      };
    } on Object catch (error, stackTrace) {
      Log.w("Could not work out what a restart stops", error, stackTrace);
    }
    try {
      _client.send(
        frame: jsonEncode(ControlMessage.restartImpactResponse(id: id, wait: wait).toJson()),
      );
    } on ControlChannelNotConnectedException catch (error, stackTrace) {
      Log.w("Sesori Desktop is gone before it heard what a restart stops", error, stackTrace);
    }
  }

  void _sendRestart() {
    _client.send(frame: jsonEncode(const ControlMessage.restartToUpdate().toJson()));
  }

  void _emit(DesktopUpdateOffer offer) {
    if (_offer.isClosed) return;
    if (offer != _offer.value) _offer.add(offer);
    // Hand the snapshot to the control layer to push; emitted on every report,
    // so Desktop reconverges after re-reporting an unchanged update too. The
    // broadcast subject can close first during teardown while an in-flight
    // check is still emitting, so guard against adding to a closed subject.
    if (_offerBroadcasts.isClosed) return;
    _offerBroadcasts.add(offer);
  }
}
