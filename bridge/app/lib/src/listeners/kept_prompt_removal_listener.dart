import "dart:async";

import "../services/session_mutation_dispatcher.dart";
import "../services/waiting_prompt_service.dart";

/// Lets go of the prompts kept for a session that is archived or deleted.
class KeptPromptRemovalListener({
  required final Stream<LocalSessionMutation> _source,
  required final WaitingPromptService _waitingPrompts,
}) {
  StreamSubscription<LocalSessionMutation>? _subscription;

  void start() {
    _subscription ??= _source.listen((mutation) {
      final sessionId = mutation.session.id;
      if (mutation.removes(sessionId: sessionId)) _waitingPrompts.removeSession(sessionId: sessionId);
    });
  }

  Future<void> dispose() async => await _subscription?.cancel();
}
