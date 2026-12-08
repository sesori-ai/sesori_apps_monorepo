// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'skill_frontmatter.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SkillFrontmatter {

 String get name; String get description; SkillScope get scope;/// The agents an [SkillScope.agent] skill is attached to, at least one;
/// for an [SkillScope.everyone] skill, the agents unsharing gives it back
/// to.
 List<String> get agents;/// The agent that wrote it; absent when the orchestrator did.
 String? get learnedBy;/// UTC milliseconds.
 int get createdAt;

  /// Serializes this SkillFrontmatter to a JSON map.
  Map<String, dynamic> toJson();




@override
String toString() {
  final _this = this as SkillFrontmatter;
  return 'SkillFrontmatter(name: ${_this.name}, description: ${_this.description}, scope: ${_this.scope}, agents: ${_this.agents}, learnedBy: ${_this.learnedBy}, createdAt: ${_this.createdAt})';
}


}





/// @nodoc
@JsonSerializable()

class _SkillFrontmatter implements SkillFrontmatter {
  const _SkillFrontmatter({required this.name, required this.description, required this.scope,  List<String> agents = const <String>[], required this.learnedBy, required this.createdAt}): _agents = agents;
  factory _SkillFrontmatter.fromJson(Map<String, dynamic> json) => _$SkillFrontmatterFromJson(json);

@override final  String name;
@override final  String description;
@override final  SkillScope scope;
/// The agents an [SkillScope.agent] skill is attached to, at least one;
/// for an [SkillScope.everyone] skill, the agents unsharing gives it back
/// to.
 final  List<String> _agents;
/// The agents an [SkillScope.agent] skill is attached to, at least one;
/// for an [SkillScope.everyone] skill, the agents unsharing gives it back
/// to.
@override@JsonKey() List<String> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}

/// The agent that wrote it; absent when the orchestrator did.
@override final  String? learnedBy;
/// UTC milliseconds.
@override final  int createdAt;


@override
Map<String, dynamic> toJson() {
  return _$SkillFrontmatterToJson(this, );
}



@override
String toString() {
    return 'SkillFrontmatter(name: $name, description: $description, scope: $scope, agents: $agents, learnedBy: $learnedBy, createdAt: $createdAt)';
}


}




// dart format on
