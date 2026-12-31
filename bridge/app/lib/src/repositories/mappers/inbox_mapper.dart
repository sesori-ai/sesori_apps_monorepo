import "package:sesori_shared/sesori_shared.dart"
    show
        McpInventoryRequest,
        McpSessionScope,
        SesoriInboxAgentTag,
        SesoriInboxPage,
        SesoriInboxPageReplyMode,
        SesoriInboxPageState,
        SesoriInboxTodo,
        SesoriInboxTodoMcpSignIn,
        SesoriInboxTodoOrdinary,
        SesoriInboxTodoQuestion,
        SesoriInboxTodoState,
        SesoriTodoCantDo,
        SesoriTodoDone,
        SesoriTodoOutcome,
        SesoriTodoOutcomeUnknown,
        inboxNotificationId;

import "../models/question_page.dart";
import "../models/sesori_agent.dart";
import "../models/todo.dart";

extension QuestionPageMapper on QuestionPage {
  /// The page as `GET /inbox` lists it; times in UTC milliseconds.
  SesoriInboxPage toInboxPage({required SesoriInboxAgentTag? forAgent}) => SesoriInboxPage(
    page: page,
    priority: priority,
    forAgent: forAgent,
    createdAt: createdAt.millisecondsSinceEpoch,
    openedAt: openedAt?.millisecondsSinceEpoch,
    updatedAt: updatedAt?.millisecondsSinceEpoch,
    revision: revision,
    readAt: readAt?.millisecondsSinceEpoch,
    lastReadAt: lastReadAt?.millisecondsSinceEpoch,
    snoozedUntil: snoozedUntil?.millisecondsSinceEpoch,
    returnedAt: returnedAt?.millisecondsSinceEpoch,
    notificationId: inboxNotificationId(itemId: page.id, announcedAt: announcedAt),
    handedOverAt: handedOverAt?.millisecondsSinceEpoch,
    result: result,
    sentParts: sentParts,
    refineNote: refineNote,
    // The bridge acts on one decision, so its own pages take no parts.
    replyMode: action == null ? SesoriInboxPageReplyMode.parts : SesoriInboxPageReplyMode.decision,
    opening: opening,
    state: switch (state) {
      QuestionPagePending() => const SesoriInboxPageState.pending(),
      QuestionPageAnswered(:final answers, :final settledAt) => SesoriInboxPageState.answered(
        answers: answers.answers,
        note: answers.note,
        settledAt: settledAt.millisecondsSinceEpoch,
      ),
      QuestionPageWithdrawn(:final reason, :final settledAt) => SesoriInboxPageState.withdrawn(
        reason: reason,
        settledAt: settledAt.millisecondsSinceEpoch,
      ),
      QuestionPageRejected(:final note, :final settledAt) => SesoriInboxPageState.rejected(
        note: note,
        settledAt: settledAt.millisecondsSinceEpoch,
      ),
    },
  );
}

extension TodoMapper on Todo {
  /// The To-do as `GET /inbox` lists it; times in UTC milliseconds.
  /// [mcpSession] is the agent whose session an MCP sign-in To-do signs in
  /// from, or null once it is gone.
  SesoriInboxTodo toInboxTodo({
    required SesoriInboxAgentTag? forAgent,
    required SesoriAgent? mcpSession,
  }) => SesoriInboxTodo(
    id: id,
    title: title,
    details: details,
    summary: summary,
    priority: priority,
    forAgent: forAgent,
    createdAt: createdAt.millisecondsSinceEpoch,
    updatedAt: updatedAt?.millisecondsSinceEpoch,
    readAt: readAt?.millisecondsSinceEpoch,
    lastReadAt: lastReadAt?.millisecondsSinceEpoch,
    snoozedUntil: snoozedUntil?.millisecondsSinceEpoch,
    returnedAt: returnedAt?.millisecondsSinceEpoch,
    notificationId: inboxNotificationId(itemId: id, announcedAt: announcedAt),
    handedOverAt: handedOverAt?.millisecondsSinceEpoch,
    result: result,
    question: switch (question) {
      TodoQuestionOpen(:final text, :final askedAt) => SesoriInboxTodoQuestion.asked(
        question: text,
        askedAt: askedAt.millisecondsSinceEpoch,
      ),
      TodoQuestionAnswered(:final text, :final askedAt, :final reply, :final answeredAt) =>
        SesoriInboxTodoQuestion.answered(
          question: text,
          askedAt: askedAt.millisecondsSinceEpoch,
          reply: reply,
          answeredAt: answeredAt.millisecondsSinceEpoch,
        ),
      null => null,
    },
    state: switch (state) {
      TodoOpen() => const SesoriInboxTodoState.open(),
      TodoDone(:final note, :final settledAt) => SesoriInboxTodoState.done(
        note: note,
        settledAt: settledAt.millisecondsSinceEpoch,
      ),
      TodoCantDo(:final note, :final settledAt) => SesoriInboxTodoState.cantDo(
        note: note,
        settledAt: settledAt.millisecondsSinceEpoch,
      ),
      TodoWithdrawn(:final reason, :final settledAt) => SesoriInboxTodoState.withdrawn(
        reason: reason,
        settledAt: settledAt.millisecondsSinceEpoch,
      ),
    },
    kind: switch ((kind, mcpSession)) {
      (TodoMcpSignIn(:final serverKey, :final serverName), final session?) => SesoriInboxTodoMcpSignIn(
        inventory: McpInventoryRequest(
          pluginId: session.pluginId,
          scope: McpSessionScope(sessionId: session.sessionId),
        ),
        serverKey: serverKey,
        serverName: serverName,
      ),
      (TodoIssueReport(:final report), _) => report,
      (TodoNotification(:final notification), _) => notification,
      (TodoApproval(:final approval), _) => approval,
      (TodoOrdinary() || TodoMcpSignIn(), _) => const SesoriInboxTodoOrdinary(),
    },
  );
}

extension SesoriTodoOutcomeMapper on SesoriTodoOutcome {
  /// The outcome the app reported, or null for one a newer app added.
  TodoOutcome? toTodoOutcome() => switch (this) {
    SesoriTodoDone(:final note) => TodoOutcomeDone(note: note),
    SesoriTodoCantDo(:final note) => TodoOutcomeCantDo(note: note),
    SesoriTodoOutcomeUnknown() => null,
  };
}
