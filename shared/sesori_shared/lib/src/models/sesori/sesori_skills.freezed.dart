// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_skills.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriSkill {

/// Unique in its profile.
 String get id; String get name;/// One line on when the skill helps.
 String get description; SesoriSkillScope get scope;/// The agents it is attached to. An [SesoriSkillScope.agent] skill has at
/// least one; a shared skill keeps them, so unsharing gives it back.
 List<String> get agentIds;/// The agent that wrote it; null when the orchestrator did.
 String? get learnedByAgentId;/// UTC milliseconds.
 int get createdAt;/// The skill itself, in Markdown.
 String get text;
/// Create a copy of SesoriSkill
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSkillCopyWith<SesoriSkill> get copyWith => _$SesoriSkillCopyWithImpl<SesoriSkill>(this as SesoriSkill, _$identity);

  /// Serializes this SesoriSkill to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSkill;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSkill&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.scope, _this.scope) || other.scope == _this.scope)&&const DeepCollectionEquality().equals(other.agentIds, _this.agentIds)&&(identical(other.learnedByAgentId, _this.learnedByAgentId) || other.learnedByAgentId == _this.learnedByAgentId)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.text, _this.text) || other.text == _this.text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSkill;
  return Object.hash(runtimeType,_this.id,_this.name,_this.description,_this.scope,const DeepCollectionEquality().hash(_this.agentIds),_this.learnedByAgentId,_this.createdAt,_this.text);
}

@override
String toString() {
  final _this = this as SesoriSkill;
  return 'SesoriSkill(id: ${_this.id}, name: ${_this.name}, description: ${_this.description}, scope: ${_this.scope}, agentIds: ${_this.agentIds}, learnedByAgentId: ${_this.learnedByAgentId}, createdAt: ${_this.createdAt}, text: ${_this.text})';
}


}

/// @nodoc
abstract mixin class $SesoriSkillCopyWith<$Res>  {
  factory $SesoriSkillCopyWith(SesoriSkill value, $Res Function(SesoriSkill) _then) = _$SesoriSkillCopyWithImpl;
@useResult
$Res call({
 String id, String name, String description, SesoriSkillScope scope, List<String> agentIds, String? learnedByAgentId, int createdAt, String text
});




}
/// @nodoc
class _$SesoriSkillCopyWithImpl<$Res>
    implements $SesoriSkillCopyWith<$Res> {
  _$SesoriSkillCopyWithImpl(this._self, this._then);

  final SesoriSkill _self;
  final $Res Function(SesoriSkill) _then;

/// Create a copy of SesoriSkill
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? description = null,Object? scope = null,Object? agentIds = null,Object? learnedByAgentId = freezed,Object? createdAt = null,Object? text = null,}) {
  return _then(SesoriSkill(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,scope: null == scope ? _self.scope : scope // ignore: cast_nullable_to_non_nullable
as SesoriSkillScope,agentIds: null == agentIds ? _self.agentIds : agentIds // ignore: cast_nullable_to_non_nullable
as List<String>,learnedByAgentId: freezed == learnedByAgentId ? _self.learnedByAgentId : learnedByAgentId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSkill implements SesoriSkill {
  const _SesoriSkill({required this.id, required this.name, required this.description, required this.scope, required  List<String> agentIds, required this.learnedByAgentId, required this.createdAt, required this.text}): _agentIds = agentIds;
  factory _SesoriSkill.fromJson(Map<String, dynamic> json) => _$SesoriSkillFromJson(json);

/// Unique in its profile.
@override final  String id;
@override final  String name;
/// One line on when the skill helps.
@override final  String description;
@override final  SesoriSkillScope scope;
/// The agents it is attached to. An [SesoriSkillScope.agent] skill has at
/// least one; a shared skill keeps them, so unsharing gives it back.
 final  List<String> _agentIds;
/// The agents it is attached to. An [SesoriSkillScope.agent] skill has at
/// least one; a shared skill keeps them, so unsharing gives it back.
@override List<String> get agentIds {
  if (_agentIds is EqualUnmodifiableListView) return _agentIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agentIds);
}

/// The agent that wrote it; null when the orchestrator did.
@override final  String? learnedByAgentId;
/// UTC milliseconds.
@override final  int createdAt;
/// The skill itself, in Markdown.
@override final  String text;

/// Create a copy of SesoriSkill
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSkillCopyWith<_SesoriSkill> get copyWith => __$SesoriSkillCopyWithImpl<_SesoriSkill>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSkillToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSkill&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.scope, scope) || other.scope == scope)&&const DeepCollectionEquality().equals(other.agentIds, _agentIds)&&(identical(other.learnedByAgentId, learnedByAgentId) || other.learnedByAgentId == learnedByAgentId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,description,scope,const DeepCollectionEquality().hash(_agentIds),learnedByAgentId,createdAt,text);
}

