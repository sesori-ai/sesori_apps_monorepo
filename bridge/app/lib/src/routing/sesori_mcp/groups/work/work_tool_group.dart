import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:sesori_tool_pr_monitor/sesori_tool_pr_monitor.dart" show PullRequestTarget;

import "../../../../repositories/models/question_page.dart";
import "../../../../repositories/models/sesori_agent.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/todo.dart";
import "../../../../repositories/models/work_item.dart";
import "../../../../services/page_answer_text_builder.dart";
import "../../../../services/work_link_text_builder.dart";
import "../../../../services/work_list_service.dart";
import "../../models/work_tool_arguments.dart";
import "withdrawn_waiters_text.dart";
import "work_list_refusal_formatter.dart";
import "work_tool.dart";

/// The work lists of Sesori's orchestrators and agents: each keeps its own,
/// and the orchestrator also keeps its agents'.
class WorkToolGroup({required final WorkListService _work}) implements SesoriToolGroup {
  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(
    nestedPlaces: {},
    kindFields: {
      "waiting_on": {
        "work_item": ["item_id"],
        "todo": ["todo_id"],
        "question_page": ["page_id"],
        "pull_request": ["pr"],
        "time": ["at"],
      },
    },
  );

  static const WorkLinkTextBuilder _linkText = WorkLinkTextBuilder();
  static const PageAnswerTextBuilder _answerText = PageAnswerTextBuilder();
  static const WorkListRefusalFormatter _refusals = WorkListRefusalFormatter();

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.work;

  @override
  String get title => "Work lists";

  @override
  String get summary => "Sesori and its agents keep lists of their work.";

