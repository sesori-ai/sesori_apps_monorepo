import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/question_page.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/todo.dart";
import "../repositories/models/work_item.dart";
import "page_answer_text_builder.dart";

/// What a profile's orchestrator is told once the user answered or rejected
/// question pages, sent one back or settled To-dos, one notice for everything
/// it has not heard yet, and once the user sent a To-do back to refine. Also
/// the messages the agent a page or To-do was filed for gets as it is filed and
/// with the user's answer.
class const InboxAnswerNoticeBuilder({required final PageAnswerTextBuilder _text}) {
  static const String _intro =
      "The user acted on items in the inbox. Everything here is for you. An item tagged “for” an agent was filed "
      "for that agent. When the tag says “already sent to it”, the bridge sent it the user's answer: never relay "
      "that again, only add context the agent lacks. When it says “not sent to it”, forward the answer yourself. "
      "Handle effects on other agents and any To-dos the answer creates too. Use message_agent for all of it, "
      "because text you only write in your reply reaches no agent.";

  static const String _closing =
      "Act on each item as its line says, and acknowledge them in one short line. Each work item named above stays "
      "open until its owner settles it: settle those on your work list, together when you can, with "
      "complete_work_item and a one-line note on what was done or which work item carries it on. The user reads that "
      "line. Those on an agent's list are the agent's to settle. get_work_item shows the answer again at any time, "
      "with the chosen options in full. "
      "Then add any lasting rule these answers show to sesori-preferences.";

