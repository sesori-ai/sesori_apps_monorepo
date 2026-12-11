import "package:freezed_annotation/freezed_annotation.dart";

part "work_item.freezed.dart";
part "work_item.g.dart";

/// One item on the work list of a profile's orchestrator or one of its
/// agents, kept with that member's session.
@Freezed(fromJson: true, toJson: true)
sealed class const WorkItem._() with _$WorkItem {
  const factory({
    required String id,
    required String name,
    required String? summary,
    required String? details,

    /// In the order they were added.
    required List<WorkSubtask> subtasks,
    required DateTime createdAt,
    required DateTime updatedAt,
    required WorkItemState state,
  }) = _WorkItem;

  factory fromJson(Map<String, dynamic> json) => _$WorkItemFromJson(json);

  /// Open with nothing to wait for: its owner can work on it now.
  bool get isActionable => state is WorkItemOpen;

  bool get isCompleted => state is WorkItemCompleted;
}

/// Where an item stands. A completed item has no block.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class WorkItemState with _$WorkItemState {
  const factory open() = WorkItemOpen;
  const factory blocked({required WorkBlock block}) = WorkItemBlocked;
  const factory completed({required WorkCompletion completion}) = WorkItemCompleted;

  factory fromJson(Map<String, dynamic> json) => _$WorkItemStateFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class WorkSubtask with _$WorkSubtask {
  const factory({
    required String id,
    required String text,

    /// Null while the subtask is open.
    required DateTime? completedAt,
  }) = _WorkSubtask;

  factory fromJson(Map<String, dynamic> json) => _$WorkSubtaskFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class WorkCompletion with _$WorkCompletion {
  const factory({
    required DateTime completedAt,

    /// What the one who completed it said about the outcome, if anything.
    required String? note,
  }) = _WorkCompletion;

  factory fromJson(Map<String, dynamic> json) => _$WorkCompletionFromJson(json);
}

/// Why an item waits, and what ends the wait.
@Freezed(fromJson: true, toJson: true)
sealed class const WorkBlock._() with _$WorkBlock {
  const factory({required String reason, required DateTime blockedAt, required WorkUnblock until}) = _WorkBlock;

  factory fromJson(Map<String, dynamic> json) => _$WorkBlockFromJson(json);

  /// Whether only Sesori can move the item on: nothing else ends the wait,
  /// or a link ended in a refusal, which keeps the block.
  bool get waitsOnSesori => switch (until) {
    WorkUnblockSesoriDecides() => true,
    WorkUnblockLinks(:final links) => links.any((link) => link.resolution?.outcome.keepsBlock ?? false),
  };
}

@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class WorkUnblock with _$WorkUnblock {
  /// Sesori lifts the block by hand.
  const factory sesoriDecides() = WorkUnblockSesoriDecides;

  /// The block clears once every link of [links], never empty, resolved.
  const factory links({required List<WorkLink> links}) = WorkUnblockLinks;

  factory fromJson(Map<String, dynamic> json) => _$WorkUnblockFromJson(json);
}

/// One thing a blocked item waits on. Each keeps the title its target had
/// when the block was set, for display.
@Freezed(unionKey: "kind", fromJson: true, toJson: true)
sealed class const WorkLink._() with _$WorkLink {
  const factory pullRequest({
    required String repo,
    required int number,
    required WorkLinkResolution? resolution,
  }) = WorkLinkPullRequest;

  /// An item on the list of the member [agentId], the orchestrator included.
  const factory workItem({
    required String agentId,
    required String itemId,
    required String itemName,
    required WorkLinkResolution? resolution,
  }) = WorkLinkWorkItem;
  const factory todo({required String todoId, required String title, required WorkLinkResolution? resolution}) =
      WorkLinkTodo;
  const factory questionPage({
    required String pageId,
    required String title,
    required WorkLinkResolution? resolution,
  }) = WorkLinkQuestionPage;

  /// Resolved by the timer pass once [at] passed, not by a target's event.
  const factory time({required DateTime at, required WorkLinkResolution? resolution}) = WorkLinkTime;

  factory fromJson(Map<String, dynamic> json) => _$WorkLinkFromJson(json);

  /// What an event names to resolve it; null for a time.
  WorkLinkTarget? get target => switch (this) {
    WorkLinkPullRequest(:final repo, :final number) => WorkLinkTarget.pullRequest(repo: repo, number: number),
    WorkLinkWorkItem(:final agentId, :final itemId) => WorkLinkTarget.workItem(agentId: agentId, itemId: itemId),
    WorkLinkTodo(:final todoId) => WorkLinkTarget.todo(todoId: todoId),
    WorkLinkQuestionPage(:final pageId) => WorkLinkTarget.questionPage(pageId: pageId),
    WorkLinkTime() => null,
  };

  /// How notices and tool results name it.
  String get label => switch (this) {
    WorkLinkPullRequest(:final repo, :final number) => "PR $repo#$number",
    WorkLinkWorkItem(:final itemName, :final itemId) => "work item “$itemName” ($itemId)",
    WorkLinkTodo(:final title) => "To-do “$title”",
    WorkLinkQuestionPage(:final title) => "question page “$title”",
    WorkLinkTime(:final at) => "the time ${at.toIso8601String()}",
  };

  /// "PR sesori-ai/x#2: merged", "To-do “Keys”: can't do: the note", or, while
  /// unresolved, "PR sesori-ai/x#2: waiting".
  String get statusLine => switch (resolution) {
    null => "$label: waiting",
    WorkLinkResolution(:final outcome, :final detail) => [label, outcome.label, ?detail].join(": "),
  };
}

@Freezed(fromJson: true, toJson: true)
sealed class WorkLinkResolution with _$WorkLinkResolution {
  const factory({
    required WorkLinkOutcome outcome,
    required DateTime resolvedAt,

    /// More on the outcome, such as the user's note on a To-do they can't do.
    required String? detail,
  }) = _WorkLinkResolution;

  factory fromJson(Map<String, dynamic> json) => _$WorkLinkResolutionFromJson(json);
}

/// How a link resolved, across every kind of link.
enum WorkLinkOutcome({required final String label}) {
  approved(label: "approved"),
  merged(label: "merged"),
  closed(label: "closed"),
  completed(label: "completed"),
  deleted(label: "deleted"),
  done(label: "done"),
  cantDo(label: "can't do"),
  answered(label: "answered"),
  rejected(label: "rejected"),
  reached(label: "reached");

  /// A refusal resolves the link but keeps the block, so Sesori decides
  /// what comes next.
  bool get keepsBlock => this == rejected || this == cantDo;
}

/// What an event names: the thing a link waits on, without its title.
@freezed
sealed class WorkLinkTarget with _$WorkLinkTarget {
  const factory pullRequest({required String repo, required int number}) = WorkLinkTargetPullRequest;
  const factory workItem({required String agentId, required String itemId}) = WorkLinkTargetWorkItem;
  const factory todo({required String todoId}) = WorkLinkTargetTodo;
  const factory questionPage({required String pageId}) = WorkLinkTargetQuestionPage;
}

/// A link a block asks for, before it is checked and titled.
sealed class const WorkLinkRequest();

/// The item [itemId] on the list of the member [agentId], or on the blocked
/// item's own list when that is null.
final class const WorkLinkRequestWorkItem({required final String? agentId, required final String itemId})
    extends WorkLinkRequest;

final class const WorkLinkRequestTime({required final DateTime at}) extends WorkLinkRequest;

/// A change to a member's work list that it has not been told about yet: one
/// the orchestrator made to an agent's list, one a duty made while the agent
/// was paused, or a wait on an item that ended.
@Freezed(fromJson: true, toJson: true)
sealed class WorkChange with _$WorkChange {
  const factory({
    required String id,
    required String itemId,

    /// The item's name when it changed.
    required String itemName,

    /// What changed, as the notice says it, such as `added “Audit pricing”`.
    required String text,
    required DateTime createdAt,
  }) = _WorkChange;

  factory fromJson(Map<String, dynamic> json) => _$WorkChangeFromJson(json);
}

/// A new item before it is stored: what an orchestrator, an agent or, later,
/// a duty asks to add.
final class const WorkItemDraft({
  required final String name,
  required final String? summary,
  required final String? details,
  required final List<String> subtasks,
});
