import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../repositories/models/normalized_bridge_event.dart";
import "../services/sesori_guard_service.dart";
import "../services/session_event_dispatcher.dart";

/// Hands every question a harness asks to [SesoriGuardService], which
/// refuses those Sesori's agents ask.
///
/// A guard is not awaited on dispose: its guidance waits for the agent's
/// turn to end, which only the event stream closing cuts short.
class AgentQuestionGuardListener({
  required final Stream<NormalizedSourcedBridgeEvent> _source,
  required final SesoriGuardService _guard,
}) {
  StreamSubscription<NormalizedSourcedBridgeEvent>? _subscription;
  bool _disposed = false;

  void start() {
    if (_subscription != null || _disposed) return;
    _subscription = _source.listen(
      (sourced) {
        // Keyed as the orchestrator keys a question: on the root it surfaces
        // under.
        if (sourced.event case NormalizedOtherEvent(
          event: BridgeSseQuestionAsked(:final id, :final sessionID, :final displaySessionId),
        )) {
          unawaited(
            _guard
                .guardQuestion(questionId: id, ownerSessionId: sessionID, rootSessionId: displaySessionId ?? sessionID)
                .catchError((Object error, StackTrace stackTrace) {
                  Log.w("Could not guard question $id of session $sessionID", error, stackTrace);
                }),
          );
        }
      },
      // Source errors are surfaced by the dispatcher's own consumers.
      onError: (Object _) {},
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    await _subscription?.cancel();
  }
}
