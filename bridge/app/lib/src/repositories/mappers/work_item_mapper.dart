import "package:sesori_shared/sesori_shared.dart"
    show
        SesoriWorkItem,
        SesoriWorkItemState,
        SesoriWorkLink,
        SesoriWorkLinkOutcome,
        SesoriWorkLinkResolution,
        SesoriWorkSubtask,
        SesoriWorkUnblock;

import "../models/work_item.dart";

extension WorkItemMapper on WorkItem {
  /// The item as `GET /agents/:id/work` lists it; times in UTC milliseconds.
  /// [memberNames] names the members its work-item links point at, by id.
  SesoriWorkItem toWire({required Map<String, String> memberNames}) => SesoriWorkItem(
    id: id,
    name: name,
    summary: summary,
    details: details,
    subtasks: [
      for (final subtask in subtasks)
        SesoriWorkSubtask(
          id: subtask.id,
          text: subtask.text,
          completedAt: subtask.completedAt?.millisecondsSinceEpoch,
        ),
    ],
    createdAt: createdAt.millisecondsSinceEpoch,
    updatedAt: updatedAt.millisecondsSinceEpoch,
    state: switch (state) {
      WorkItemOpen() => const SesoriWorkItemState.open(),
      WorkItemBlocked(:final block) => SesoriWorkItemState.blocked(
        reason: block.reason,
        blockedAt: block.blockedAt.millisecondsSinceEpoch,
        until: switch (block.until) {
          WorkUnblockSesoriDecides() => const SesoriWorkUnblock.sesoriDecides(),
          WorkUnblockLinks(:final links) => SesoriWorkUnblock.links(
            links: [for (final link in links) link._toWire(memberNames: memberNames)],
          ),
        },
        waitsOnSesori: block.waitsOnSesori,
      ),
      WorkItemCompleted(:final completion) => SesoriWorkItemState.completed(
        completedAt: completion.completedAt.millisecondsSinceEpoch,
        note: completion.note,
      ),
    },
  );
}

extension on WorkLink {
  SesoriWorkLink _toWire({required Map<String, String> memberNames}) => switch (this) {
    WorkLinkPullRequest(:final repo, :final number, :final resolution) => SesoriWorkLink.pullRequest(
      repo: repo,
      number: number,
      resolution: resolution?._toWire(),
    ),
    WorkLinkWorkItem(:final agentId, :final itemId, :final itemName, :final resolution) => SesoriWorkLink.workItem(
      agentId: agentId,
      agentName: memberNames[agentId],
      itemId: itemId,
      itemName: itemName,
      resolution: resolution?._toWire(),
    ),
    WorkLinkTodo(:final todoId, :final title, :final resolution) => SesoriWorkLink.todo(
      todoId: todoId,
      title: title,
      resolution: resolution?._toWire(),
    ),
    WorkLinkQuestionPage(:final pageId, :final title, :final resolution) => SesoriWorkLink.questionPage(
      pageId: pageId,
      title: title,
      resolution: resolution?._toWire(),
    ),
    WorkLinkTime(:final at, :final resolution) => SesoriWorkLink.time(
      at: at.millisecondsSinceEpoch,
      resolution: resolution?._toWire(),
    ),
  };
}

extension on WorkLinkResolution {
  SesoriWorkLinkResolution _toWire() => SesoriWorkLinkResolution(
    outcome: switch (outcome) {
      WorkLinkOutcome.approved => SesoriWorkLinkOutcome.approved,
      WorkLinkOutcome.merged => SesoriWorkLinkOutcome.merged,
      WorkLinkOutcome.closed => SesoriWorkLinkOutcome.closed,
      WorkLinkOutcome.completed => SesoriWorkLinkOutcome.completed,
      WorkLinkOutcome.deleted => SesoriWorkLinkOutcome.deleted,
      WorkLinkOutcome.done => SesoriWorkLinkOutcome.done,
      WorkLinkOutcome.cantDo => SesoriWorkLinkOutcome.cantDo,
      WorkLinkOutcome.answered => SesoriWorkLinkOutcome.answered,
      WorkLinkOutcome.rejected => SesoriWorkLinkOutcome.rejected,
      WorkLinkOutcome.reached => SesoriWorkLinkOutcome.reached,
    },
    resolvedAt: resolvedAt.millisecondsSinceEpoch,
    detail: detail,
  );
}
