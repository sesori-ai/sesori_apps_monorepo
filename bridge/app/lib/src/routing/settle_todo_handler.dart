import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/inbox_mapper.dart";
import "../services/inbox_service.dart";
import "request_handler.dart";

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
        InboxRefusal.approval => buildErrorResponse(
          request: request,
          status: 409,
          message: InboxService.approvalNeedsAppMessage,
        ),
        InboxRefusal.notSesori ||
        InboxRefusal.orchestratorOnly ||
        InboxRefusal.unknownAgent ||
        InboxRefusal.unknownPage ||
        InboxRefusal.pageOpened ||
        InboxRefusal.pageSettled ||
        InboxRefusal.pageChanged ||
        InboxRefusal.questionAnswered ||
        InboxRefusal.whatChangedTooLong ||
        InboxRefusal.noQuestions ||
        InboxRefusal.titleTooLong ||
        InboxRefusal.detailsTooLong ||
        InboxRefusal.reasonTooLong ||
        InboxRefusal.unknownTodo ||
        InboxRefusal.todoSettled ||
        InboxRefusal.notHandedToAgent ||
        InboxRefusal.noTodoQuestion ||
        InboxRefusal.todoQuestionChanged ||
        InboxRefusal.todoQuestionNotOpen ||
        InboxRefusal.todoQuestionAnswered ||
        InboxRefusal.summaryTooLong ||
        InboxRefusal.replyTooLong ||
        InboxRefusal.questionTooLong ||
        InboxRefusal.bridgePage ||
        InboxRefusal.issueReport ||
        InboxRefusal.agentIssueReport ||
        InboxRefusal.notOwnIssueReport => error,
      };
    }
    return switch (result) {
      final result? => result,
      null => throw buildErrorResponse(request: request, status: 404, message: "To-do not found."),
    };
  }
}
