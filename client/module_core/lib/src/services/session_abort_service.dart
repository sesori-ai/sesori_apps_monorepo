import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "../repositories/session_repository.dart";

final class SessionAbortDescendantFailureException({
  // Dart permits throwing any non-null Object; retain exact Error and
  // non-Exception causes instead of narrowing or stringifying them.
  required final Object cause,
  required final StackTrace causeStackTrace,
}) implements Exception;

final class SessionAbortDescendantStatusUnavailableException({
  required final String sessionId,
  required final String pluginId,
}) implements Exception {
  @override
  String toString() => "Could not read status for descendant $sessionId from plugin $pluginId";
}

@lazySingleton
class SessionAbortService({required final SessionRepository _repository}) {
  Future<void> abortSession({
    required OnlyComputer computer,
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
  }) async {
    final handled = _data(
      await _repository.abortSession(computer: computer, sessionId: sessionId, subAgents: subAgents),
    );
    if (subAgents == SessionAbortSubAgentPolicy.keep || handled) return;

    try {
      await _abortDescendantsOf(computer: computer, sessionId: sessionId);
    } on SessionAbortDescendantFailureException {
      rethrow;
    } on Object catch (cause, stackTrace) {
      throw SessionAbortDescendantFailureException(cause: cause, causeStackTrace: stackTrace);
    }
  }

  Future<void> _abortDescendantsOf({required OnlyComputer computer, required String sessionId}) async {
    final children = _data(await _repository.getChildren(computer: computer, sessionId: sessionId)).items;
    if (children.isEmpty) return;
    final snapshot = _data(await _repository.getSessionStatuses(computer: computer));
    await Future.wait([
      for (final child in children) _abortDescendant(computer: computer, session: child, snapshot: snapshot),
    ]);
  }

  Future<void> _abortDescendant({
    required OnlyComputer computer,
    required Session session,
    required SessionStatusResponse snapshot,
  }) async {
    SessionAbortDescendantFailureException? branchFailure;
    if (snapshot.unavailablePluginIds.contains(session.pluginId)) {
      branchFailure = SessionAbortDescendantFailureException(
        cause: SessionAbortDescendantStatusUnavailableException(sessionId: session.id, pluginId: session.pluginId),
        causeStackTrace: StackTrace.current,
      );
    } else if (snapshot.statuses[session.id] case SessionStatusBusy() || SessionStatusRetry()) {
      try {
        final handled = _data(
          await _repository.abortSession(
            computer: computer,
            sessionId: session.id,
            subAgents: SessionAbortSubAgentPolicy.stop,
          ),
        );
        if (handled) return;
      } on Object catch (cause, stackTrace) {
        branchFailure = SessionAbortDescendantFailureException(cause: cause, causeStackTrace: stackTrace);
      }
    }
    try {
      await _abortDescendantsOf(computer: computer, sessionId: session.id);
    } on SessionAbortDescendantFailureException catch (failure) {
      branchFailure ??= failure;
    } on Object catch (cause, stackTrace) {
      branchFailure ??= SessionAbortDescendantFailureException(cause: cause, causeStackTrace: stackTrace);
    }
    final failure = branchFailure;
    if (failure != null) Error.throwWithStackTrace(failure, failure.causeStackTrace);
  }

  T _data<T>(ApiResponse<T> response) => switch (response) {
    SuccessResponse(:final data) => data,
    ErrorResponse(:final error) => throw error,
  };
}
