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

    /// The duty that added it; null for one added by hand, or by a duty
    /// before items kept it.
    required String? dutyId,

    /// The question page or To-do whose answer from the user this item is
    /// about; null for any other item. That inbox row is the truth: the item
    /// copies nothing of it but its title.
    // COMPATIBILITY 2026-12-28 (v2.0.2): items stored before it omit it, which reads as null: none was about one.
    required String? inboxItemId,

    /// When a script duty last added output to it; null when none did.
    required DateTime? outputAddedAt,

    /// When get_work_item last showed it in full to its owner after output
    /// was added; null when never.
    required DateTime? lastReadAt,
  }) = _WorkItem;

  factory fromJson(Map<String, dynamic> json) => _$WorkItemFromJson(json);

  /// Open with nothing to wait for: its owner can work on it now.
  bool get isActionable => state is WorkItemOpen;

  bool get isCompleted => state is WorkItemCompleted;

  /// What a blocked item waits on, resolved or not; empty for any other item.
  List<WorkLink> get links => switch (state) {
    WorkItemBlocked(block: WorkBlock(until: WorkUnblockLinks(:final links))) => links,
    WorkItemOpen() || WorkItemBlocked() || WorkItemCompleted() => const [],
  };

  /// What an open item waited on before its block lifted, with how each
  /// ended; the links of a blocked item; empty for any other item.
  List<WorkLink> get waitedOn => switch (state) {
    WorkItemOpen(:final waitedOn) => waitedOn,
    WorkItemBlocked() || WorkItemCompleted() => links,
  };

  /// Whether a duty added output its owner has not read with get_work_item
  /// since.
  bool get hasUnreadOutput => switch ((outputAddedAt, lastReadAt)) {
    (null, _) => false,
    (_, null) => true,
    (final added?, final read?) => added.isAfter(read),
  };
}

/// Where an item stands. A completed item has no block.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class WorkItemState with _$WorkItemState {
  /// [waitedOn] keeps the links of the block it lifted from, if any.
  const factory open({@Default(<WorkLink>[]) List<WorkLink> waitedOn}) = WorkItemOpen;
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

  /// When the wait last moved: the block was set, or one of its links
  /// resolved.
  DateTime get lastMovedAt => switch (until) {
    WorkUnblockSesoriDecides() => blockedAt,
    WorkUnblockLinks(:final links) => [
      blockedAt,
      for (final link in links) ?link.resolution?.resolvedAt,
    ].reduce((a, b) => a.isAfter(b) ? a : b),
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
  /// A watched PR; [repo] is its lowercased `owner/repo`.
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
enum WorkLinkOutcome() {
  approved,
  merged,
  closed,
  completed,
  deleted,
  done,
  cantDo,
  answered,
  rejected,
  reached;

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

    /// True when a wait on the item ended on its own rather than someone
    /// editing the list: the notice tells it as what happened, not as an edit.
    /// Absent in changes stored before it existed, which were all edits or
    /// told as such.
    @Default(false) bool waitEnded,
  }) = _WorkChange;

  factory fromJson(Map<String, dynamic> json) => _$WorkChangeFromJson(json);
}

/// A new item before it is stored: what an orchestrator, an agent or a duty
/// asks to add. [dutyId] names the duty that adds it, [inboxItemId] the page or
/// To-do it is about.
final class const WorkItemDraft({
  required final String name,
  required final String? summary,
  required final String? details,
  required final List<String> subtasks,
  required final String? dutyId,
  required final String? inboxItemId,
});
