import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "models/bridge_restart.dart";

/// Tracks the restart into an update that this app asked a computer for, so
/// the connection banner can tell the drop it brings from a disconnect.
///
/// Whatever sent the request ([HostRestartService], or the Desktop restart
/// offer) marks it started once the bridge accepted it. The record ends on its
/// own when that computer connects again after the drop, when the app
/// disconnects, or when it switches to another computer.
/// It turns [BridgeRestart.slow] after [slowAfter].
@lazySingleton
class BridgeRestartTracker(final ConnectionService _connectionService) {
  /// How long a restart may take before the app says it takes longer than
  /// usual.
  static const Duration slowAfter = Duration(seconds: 60);

  final BehaviorSubject<BridgeRestart?> _restart = BehaviorSubject<BridgeRestart?>.seeded(null);
  late final StreamSubscription<ConnectionStatus> _statusSubscription;
  Timer? _slowTimer;

  /// Whether the restarting computer has dropped since the restart started.
  bool _dropped = false;

  this {
    _statusSubscription = _connectionService.status.listen(_onStatus);
  }

  /// The restart under way, or null when none is.
  ValueStream<BridgeRestart?> get restart => _restart.stream;

  /// [bridgeId]'s computer accepted a restart of [app] into its update.
  void markStarted({required String bridgeId, required RestartingApp app}) {
    _slowTimer?.cancel();
    // The drop can arrive before the bridge's answer to the request.
    _dropped = _connectionService.currentStatus is! ConnectionConnected;
    _restart.add(BridgeRestart(bridgeId: bridgeId, app: app, slow: false));
    _slowTimer = Timer(slowAfter, () {
      if (_restart.value case final restart?) _restart.add(restart.copyWith(slow: true));
    });
  }

  /// [bridgeId]'s computer never went: Desktop dropped the restart, so the
  /// app stops waiting for it.
  void markAbandoned({required String bridgeId}) {
    if (_restart.value?.bridgeId == bridgeId) _end();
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
        }
    }
  }

  void _end() {
    _slowTimer?.cancel();
    _slowTimer = null;
    _dropped = false;
    _restart.add(null);
  }

  @disposeMethod
  Future<void> dispose() async {
    _slowTimer?.cancel();
    await _statusSubscription.cancel();
    await _restart.close();
  }
}
