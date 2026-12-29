import "dart:async";

import "package:injectable/injectable.dart";

import "../services/bridge_process_service.dart";
import "../services/desktop_relay_connection_service.dart";

/// Layer-4 owner of when a refused connection to this computer is retried.
///
/// A new bridge process can answer where the one before it, or another copy of
/// the bridge, refused the app. The app never retries a refusal on its own, so
/// it gets one retry per bridge process.
@lazySingleton
class DesktopRefusedConnectionOrchestrator({
  required final BridgeProcessService _processService,
  required final DesktopRelayConnectionService _relayConnectionService,
}) {
  StreamSubscription<void>? _newStartSubscription;

  /// Call before the bridge can be started.
  void start() {
    _newStartSubscription ??= _processService.newStarts.listen(
      (_) => unawaited(_relayConnectionService.recoverFromRefusal()),
    );
  }

  @disposeMethod
  Future<void> dispose() async {
    await _newStartSubscription?.cancel();
  }
}
