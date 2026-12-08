import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../repositories/models/normalized_bridge_event.dart";
import "../services/sesori_setup_service.dart";
import "../services/session_event_dispatcher.dart";

/// Gives a profile that lost its orchestrator a new one: once at [start],
/// which also repairs a setup that failed after writing its profile, and
/// after every deleted session.
class OrchestratorRecoveryListener({
  required final Stream<NormalizedSourcedBridgeEvent> _source,
  required final SesoriSetupService _setup,
}) {
  StreamSubscription<NormalizedSourcedBridgeEvent>? _subscription;
  bool _disposed = false;

  void start() {
    if (_subscription != null || _disposed) return;
    _subscription = _source.listen(
      (sourced) {
        if (sourced.event case NormalizedOtherEvent(event: BridgeSseSessionDeleted(:final info))) {
          if (info["id"] case final String sessionId) {
            _recover(operation: _setup.recoverAfterDeletion(sessionId: sessionId));
          }
        }
      },
      // Source errors are surfaced by the dispatcher's own consumers.
      onError: (Object _) {},
    );
    _recover(operation: _setup.ensureOrchestrators());
  }

  void _recover({required Future<void> operation}) {
    unawaited(
      operation.catchError((Object error, StackTrace stackTrace) {
        Log.w("Could not recover Sesori's orchestrators", error, stackTrace);
      }),
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    await _subscription?.cancel();
  }
}
