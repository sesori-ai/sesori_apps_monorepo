// Freezed forwards `@JsonSerializable` on a factory to the generated class.
// Checked decoding names the key that failed, so a tool error can name it.
// ignore_for_file: invalid_annotation_target

import "package:freezed_annotation/freezed_annotation.dart";

part "learning_tool_arguments.freezed.dart";
part "learning_tool_arguments.g.dart";

// The learning arguments reject unknown fields, as their schemas say, so a
// misspelled field fails instead of being dropped.

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class UpdateInstructionsArguments with _$UpdateInstructionsArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({required String text}) = _UpdateInstructionsArguments;

  factory fromJson(Map<String, dynamic> json) => _$UpdateInstructionsArgumentsFromJson(json);
}

/// The arguments of the tools that take only a skill.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class SkillIdArguments with _$SkillIdArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({@JsonKey(name: "skill_id") required String skillId}) = _SkillIdArguments;

  factory fromJson(Map<String, dynamic> json) => _$SkillIdArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class SaveSkillArguments with _$SaveSkillArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "skill_id") required String? skillId,
    required String name,
    required String description,
    required String text,
  }) = _SaveSkillArguments;

  factory fromJson(Map<String, dynamic> json) => _$SaveSkillArgumentsFromJson(json);
}

@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false)
sealed class AttachSkillArguments with _$AttachSkillArguments {
  @JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
  const factory({
    @JsonKey(name: "skill_id") required String skillId,
    @JsonKey(name: "agent_ids") required List<String> agentIds,
  }) = _AttachSkillArguments;

  factory fromJson(Map<String, dynamic> json) => _$AttachSkillArgumentsFromJson(json);
}
