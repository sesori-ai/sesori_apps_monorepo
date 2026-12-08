// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'learning_tool_arguments.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UpdateInstructionsArguments {

 String get text;





@override
String toString() {
  final _this = this as UpdateInstructionsArguments;
  return 'UpdateInstructionsArguments(text: ${_this.text})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _UpdateInstructionsArguments implements UpdateInstructionsArguments {
  const _UpdateInstructionsArguments({required this.text});
  factory _UpdateInstructionsArguments.fromJson(Map<String, dynamic> json) => _$UpdateInstructionsArgumentsFromJson(json);

@override final  String text;






@override
String toString() {
    return 'UpdateInstructionsArguments(text: $text)';
}


}





/// @nodoc
mixin _$SkillIdArguments {

@JsonKey(name: "skill_id") String get skillId;





@override
String toString() {
  final _this = this as SkillIdArguments;
  return 'SkillIdArguments(skillId: ${_this.skillId})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _SkillIdArguments implements SkillIdArguments {
  const _SkillIdArguments({@JsonKey(name: "skill_id") required this.skillId});
  factory _SkillIdArguments.fromJson(Map<String, dynamic> json) => _$SkillIdArgumentsFromJson(json);

@override@JsonKey(name: "skill_id") final  String skillId;






@override
String toString() {
    return 'SkillIdArguments(skillId: $skillId)';
}


}





/// @nodoc
mixin _$SaveSkillArguments {

@JsonKey(name: "skill_id") String? get skillId; String get name; String get description; String get text;





@override
String toString() {
  final _this = this as SaveSkillArguments;
  return 'SaveSkillArguments(skillId: ${_this.skillId}, name: ${_this.name}, description: ${_this.description}, text: ${_this.text})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _SaveSkillArguments implements SaveSkillArguments {
  const _SaveSkillArguments({@JsonKey(name: "skill_id") required this.skillId, required this.name, required this.description, required this.text});
  factory _SaveSkillArguments.fromJson(Map<String, dynamic> json) => _$SaveSkillArgumentsFromJson(json);

@override@JsonKey(name: "skill_id") final  String? skillId;
@override final  String name;
@override final  String description;
@override final  String text;






@override
String toString() {
    return 'SaveSkillArguments(skillId: $skillId, name: $name, description: $description, text: $text)';
}


}





/// @nodoc
mixin _$AttachSkillArguments {

@JsonKey(name: "skill_id") String get skillId;@JsonKey(name: "agent_ids") List<String> get agentIds;





@override
String toString() {
  final _this = this as AttachSkillArguments;
  return 'AttachSkillArguments(skillId: ${_this.skillId}, agentIds: ${_this.agentIds})';
}


}





/// @nodoc

@JsonSerializable(checked: true, disallowUnrecognizedKeys: true, createToJson: false)
class _AttachSkillArguments implements AttachSkillArguments {
  const _AttachSkillArguments({@JsonKey(name: "skill_id") required this.skillId, @JsonKey(name: "agent_ids") required  List<String> agentIds}): _agentIds = agentIds;
  factory _AttachSkillArguments.fromJson(Map<String, dynamic> json) => _$AttachSkillArgumentsFromJson(json);

@override@JsonKey(name: "skill_id") final  String skillId;
 final  List<String> _agentIds;
@override@JsonKey(name: "agent_ids") List<String> get agentIds {
  if (_agentIds is EqualUnmodifiableListView) return _agentIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agentIds);
}







@override
String toString() {
    return 'AttachSkillArguments(skillId: $skillId, agentIds: $agentIds)';
}


}




// dart format on
