import "package:sesori_shared/sesori_shared.dart";

import "../services/inbox_service.dart";
import "request_handler.dart";

/// Handles `POST /todo/ask`: the user sends an open To-do back to refine, with
/// an optional message; it stays open, handed to its owner, who answers by
/// updating it.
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
    final TodoSettleResult? result;
    try {
      result = await _inbox.askTodo(todoId: body.todoId, question: body.question);
    } on InboxRefusedException catch (error) {
      throw switch (error.reason) {
        InboxRefusal.questionTooLong => buildErrorResponse(
          request: request,
          status: 400,
          message: "question is longer than ${InboxService.maxTodoQuestionLength} characters.",
        ),
        InboxRefusal.approval => buildErrorResponse(
          request: request,
          status: 409,
          message: InboxService.approvalNeedsAppMessage,
        ),
        InboxRefusal.issueReport => buildErrorResponse(
          request: request,
          status: 409,
          message: "An issue report can't be sent back to refine. Edit it yourself, then send or discard it.",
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
        InboxRefusal.noteTooLong ||
        InboxRefusal.unknownTodo ||
        InboxRefusal.todoSettled ||
        InboxRefusal.notHandedToAgent ||
        InboxRefusal.noTodoQuestion ||
        InboxRefusal.todoQuestionChanged ||
        InboxRefusal.todoQuestionNotOpen ||
        InboxRefusal.todoQuestionAnswered ||
        InboxRefusal.summaryTooLong ||
        InboxRefusal.replyTooLong ||
        InboxRefusal.bridgePage ||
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
