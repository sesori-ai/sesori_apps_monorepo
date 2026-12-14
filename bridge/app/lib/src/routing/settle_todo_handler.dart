import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/inbox_mapper.dart";
import "../services/inbox_service.dart";
import "request_handler.dart";

/// What an app that predates approval To-dos is told when it tries to
/// settle or refine one.
const String approvalNeedsAppMessage = "Update the Sesori app to approve or deny this.";

/// Handles `POST /todo/settle`: the user did a To-do, or rejected it, with
/// an optional note. The first settle wins.
class SettleTodoHandler({required final InboxService _inbox})
    extends BodyRequestHandler<SettleTodoRequest, TodoSettleResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/todo/settle",
        fromJson: SettleTodoRequest.fromJson,
      );

  @override
  Future<TodoSettleResult> handle({
    required RelayRequest request,
    required SettleTodoRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.todoId, label: "To-do id");
    final outcome =
        body.outcome.toTodoOutcome() ??
        (throw buildErrorResponse(request: request, status: 400, message: "unknown outcome"));
    final TodoSettleResult? result;
    try {
      result = await _inbox.settleTodo(todoId: body.todoId, outcome: outcome);
    } on InboxRefusedException catch (error) {
      throw switch (error.reason) {
        InboxRefusal.noteTooLong => buildErrorResponse(
          request: request,
          status: 400,
          message: "note is longer than ${InboxService.maxTodoNoteLength} characters.",
        ),
        InboxRefusal.approval => buildErrorResponse(request: request, status: 409, message: approvalNeedsAppMessage),
        _ => error,
      };
    }
    return switch (result) {
      final result? => result,
      null => throw buildErrorResponse(request: request, status: 404, message: "To-do not found."),
    };
  }
}