@override
String toString() {
    return 'SesoriSkill(id: $id, name: $name, description: $description, scope: $scope, agentIds: $agentIds, learnedByAgentId: $learnedByAgentId, createdAt: $createdAt, text: $text)';
}


}

/// @nodoc
abstract mixin class _$SesoriSkillCopyWith<$Res> implements $SesoriSkillCopyWith<$Res> {
  factory _$SesoriSkillCopyWith(_SesoriSkill value, $Res Function(_SesoriSkill) _then) = __$SesoriSkillCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String description, SesoriSkillScope scope, List<String> agentIds, String? learnedByAgentId, int createdAt, String text
});




}
/// @nodoc
class __$SesoriSkillCopyWithImpl<$Res>
    implements _$SesoriSkillCopyWith<$Res> {
  __$SesoriSkillCopyWithImpl(this._self, this._then);

  final _SesoriSkill _self;
  final $Res Function(_SesoriSkill) _then;

/// Create a copy of SesoriSkill
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? description = null,Object? scope = null,Object? agentIds = null,Object? learnedByAgentId = freezed,Object? createdAt = null,Object? text = null,}) {
  return _then(_SesoriSkill(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,scope: null == scope ? _self.scope : scope // ignore: cast_nullable_to_non_nullable
as SesoriSkillScope,agentIds: null == agentIds ? _self._agentIds : agentIds // ignore: cast_nullable_to_non_nullable
as List<String>,learnedByAgentId: freezed == learnedByAgentId ? _self.learnedByAgentId : learnedByAgentId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as int,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SesoriSkillList {

/// Oldest first.
 List<SesoriSkill> get skills;
/// Create a copy of SesoriSkillList
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSkillListCopyWith<SesoriSkillList> get copyWith => _$SesoriSkillListCopyWithImpl<SesoriSkillList>(this as SesoriSkillList, _$identity);

  /// Serializes this SesoriSkillList to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriSkillList;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSkillList&&const DeepCollectionEquality().equals(other.skills, _this.skills));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriSkillList;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.skills));
}

@override
String toString() {
  final _this = this as SesoriSkillList;
  return 'SesoriSkillList(skills: ${_this.skills})';
}


}

/// @nodoc
abstract mixin class $SesoriSkillListCopyWith<$Res>  {
  factory $SesoriSkillListCopyWith(SesoriSkillList value, $Res Function(SesoriSkillList) _then) = _$SesoriSkillListCopyWithImpl;
@useResult
$Res call({
 List<SesoriSkill> skills
});




}
/// @nodoc
class _$SesoriSkillListCopyWithImpl<$Res>
    implements $SesoriSkillListCopyWith<$Res> {
  _$SesoriSkillListCopyWithImpl(this._self, this._then);

  final SesoriSkillList _self;
  final $Res Function(SesoriSkillList) _then;

/// Create a copy of SesoriSkillList
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? skills = null,}) {
  return _then(SesoriSkillList(
skills: null == skills ? _self.skills : skills // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriSkillList implements SesoriSkillList {
  const _SesoriSkillList({required  List<SesoriSkill> skills}): _skills = skills;
  factory _SesoriSkillList.fromJson(Map<String, dynamic> json) => _$SesoriSkillListFromJson(json);

/// Oldest first.
 final  List<SesoriSkill> _skills;
/// Oldest first.
@override List<SesoriSkill> get skills {
  if (_skills is EqualUnmodifiableListView) return _skills;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_skills);
}


/// Create a copy of SesoriSkillList
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriSkillListCopyWith<_SesoriSkillList> get copyWith => __$SesoriSkillListCopyWithImpl<_SesoriSkillList>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriSkillListToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriSkillList&&const DeepCollectionEquality().equals(other.skills, _skills));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_skills));
}

@override
String toString() {
    return 'SesoriSkillList(skills: $skills)';
}


}

/// @nodoc
abstract mixin class _$SesoriSkillListCopyWith<$Res> implements $SesoriSkillListCopyWith<$Res> {
  factory _$SesoriSkillListCopyWith(_SesoriSkillList value, $Res Function(_SesoriSkillList) _then) = __$SesoriSkillListCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriSkill> skills
});




}
/// @nodoc
class __$SesoriSkillListCopyWithImpl<$Res>
    implements _$SesoriSkillListCopyWith<$Res> {
  __$SesoriSkillListCopyWithImpl(this._self, this._then);

  final _SesoriSkillList _self;
  final $Res Function(_SesoriSkillList) _then;

/// Create a copy of SesoriSkillList
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? skills = null,}) {
  return _then(_SesoriSkillList(
skills: null == skills ? _self._skills : skills // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,
  ));
}


}


