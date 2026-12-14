import "package:sesori_shared/sesori_shared.dart";

import "../services/secret_run_service.dart";
import "request_handler.dart";

/// Handles `POST /todo/approval`: the user approved, denied or always
/// allowed what an approval To-do asks. The first answer wins.
class AnswerApprovalHandler({required final SecretRunService _runs})
    extends BodyRequestHandler<AnswerApprovalRequest, TodoSettleResult> {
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
    if (body.decision == SesoriApprovalDecision.unknown) {
      throw buildErrorResponse(request: request, status: 400, message: "unknown decision");
    }
    return switch (await _runs.answer(todoId: body.todoId, decision: body.decision)) {
      final result? => result,
      null => throw buildErrorResponse(request: request, status: 404, message: "Approval not found."),
    };
  }
}
