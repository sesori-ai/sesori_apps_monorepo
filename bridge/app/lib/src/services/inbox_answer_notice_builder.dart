import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/question_page.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/todo.dart";
import "page_answer_text_builder.dart";

/// What a profile's orchestrator is told once the user answered or rejected
/// question pages or settled To-dos, one notice for everything it has not
/// heard yet, and once the user sent a To-do back to refine.
class const InboxAnswerNoticeBuilder({required final PageAnswerTextBuilder _text}) {
  static const String _intro =
      "The user acted on items in the inbox. Everything here is for you. An item tagged “for” an agent was filed "
      "for that agent: pass on what it needs with message_agent, because text you only write in your reply reaches "
      "no agent.";

  /// [pages] the user answered or rejected and [todos] the user settled, each oldest
  /// first. [agentNames] maps the ids of the profile's agents to their names,
  /// for the `for` tags; a tag whose agent is gone is left out.
  SessionNotice answered({
    required List<QuestionPage> pages,
    required List<Todo> todos,
    required Map<String, String> agentNames,
  }) {
    final answeredPages = [
      for (final page in pages)
        if (page.state case QuestionPageAnswered(:final answers)) (page: page, answers: answers),
    ];
    final rejectedPages = [
      for (final page in pages)
        if (page.state case QuestionPageRejected(:final note)) (page: page, note: note),
    ];
    final done = [
      for (final todo in todos)
        if (todo.state case TodoDone(:final note)) (todo: todo, note: note),
    ];
    final cantDo = [
      for (final todo in todos)
        if (todo.state case TodoCantDo(:final note)) (todo: todo, note: note),
    ];

    /// `Kind “Title” (id: …), for “Agent” (agent id: …)`.
    String item({required String kind, required String title, required String id, required String? agentId}) {
      final name = switch (agentId) {
        final agentId? => agentNames[agentId],
        null => null,
      };
      final tag = name == null ? "" : ", for ${_text.plainText(text: name)} (agent id: $agentId)";
      return "$kind ${_text.plainText(text: title)} (id: $id)$tag";
    }

    String pageItem({required QuestionPage page}) =>
        item(kind: "Question page", title: page.page.title, id: page.page.id, agentId: page.forAgentId);

    String todoItem({required Todo todo}) =>
        item(kind: "To-do", title: todo.title, id: todo.id, agentId: todo.forAgentId);

    String quotedTitles({required Iterable<String> titles}) =>
        _listing(items: [for (final title in titles) _text.markdownQuoted(text: title)]);
    return SessionNotice(
      summary: [
        if (answeredPages.isNotEmpty)
          "You answered ${quotedTitles(titles: [for (final entry in answeredPages) entry.page.page.title])}.",
        if (rejectedPages.isNotEmpty)
          "You rejected ${quotedTitles(titles: [for (final entry in rejectedPages) entry.page.page.title])}.",
        if (done.isNotEmpty) "You did ${quotedTitles(titles: [for (final entry in done) entry.todo.title])}.",
        if (cantDo.isNotEmpty) "You rejected ${quotedTitles(titles: [for (final entry in cantDo) entry.todo.title])}.",
      ].join(" "),
      guidance: [
        _intro,
        if (answeredPages.isNotEmpty) PageAnswerTextBuilder.answerFormat,
        for (final (:page, :answers) in answeredPages) ...[
          "${pageItem(page: page)}:",
          ..._text.answerLines(page: page.page, answers: answers.answers, note: answers.note),
        ],
        for (final (:page, :note) in rejectedPages)
          switch (note) {
            final note? =>
              "${pageItem(page: page)}: the user rejected the whole page; act on none of its questions. Their note: "
                  "${_text.userText(text: note)}. Follow up on it with the user in chat.",
            null =>
              "${pageItem(page: page)}: the user rejected the whole page without a note; act on none of its "
                  "questions and take it as “not now”.",
          },
        for (final (:todo, :note) in done)
          switch (note) {
            final note? =>
              "${todoItem(todo: todo)}: Done, the user finished it. Their note: ${_text.userText(text: note)}",
            null => "${todoItem(todo: todo)}: Done, the user finished it.",
          },
        for (final (:todo, :note) in cantDo)
          switch (note.trim()) {
            "" =>
              "${todoItem(todo: todo)}: Rejected, the user closed it without doing it and left no note; take it as "
                  "cancelled.",
            final note =>
              "${todoItem(todo: todo)}: Rejected, the user closed it without doing it; take it as cancelled. Their "
                  "note: ${_text.userText(text: note)}",
          },
        "Act on each item as its line says, and acknowledge them in one short line.",
      ].join("\n"),
      reference: null,
      detail: SesoriNotice.pagesAnswered(
        pageIds: [
          for (final page in pages)
            if (page.state is QuestionPageAnswered || page.state is QuestionPageRejected) page.page.id,
        ],
        todoIds: [
          for (final todo in todos)
            if (todo.state is! TodoOpen) todo.id,
        ],
      ),
    );
  }

  /// The user sent the open [todo] back to refine, with [question] holding
  /// their optional note. [agentName] names the agent it is for, if any.
  SessionNotice question({required Todo todo, required TodoQuestion question, required String? agentName}) {
    final tag = switch ((todo.forAgentId, agentName)) {
      (final agentId?, final name?) => ", for ${_text.plainText(text: name)} (agent id: $agentId)",
      _ => "",
    };
    final note = question.text.trim();
    final noteLine = switch (note) {
      "" => "They left no note: make it clearer and easier to do.",
      _ => "Their note: ${_text.userText(text: note)}",
    };
    return SessionNotice(
      summary: switch (note) {
        "" => "You sent ${_text.markdownQuoted(text: todo.title)} back to refine.",
        _ => "You sent ${_text.markdownQuoted(text: todo.title)} back to refine: ${_text.markdownQuoted(text: note)}",
      },
      guidance:
          "The user sent To-do ${_text.plainText(text: todo.title)} (id: ${todo.id})$tag back for you to refine: "
          "change or clarify it. It stays open and waits for your update.\n"
          "$noteLine\n"
          "Refine it with update_todo, with question_revision ${question.revision}: put what they need in its "
          "details (step-by-step instructions with links, rewritten as the current state) and add a short reply line. If "
          "you need an agent to find the answer, ask it with message_agent first. If the To-do no longer makes sense, withdraw it with withdraw_todo.",
      reference: null,
      detail: SesoriNotice.todoQuestion(todoId: todo.id, todoTitle: todo.title, question: question.text),
    );
  }

  /// `a`, `a and b`, or `a, b and c`.
  static String _listing({required List<String> items}) => switch (items) {
    [final only] => only,
    [...final rest, final last] => "${rest.join(", ")} and $last",
    [] => "",
  };
}