  /// [pages] the user answered, also in part, sent back to refine or rejected
  /// and [todos] the user settled, each oldest first. [agentNames] maps the ids
  /// of the profile's members to their names, for the `for` tags; an item whose
  /// agent left has none and is Sesori's alone. [relayed] holds the ids of the
  /// items whose answer the bridge stored for their agent; Sesori forwards the
  /// others. [workItems] holds the unfinished work item about each, by the id
  /// of the page or To-do; one the bridge carries out itself, or already
  /// settled, has none. [failedSetups] says why the last try of a setup
  /// request failed, by its id.
  SessionNotice answered({
    required List<QuestionPage> pages,
    required List<Todo> todos,
    required Map<String, String> agentNames,
    required Set<String> relayed,
    required Map<String, ({SesoriAgent owner, WorkItem item})> workItems,
    required Map<String, AddedMcpServerProblem> failedSetups,
  }) {
    final answeredPages = [
      for (final page in pages)
        if (page.state case QuestionPageAnswered(:final answers)) (page: page, answers: answers),
    ];
    final rejectedPages = [
      for (final page in pages)
        if (page.state case QuestionPageRejected(:final note)) (page: page, note: note),
    ];
    final returnedPages = [
      for (final page in pages)
        if (page.state is QuestionPagePending) page,
    ];
    final partlyAnswered = returnedPages.where((page) => page.sentNow.isNotEmpty).toList();
    final refined = returnedPages.where((page) => page.sentNow.isEmpty).toList();
    const returnedGuidance =
        "Each page sent back to refine or answered in part left the user's list until its owner settles it. If that is "
        "you: ${PageAnswerTextBuilder.returnedSteps}";
    final reports = [
      for (final todo in todos)
        if (todo.kind is TodoIssueReport) todo,
    ];
    final done = [
      for (final todo in todos)
        if ((todo.kind, todo.state) case (TodoOrdinary() || TodoMcpSignIn(), TodoDone(:final note)))
          (todo: todo, note: note),
    ];
    final cantDo = [
      for (final todo in todos)
        if ((todo.kind, todo.state) case (TodoOrdinary() || TodoMcpSignIn(), TodoCantDo(:final note)))
          (todo: todo, note: note),
    ];
    final setups = [
      for (final todo in todos)
        if (todo.kind case TodoApproval(approval: final SesoriApprovalMcpServerSetup setup)) (todo: todo, setup: setup),
    ];
    final sentReports = [
      for (final todo in reports)
        if (todo.state is TodoDone) todo,
    ];
    final discardedReports = [
      for (final todo in reports)
        if (todo.state case TodoCantDo(:final note)) (todo: todo, note: note),
    ];

    /// `Kind “Title” (id: …), for “Agent” (agent id: …), already sent to it,
    /// on its work list as work-…`.
    String item({required String kind, required String title, required String id, required String? agentId}) {
      final tag = switch (agentNames[agentId]) {
        final name? =>
          ", for ${_text.plainText(text: name)} (agent id: $agentId), "
              "${relayed.contains(id) ? "already sent to it" : "not sent to it"}",
        null => "",
      };
      final workItem = switch (workItems[id]) {
        (:final owner, :final item) => switch (owner.role) {
          SesoriAgentRole.orchestrator => ", on your work list as ${item.id}",
          SesoriAgentRole.agent => ", on its work list as ${item.id}",
        },
        null => "",
      };
      return "$kind ${_text.plainText(text: title)} (id: $id)$tag$workItem";
    }

    String pageItem({required QuestionPage page}) =>
        item(kind: "Question page", title: page.page.title, id: page.page.id, agentId: page.forAgentId);

    String todoItem({required Todo todo}) =>
        item(kind: "To-do", title: todo.title, id: todo.id, agentId: todo.forAgentId);

    String reportItem({required Todo todo}) =>
        item(kind: "Issue report", title: todo.title, id: todo.id, agentId: todo.forAgentId);

    String setupItem({required Todo todo}) =>
        item(kind: "Setup request", title: todo.title, id: todo.id, agentId: todo.forAgentId);

    String quotedTitles({required Iterable<String> titles}) =>
        _text.listing(items: [for (final title in titles) _text.markdownQuoted(text: title)]);
    return SessionNotice(
      summary: [
        if (answeredPages case [(:final page, :final answers)])
          _text.answeredSummary(page: page.page, answers: answers.answers, note: answers.note)
        else if (answeredPages.isNotEmpty)
          "You answered ${quotedTitles(titles: [for (final entry in answeredPages) entry.page.page.title])}.",
        if (partlyAnswered.isNotEmpty)
          "You answered part of ${quotedTitles(titles: [for (final page in partlyAnswered) page.page.title])}.",
        for (final page in refined)
          switch ((_text.markdownQuoted(text: page.page.title), page.refineNote)) {
            (final title, final note?) => "You sent $title back to refine: ${_text.markdownQuoted(text: note)}",
            (final title, null) => "You sent $title back to refine.",
          },
        if (rejectedPages.isNotEmpty)
          "You rejected ${quotedTitles(titles: [for (final entry in rejectedPages) entry.page.page.title])}.",
        if (done.isNotEmpty) "You did ${quotedTitles(titles: [for (final entry in done) entry.todo.title])}.",
        if (cantDo.isNotEmpty) "You rejected ${quotedTitles(titles: [for (final entry in cantDo) entry.todo.title])}.",
        for (final (:todo, setup: _) in setups)
          "You ${todo.state is TodoDone ? "allowed" : "declined"} ${_text.markdownQuoted(text: todo.title)}.",
        if (sentReports.isNotEmpty)
          "You sent ${quotedTitles(titles: [for (final todo in sentReports) todo.title])} to the Sesori team.",
        if (discardedReports.isNotEmpty)
          "You discarded ${quotedTitles(titles: [for (final entry in discardedReports) entry.todo.title])}.",
      ].join(" "),
      guidance: [
        _intro,
        if (answeredPages.isNotEmpty || partlyAnswered.isNotEmpty) PageAnswerTextBuilder.answerFormat,
        for (final (:page, :answers) in answeredPages) ...[
          "${pageItem(page: page)}:",
          ..._text.answerLines(
            page: page.page,
            answers: answers.answers,
            note: answers.note,
            unanswered: UnansweredQuestions.skipped,
          ),
        ],
        for (final page in partlyAnswered) ...[
          "${pageItem(page: page)}: the user sent part of the answers and expects the rest back.",
          ..._text.answerLines(
            page: page.page,
            answers: page.sentNow,
            note: page.refineNote,
            unanswered: UnansweredQuestions.open,
          ),
        ],
        for (final page in refined)
          "${pageItem(page: page)}: the user sent the whole page back to refine. ${_refineNote(page: page)}",
        if (returnedPages.isNotEmpty) returnedGuidance,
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
        for (final (:todo, :setup) in setups)
          "${setupItem(todo: todo)}: ${_setupOutcome(todo: todo, setup: setup, failedTry: failedSetups[todo.id])}",
        for (final todo in sentReports) "${reportItem(todo: todo)}: the user sent it to the Sesori team.",
        for (final (:todo, :note) in discardedReports)
          switch (note.trim()) {
            "" => "${reportItem(todo: todo)}: the user discarded it; nothing was sent. Don't file it again.",
            final note =>
              "${reportItem(todo: todo)}: the user discarded it; nothing was sent. Don't file it again. Their note: "
                  "${_text.userText(text: note)}",
          },
        _closing,
      ].join("\n"),
      reference: null,
      detail: SesoriNotice.pagesAnswered(
        pageIds: [
          for (final page in pages)
            if (page.state is! QuestionPageWithdrawn) page.page.id,
        ],
        todoIds: [
          for (final todo in todos)
            if (todo.state is! TodoOpen) todo.id,
        ],
      ),
    );
  }

