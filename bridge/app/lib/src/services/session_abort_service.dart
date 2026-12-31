import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../models/session_stop_source.dart";
import "../repositories/models/session_abort_result.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/session_continuation_repository.dart";
import "../repositories/session_repository.dart";
import "session_mutation_dispatcher.dart";
import "session_operation_dispatcher.dart";
import "session_view_service.dart";
import "waiting_prompt_service.dart";

class SessionAbortService({
  required final SessionRepository _sessionRepository,
  required final SessionOperationDispatcher _dispatcher,
  required final SessionContinuationRepository _continuations,
  required final SessionViewService _views,
  required final SessionMutationDispatcher _mutations,
  required final WaitingPromptService _waitingPrompts,
}) {
  final StreamController<String> _abortStartedSessionsController = StreamController<String>.broadcast(sync: true);

  Stream<String> get abortStartedSessions => _abortStartedSessionsController.stream;

  /// Stops [sessionId] with the given sub-agent scope, for [source].
  Future<SessionAbortResult> abortSession({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required SessionStopSource source,
  }) {
    final operation = _dispatcher.dispatch<SessionAbortResult>(
      sessionId: sessionId,
      operation: SessionOperation.abortSession,
      body: () => _abort(sessionId: sessionId, subAgents: subAgents, useAtomicStop: useAtomicStop, source: source),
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
    required SessionStopSource source,
  }) {
    _abortStartedSessionsController.add(sessionId);
    return _abort(sessionId: sessionId, subAgents: subAgents, useAtomicStop: useAtomicStop, source: source);
  }

  Future<SessionAbortResult> _abort({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required SessionStopSource source,
  }) async {
    // Harnesses tell the agent any stop came from the user; this says who.
    Log.i("Stopping session $sessionId (source: ${source.name})");
    if (await _continuations.cancelCurrentObservationAlreadyReserved(sessionId: sessionId)) {
      try {
        _mutations.continuationUpdated(session: await _views.get(sessionId: sessionId));
      } on Object catch (error, stackTrace) {
        Log.w("Could not publish quota cancellation before Stop for session $sessionId", error, stackTrace);
      }
    }
    final fromClient = source == SessionStopSource.clientRequest;
    if (fromClient) _waitingPrompts.beginClientStop(sessionId: sessionId);
    var performed = false;
    try {
      final result = await _sessionRepository.abortSession(
        sessionId: sessionId,
        subAgents: subAgents,
        // The agent goes on with them on its new account.
        subAgentsResumable: source == SessionStopSource.agentAccountSwitch,
        useAtomicStop: useAtomicStop,
      );
      performed = result is SessionAborted;
      return result;
    } finally {
      if (fromClient) _waitingPrompts.endClientStop(sessionId: sessionId, performed: performed);
    }
  }

  Future<void> dispose() async {
    await _abortStartedSessionsController.close();
  }
}
