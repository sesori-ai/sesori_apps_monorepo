import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/todo.dart";
import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /todo/settle`: the user did a To-do, or can't. The first
/// settle wins.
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
    final TodoOutcome outcome = switch (body.outcome) {
      SesoriTodoDone(:final note) => TodoOutcomeDone(note: note),
      SesoriTodoCantDo(:final note) => TodoOutcomeCantDo(
        note: requireNonEmpty(request: request, value: note, label: "note"),
      ),
      SesoriTodoOutcomeUnknown() => throw buildErrorResponse(request: request, status: 400, message: "unknown outcome"),
    };
    return switch (await _inbox.settleTodo(todoId: body.todoId, outcome: outcome)) {
      final result? => result,
      null => throw buildErrorResponse(request: request, status: 404, message: "To-do not found."),
    };
  }
}
