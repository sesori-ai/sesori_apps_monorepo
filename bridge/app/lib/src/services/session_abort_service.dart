import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/session_abort_result.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/session_continuation_repository.dart";
import "../repositories/session_repository.dart";
import "session_mutation_dispatcher.dart";
import "session_operation_dispatcher.dart";
import "session_view_service.dart";

class SessionAbortService({
  required final SessionRepository _sessionRepository,
  required final SessionOperationDispatcher _dispatcher,
  required final SessionContinuationRepository _continuations,
  required final SessionViewService _views,
  required final SessionMutationDispatcher _mutations,
}) {
  final StreamController<String> _abortStartedSessionsController = StreamController<String>.broadcast(sync: true);

  Stream<String> get abortStartedSessions => _abortStartedSessionsController.stream;

  /// Stops [sessionId] with the given sub-agent scope.
  Future<SessionAbortResult> abortSession({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
  }) {
    final operation = _dispatcher.dispatch<SessionAbortResult>(
      sessionId: sessionId,
      operation: SessionOperation.abortSession,
      body: () => _abort(sessionId: sessionId, subAgents: subAgents, useAtomicStop: useAtomicStop),
    );
    _abortStartedSessionsController.add(sessionId);
    return operation;
  }

  /// The same stop, inside a session-family operation the caller (archive)
  /// already reserved.
  Future<SessionAbortResult> abortSessionAlreadyReserved({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
  }) {
    _abortStartedSessionsController.add(sessionId);
    return _abort(sessionId: sessionId, subAgents: subAgents, useAtomicStop: useAtomicStop);
  }

  Future<SessionAbortResult> _abort({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
  }) async {
    if (await _continuations.cancelCurrentObservationAlreadyReserved(sessionId: sessionId)) {
      try {
        _mutations.continuationUpdated(session: await _views.get(sessionId: sessionId));
      } on Object catch (error, stackTrace) {
        Log.w("Could not publish quota cancellation before Stop for session $sessionId", error, stackTrace);
      }
    }
    return await _sessionRepository.abortSession(
      sessionId: sessionId,
      subAgents: subAgents,
      useAtomicStop: useAtomicStop,
    );
  }

  Future<void> dispose() async {
    await _abortStartedSessionsController.close();
  }
}
