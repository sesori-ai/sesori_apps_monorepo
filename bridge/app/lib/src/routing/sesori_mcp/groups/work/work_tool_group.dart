import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/models/sesori_agent.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/work_item.dart";
import "../../../../services/work_link_text_builder.dart";
import "../../../../services/work_list_service.dart";
import "../../models/work_tool_arguments.dart";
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
        "time": ["at"],
      },
    },
  );

  static const WorkLinkTextBuilder _linkText = WorkLinkTextBuilder();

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
      return SesoriToolFailure(text: _refusal(reason: error.reason));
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
        return _itemText(item: read.item);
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
        final completed = await _work.completeItem(
          caller: caller,
          agentId: args.agentId,
          itemId: args.itemId,
          note: optionalToolText(value: args.note),
        );
        return "Completed “${completed.item.name}”.${_told(caller: caller, owner: completed.owner)}";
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

  String _whose({required SesoriToolCaller caller, required SesoriAgent owner}) =>
      owner.sessionId == caller.sessionId ? "your" : "${owner.name}'s";

  /// How the agent hears about Sesori's change to its list; nothing for a
  /// change to the caller's own list.
  String _told({required SesoriToolCaller caller, required SesoriAgent owner}) {
    if (owner.sessionId == caller.sessionId) return "";
    if (owner.pause case final pause?) {
      return " ${owner.name} is paused (${pause.reason}) and hears about it once you resume it with resume_agent.";
    }
    return " ${owner.name} is told.";
  }

  /// [link] as the service takes it; a time must parse.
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
  };

  String _itemLine({required WorkItem item}) {
    final done = item.subtasks.where((subtask) => subtask.completedAt != null).length;
    return [
      "- ${item.name} (id: ${item.id})",
      if (item.summary case final summary?) "  summary: $summary",
      if (item.subtasks.isNotEmpty) "  subtasks: $done of ${item.subtasks.length} done",
      switch (item.state) {
        WorkItemOpen() => null,
        WorkItemBlocked() => "  blocked: ${_blockLine(item: item)}",
        WorkItemCompleted(:final completion) => "  completed: ${completion.completedAt.toIso8601String()}",
      },
    ].nonNulls.join("\n");
  }

  /// The block's reason and what it waits on, in one line.
  String _blockLine({required WorkItem item}) => switch (item.state) {
    WorkItemBlocked(:final block) => "${block.reason} (${_waits(block: block)})",
    WorkItemOpen() || WorkItemCompleted() => "not blocked",
  };

  String _waits({required WorkBlock block}) => switch (block.until) {
    WorkUnblockSesoriDecides() => "Sesori decides",
    WorkUnblockLinks(:final links) when block.waitsOnSesori =>
      "Sesori decides after ${_linkText.statuses(links: links)}",
    WorkUnblockLinks(:final links) => "waiting on ${_linkText.statuses(links: links)}",
  };

  String _itemText({required WorkItem item}) {
    return [
      "${item.name} (id: ${item.id})",
      switch (item.state) {
        WorkItemOpen() => "Open, added ${item.createdAt.toIso8601String()}.",
        WorkItemBlocked(:final block) => [
          "Blocked since ${block.blockedAt.toIso8601String()}: ${block.reason}",
          switch (block.until) {
            WorkUnblockSesoriDecides() => "It waits for Sesori to decide.",
            WorkUnblockLinks(:final links) => [
              block.waitsOnSesori
                  ? "A wait ended in a refusal, so it waits for Sesori to decide:"
                  : "It unblocks when all of these resolve:",
              for (final link in links) "- ${_linkText.status(link: link)}",
            ].join("\n"),
          },
        ].join("\n"),
        WorkItemCompleted(:final completion) => [
          "Completed ${completion.completedAt.toIso8601String()}.",
          if (completion.note case final note?) "Note: $note",
        ].join("\n"),
      },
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

  String _refusal({required WorkListRefusal reason}) {
    return switch (reason) {
      WorkListRefusal.notSesori => "Only Sesori and its agents use these tools.",
      WorkListRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can use another member's work list.",
      WorkListRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      WorkListRefusal.unknownItem => "That work list has no item of that id. Find ids with list_work.",
      WorkListRefusal.unknownSubtask => "That item has no subtask of that id. Find ids with get_work_item.",
      WorkListRefusal.nameTooLong => "name is longer than ${WorkListService.maxNameLength} characters.",
      WorkListRefusal.summaryTooLong => "summary is longer than ${WorkListService.maxSummaryLength} characters.",
      WorkListRefusal.detailsTooLong => "details is longer than ${WorkListService.maxDetailsLength} characters.",
      WorkListRefusal.noteTooLong => "note is longer than ${WorkListService.maxNoteLength} characters.",
      WorkListRefusal.subtaskTooLong => "A subtask is longer than ${WorkListService.maxSubtaskLength} characters.",
      WorkListRefusal.reasonTooLong => "reason is longer than ${WorkListService.maxReasonLength} characters.",
      WorkListRefusal.noticeMarker =>
        "A name, subtask, reason or unblock note cannot contain [SESORI NOTICE], [FOR THE AGENT] or "
            "[END SESORI NOTICE]; reword it without them.",
      WorkListRefusal.itemCompleted => "That item is completed; only an open or blocked item can be blocked.",
      WorkListRefusal.notBlocked => "That item is not blocked.",
      WorkListRefusal.unknownLinkedItem =>
        "waiting_on names a work item your profile does not have. Find ids with list_work.",
      WorkListRefusal.linkedItemCompleted =>
        "waiting_on names a work item that is already completed, so there is nothing to wait for; go ahead.",
      WorkListRefusal.timeNotInFuture => "waiting_on names a time that already passed.",
      WorkListRefusal.unknownLinkedTodo => "waiting_on names a To-do your profile does not have.",
      WorkListRefusal.unknownLinkedPage => "waiting_on names a question page your profile does not have.",
      WorkListRefusal.linkNotForAgent =>
        "An agent's item can wait only on a To-do or question page filed for that agent (for_agent). Sesori relays "
            "the answers to anything else, so block the item on Sesori instead: leave waiting_on out.",
      WorkListRefusal.linkedTodoDone =>
        "waiting_on names a To-do the user already did, so there is nothing to wait for; go ahead.",
      WorkListRefusal.linkedTodoCantDo =>
        "waiting_on names a To-do the user already rejected as can't do; it will not be done, so decide what "
            "happens instead.",
      WorkListRefusal.linkedTodoWithdrawn =>
        "waiting_on names a withdrawn To-do; link the To-do that replaced it, if any.",
      WorkListRefusal.linkedPageAnswered =>
        "waiting_on names a question page the user already answered, so there is nothing to wait for; act on "
            "its answers.",
      WorkListRefusal.linkedPageRejected =>
        "waiting_on names a question page the user already rejected; act on none of its questions and decide "
            "what happens instead.",
      WorkListRefusal.linkedPageWithdrawn =>
        "waiting_on names a withdrawn question page; link the page that replaced it, if any.",
    };
  }
}
