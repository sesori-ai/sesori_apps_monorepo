// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_tool_detail.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
SesoriToolDetail _$SesoriToolDetailFromJson(
  Map<String, dynamic> json
) {
        switch (json['kind']) {
                  case 'messageAgent':
          return SesoriToolDetailMessageAgent.fromJson(
            json
          );
                case 'shareSkill':
          return SesoriToolDetailShareSkill.fromJson(
            json
          );
        
          default:
            return SesoriToolDetailUnknown.fromJson(
  json
);
        }
      
}

/// @nodoc
mixin _$SesoriToolDetail {



  /// Serializes this SesoriToolDetail to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetail);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriToolDetail()';
}


}

/// @nodoc
class $SesoriToolDetailCopyWith<$Res>  {
$SesoriToolDetailCopyWith(SesoriToolDetail _, $Res Function(SesoriToolDetail) __);
}



/// @nodoc
@JsonSerializable()

class SesoriToolDetailMessageAgent implements SesoriToolDetail {
  const SesoriToolDetailMessageAgent({required this.agentId, required this.agentName, required this.preview,  String? $type}): $type = $type ?? 'messageAgent';
  factory SesoriToolDetailMessageAgent.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailMessageAgentFromJson(json);

 final  String agentId;
 final  String agentName;
 final  String preview;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriToolDetailMessageAgentCopyWith<SesoriToolDetailMessageAgent> get copyWith => _$SesoriToolDetailMessageAgentCopyWithImpl<SesoriToolDetailMessageAgent>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriToolDetailMessageAgentToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailMessageAgent&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&(identical(other.preview, preview) || other.preview == preview));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,agentName,preview);
}

@override
String toString() {
    return 'SesoriToolDetail.messageAgent(agentId: $agentId, agentName: $agentName, preview: $preview)';
}


}

/// @nodoc
abstract mixin class $SesoriToolDetailMessageAgentCopyWith<$Res> implements $SesoriToolDetailCopyWith<$Res> {
  factory $SesoriToolDetailMessageAgentCopyWith(SesoriToolDetailMessageAgent value, $Res Function(SesoriToolDetailMessageAgent) _then) = _$SesoriToolDetailMessageAgentCopyWithImpl;
@useResult
$Res call({
 String agentId, String agentName, String preview
});




}
/// @nodoc
class _$SesoriToolDetailMessageAgentCopyWithImpl<$Res>
    implements $SesoriToolDetailMessageAgentCopyWith<$Res> {
  _$SesoriToolDetailMessageAgentCopyWithImpl(this._self, this._then);

  final SesoriToolDetailMessageAgent _self;
  final $Res Function(SesoriToolDetailMessageAgent) _then;

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? agentName = null,Object? preview = null,}) {
  return _then(SesoriToolDetailMessageAgent(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,preview: null == preview ? _self.preview : preview // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriToolDetailShareSkill implements SesoriToolDetail {
  const SesoriToolDetailShareSkill({required this.skillId, required this.name,  String? $type}): $type = $type ?? 'shareSkill';
  factory SesoriToolDetailShareSkill.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailShareSkillFromJson(json);

 final  String skillId;
 final  String name;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriToolDetailShareSkillCopyWith<SesoriToolDetailShareSkill> get copyWith => _$SesoriToolDetailShareSkillCopyWithImpl<SesoriToolDetailShareSkill>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriToolDetailShareSkillToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailShareSkill&&(identical(other.skillId, skillId) || other.skillId == skillId)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,skillId,name);
}

@override
String toString() {
    return 'SesoriToolDetail.shareSkill(skillId: $skillId, name: $name)';
}


}

/// @nodoc
abstract mixin class $SesoriToolDetailShareSkillCopyWith<$Res> implements $SesoriToolDetailCopyWith<$Res> {
  factory $SesoriToolDetailShareSkillCopyWith(SesoriToolDetailShareSkill value, $Res Function(SesoriToolDetailShareSkill) _then) = _$SesoriToolDetailShareSkillCopyWithImpl;
@useResult
$Res call({
 String skillId, String name
});




}
/// @nodoc
class _$SesoriToolDetailShareSkillCopyWithImpl<$Res>
    implements $SesoriToolDetailShareSkillCopyWith<$Res> {
  _$SesoriToolDetailShareSkillCopyWithImpl(this._self, this._then);

  final SesoriToolDetailShareSkill _self;
  final $Res Function(SesoriToolDetailShareSkill) _then;

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? skillId = null,Object? name = null,}) {
  return _then(SesoriToolDetailShareSkill(
skillId: null == skillId ? _self.skillId : skillId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriToolDetailUnknown implements SesoriToolDetail {
  const SesoriToolDetailUnknown({ String? $type}): $type = $type ?? 'unknown';
  factory SesoriToolDetailUnknown.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailUnknownFromJson(json);



@JsonKey(name: 'kind')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$SesoriToolDetailUnknownToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailUnknown);
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriToolDetail.unknown()';
}


}




// dart format on
