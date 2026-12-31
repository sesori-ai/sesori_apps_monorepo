import "package:sesori_shared/sesori_shared.dart"
    show SesoriInboxPriority, SesoriNotificationKind, SesoriOpeningPage, SesoriToolDetail, issueReportsEnabled;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../push/push_send_outcome.dart";
import "../../../../repositories/mappers/plugin_to_shared_mapping.dart";
import "../../../../repositories/models/question_page.dart";
import "../../../../repositories/models/sesori_agent.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/todo.dart";
import "../../../../services/inbox_service.dart";
import "../../../../services/issue_report_service.dart";
import "../../../../services/page_answer_text_builder.dart";
import "../../../../services/user_notification_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../pages/page_draft_arguments_mapper.dart";
import "../work/withdrawn_waiters_text.dart";
import "inbox_tool.dart";

/// Question pages and To-dos Sesori's orchestrator files for the user, the
/// issue reports Sesori and its agents draft for the user to send, and the
/// notifications they send the user's phone.
class InboxToolGroup({
  required final InboxService _inbox,
  required final IssueReportService _reports,
  required final UserNotificationService _notifications,
  required final bool _canPersistSecrets,
}) implements SesoriToolGroup {
  static const PageDraftArgumentsMapper _drafts = PageDraftArgumentsMapper();
  static const PageAnswerTextBuilder _text = PageAnswerTextBuilder();

  /// How many settled pages list_question_pages shows at most.
  static const int maxListedSettledPages = 20;
  static final SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(
    nestedPlaces: PageDraftArgumentsMapper.nestedPlaces,
    kindFields: const {},
  );

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.inbox;

  @override
  String get title => "Inbox";

  @override
  String get summary => "Sesori files questions and To-dos for you.";

  @override
  String get instructions =>
      "Sesori asks the user with file_question_page and hands them work only they can do with file_todo. "
      "Neither blocks: answers, outcomes and the user's questions about To-dos come back later as Sesori notices. "
      "Keep waiting pages and To-dos current: update or withdraw one that went stale. "
      "Ask for an API key, token or login only with a secret question on a question page (kind secret), never in "
      "chat, a text question or a To-do. "
      "${_canPersistSecrets ? "This computer keeps persistent secrets in its secret store, so ask with retention persistent for a secret you will need again. " : "This computer can't keep secrets past a day: ask only with retention ephemeral (kept 1 day in memory, lost when the bridge restarts) and store the secret yourself if you need it longer. "}"
      "${issueReportsEnabled ? "Sesori and its agents report problems with Sesori itself with report_issue, for the user to review and send. " : ""}"
      "Sesori and its agents notify the user's phone with notify_user only when the user asked to be told or "
      "something critical can't wait.";

  @override
  List<SesoriToolDefinition> get tools => [
    for (final tool in InboxTool.values)
      if (issueReportsEnabled || tool != InboxTool.reportIssue) tool.definition,
  ];

  /// None: the tool descriptions say enough.
  @override
  SesoriToolGuide? get guide => null;

  @override
  Future<void> start() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    try {
      return await _call(tool: tool, caller: caller, arguments: arguments);
    } on InboxRefusedException catch (error) {
      return SesoriToolFailure(text: _refusal(reason: error.reason));
    } on InboxOutcomeNotToldException catch (error) {
      return SesoriToolFailure(text: _notTold(error: error));
    }
  }

  static String _notTold({required InboxOutcomeNotToldException error}) {
    const read =
        "Nothing changed. Read what they sent with get_work_item, or list_question_pages with status all if you are "
        "Sesori.";
    return error.isCaller
        ? "The user just acted on this, and you have not been told yet. $read The notice with it comes by itself: "
              "change the item after that."
        : "The user just acted on this, and “${error.name}” has not been told yet. $read “${error.name}” is told by "
              "itself, after its running turn, or once it is resumed if it is paused: change the item after that. Or, "
              "for example when that agent can't be reached, Sesori completes its work item about this instead, which "
              "closes it.";
  }

  Future<SesoriToolResult> _call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (InboxTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case InboxTool.fileQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: FileQuestionPageArguments.fromJson);
        final result = await _inbox.filePage(
          caller: caller,
          draft: _drafts.draft(title: args.title, intro: args.intro, sections: args.sections, secrets: true),
          priority: _priority(value: args.priority),
          forAgentId: optionalToolText(value: args.forAgent),
          opening: switch (args.opening) {
            QuestionPageOpeningArgument.pastSessions => SesoriOpeningPage.pastSessions,
            QuestionPageOpeningArgument.offer => SesoriOpeningPage.offer,
            null => null,
          },
        );
        return switch ((result, _pageWritten(result: result, verb: "Filed"))) {
          (InboxPageWritten(:final page), SesoriToolSuccess(:final text)) => SesoriToolSuccess(
            text: SesoriToolDetail.filedQuestionPage(title: page.page.title).leading(text: text),
          ),
          (_, final written) => written,
        };
      case InboxTool.listQuestionPages:
        final args = _arguments.parse(json: arguments, fromJson: ListQuestionPagesArguments.fromJson);
        return SesoriToolSuccess(
          text: await _pageListing(
            caller: caller,
            status: args.status,
            query: optionalToolText(value: args.query),
          ),
        );
      case InboxTool.addToQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: AddToQuestionPageArguments.fromJson);
        return _pageWritten(
          result: await _inbox.addToPage(
            caller: caller,
            pageId: args.pageId,
            sections: _drafts.sections(sections: args.sections, secrets: true),
          ),
          verb: "Added to",
        );
      case InboxTool.updateQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: UpdateQuestionPageArguments.fromJson);
        return _pageWritten(
          result: await _inbox.updatePage(
            caller: caller,
            pageId: args.pageId,
            draft: _drafts.draft(title: args.title, intro: args.intro, sections: args.sections, secrets: true),
            whatChanged: optionalToolText(value: args.whatChanged),
          ),
          verb: "Updated",
        );
      case InboxTool.dismissQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: DismissQuestionPageArguments.fromJson);
        final (:page, :waiters) = await _inbox.withdrawPage(
          caller: caller,
          pageId: args.pageId,
          reason: requiredToolText(value: args.reason, field: "reason"),
        );
        final shown = page.state is QuestionPageAnswered ? "answered, with what they sent" : "withdrawn";
        return SesoriToolSuccess(
          text:
              "Withdrew question page ${page.page.id} (“${page.page.title}”). The user sees it as $shown."
              "${_sentBackText(note: page.state is QuestionPageWithdrawn ? page.refineNote : null)}"
              "${withdrawnWaitersText(waiters: waiters, reader: SesoriAgentRole.orchestrator)}",
        );
      case InboxTool.fileTodo:
        final args = _arguments.parse(json: arguments, fromJson: FileTodoArguments.fromJson);
        final todo = await _inbox.fileTodo(
          caller: caller,
          title: requiredToolText(value: args.title, field: "title"),
          details: args.details,
          summary: optionalToolText(value: args.summary),
          priority: _priority(value: args.priority),
          forAgentId: optionalToolText(value: args.forAgent),
          mcpServerKey: optionalToolText(value: args.mcpServer),
        );
        return SesoriToolSuccess(
          text: "Filed To-do ${todo.id} for the user. Their outcome comes back to you as a Sesori notice.",
        );
      case InboxTool.listTodos:
        final todos = await _inbox.openTodos(caller: caller);
        if (todos.isEmpty) return const SesoriToolSuccess(text: "No To-do is waiting for the user.");
        return SesoriToolSuccess(text: [for (final todo in todos) _todoLine(todo: todo)].join("\n"));
      case InboxTool.updateTodo:
        final args = _arguments.parse(json: arguments, fromJson: UpdateTodoArguments.fromJson);
        final details = switch ((optionalToolText(value: args.details), optionalToolText(value: args.appendDetails))) {
          (final details?, null) => TodoDetailsReplaced(details: details),
          (null, final text?) => TodoDetailsAppended(text: text),
          (null, null) => null,
          (_?, _?) => throw const InvalidToolArguments(reason: "give details or append_details, not both."),
        };
        final title = optionalToolText(value: args.title);
        final summary = optionalToolText(value: args.summary);
        final reply = optionalToolText(value: args.reply);
        if (title == null && details == null && summary == null && reply == null) {
          throw const InvalidToolArguments(
            reason: "give at least one of title, details, append_details, summary or reply.",
          );
        }
        final todo = await _inbox.updateTodo(
          caller: caller,
          todoId: args.todoId,
          title: title,
          details: details,
          summary: summary,
          reply: reply,
          questionRevision: args.questionRevision,
        );
        return SesoriToolSuccess(
          text: "Updated To-do ${todo.id} (“${todo.title}”). The user sees it marked updated.",
        );
      case InboxTool.withdrawTodo:
        final args = _arguments.parse(json: arguments, fromJson: WithdrawTodoArguments.fromJson);
        final (:todo, :waiters) = await _inbox.withdrawTodo(
          caller: caller,
          todoId: args.todoId,
          reason: requiredToolText(value: args.reason, field: "reason"),
        );
        return SesoriToolSuccess(
          text:
              "Withdrew To-do ${todo.id} (“${todo.title}”). The user sees it as withdrawn."
              "${_sentBackText(note: todo.question is TodoQuestionOpen ? todo.question?.text : null)}"
              "${withdrawnWaitersText(waiters: waiters, reader: SesoriAgentRole.orchestrator)}",
        );
      // Unlisted while the server takes no reports, but a client may still call it.
      case InboxTool.reportIssue when !issueReportsEnabled:
        return const SesoriToolFailure(text: "report_issue is not available yet.");
      case InboxTool.reportIssue:
        final args = _arguments.parse(json: arguments, fromJson: ReportIssueArguments.fromJson);
        final result = await _reports.file(
          caller: caller,
          title: requiredToolText(value: args.title, field: "title"),
          description: requiredToolText(value: args.description, field: "description"),
          excerpt: optionalToolText(value: args.excerpt),
          priority: _priority(value: args.priority),
        );
        return switch (result) {
          IssueReportFiled(:final todo) => SesoriToolSuccess(
            text:
                "Filed issue report To-do ${todo.id} (“${todo.title}”) for the user to review. They may edit, send "
                "or discard it; nothing is sent without their approval. Whether they sent or discarded it comes back "
                "to you as a Sesori notice; don't wait for it.",
          ),
          IssueReportRefused(:final reason) => SesoriToolFailure(text: _reportRefusal(reason: reason)),
        };
      case InboxTool.notifyUser:
        final args = _arguments.parse(json: arguments, fromJson: NotifyUserArguments.fromJson);
        if (args.kind == SesoriNotificationKind.unknown) {
          throw const InvalidToolArguments(reason: "kind must be requested or urgent.");
        }
        final result = await _notifications.notify(
          caller: caller,
          kind: args.kind,
          title: requiredToolText(value: args.title, field: "title"),
          body: requiredToolText(value: args.body, field: "body"),
          reason: requiredToolText(value: args.reason, field: "reason"),
        );
        return switch (result) {
          UserNotificationFiled(:final outcome) => SesoriToolSuccess(
            text: _notificationOutcome(kind: args.kind, outcome: outcome),
          ),
          UserNotificationRefused(:final reason) => SesoriToolFailure(text: _notificationRefusal(reason: reason)),
        };
    }
  }

  static String _notificationOutcome({required SesoriNotificationKind kind, required PushSendOutcome outcome}) {
    return switch (outcome) {
      PushSent() =>
        "Sent to the user's phone. It is also in their To-dos in the Sesori app. Delivery to the phone is not "
            "confirmed beyond that.",
      PushNotDelivered(:final reason) => [
        "Not delivered: ${switch (reason) {
          PushUndeliveredReason.noDevice => "the user has no phone registered for notifications",
          PushUndeliveredReason.permissionDenied => "notifications for Sesori are turned off in the phone's settings",
          PushUndeliveredReason.turnedOff => "the user turned this kind of notification off in Sesori's settings",
          PushUndeliveredReason.inactiveDevices => "the user's phone has not opened Sesori in over 30 days",
          PushUndeliveredReason.pushError => "the push service failed",
        }}. Do not send it again.",
        switch (kind) {
          SesoriNotificationKind.urgent =>
            "It waits as an urgent To-do in the Sesori app, which the user sees when they open it.",
          SesoriNotificationKind.requested || SesoriNotificationKind.unknown =>
            "It is in the user's To-dos; mention it once in your next report to the user.",
        },
      ].join(" "),
    };
  }

  static String _notificationRefusal({required UserNotificationRefusal reason}) => switch (reason) {
    UserNotificationNotSesori() =>
      "notify_user is only for Sesori and its agents. Tell the user in your reply instead.",
    UserNotificationTooLong(:final field, :final maxLength) => "${field.name} is longer than $maxLength characters.",
    UserNotificationUrgentTooSoon() =>
      "Refused: you sent an urgent notification less than ${UserNotificationService.urgentWindow.inMinutes} minutes "
          "ago. Nothing was sent or filed. Do not retry; put this in your next report.",
  };

  static String _reportRefusal({required IssueReportRefusal reason}) => switch (reason) {
    IssueReportNotSesori() =>
      "report_issue is only for Sesori and its agents. Tell the user they can report a problem with Sesori "
          "themselves in the Sesori app, under Settings → Report an issue.",
    IssueReportTooLong(:final field, :final maxLength) => "${field.name} is longer than $maxLength characters.",
    IssueReportTooManyWaiting() =>
      "${IssueReportService.maxWaiting} issue reports already wait for the user's review, so nothing was filed. "
          "Mention the problem in your reply instead, or wait until the user sent or discarded one.",
    IssueReportTooManyToday() =>
      "${IssueReportService.maxPerDay} issue reports were filed in the last 24 hours, so nothing was filed. Mention "
          "the problem in your reply instead.",
    IssueReportDuplicate(:final todoId, discarded: false) =>
      "An issue report with the same title already waits for the user's review: To-do $todoId. Nothing was filed.",
    IssueReportDuplicate(:final todoId, discarded: true) =>
      "The user discarded an issue report with the same title in the last "
          "${IssueReportService.discardedDuplicateWindow.inDays} days (To-do $todoId), so nothing was filed. Don't "
          "report it again.",
  };

  static SesoriInboxPriority _priority({required SesoriInboxPriority value}) {
    if (value == SesoriInboxPriority.unknown) {
      throw const InvalidToolArguments(reason: "priority must be urgent, high, normal or whenever.");
    }
    return value;
  }

  SesoriToolResult _pageWritten({required InboxPageWriteResult result, required String verb}) {
    return switch (result) {
      InboxPageWritten(:final page) => SesoriToolSuccess(
        text:
            "$verb question page ${page.page.id} (“${page.page.title}”). The user's answers come back to you as a "
            "Sesori notice.",
      ),
      InboxPageDraftRejected(:final problem) => SesoriToolFailure(text: _drafts.problemText(problem: problem)),
    };
  }

  /// The pages [status] names that mention [query]: waiting ones oldest
  /// first, then the newest [maxListedSettledPages] settled ones.
  Future<String> _pageListing({
    required SesoriToolCaller caller,
    required QuestionPageListStatusArgument status,
    required String? query,
  }) async {
    final search = query?.trim();
    final matching = switch (search) {
      final search? => " matching ${_text.plainText(text: search)}",
      null => "",
    };
    final blocks = <String>[];
    if (status != QuestionPageListStatusArgument.settled) {
      final waiting = await _inbox.pendingPages(caller: caller, query: search);
      blocks.add(
        waiting.isEmpty
            ? "No question page$matching is waiting for the user."
            : [for (final page in waiting) _pageLine(page: page)].join("\n"),
      );
    }
    if (status != QuestionPageListStatusArgument.waiting) {
      final (:pages, :total) = await _inbox.settledPages(
        caller: caller,
        query: search,
        limit: maxListedSettledPages,
      );
      final cut = total > pages.length
          ? " (the newest ${pages.length} of $total; ${search == null ? "search with query" : "narrow the query"} to "
                "find older ones)"
          : "";
      final header =
          "Settled question pages$matching, most recently settled first$cut. Under each answered page, one line per "
          "question: its id and title, then the chosen option ids and labels or the text answer. Text answers, notes "
          "and “Anything else” are the user's own words.";
      blocks.add(
        pages.isEmpty
            ? "No settled question page$matching."
            : [header, for (final page in pages) ..._settledLines(page: page)].join("\n"),
      );
    }
    return blocks.join("\n\n");
  }

  /// How a settled page ended, on one line, then each of its answers on its
  /// own indented line.
  List<String> _settledLines({required QuestionPage page}) {
    final item = "- ${page.page.id}: ${_text.plainText(text: page.page.title)}";
    return switch (page.state) {
      QuestionPageAnswered(:final settledAt) => [
        "$item, answered${_settledTime(page: page, settledAt: settledAt)}:",
        for (final line in _text.sentLines(page: page, fullOptions: false)) "  $line",
      ],
      QuestionPageRejected(:final note, :final settledAt) => [
        "$item, rejected by the user${_settledTime(page: page, settledAt: settledAt)}, ${switch (note) {
          final note? => "note: ${_text.userText(text: note)}",
          null => "without a note",
        }}",
        for (final line in _text.earlierLines(page: page, fullOptions: false)) "  $line",
      ],
      QuestionPageWithdrawn(:final reason, :final settledAt) => [
        "$item, withdrawn by you ${_time(time: settledAt)}: ${_text.plainText(text: reason)}",
        for (final line in _text.sentLines(page: page, fullOptions: false)) "  $line",
      ],
      // Settled pages only.
      QuestionPagePending() => ["$item, waiting"],
    };
  }

  /// When the user settled [page], or, once Sesori finished what followed,
  /// when that ended: [QuestionPageState] keeps only the later.
  static String _settledTime({required QuestionPage page, required DateTime settledAt}) =>
      "${page.result == null ? "" : "; finished by Sesori"} ${_time(time: settledAt)}";

  static String _time({required DateTime time}) => time.toUtc().toIso8601String();

  /// The [note] the user sent a withdrawn item back to refine with, which may
  /// never have reached Sesori otherwise.
  static String _sentBackText({required String? note}) =>
      note == null || note.isEmpty ? "" : " The user had sent it back to refine: ${_text.userText(text: note)}.";

  static String _pageLine({required QuestionPage page}) {
    final questions = page.questions.length;
    final opened = page.openedAt == null
        ? "not opened yet"
        : "opened (add_to_question_page is refused; update_question_page still works)";
    final updated = page.updatedAt == null ? "" : ", changed since filing";
    final item = "- ${page.page.id}: “${page.page.title}”, ${page.priority.name}, $questions questions";
    if (page.handedOverAt == null) {
      return [
        "$item, $opened$updated",
        for (final line in _text.earlierLines(page: page, fullOptions: false)) "  $line",
      ].join("\n");
    }
    // Off the user's list until its owner settles the work item about it.
    final sent = page.sentNow.isEmpty ? "sent back to refine" : "answered in part";
    return [
      "$item, $sent by the user: not waiting for them until update_question_page changes it$updated",
      for (final line in _text.sentLines(page: page, fullOptions: false)) "  $line",
    ].join("\n");
  }

  static String _todoLine({required Todo todo}) {
    final question = switch (todo.question) {
      TodoQuestionOpen(:final text, :final revision) => switch (text.trim()) {
        "" => ", the user sent it back to refine, with no note (refine with update_todo, question_revision $revision)",
        // On one line, so a multi-line note can't break the one-line-per-To-do list.
        final note =>
          ", the user sent it back to refine: ${_text.userText(text: note)} (refine with update_todo, "
              "question_revision $revision)",
      },
      TodoQuestionAnswered() || null => "",
    };
    final updated = todo.updatedAt == null ? "" : ", changed since filing";
    final kind = switch (todo.kind) {
      TodoMcpSignIn(:final serverKey) => ", sign-in to MCP server ${_text.plainText(text: serverKey)}",
      TodoIssueReport() => ", issue report for the user to send (update_todo is refused)",
      TodoNotification(:final notification) => ", ${notification.kind.name} notification to the user",
      TodoApproval() => ", approval the bridge asked for (only the user answers it)",
      TodoOrdinary() => "",
    };
    return "- ${todo.id}: “${todo.title}”, ${todo.priority.name}$kind$updated$question";
  }

  String _refusal({required InboxRefusal reason}) {
    return switch (reason) {
      InboxRefusal.notSesori ||
      InboxRefusal.orchestratorOnly => "Only Sesori, the orchestrator, does this in the inbox.",
      InboxRefusal.unknownAgent =>
        "Your profile has no agent of that id. Leave for_agent out when the item is for no agent; never create "
            "an agent just to file it. Find ids with list_agents.",
      InboxRefusal.unknownPage => "Your profile has no question page of that id. Find ids with list_question_pages.",
      InboxRefusal.pageOpened =>
        "The user has opened that page, so it takes no more added questions. Change it with update_question_page, "
            "or file a new page with file_question_page.",
      InboxRefusal.pageSettled =>
        "That page no longer waits: the user answered or rejected it, or it was withdrawn. File a new page with "
            "file_question_page if you still need to ask.",
      InboxRefusal.pageChanged =>
        "That page changed while your questions were added, so none were. Check it with list_question_pages and "
            "add them again.",
      InboxRefusal.questionAnswered =>
        "The user already answered a question of one of those ids on this page. Nothing changed. Leave out what they "
            "answered, which stays on the page as sent, and give a follow-up question a new id. get_work_item or "
            "list_question_pages shows their answers.",
      InboxRefusal.whatChangedTooLong => "what_changed is longer than ${InboxService.maxWhatChangedLength} characters.",
      InboxRefusal.noQuestions =>
        "A question page needs at least one question. Give its questions in sections with the page; "
            "add_to_question_page only adds to a page that already asks something.",
      InboxRefusal.titleTooLong => "title is longer than ${InboxService.maxTodoTitleLength} characters.",
      InboxRefusal.detailsTooLong => "details is longer than ${InboxService.maxTodoDetailsLength} characters.",
      InboxRefusal.reasonTooLong => "reason is longer than ${InboxService.maxWithdrawReasonLength} characters.",
      // Only the user's reject and return routes refuse a note; no tool takes one.
      InboxRefusal.noteTooLong => "note is longer than ${InboxService.maxRejectNoteLength} characters.",
      InboxRefusal.unknownTodo => "Your profile has no To-do of that id. Find ids with list_todos.",
      InboxRefusal.todoSettled =>
        "That To-do no longer waits: the user did it or rejected it, or it was withdrawn. File a new one with file_todo "
            "if the user still needs to do something.",
      InboxRefusal.notHandedToAgent =>
        "An agent changes only a page or To-do Sesori filed for it, from when the user acts on it until its work "
            "item is completed. Nothing changed. For anything else about the user's inbox, ask Sesori with "
            "message_sesori.",
      InboxRefusal.noTodoQuestion =>
        "No refine request on that To-do waits for an answer: the user sent none, or you already answered it. Put "
            "what they need in its details instead.",
      InboxRefusal.todoQuestionChanged =>
        "That To-do's open refine request is not the one you named: the user sent a newer one, or you named none "
            "while one is open. Nothing changed. Read it with list_todos and update again with its question_revision.",
      InboxRefusal.todoQuestionNotOpen =>
        "No refine request is open on this To-do; omit question_revision. Nothing changed.",
      InboxRefusal.todoQuestionAnswered =>
        "That refine request is already answered, so an earlier update_todo already made its change; this append was not "
            "repeated. Check the To-do with list_todos, and omit question_revision to add more.",
      InboxRefusal.summaryTooLong => "summary is longer than ${InboxService.maxTodoSummaryLength} characters.",
      InboxRefusal.replyTooLong => "reply is longer than ${InboxService.maxTodoReplyLength} characters.",
      // Only the user's refine route refuses a message; no tool takes one.
      InboxRefusal.questionTooLong => "message is longer than ${InboxService.maxTodoQuestionLength} characters.",
      InboxRefusal.bridgePage =>
        "The bridge filed that page to ask the user's approval, so only the user can answer it; you cannot update, "
            "extend or dismiss it. You get a notice once they decide.",
      InboxRefusal.issueReport =>
        "That To-do is an issue report: only the user edits it, so no change skips its redaction. Nothing changed. "
            "If it is wrong, withdraw it with withdraw_todo and file a new one with report_issue.",
      InboxRefusal.approval =>
        "That To-do asks the user to approve something the bridge would do, so only the user answers it and only "
            "the bridge withdraws it. Nothing changed.",
      InboxRefusal.agentIssueReport =>
        "That To-do is your issue report: only the user edits it, so no change skips its redaction. Nothing "
            "changed. If it is wrong, withdraw it with withdraw_todo, then file a new one with report_issue.",
      InboxRefusal.notOwnIssueReport =>
        "An agent withdraws only its own waiting issue reports. Nothing changed. To withdraw any other To-do, ask "
            "Sesori.",
    };
  }
}