  @override
  String get instructions =>
      "Sesori and each agent keep a work list: what they are doing and what is next. Keep yours current with the work "
      "tools; Sesori can also change an agent's list, and the agent is told. An item that has to wait is blocked "
      "with block_work_item, never marked ON HOLD or PAUSED in its name; it opens again when its waits end.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in WorkTool.values) tool.definition];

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
      return SesoriToolSuccess(
        text: await _call(tool: tool, caller: caller, arguments: arguments),
      );
    } on WorkListRefusedException catch (error) {
      return SesoriToolFailure(text: _refusals.format(reason: error.reason));
    }
  }

  Future<String> _call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (WorkTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case WorkTool.listWork:
        final args = _arguments.parse(json: arguments, fromJson: ListWorkArguments.fromJson);
        final list = await _work.listWork(
          caller: caller,
          agentId: args.agentId,
          includeCompleted: args.includeCompleted,
        );
        final whose = _whose(caller: caller, owner: list.owner);
        if (list.items.isEmpty) return "Nothing is ${args.includeCompleted ? "on" : "open on"} $whose work list.";
        return [for (final item in list.items) _itemLine(item: item)].join("\n");
      case WorkTool.getWorkItem:
        final args = _arguments.parse(json: arguments, fromJson: WorkItemArguments.fromJson);
        final read = await _work.getItem(caller: caller, agentId: args.agentId, itemId: args.itemId);
        return _itemText(
          item: read.item,
          settledPages: read.settledPages,
          page: read.page,
          todo: read.todo,
        );
      case WorkTool.addWorkItem:
        final args = _arguments.parse(json: arguments, fromJson: AddWorkItemArguments.fromJson);
        final added = await _work.addItem(
          caller: caller,
          agentId: args.agentId,
          draft: WorkItemDraft(
            name: requiredToolText(value: args.name, field: "name"),
            summary: optionalToolText(value: args.summary),
            details: optionalToolText(value: args.details),
            subtasks: [
              for (final text in args.subtasks ?? const <String>[]) requiredToolText(value: text, field: "subtasks"),
            ],
            dutyId: null,
            inboxItemId: null,
          ),
        );
        return "Added “${added.item.name}” (id: ${added.item.id}) to ${_whose(caller: caller, owner: added.owner)} "
            "work list.${_told(caller: caller, owner: added.owner)}";
      case WorkTool.updateWorkItem:
        final args = _arguments.parse(json: arguments, fromJson: UpdateWorkItemArguments.fromJson);
        final updated = await _work.updateItem(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          name: optionalToolText(value: args.name),
          summary: optionalToolText(value: args.summary),
          details: optionalToolText(value: args.details),
        );
        return "Updated “${updated.item.name}”.${_told(caller: caller, owner: updated.owner)}";
      case WorkTool.completeWorkItem:
        final args = _arguments.parse(json: arguments, fromJson: CompleteWorkItemArguments.fromJson);
        final itemIds = {?args.itemId, ...?args.itemIds};
        if (itemIds.isEmpty) throw const InvalidToolArguments(reason: "item_id is missing.");
        final completed = await _work.completeItems(
          caller: caller,
          agentId: args.agentId,
          itemIds: itemIds.toList(),
          note: optionalToolText(value: args.note),
        );
        final names = [for (final item in completed.items) "“${item.name}”"].join(", ");
        // Only Sesori changes another member's list.
        final reader = completed.owner.sessionId == caller.sessionId
            ? completed.owner.role
            : SesoriAgentRole.orchestrator;
        return "Completed $names.${_told(caller: caller, owner: completed.owner)}"
            "${withdrawnWaitersText(waiters: completed.stillWaiting, reader: reader)}";
      case WorkTool.deleteWorkItem:
        final args = _arguments.parse(json: arguments, fromJson: WorkItemArguments.fromJson);
        final deleted = await _work.deleteItem(caller: caller, agentId: args.agentId, itemId: args.itemId);
        return "Removed “${deleted.item.name}”.${_told(caller: caller, owner: deleted.owner)}";
      case WorkTool.blockWorkItem:
        final args = _arguments.parse(json: arguments, fromJson: BlockWorkItemArguments.fromJson);
        final blocked = await _work.blockItem(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          reason: requiredToolText(value: args.reason, field: "reason"),
          waitingOn: [for (final link in args.waitingOn ?? const <WorkLinkArgument>[]) _linkRequest(link: link)],
        );
        return "Blocked “${blocked.item.name}”: ${_blockLine(item: blocked.item)}."
            "${_unheldPullRequestNote(item: blocked.item)}"
            "${_told(caller: caller, owner: blocked.owner)}";
      case WorkTool.unblockWorkItem:
        final args = _arguments.parse(json: arguments, fromJson: UnblockWorkItemArguments.fromJson);
        final unblocked = await _work.unblockItem(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          note: optionalToolText(value: args.note),
        );
        return "Unblocked “${unblocked.item.name}”; it is open again.${_told(caller: caller, owner: unblocked.owner)}";
      case WorkTool.addSubtask:
        final args = _arguments.parse(json: arguments, fromJson: AddSubtaskArguments.fromJson);
        final added = await _work.addSubtask(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          text: requiredToolText(value: args.text, field: "text"),
        );
        return "Added subtask ${added.subtask.id} to “${added.item.name}”.${_told(caller: caller, owner: added.owner)}";
      case WorkTool.updateSubtask:
        final args = _arguments.parse(json: arguments, fromJson: UpdateSubtaskArguments.fromJson);
        final updated = await _work.updateSubtask(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          subtaskId: args.subtaskId,
          text: requiredToolText(value: args.text, field: "text"),
        );
        return "Updated subtask ${args.subtaskId} of “${updated.item.name}”.${_told(caller: caller, owner: updated.owner)}";
      case WorkTool.completeSubtask:
        final args = _arguments.parse(json: arguments, fromJson: SubtaskArguments.fromJson);
        final completed = await _work.completeSubtask(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          subtaskId: args.subtaskId,
        );
        final done = completed.item.subtasks.where((subtask) => subtask.completedAt != null).length;
        return "Completed subtask ${args.subtaskId} of “${completed.item.name}” ($done of "
            "${completed.item.subtasks.length} done).${_told(caller: caller, owner: completed.owner)}";
      case WorkTool.deleteSubtask:
        final args = _arguments.parse(json: arguments, fromJson: SubtaskArguments.fromJson);
        final deleted = await _work.deleteSubtask(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          subtaskId: args.subtaskId,
        );
        return "Removed subtask ${args.subtaskId} from “${deleted.item.name}”.${_told(caller: caller, owner: deleted.owner)}";
    }
  }

  /// What the user sent on [page], indented under its link; null when there
  /// is nothing to show.
  String? _pageAnswers({required QuestionPage page}) => switch (_answerText.sentLines(page: page, fullOptions: true)) {
    [] => null,
    final lines => [for (final line in lines) "  $line"].join("\n"),
  };

  /// What the user did with [page], the page an item is about.
  String _pageText({required QuestionPage page}) {
    final outcome = switch (page.state) {
      QuestionPageAnswered() => "The user answered it. ${PageAnswerTextBuilder.answerFormat}",
      QuestionPageRejected() => "The user rejected the whole page; act on none of its questions.",
      QuestionPagePending() when page.handedOverAt == null => "It waits for the user.",
      QuestionPagePending() when page.sentNow.isEmpty =>
        "The user sent the whole page back to refine. ${PageAnswerTextBuilder.returnedSteps}",
      QuestionPagePending() =>
        "The user answered part of it and expects the rest back. ${PageAnswerTextBuilder.returnedSteps} "
            "${PageAnswerTextBuilder.answerFormat}",
      QuestionPageWithdrawn() => "It was withdrawn.",
    };
    return [
      "Question page ${_answerText.plainText(text: page.page.title)} (id: ${page.page.id}): $outcome",
      ?_pageAnswers(page: page),
    ].join("\n");
  }

  /// What the user did with [todo], the To-do an item is about.
  String _todoText({required Todo todo}) {
    final (outcome, note) = switch ((todo.state, todo.question)) {
      (TodoDone(:final note), _) => ("The user did it.", note),
      (TodoCantDo(:final note), _) => ("The user rejected it: they can't do it. Take it as cancelled.", note),
      (TodoOpen(), TodoQuestionOpen(:final text, :final revision)) => (
        "The user sent it back to refine: change it with update_todo, question_revision $revision, which gives it "
            "back to them. If they need not do it any more, complete this item, which closes it.",
        text,
      ),
      (TodoOpen(), _) => ("It waits for the user.", null),
      (TodoWithdrawn(), _) => ("It was withdrawn.", null),
    };
    return [
      "To-do ${_answerText.plainText(text: todo.title)} (id: ${todo.id}): $outcome",
      if (note case final note? when note.trim().isNotEmpty) "Their note: ${_answerText.userText(text: note)}",
      if (todo.details.trim().isNotEmpty) "What it asked:\n${todo.details.trim()}",
    ].join("\n");
  }

  String _whose({required SesoriToolCaller caller, required SesoriAgent owner}) =>
      owner.sessionId == caller.sessionId ? "your" : "${owner.name}'s";

  /// How the agent hears about Sesori's change to its list; nothing for a
  /// change to the caller's own list.
  String _told({required SesoriToolCaller caller, required SesoriAgent owner}) {
    if (owner.sessionId == caller.sessionId) return "";
    if (owner.pause case final pause?) {
      return switch (pause.pausedBy) {
        SesoriAgentPauser.user => " ${owner.name} is paused by the user and hears about it once they resume it.",
        SesoriAgentPauser.sesori || SesoriAgentPauser.self =>
          " ${owner.name} is paused (${pause.reason}) and hears about it once you resume it with resume_agent.",
      };
    }
    return " ${owner.name} is told.";
  }

  /// [link] as the service takes it; a time and a PR must parse.
  WorkLinkRequest _linkRequest({required WorkLinkArgument link}) => switch (link) {
    WorkItemLinkArgument(:final agentId, :final itemId) => WorkLinkRequestWorkItem(
      agentId: optionalToolText(value: agentId),
      itemId: requiredToolText(value: itemId, field: "waiting_on.item_id"),
    ),
    TodoLinkArgument(:final todoId) => WorkLinkRequestTodo(
      todoId: requiredToolText(value: todoId, field: "waiting_on.todo_id"),
    ),
    QuestionPageLinkArgument(:final pageId) => WorkLinkRequestQuestionPage(
      pageId: requiredToolText(value: pageId, field: "waiting_on.page_id"),
    ),
    TimeLinkArgument(:final at) => WorkLinkRequestTime(
      at:
          DateTime.tryParse(at) ??
          (throw const InvalidToolArguments(
            reason: "waiting_on.at is not an ISO 8601 date-time, such as 2026-12-14T09:00:00+02:00.",
          )),
    ),
    PullRequestLinkArgument(:final pr) => WorkLinkRequestPullRequest(target: _pullRequest(pr: pr)),
  };

  static PullRequestTarget _pullRequest({required String pr}) {
    try {
      return PullRequestTarget.parse(input: pr);
    } on FormatException catch (error) {
      throw InvalidToolArguments(reason: "waiting_on.pr: ${error.message}");
    }
  }

  /// [item] in one line, without its summary or details, which
  /// get_work_item shows: a long list stays short.
  String _itemLine({required WorkItem item}) {
    final done = item.subtasks.where((subtask) => subtask.completedAt != null).length;
    return [
      "- ${item.name} (id: ${item.id}): ${switch (item.state) {
        WorkItemOpen() => "open",
        WorkItemBlocked() => "blocked",
        WorkItemCompleted(:final completion) => "completed ${completion.completedAt.toIso8601String()}",
      }}",
      if (item.subtasks.isNotEmpty) "subtasks $done of ${item.subtasks.length} done",
      if (item.state is WorkItemBlocked) _blockLine(item: item),
    ].join("; ");
  }

  /// The block's reason and what it waits on, in one bounded line.
  String _blockLine({required WorkItem item}) => switch (item.state) {
    WorkItemBlocked(:final block) => _linkText.blockPreview(block: block),
    WorkItemOpen() || WorkItemCompleted() => "not blocked",
  };

  /// Says that [item] only waits for its pull request, since nobody would
  /// notice otherwise that the PR can still be marked ready or merged.
  static String _unheldPullRequestNote({required WorkItem item}) => switch (item.state) {
    WorkItemBlocked(block: WorkBlock(until: WorkUnblockLinks(:final links)))
        when links.any((link) => link is WorkLinkPullRequest) &&
            item.subtasks.every((subtask) => subtask.completedAt != null) =>
      " This does not hold the pull request: it can still be marked ready or merged until the item has an open "
          "subtask.",
    WorkItemBlocked() || WorkItemOpen() || WorkItemCompleted() => "",
  };

  /// [item] in full, with the answers of [settledPages] under the links
  /// that wait on them, and what the user sent on [page] or [todo], the one
  /// the item is about.
  String _itemText({
    required WorkItem item,
    required List<QuestionPage> settledPages,
    required QuestionPage? page,
    required Todo? todo,
  }) {
    final pages = {for (final page in settledPages) page.page.id: page};
    return [
      "${item.name} (id: ${item.id})",
      switch (item.state) {
        WorkItemOpen(:final waitedOn) => [
          "Open, added ${item.createdAt.toIso8601String()}.",
          if (waitedOn.isNotEmpty) ...[
            "Before its block lifted, it waited on:",
            for (final link in waitedOn) ...[
              "- ${_linkText.status(link: link)}",
              if (link case WorkLinkQuestionPage(:final pageId))
                if (pages[pageId] case final page?) ?_pageAnswers(page: page),
            ],
          ],
        ].join("\n"),
        WorkItemBlocked(:final block) => [
          "Blocked since ${block.blockedAt.toIso8601String()}: ${block.reason}",
          switch (block.until) {
            WorkUnblockSesoriDecides() => "It waits for Sesori to decide.",
            WorkUnblockLinks(:final links) => [
              block.waitsOnSesori
                  ? "A wait ended in a refusal, so it waits for Sesori to decide:"
                  : "It unblocks when all of these resolve:",
              for (final link in links) ...[
                "- ${_linkText.status(link: link)}",
                if (link case WorkLinkQuestionPage(:final pageId))
                  if (pages[pageId] case final page?) ?_pageAnswers(page: page),
              ],
            ].join("\n"),
          },
        ].join("\n"),
        WorkItemCompleted(:final completion) => [
          "Completed ${completion.completedAt.toIso8601String()}.",
          if (completion.note case final note?) "Note: $note",
        ].join("\n"),
      },
      if (page != null) _pageText(page: page),
      if (todo != null) _todoText(todo: todo),
      if (item.summary case final summary?) "Summary: $summary",
      if (item.details case final details?) "Details:\n$details",
      if (item.subtasks.isNotEmpty)
        [
          "Subtasks:",
          for (final subtask in item.subtasks)
            "- [${subtask.completedAt == null ? " " : "x"}] ${subtask.text} (id: ${subtask.id})",
        ].join("\n"),
    ].join("\n\n");
  }
}
