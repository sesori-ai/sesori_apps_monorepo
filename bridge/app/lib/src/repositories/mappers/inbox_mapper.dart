import "package:sesori_shared/sesori_shared.dart"
    show SesoriInboxAgentTag, SesoriInboxPage, SesoriInboxPageState, SesoriInboxTodo, SesoriInboxTodoState;

import "../models/question_page.dart";
import "../models/todo.dart";

extension QuestionPageMapper on QuestionPage {
  /// The page as `GET /inbox` lists it; times in UTC milliseconds.
  SesoriInboxPage toInboxPage({required SesoriInboxAgentTag? forAgent}) => SesoriInboxPage(
    page: page,
    priority: priority,
    forAgent: forAgent,
    createdAt: createdAt.millisecondsSinceEpoch,
    openedAt: openedAt?.millisecondsSinceEpoch,
    state: switch (state) {
      QuestionPagePending() => const SesoriInboxPageState.pending(),
      QuestionPageAnswered(:final answers, :final settledAt) => SesoriInboxPageState.answered(
        answers: answers.answers,
        note: answers.note,
        settledAt: settledAt.millisecondsSinceEpoch,
      ),
    },
  );
}

extension TodoMapper on Todo {
  /// The To-do as `GET /inbox` lists it; times in UTC milliseconds.
  SesoriInboxTodo toInboxTodo({required SesoriInboxAgentTag? forAgent}) => SesoriInboxTodo(
    id: id,
    title: title,
    details: details,
    priority: priority,
    forAgent: forAgent,
    createdAt: createdAt.millisecondsSinceEpoch,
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
    },
  );
}
