// Freezed forwards `@JsonSerializable` on a factory to the generated class.
// Checked decoding names the key that failed, so a tool error can name it.
// ignore_for_file: invalid_annotation_target

import "package:freezed_annotation/freezed_annotation.dart";

part "work_tool_arguments.freezed.dart";
part "work_tool_arguments.g.dart";

// The work arguments reject unknown fields, as their schemas say, so a
// misspelled field fails instead of being dropped. `agent_id` is the agent
// whose list Sesori works on; null for the caller's own list.

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class ListWorkArguments with _$ListWorkArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "include_completed") @Default(false) bool includeCompleted,
  }) = _ListWorkArguments;

  factory fromJson(Map<String, dynamic> json) => _$ListWorkArgumentsFromJson(json);
}

/// The arguments of the tools that take only an item.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class WorkItemArguments with _$WorkItemArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
  }) = _WorkItemArguments;

  factory fromJson(Map<String, dynamic> json) => _$WorkItemArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class AddWorkItemArguments with _$AddWorkItemArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    required String name,
    required String? summary,
    required String? details,
    required List<String>? subtasks,
  }) = _AddWorkItemArguments;

  factory fromJson(Map<String, dynamic> json) => _$AddWorkItemArgumentsFromJson(json);
}

/// Every field but the item is optional; a missing one keeps its value.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateWorkItemArguments with _$UpdateWorkItemArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
    required String? name,
    required String? summary,
    required String? details,
  }) = _UpdateWorkItemArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateWorkItemArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class CompleteWorkItemArguments with _$CompleteWorkItemArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String? itemId,
    @JsonKey(name: "item_ids") required List<String>? itemIds,
    required String? note,
  }) = _CompleteWorkItemArguments;

  factory fromJson(Map<String, dynamic> json) => _$CompleteWorkItemArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class AddSubtaskArguments with _$AddSubtaskArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
    required String text,
  }) = _AddSubtaskArguments;

  factory fromJson(Map<String, dynamic> json) => _$AddSubtaskArgumentsFromJson(json);
}

/// The arguments of the tools that take only a subtask.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class SubtaskArguments with _$SubtaskArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
    @JsonKey(name: "subtask_id") required String subtaskId,
  }) = _SubtaskArguments;

  factory fromJson(Map<String, dynamic> json) => _$SubtaskArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateSubtaskArguments with _$UpdateSubtaskArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
    @JsonKey(name: "subtask_id") required String subtaskId,
    required String text,
  }) = _UpdateSubtaskArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateSubtaskArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class BlockWorkItemArguments with _$BlockWorkItemArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
    required String reason,

    /// Null or empty when Sesori decides.
    @JsonKey(name: "waiting_on") required List<WorkLinkArgument>? waitingOn,
  }) = _BlockWorkItemArguments;

  factory fromJson(Map<String, dynamic> json) => _$BlockWorkItemArgumentsFromJson(json);
}

/// Each kind reads only its own fields, so the empty ones a strict-schema
/// provider fills in for the others are ignored.
@Freezed(unionKey: "kind", fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class WorkLinkArgument with _$WorkLinkArgument {
  @FreezedUnionValue("work_item")
  const factory workItem({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
  }) = WorkItemLinkArgument;

  const factory todo({@JsonKey(name: "todo_id") required String todoId}) = TodoLinkArgument;

  @FreezedUnionValue("question_page")
  const factory questionPage({@JsonKey(name: "page_id") required String pageId}) = QuestionPageLinkArgument;

  /// An ISO 8601 date-time.
  const factory time({required String at}) = TimeLinkArgument;

  /// `owner/repo#123` or the PR's URL.
  @FreezedUnionValue("pull_request")
  const factory pullRequest({required String pr}) = PullRequestLinkArgument;

  factory fromJson(Map<String, dynamic> json) => _$WorkLinkArgumentFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UnblockWorkItemArguments with _$UnblockWorkItemArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "agent_id") required String? agentId,
    @JsonKey(name: "item_id") required String itemId,
    required String? note,
  }) = _UnblockWorkItemArguments;

  factory fromJson(Map<String, dynamic> json) => _$UnblockWorkItemArgumentsFromJson(json);
}
