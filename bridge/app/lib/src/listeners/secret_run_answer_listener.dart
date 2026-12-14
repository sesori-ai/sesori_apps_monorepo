import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "../services/secret_run_service.dart";

/// Hands the user's answer to a secret run approval To-do to the run
/// waiting on it.
class SecretRunAnswerListener({
  required final InboxService _inbox,
  required final SecretRunService _runs,
}) {
  StreamSubscription<InboxApprovalAnswered>? _answers;

  void start() {
    _answers ??= _inbox.approvalAnswers
        .where((answer) => answer.approval is SesoriApprovalSecretRun)
        .listen((answer) => _runs.approvalAnswered(todoId: answer.todoId, decision: answer.decision));
  }

  Future<void> dispose() async => await _answers?.cancel();
}
