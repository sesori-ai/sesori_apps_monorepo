import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_work_list.freezed.dart";
part "sesori_work_list.g.dart";

/// `GET /agents/:id/work`: the work list of one of Sesori's agents or of an
/// orchestrator. Open items come first, oldest first, then the newest 50
/// completed items, most recently completed first.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriWorkList with _$SesoriWorkList {
  const factory({required List<SesoriWorkItem> items}) = _SesoriWorkList;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkListFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriWorkItem with _$SesoriWorkItem {
  const factory({
    required String id,
    required String name,
    required String? summary,
    required String? details,
    required List<SesoriWorkSubtask> subtasks,

    /// UTC milliseconds.
    required int createdAt,

    /// When anything about the item last changed, in UTC milliseconds.
    required int updatedAt,

    required SesoriWorkItemState state,
  }) = _SesoriWorkItem;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkItemFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriWorkSubtask with _$SesoriWorkSubtask {
  const factory({
    required String id,
    required String text,

    /// UTC milliseconds; null while the subtask is open.
    required int? completedAt,
  }) = _SesoriWorkSubtask;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkSubtaskFromJson(json);
}

/// Where an item stands. A completed item has no block.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class SesoriWorkItemState with _$SesoriWorkItemState {
  const factory open() = SesoriWorkItemOpen;

  /// Waits for [until] before its owner works on it.
  const factory blocked({
    required String reason,

    /// UTC milliseconds.
    required int blockedAt,
    required SesoriWorkUnblock until,
  }) = SesoriWorkItemBlocked;

  const factory completed({
    /// UTC milliseconds.
    required int completedAt,

    /// What the one who completed it said about the outcome, if anything.
    required String? note,
  }) = SesoriWorkItemCompleted;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkItemStateFromJson(json);
}

/// What ends a block.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class const SesoriWorkUnblock._() with _$SesoriWorkUnblock {
  /// Sesori lifts the block by hand.
  const factory sesoriDecides() = SesoriWorkUnblockSesoriDecides;

  /// The block clears once every link of [links], never empty, resolved.
  const factory links({required List<SesoriWorkLink> links}) = SesoriWorkUnblockLinks;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkUnblockFromJson(json);

  /// Whether only Sesori can move the item on: nothing else ends the wait,
  /// or a link ended in a refusal, which keeps the block.
  bool get waitsOnSesori => switch (this) {
    SesoriWorkUnblockSesoriDecides() => true,
    SesoriWorkUnblockLinks(:final links) => links.any((link) => link.resolution?.outcome.keepsBlock ?? false),
  };
}

/// One thing a blocked item waits on, with the title its target had when the
/// block was set.
@Freezed(unionKey: "kind", fallbackUnion: "unknown", fromJson: true, toJson: true, copyWith: false)
sealed class const SesoriWorkLink._() with _$SesoriWorkLink {
  const factory pullRequest({
    /// `owner/name`.
    required String repo,
    required int number,
    required SesoriWorkLinkResolution? resolution,
  }) = SesoriWorkLinkPullRequest;

  /// An item on the list of the member [agentId], the orchestrator included.
  const factory workItem({
    required String agentId,

    /// The member's name; null when the bridge no longer knows it.
    required String? agentName,
    required String itemId,
    required String itemName,
    required SesoriWorkLinkResolution? resolution,
  }) = SesoriWorkLinkWorkItem;

  const factory todo({required String todoId, required String title, required SesoriWorkLinkResolution? resolution}) =
      SesoriWorkLinkTodo;

  const factory questionPage({
    required String pageId,
    required String title,
    required SesoriWorkLinkResolution? resolution,
  }) = SesoriWorkLinkQuestionPage;

  const factory time({
    /// UTC milliseconds.
    required int at,
    required SesoriWorkLinkResolution? resolution,
  }) = SesoriWorkLinkTime;

  /// A link kind from a newer bridge.
  const factory unknown() = SesoriWorkLinkUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkFromJson(json);

  /// How the wait ended; null while it lasts, and for an unknown kind.
  SesoriWorkLinkResolution? get resolution => switch (this) {
    SesoriWorkLinkPullRequest(:final resolution) ||
    SesoriWorkLinkWorkItem(:final resolution) ||
    SesoriWorkLinkTodo(:final resolution) ||
    SesoriWorkLinkQuestionPage(:final resolution) ||
    SesoriWorkLinkTime(:final resolution) => resolution,
    SesoriWorkLinkUnknown() => null,
  };
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriWorkLinkResolution with _$SesoriWorkLinkResolution {
  const factory({
    @JsonKey(unknownEnumValue: SesoriWorkLinkOutcome.unknown) required SesoriWorkLinkOutcome outcome,

    /// UTC milliseconds.
    required int resolvedAt,

    /// More on the outcome, such as the user's note on a To-do they can't do.
    required String? detail,
  }) = _SesoriWorkLinkResolution;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkLinkResolutionFromJson(json);
}

/// How a link resolved, across every kind of link.
enum SesoriWorkLinkOutcome() {
  approved,
  merged,
  closed,
  completed,
  deleted,
  done,
  cantDo,
  answered,
  rejected,
  reached,

  /// An outcome from a newer bridge.
  unknown;

  /// A refusal resolves the link but keeps the block, so Sesori decides what
  /// comes next.
  bool get keepsBlock => this == rejected || this == cantDo;
}

/// A work item a notice names, as it was named when the notice was written.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriWorkItemRef with _$SesoriWorkItemRef {
  const factory({required String id, required String name}) = _SesoriWorkItemRef;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkItemRefFromJson(json);
}
