import "dart:async";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:rxdart/rxdart.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../repositories/bridge_restart_store.dart";
import "../repositories/models/bridge_restart.dart";
import "../repositories/models/stored_bridge_restart.dart";

/// Tracks the restart into an update that this app asked a computer for, so
/// the connection banner can tell the drop it brings from a disconnect.
///
/// Whatever sent the request ([HostRestartService], or the Desktop restart
/// offer) marks it started once the bridge accepted it. The record ends on its
/// own when that computer connects again after the drop, when the app
/// disconnects, or when it switches to another computer. Until then it is kept
/// on the device, so an app reopened meanwhile picks it up again.
@lazySingleton
class BridgeRestartTracker(
  final ConnectionService _connectionService, {
  required final BridgeRestartStore _store,
  @ignoreParam @visibleForTesting final ClockProvider _clock = const ClockProvider(),
}) {
  /// How long a restart may take before the app says it takes longer than
  /// usual.
  static const Duration slowAfter = Duration(seconds: 60);

  /// How long until the app says the computer hasn't come back.
  static const Duration notBackAfter = Duration(minutes: 5);

  /// How long after a restart started the computer can still be seen going
  /// down for it.
  static const Duration _goingDownWindow = Duration(minutes: 2);

  final BehaviorSubject<BridgeRestart?> _restart = BehaviorSubject<BridgeRestart?>.seeded(null);
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  Timer? _stepTimer;

  /// Whether the restarting computer has dropped since the restart started.
  bool _dropped = false;

  this {
    _statusSubscription = _connectionService.status.listen(_onStatus);
    unawaited(_restore());
  }

  /// The restart under way, or null when none is.
  ValueStream<BridgeRestart?> get restart => _restart.stream;

  /// Whether a computer last seen at [lastSeenAt] came back from [restart] and
  /// left again, so it is offline for another reason.
  static bool cameBack({required BridgeRestart restart, required DateTime? lastSeenAt}) =>
      lastSeenAt != null && lastSeenAt.isAfter(restart.startedAt.add(_goingDownWindow));

  /// [bridgeId]'s computer accepted a restart of [app] into its update.
  void markStarted({required String bridgeId, required RestartingApp app}) {
    // The drop can arrive before the bridge's answer to the request.
    _dropped = _connectionService.currentStatus is! ConnectionConnected;
    final started = StoredBridgeRestart(bridgeId: bridgeId, app: app, startedAt: _clock().toUtc());
    unawaited(_store.write(restart: started));
    _show(started: started);
  }

  /// [bridgeId]'s computer never went: Desktop dropped the restart, so the
  /// app stops waiting for it.
  void markAbandoned({required String bridgeId}) {
    if (_restart.value?.bridgeId == bridgeId) _end();
  }

  /// Picks up the restart an earlier run of the app was waiting for.
  Future<void> _restore() async {
    final stored = await _store.read();
    if (stored == null || _restart.isClosed || _restart.value != null) return;
    _dropped = true;
    _show(started: stored);
    // The app starts out disconnected; only a later disconnect ends the wait.
    final status = _connectionService.currentStatus;
    if (status is! ConnectionDisconnected) _onStatus(status);
  }

  /// Shows [started] at the step the clock puts it on, until the next one is
  /// due.
  void _show({required StoredBridgeRestart started}) {
    _stepTimer?.cancel();
    final elapsed = _clock().difference(started.startedAt);
    final (step, nextAfter) = switch (elapsed) {
      < slowAfter => (BridgeRestartStep.restarting, slowAfter),
      < notBackAfter => (BridgeRestartStep.slow, notBackAfter),
      _ => (BridgeRestartStep.notBack, null),
    };
    final shown = BridgeRestart(
      bridgeId: started.bridgeId,
      app: started.app,
      startedAt: started.startedAt,
      step: step,
    );
    if (shown != _restart.value) _restart.add(shown);
    _stepTimer = nextAfter == null ? null : Timer(nextAfter - elapsed, () => _show(started: started));
  }

  void _onStatus(ConnectionStatus status) {
    final restart = _restart.value;
    if (restart == null) return;
    final target = status.targetBridgeId;
    final switched = target != null && target != restart.bridgeId;
    switch (status) {
      case ConnectionDisconnected():
        _end();
      case ConnectionConnected():
        if (switched || _dropped) _end();
      case ConnectionReconnecting() || ConnectionLost() || ConnectionBridgeOffline():
        if (switched) {
          _end();
        } else {
          _dropped = true;
          // Timers stand still while the app is in the background, and coming
          // back reconnects.
          _show(
            started: StoredBridgeRestart(bridgeId: restart.bridgeId, app: restart.app, startedAt: restart.startedAt),
          );
        }
    }
  }

  void _end() {
    _stepTimer?.cancel();
    _stepTimer = null;
    _dropped = false;
    _restart.add(null);
    unawaited(_store.clear());
  }

  @disposeMethod
  Future<void> dispose() async {
    await _statusSubscription.cancel();
    _stepTimer?.cancel();
    await _restart.close();
  }
}
