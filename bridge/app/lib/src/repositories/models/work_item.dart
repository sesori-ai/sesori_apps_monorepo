import "package:freezed_annotation/freezed_annotation.dart";

part "work_item.freezed.dart";
part "work_item.g.dart";

/// One item on the work list of a profile's orchestrator or one of its
/// agents, kept with that member's session.
@Freezed(fromJson: true, toJson: true)
sealed class WorkItem with _$WorkItem {
  const factory({
    required String id,
    required String name,
    required String? summary,
    required String? details,

    /// In the order they were added.
    required List<WorkSubtask> subtasks,
    required DateTime createdAt,
    required DateTime updatedAt,

    /// Null while the item is open.
    required WorkCompletion? completion,
  }) = _WorkItem;

  factory fromJson(Map<String, dynamic> json) => _$WorkItemFromJson(json);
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

/// A change the orchestrator, or a duty while the agent was paused, made to
/// one of its agents' work lists that the agent has not been told about yet.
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