  String _setupOutcome({
    required Todo todo,
    required SesoriApprovalMcpServerSetup setup,
    required AddedMcpServerProblem? failedTry,
  }) {
    final name = _text.plainText(text: setup.serverName);
    final (outcome, note) = switch (todo.state) {
      TodoDone(:final note) => (
        setup.replaces == null
            ? "the user allowed it, so the service $name is added. ${switch (setup.access) {
                McpServerSetupChosenAgents(:final agents) => "It is for ${agents.map((agent) => agent.name).join(", ")}; the agents among them were told.",
                McpServerSetupAllAgents() => "You and all your agents may use it. They read it in their brief, so tell only one whose open work needs it.",
                McpServerSetupAccessUnknown() => throw StateError("The setup request ${todo.id} has an unknown access"),
              }}"
            : "the user allowed it, so the service $name uses the new address now.",
        note ?? "",
      ),
      TodoCantDo(:final note) => (
        "the user declined it, so nothing was added or changed. ${_correction(failedTry: failedTry) ?? "Don't ask again by yourself."}",
        note,
      ),
      TodoOpen() || TodoWithdrawn() => throw StateError("The setup request ${todo.id} has no answer"),
    };
    return [
      outcome,
      if (note.trim().isNotEmpty) "Their note: ${_text.userText(text: note)}",
    ].join(" ");
  }

  /// How Sesori puts a declined request right, when its last try failed for
  /// something only a new request can change.
  String? _correction({required AddedMcpServerProblem? failedTry}) => switch (failedTry) {
    AddedMcpServerProblem.keyNeeded =>
      "It could not be done as asked: the server asks for a sign-in. Unless their note says otherwise, ask again "
          "with sign_in “browser”, or “key” if the service gives out keys.",
    AddedMcpServerProblem.browserSignInUnavailable =>
      "It could not be done as asked: Sesori can't sign in to the server in the browser. Unless their note says "
          "otherwise, ask again with sign_in “key” if the service gives out keys.",
    AddedMcpServerProblem.redirect =>
      "It could not be done as asked: its address leads to a different one. Unless their note says otherwise, find "
          "the final address and ask again with it.",
    null ||
    AddedMcpServerProblem.invalidName ||
    AddedMcpServerProblem.nameTaken ||
    AddedMcpServerProblem.invalidAddress ||
    AddedMcpServerProblem.invalidKey ||
    AddedMcpServerProblem.keyTooLong ||
    AddedMcpServerProblem.noSecretStore ||
    AddedMcpServerProblem.keyRefused ||
    AddedMcpServerProblem.accessRefused ||
    AddedMcpServerProblem.unreachable ||
    AddedMcpServerProblem.timeout ||
    AddedMcpServerProblem.notAnMcpServer ||
    AddedMcpServerProblem.serverError ||
    AddedMcpServerProblem.tooLarge ||
    AddedMcpServerProblem.compressed ||
    AddedMcpServerProblem.cancelled ||
    AddedMcpServerProblem.signInAddressRefused ||
    AddedMcpServerProblem.signInDeclined ||
    AddedMcpServerProblem.signInExpired ||
    AddedMcpServerProblem.signInReturnRefused ||
    AddedMcpServerProblem.signInRefused ||
    AddedMcpServerProblem.signInTooLong ||
    AddedMcpServerProblem.serverChanged ||
    AddedMcpServerProblem.setupClosed ||
    AddedMcpServerProblem.unknown => null,
  };

  /// The user sent the open [todo] back to refine, with [question] holding
  /// their optional note. [agentName] names the agent it is for, if any, which
  /// was sent the request when [relayed]. [workItem] is the item about it.
  SessionNotice question({
    required Todo todo,
    required TodoQuestion question,
    required String? agentName,
    required bool relayed,
    required ({SesoriAgent owner, WorkItem item})? workItem,
  }) {
    final tag = switch ((todo.forAgentId, agentName)) {
      (final agentId?, final name?) => ", for ${_text.plainText(text: name)} (agent id: $agentId)",
      _ => "",
    };
    // Null when it is Sesori's own to refine.
    final onAgent = switch (workItem) {
      (:final owner, :final item) when owner.role == SesoriAgentRole.agent => (name: owner.name, itemId: item.id),
      _ => null,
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
          "The user sent To-do ${_text.plainText(text: todo.title)} (id: ${todo.id})$tag back to refine: "
          "change or clarify it. It left their list until it is changed.\n"
          "$noteLine\n"
          "${switch (onAgent) {
            (:final name, :final itemId) => "It is on ${_text.plainText(text: name)}'s work list as $itemId, and it is that agent's to refine. The "
                "request was ${relayed ? "already sent to it: never relay that again, only add context it lacks." : "not sent to it: forward it with message_agent."}",
            null => "${workItem == null ? "" : "It is on your work list as ${workItem.item.id}. "}"
                "${_refineSteps(revision: question.revision)} If "
                "you need an agent to find the answer, ask it with message_agent first. If the To-do no longer "
                "makes sense, withdraw it with withdraw_todo.",
          }}",
      reference: null,
      detail: SesoriNotice.todoQuestion(todoId: todo.id, todoTitle: todo.title, question: question.text),
    );
  }

  /// The user's message on [page], which they sent back to refine.
  String _refineNote({required QuestionPage page}) => switch (page.refineNote) {
    final note? => "Their note: ${_text.userText(text: note)}",
    null => "They left no note: make it clearer and easier to answer.",
  };

  static String _refineSteps({required int revision}) =>
      "Refine it with update_todo, with question_revision $revision: put what they need in its details "
      "(step-by-step instructions with links, rewritten as the current state) and add a short reply line. That "
      "gives it back to the user and completes the work item about it.";

  /// The message for the agent [page] was filed for as Sesori files it.
  String pageFiled({required QuestionPage page}) =>
      "Sesori filed the question page ${_text.plainText(text: page.page.title)} (id: ${page.page.id}) for you in "
      "the user's inbox. The answer reaches you as a message once the user settles it. To wait on it, block your "
      'item with block_work_item, waiting_on [{"kind":"question_page","page_id":"${page.page.id}"}].';

  /// The message for the agent [todo] was filed for as Sesori files it.
  String todoFiled({required Todo todo}) =>
      "Sesori filed the To-do ${_text.plainText(text: todo.title)} (id: ${todo.id}) for you in the user's inbox. "
      "The outcome reaches you as a message once the user settles it. To wait on it, block your item with "
      'block_work_item, waiting_on [{"kind":"todo","todo_id":"${todo.id}"}].';

  /// The message for the agent [page] was filed for once the user answered it,
  /// also in part, rejected it or sent it back to refine; null in any other
  /// state. [workItemId] is the item about
  /// it on the agent's work list.
  String? pageRelay({required QuestionPage page, required String? workItemId}) {
    final item = "the question page ${_text.plainText(text: page.page.title)} (id: ${page.page.id})";
    const steps = "It left their list until you settle it. ${PageAnswerTextBuilder.returnedSteps}";
    final lines = switch (page.state) {
      QuestionPageAnswered(:final answers) => [
        "The user answered $item that Sesori filed for you.",
        PageAnswerTextBuilder.answerFormat,
        ..._text.answerLines(
          page: page.page,
          answers: answers.answers,
          note: answers.note,
          unanswered: UnansweredQuestions.skipped,
        ),
      ],
      QuestionPageRejected(:final note) => [
        "The user rejected the whole of $item that Sesori filed for you: act on none of its questions.",
        if (note != null) "Their note: ${_text.userText(text: note)}",
      ],
      QuestionPagePending() when page.sentNow.isNotEmpty => [
        "The user answered part of $item that Sesori filed for you, and expects the rest back. $steps",
        PageAnswerTextBuilder.answerFormat,
        ..._text.answerLines(
          page: page.page,
          answers: page.sentNow,
          note: page.refineNote,
          unanswered: UnansweredQuestions.open,
        ),
      ],
      QuestionPagePending() when page.handedOverAt != null => [
        "The user sent the whole of $item that Sesori filed for you back to refine. $steps",
        _refineNote(page: page),
        "It asks now:",
        ..._text.answerLines(page: page.page, answers: const [], note: null, unanswered: UnansweredQuestions.open),
      ],
      QuestionPagePending() || QuestionPageWithdrawn() => null,
    };
    return lines == null
        ? null
        : [...lines, _relayGuidance(filedAt: page.createdAt, workItemId: workItemId)].join("\n");
  }

  /// The message for the agent [todo] was filed for once the user did it,
  /// rejected it or sent it back to refine; null in any other state. It
  /// repeats what the To-do asked, so the agent need not ask Sesori. [workItemId] is the item about it on
  /// the agent's work list, null when the bridge settled the To-do itself.
  String? todoRelay({required Todo todo, required String? workItemId}) {
    if (todo.kind is TodoIssueReport) return _reportRelay(todo: todo);
    final item = "the To-do ${_text.plainText(text: todo.title)} (id: ${todo.id})";
    if ((todo.state, todo.question) case (TodoOpen(), TodoQuestionOpen(:final text, :final revision))) {
      final intro =
          "The user sent $item that Sesori filed for you back to refine: change or clarify it. It left their list "
          "until it is changed.";
      final closing =
          "${_refineSteps(revision: revision)} If the user need not do it any more, complete the work item with a "
          "one-line note saying why, which closes the To-do.";
      return [
        intro,
        if (text.trim().isEmpty)
          "They left no note: make it clearer and easier to do."
        else
          "Their note: ${_text.userText(text: text)}",
        if (todo.details.trim().isNotEmpty) "What it asks now:\n${todo.details.trim()}",
        closing,
        if (workItemId != null) "This is $workItemId on your work list, and get_work_item shows it again at any time.",
      ].join("\n");
    }
    final (outcome, note) = switch (todo.state) {
      TodoDone(:final note) => ("The user did $item that Sesori filed for you.", note),
      TodoCantDo(:final note) => ("The user rejected $item that Sesori filed for you: they can't do it.", note),
      TodoOpen() || TodoWithdrawn() => (null, null),
    };
    if (outcome == null) return null;
    return [
      outcome,
      if (todo.details.trim().isNotEmpty) "What it asked:\n${todo.details.trim()}",
      if (note case final note? when note.trim().isNotEmpty) "Their note: ${_text.userText(text: note)}",
      _relayGuidance(filedAt: todo.createdAt, workItemId: workItemId),
    ].join("\n");
  }

  /// The message for the agent that drafted the issue report [todo] once the
  /// user sent or discarded it; null in any other state.
  String? _reportRelay({required Todo todo}) {
    final item = "your issue report ${_text.plainText(text: todo.title)} (id: ${todo.id})";
    return switch (todo.state) {
      TodoDone() => "The user sent $item to the Sesori team. Nothing more to do about it.",
      TodoCantDo(:final note) => [
        "The user discarded $item; nothing was sent. Don't file it again.",
        if (note.trim().isNotEmpty) "Their note: ${_text.userText(text: note)}",
      ].join("\n"),
      TodoOpen() || TodoWithdrawn() => null,
    };
  }

  /// How an agent acts on an answer relayed to it, and settles its work item
  /// [workItemId] about it, if any.
  static String _relayGuidance({required DateTime filedAt, required String? workItemId}) =>
      "Sesori has this answer too. Act only on your own questions: a note or answer that reaches beyond your work, "
      "such as telling another agent, is Sesori's. Act only on what was answered; if you can't go on "
      "without a question the user skipped, or the user has to do more, change the page or To-do with update_question_page or update_todo, "
      "which gives it back to them. After a rejection or a can't do, act on none of it and send any "
      "alternative the note suggests to Sesori with message_sesori; an item that waited on it stays blocked until "
      "Sesori decides. ${workItemId == null ? "" : "This is $workItemId on your work list, and get_work_item shows "
                "it again at any time, with the chosen options in full. Once you acted on it, passed it on, or another item of yours carries it on, settle "
                "$workItemId with complete_work_item and a one-line note saying which; the user reads that line. "}"
      "It was filed at ${filedAt.toUtc().toIso8601String()}: re-check the current "
      "state before acting, and if the answer no longer fits, tell Sesori with message_sesori instead of acting. A "
      "later message from Sesori wins over your reading of this.";
}
