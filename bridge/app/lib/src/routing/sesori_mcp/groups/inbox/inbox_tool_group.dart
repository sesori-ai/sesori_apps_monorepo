import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPriority;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/models/question_page.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/todo.dart";
import "../../../../services/inbox_service.dart";
import "../../../../services/page_answer_text_builder.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../pages/page_draft_arguments_mapper.dart";
import "inbox_tool.dart";

/// Question pages and To-dos Sesori's orchestrator files for the user.
class InboxToolGroup({required final InboxService _inbox}) implements SesoriToolGroup {
  static const PageDraftArgumentsMapper _drafts = PageDraftArgumentsMapper();
  static const PageAnswerTextBuilder _text = PageAnswerTextBuilder();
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
      "Keep waiting pages and To-dos current: update or withdraw one that went stale.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in InboxTool.values) tool.definition];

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
    }
  }

  Future<SesoriToolResult> _call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (InboxTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case InboxTool.fileQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: FileQuestionPageArguments.fromJson);
        return _pageWritten(
          result: await _inbox.filePage(
            caller: caller,
            draft: _drafts.draft(title: args.title, intro: args.intro, sections: args.sections),
            priority: _priority(value: args.priority),
            forAgentId: optionalToolText(value: args.forAgent),
          ),
          verb: "Filed",
        );
      case InboxTool.listQuestionPages:
        final pages = await _inbox.pendingPages(caller: caller);
        if (pages.isEmpty) return const SesoriToolSuccess(text: "No question page is waiting for the user.");
        return SesoriToolSuccess(text: [for (final page in pages) _pageLine(page: page)].join("\n"));
      case InboxTool.addToQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: AddToQuestionPageArguments.fromJson);
        return _pageWritten(
          result: await _inbox.addToPage(
            caller: caller,
            pageId: args.pageId,
            sections: _drafts.sections(sections: args.sections),
          ),
          verb: "Added to",
        );
      case InboxTool.updateQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: UpdateQuestionPageArguments.fromJson);
        return _pageWritten(
          result: await _inbox.updatePage(
            caller: caller,
            pageId: args.pageId,
            draft: _drafts.draft(title: args.title, intro: args.intro, sections: args.sections),
          ),
          verb: "Updated",
        );
      case InboxTool.dismissQuestionPage:
        final args = _arguments.parse(json: arguments, fromJson: DismissQuestionPageArguments.fromJson);
        final page = await _inbox.withdrawPage(
          caller: caller,
          pageId: args.pageId,
          reason: requiredToolText(value: args.reason, field: "reason"),
        );
        return SesoriToolSuccess(
          text: "Withdrew question page ${page.page.id} (“${page.page.title}”). The user sees it as withdrawn.",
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
        final summary = optionalToolText(value: args.summary);
        final reply = optionalToolText(value: args.reply);
        if (details == null && summary == null && reply == null) {
          throw const InvalidToolArguments(reason: "give at least one of details, append_details, summary or reply.");
        }
        final todo = await _inbox.updateTodo(
          caller: caller,
          todoId: args.todoId,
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
        final todo = await _inbox.withdrawTodo(
          caller: caller,
          todoId: args.todoId,
          reason: requiredToolText(value: args.reason, field: "reason"),
        );
        return SesoriToolSuccess(
          text: "Withdrew To-do ${todo.id} (“${todo.title}”). The user sees it as withdrawn.",
        );
    }
  }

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

  static String _pageLine({required QuestionPage page}) {
    final questions = page.page.sections.fold(0, (count, section) => count + section.questions.length);
    final opened = page.openedAt == null
        ? "not opened yet"
        : "opened (add_to_question_page is refused; update_question_page still works)";
    final updated = page.updatedAt == null ? "" : ", changed by you since filing";
    return "- ${page.page.id}: “${page.page.title}”, ${page.priority.name}, $questions questions, $opened$updated";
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
    final updated = todo.updatedAt == null ? "" : ", changed by you since filing";
    return "- ${todo.id}: “${todo.title}”, ${todo.priority.name}$updated$question";
  }

  String _refusal({required InboxRefusal reason}) {
    return switch (reason) {
      InboxRefusal.notSesori || InboxRefusal.orchestratorOnly => "Only Sesori, the orchestrator, uses the inbox.",
      InboxRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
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
      InboxRefusal.titleTooLong => "title is longer than ${InboxService.maxTodoTitleLength} characters.",
      InboxRefusal.detailsTooLong => "details is longer than ${InboxService.maxTodoDetailsLength} characters.",
      InboxRefusal.reasonTooLong => "reason is longer than ${InboxService.maxWithdrawReasonLength} characters.",
      // Only the user's reject route refuses a note; no tool takes one.
      InboxRefusal.noteTooLong => "note is longer than ${InboxService.maxRejectNoteLength} characters.",
      InboxRefusal.unknownTodo => "Your profile has no To-do of that id. Find ids with list_todos.",
      InboxRefusal.todoSettled =>
        "That To-do no longer waits: the user did it or rejected it, or it was withdrawn. File a new one with file_todo "
            "if the user still needs to do something.",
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
    };
  }
}
