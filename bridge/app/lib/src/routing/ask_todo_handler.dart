import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /todo/ask`: the user asks Sesori a question about an open
/// To-do, which stays open. Sesori answers by updating the To-do.
class AskTodoHandler({required final InboxService _inbox})
    extends BodyRequestHandler<AskTodoRequest, TodoSettleResult> {
  this
    : super(
        method: HttpMethod.post,
        path: "/todo/ask",
        fromJson: AskTodoRequest.fromJson,
      );

  @override
  Future<TodoSettleResult> handle({
    required RelayRequest request,
    required AskTodoRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.todoId, label: "To-do id");
    requireNonEmpty(request: request, value: body.question.trim(), label: "question");
    final TodoSettleResult? result;
    try {
      result = await _inbox.askTodo(todoId: body.todoId, question: body.question);
    } on InboxRefusedException catch (error) {
      if (error.reason != InboxRefusal.questionTooLong) rethrow;
      throw buildErrorResponse(
        request: request,
        status: 400,
        message: "question is longer than ${InboxService.maxTodoQuestionLength} characters.",
      );
    }
    return switch (result) {
      final result? => result,
      null => throw buildErrorResponse(request: request, status: 404, message: "To-do not found."),
    };
  }
}
