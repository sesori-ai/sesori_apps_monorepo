import "dart:async";

import "package:injectable/injectable.dart";
import "package:rxdart/rxdart.dart";

import "models/bridge_restart.dart";

/// Holds the restart into an update that this app asked a computer for, so
/// the connection banner can tell the drop it brings from a disconnect.
///
/// The cubit that sent the request marks it started once the bridge accepted
/// it, and ended once the new version reports back or the app leaves that
/// computer. It turns [BridgeRestart.slow] after [slowAfter].
@lazySingleton
class BridgeRestartService() {
  /// How long a restart may take before the app says it takes longer than
  /// usual.
  static const Duration slowAfter = Duration(seconds: 60);

  final BehaviorSubject<BridgeRestart?> _restart = BehaviorSubject<BridgeRestart?>.seeded(null);
  Timer? _slowTimer;

  /// The restart under way, or null when none is.
  ValueStream<BridgeRestart?> get restart => _restart.stream;

  /// [bridgeId]'s computer accepted a restart of [app] into its update.
  void markStarted({required String bridgeId, required RestartingApp app}) {
    _slowTimer?.cancel();
    _restart.add(BridgeRestart(bridgeId: bridgeId, app: app, slow: false));
    _slowTimer = Timer(slowAfter, () {
      if (_restart.value case final restart?) _restart.add(restart.copyWith(slow: true));
    });
  }

  /// [bridgeId]'s restart is over: its new version reported back, or the app
  /// no longer follows that computer.
  void markEnded({required String bridgeId}) {
    if (_restart.value?.bridgeId != bridgeId) return;
    _slowTimer?.cancel();
    _slowTimer = null;
    _restart.add(null);
  }

  @disposeMethod
  Future<void> dispose() async {
    _slowTimer?.cancel();
    await _restart.close();
  }
}
