import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/approval_answer.dart";
import "../services/inbox_service.dart";
import "../services/tool_group_approval_service.dart";

/// Hands the user's answer to a reply token command approval To-do to the
/// tool group waiting on it.
class ToolApprovalSettlementListener({
  required final InboxService _inbox,
  required final ToolGroupApprovalService _toolApprovals,
}) {
  StreamSubscription<InboxApprovalAnswered>? _answers;

  void start() {
    _answers ??= _inbox.approvalAnswers
        .where((answer) => answer.approval is SesoriApprovalReplyTokenCommand)
        .listen(
          (answer) => _toolApprovals.todoSettled(
            todoId: answer.todoId,
            approved: switch (answer.answer) {
              ApprovalDenied() => false,
              ApprovalApproved() || ApprovalAlwaysAllowed() || ApprovalAllowedForTime() || ApprovalCovered() => true,
            },
          ),
        );
  }

  Future<void> dispose() async => await _answers?.cancel();
}
