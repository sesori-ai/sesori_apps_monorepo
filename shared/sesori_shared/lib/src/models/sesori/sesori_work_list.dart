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

    /// Null while the item is open.
    required SesoriWorkCompletion? completion,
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

@Freezed(fromJson: true, toJson: true)
sealed class SesoriWorkCompletion with _$SesoriWorkCompletion {
  const factory({
    /// UTC milliseconds.
    required int completedAt,

    /// What the one who completed it said about the outcome, if anything.
    required String? note,
  }) = _SesoriWorkCompletion;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkCompletionFromJson(json);
}

/// A work item a notice names, as it was named when the notice was written.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriWorkItemRef with _$SesoriWorkItemRef {
  const factory({required String id, required String name}) = _SesoriWorkItemRef;

  factory fromJson(Map<String, dynamic> json) => _$SesoriWorkItemRefFromJson(json);
}
