import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPriority;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/models/question_page.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/inbox_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../pages/page_draft_arguments_mapper.dart";
import "inbox_tool.dart";

/// Question pages and To-dos Sesori's orchestrator files for the user.
class InboxToolGroup({required final InboxService _inbox}) implements SesoriToolGroup {
  static const PageDraftArgumentsMapper _drafts = PageDraftArgumentsMapper();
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
      "Neither blocks: answers and outcomes come back later as Sesori notices. Keep waiting pages current: update "
      "or withdraw one that went stale.";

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
          priority: _priority(value: args.priority),
          forAgentId: optionalToolText(value: args.forAgent),
        );
        return SesoriToolSuccess(
          text: "Filed To-do ${todo.id} for the user. Their outcome comes back to you as a Sesori notice.",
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
    };
  }
}
