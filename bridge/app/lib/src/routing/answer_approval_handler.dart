import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/approval_answer.dart";
import "../services/added_mcp_setup_service.dart";
import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /todo/approval`: the user approved, denied, allowed
/// for a time or always allowed what an approval To-do asks. The first answer wins.
class AnswerApprovalHandler({
  required final InboxService _inbox,
  required final AddedMcpSetupService _setup,
}) extends BodyRequestHandler<AnswerApprovalRequest, TodoSettleResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/todo/approval",
        fromJson: AnswerApprovalRequest.fromJson,
      );

  @override
  Future<TodoSettleResult> handle({
    required RelayRequest request,
    required AnswerApprovalRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.todoId, label: "To-do id");
    final answer = switch (body.decision) {
      SesoriApprovalDecision.approve => const ApprovalApproved(),
      SesoriApprovalDecision.deny => const ApprovalDenied(),
      SesoriApprovalDecision.alwaysAllow => const ApprovalAlwaysAllowed(),
      SesoriApprovalDecision.allowForTime => switch (body.allowForSeconds) {
        final seconds? when seconds >= 1 && seconds <= AllowSecretForTimeRequest.maxSeconds => ApprovalAllowedForTime(
          duration: Duration(seconds: seconds),
        ),
        _ => throw buildErrorResponse(request: request, status: 400, message: "invalid time"),
      },
      SesoriApprovalDecision.unknown => throw buildErrorResponse(
        request: request,
        status: 400,
        message: "unknown decision",
      ),
    };
    try {
      return await _setup.answerRequest(
            todoId: body.todoId,
            decision: body.decision,
            note: body.note,
            key: body.key,
            attemptId: body.attemptId,
          ) ??
          await _inbox.answerApproval(todoId: body.todoId, answer: answer) ??
          (throw buildErrorResponse(request: request, status: 404, message: "Approval not found."));
    } on InboxRefusedException catch (error) {
      if (error.reason != InboxRefusal.noteTooLong) rethrow;
      throw buildErrorResponse(
        request: request,
        status: 400,
        message: "note is longer than ${InboxService.maxTodoNoteLength} characters.",
      );
    }
  }
}