/// @nodoc
mixin _$SesoriAgentSkills {

/// Its instructions; null while it has none.
 String? get instructions;/// Its own skills, oldest first: an agent's attached skills, or the
/// orchestrator's Sesori-only skills.
 List<SesoriSkill> get own;/// The skills everyone in the profile loads, oldest first.
 List<SesoriSkill> get shared;
/// Create a copy of SesoriAgentSkills
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentSkillsCopyWith<SesoriAgentSkills> get copyWith => _$SesoriAgentSkillsCopyWithImpl<SesoriAgentSkills>(this as SesoriAgentSkills, _$identity);

  /// Serializes this SesoriAgentSkills to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentSkills;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentSkills&&(identical(other.instructions, _this.instructions) || other.instructions == _this.instructions)&&const DeepCollectionEquality().equals(other.own, _this.own)&&const DeepCollectionEquality().equals(other.shared, _this.shared));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriAgentSkills;
  return Object.hash(runtimeType,_this.instructions,const DeepCollectionEquality().hash(_this.own),const DeepCollectionEquality().hash(_this.shared));
}

@override
String toString() {
  final _this = this as SesoriAgentSkills;
  return 'SesoriAgentSkills(instructions: ${_this.instructions}, own: ${_this.own}, shared: ${_this.shared})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentSkillsCopyWith<$Res>  {
  factory $SesoriAgentSkillsCopyWith(SesoriAgentSkills value, $Res Function(SesoriAgentSkills) _then) = _$SesoriAgentSkillsCopyWithImpl;
@useResult
$Res call({
 String? instructions, List<SesoriSkill> own, List<SesoriSkill> shared
});




}
/// @nodoc
class _$SesoriAgentSkillsCopyWithImpl<$Res>
    implements $SesoriAgentSkillsCopyWith<$Res> {
  _$SesoriAgentSkillsCopyWithImpl(this._self, this._then);

  final SesoriAgentSkills _self;
  final $Res Function(SesoriAgentSkills) _then;

/// Create a copy of SesoriAgentSkills
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? instructions = freezed,Object? own = null,Object? shared = null,}) {
  return _then(SesoriAgentSkills(
instructions: freezed == instructions ? _self.instructions : instructions // ignore: cast_nullable_to_non_nullable
as String?,own: null == own ? _self.own : own // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,shared: null == shared ? _self.shared : shared // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriAgentSkills implements SesoriAgentSkills {
  const _SesoriAgentSkills({required this.instructions, required  List<SesoriSkill> own, required  List<SesoriSkill> shared}): _own = own,_shared = shared;
  factory _SesoriAgentSkills.fromJson(Map<String, dynamic> json) => _$SesoriAgentSkillsFromJson(json);

/// Its instructions; null while it has none.
@override final  String? instructions;
/// Its own skills, oldest first: an agent's attached skills, or the
/// orchestrator's Sesori-only skills.
 final  List<SesoriSkill> _own;
/// Its own skills, oldest first: an agent's attached skills, or the
/// orchestrator's Sesori-only skills.
@override List<SesoriSkill> get own {
  if (_own is EqualUnmodifiableListView) return _own;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_own);
}

/// The skills everyone in the profile loads, oldest first.
 final  List<SesoriSkill> _shared;
/// The skills everyone in the profile loads, oldest first.
@override List<SesoriSkill> get shared {
  if (_shared is EqualUnmodifiableListView) return _shared;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_shared);
}


/// Create a copy of SesoriAgentSkills
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentSkillsCopyWith<_SesoriAgentSkills> get copyWith => __$SesoriAgentSkillsCopyWithImpl<_SesoriAgentSkills>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriAgentSkillsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentSkills&&(identical(other.instructions, instructions) || other.instructions == instructions)&&const DeepCollectionEquality().equals(other.own, _own)&&const DeepCollectionEquality().equals(other.shared, _shared));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,instructions,const DeepCollectionEquality().hash(_own),const DeepCollectionEquality().hash(_shared));
}

@override
String toString() {
    return 'SesoriAgentSkills(instructions: $instructions, own: $own, shared: $shared)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentSkillsCopyWith<$Res> implements $SesoriAgentSkillsCopyWith<$Res> {
  factory _$SesoriAgentSkillsCopyWith(_SesoriAgentSkills value, $Res Function(_SesoriAgentSkills) _then) = __$SesoriAgentSkillsCopyWithImpl;
@override @useResult
$Res call({
 String? instructions, List<SesoriSkill> own, List<SesoriSkill> shared
});




}
/// @nodoc
class __$SesoriAgentSkillsCopyWithImpl<$Res>
    implements _$SesoriAgentSkillsCopyWith<$Res> {
  __$SesoriAgentSkillsCopyWithImpl(this._self, this._then);

  final _SesoriAgentSkills _self;
  final $Res Function(_SesoriAgentSkills) _then;

/// Create a copy of SesoriAgentSkills
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? instructions = freezed,Object? own = null,Object? shared = null,}) {
  return _then(_SesoriAgentSkills(
instructions: freezed == instructions ? _self.instructions : instructions // ignore: cast_nullable_to_non_nullable
as String?,own: null == own ? _self._own : own // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,shared: null == shared ? _self._shared : shared // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,
  ));
}


}

// dart format on
