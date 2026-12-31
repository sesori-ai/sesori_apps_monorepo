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
                case 'watchPr':
          return SesoriToolDetailWatchPr.fromJson(
            json
          );
                case 'filedQuestionPage':
          return SesoriToolDetailFiledQuestionPage.fromJson(
            json
          );
                case 'createdDuty':
          return SesoriToolDetailCreatedDuty.fromJson(
            json
          );
                case 'startedOneOffTask':
          return SesoriToolDetailStartedOneOffTask.fromJson(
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
  const SesoriToolDetailMessageAgent({required this.agentId, required this.agentName, required this.preview, required this.workItem, this.truncated = false, required this.messageId, required this.text,  String? $type}): $type = $type ?? 'messageAgent';
  factory SesoriToolDetailMessageAgent.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailMessageAgentFromJson(json);

 final  String agentId;
 final  String agentName;
 final  String preview;
 final  SesoriWorkItemRef? workItem;
/// Whether [preview] stops short of the message.
@JsonKey() final  bool truncated;
 final  String? messageId;
 final  String? text;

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
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailMessageAgent&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.agentName, agentName) || other.agentName == agentName)&&(identical(other.preview, preview) || other.preview == preview)&&(identical(other.workItem, workItem) || other.workItem == workItem)&&(identical(other.truncated, truncated) || other.truncated == truncated)&&(identical(other.messageId, messageId) || other.messageId == messageId)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,agentName,preview,workItem,truncated,messageId,text);
}

@override
String toString() {
    return 'SesoriToolDetail.messageAgent(agentId: $agentId, agentName: $agentName, preview: $preview, workItem: $workItem, truncated: $truncated, messageId: $messageId, text: $text)';
}


}

/// @nodoc
abstract mixin class $SesoriToolDetailMessageAgentCopyWith<$Res> implements $SesoriToolDetailCopyWith<$Res> {
  factory $SesoriToolDetailMessageAgentCopyWith(SesoriToolDetailMessageAgent value, $Res Function(SesoriToolDetailMessageAgent) _then) = _$SesoriToolDetailMessageAgentCopyWithImpl;
@useResult
$Res call({
 String agentId, String agentName, String preview, SesoriWorkItemRef? workItem, bool truncated, String? messageId, String? text
});


$SesoriWorkItemRefCopyWith<$Res>? get workItem;

}
/// @nodoc
class _$SesoriToolDetailMessageAgentCopyWithImpl<$Res>
    implements $SesoriToolDetailMessageAgentCopyWith<$Res> {
  _$SesoriToolDetailMessageAgentCopyWithImpl(this._self, this._then);

  final SesoriToolDetailMessageAgent _self;
  final $Res Function(SesoriToolDetailMessageAgent) _then;

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? agentName = null,Object? preview = null,Object? workItem = freezed,Object? truncated = null,Object? messageId = freezed,Object? text = freezed,}) {
  return _then(SesoriToolDetailMessageAgent(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,agentName: null == agentName ? _self.agentName : agentName // ignore: cast_nullable_to_non_nullable
as String,preview: null == preview ? _self.preview : preview // ignore: cast_nullable_to_non_nullable
as String,workItem: freezed == workItem ? _self.workItem : workItem // ignore: cast_nullable_to_non_nullable
as SesoriWorkItemRef?,truncated: null == truncated ? _self.truncated : truncated // ignore: cast_nullable_to_non_nullable
as bool,messageId: freezed == messageId ? _self.messageId : messageId // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriWorkItemRefCopyWith<$Res>? get workItem {
    if (_self.workItem == null) {
    return null;
  }

  return $SesoriWorkItemRefCopyWith<$Res>(_self.workItem!, (value) {
    return _then(_self.copyWith(workItem: value));
  });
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

class SesoriToolDetailWatchPr implements SesoriToolDetail {
  const SesoriToolDetailWatchPr({required this.pr,  String? $type}): $type = $type ?? 'watchPr';
  factory SesoriToolDetailWatchPr.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailWatchPrFromJson(json);

 final  int pr;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriToolDetailWatchPrCopyWith<SesoriToolDetailWatchPr> get copyWith => _$SesoriToolDetailWatchPrCopyWithImpl<SesoriToolDetailWatchPr>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriToolDetailWatchPrToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailWatchPr&&(identical(other.pr, pr) || other.pr == pr));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pr);
}

@override
String toString() {
    return 'SesoriToolDetail.watchPr(pr: $pr)';
}


}

/// @nodoc
abstract mixin class $SesoriToolDetailWatchPrCopyWith<$Res> implements $SesoriToolDetailCopyWith<$Res> {
  factory $SesoriToolDetailWatchPrCopyWith(SesoriToolDetailWatchPr value, $Res Function(SesoriToolDetailWatchPr) _then) = _$SesoriToolDetailWatchPrCopyWithImpl;
@useResult
$Res call({
 int pr
});




}
/// @nodoc
class _$SesoriToolDetailWatchPrCopyWithImpl<$Res>
    implements $SesoriToolDetailWatchPrCopyWith<$Res> {
  _$SesoriToolDetailWatchPrCopyWithImpl(this._self, this._then);

  final SesoriToolDetailWatchPr _self;
  final $Res Function(SesoriToolDetailWatchPr) _then;

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? pr = null,}) {
  return _then(SesoriToolDetailWatchPr(
pr: null == pr ? _self.pr : pr // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriToolDetailFiledQuestionPage implements SesoriToolDetail {
  const SesoriToolDetailFiledQuestionPage({required this.title,  String? $type}): $type = $type ?? 'filedQuestionPage';
  factory SesoriToolDetailFiledQuestionPage.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailFiledQuestionPageFromJson(json);

 final  String title;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriToolDetailFiledQuestionPageCopyWith<SesoriToolDetailFiledQuestionPage> get copyWith => _$SesoriToolDetailFiledQuestionPageCopyWithImpl<SesoriToolDetailFiledQuestionPage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriToolDetailFiledQuestionPageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailFiledQuestionPage&&(identical(other.title, title) || other.title == title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,title);
}

@override
String toString() {
    return 'SesoriToolDetail.filedQuestionPage(title: $title)';
}


}

/// @nodoc
abstract mixin class $SesoriToolDetailFiledQuestionPageCopyWith<$Res> implements $SesoriToolDetailCopyWith<$Res> {
  factory $SesoriToolDetailFiledQuestionPageCopyWith(SesoriToolDetailFiledQuestionPage value, $Res Function(SesoriToolDetailFiledQuestionPage) _then) = _$SesoriToolDetailFiledQuestionPageCopyWithImpl;
@useResult
$Res call({
 String title
});




}
/// @nodoc
class _$SesoriToolDetailFiledQuestionPageCopyWithImpl<$Res>
    implements $SesoriToolDetailFiledQuestionPageCopyWith<$Res> {
  _$SesoriToolDetailFiledQuestionPageCopyWithImpl(this._self, this._then);

  final SesoriToolDetailFiledQuestionPage _self;
  final $Res Function(SesoriToolDetailFiledQuestionPage) _then;

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? title = null,}) {
  return _then(SesoriToolDetailFiledQuestionPage(
title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriToolDetailCreatedDuty implements SesoriToolDetail {
  const SesoriToolDetailCreatedDuty({required this.name,  String? $type}): $type = $type ?? 'createdDuty';
  factory SesoriToolDetailCreatedDuty.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailCreatedDutyFromJson(json);

 final  String name;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriToolDetailCreatedDutyCopyWith<SesoriToolDetailCreatedDuty> get copyWith => _$SesoriToolDetailCreatedDutyCopyWithImpl<SesoriToolDetailCreatedDuty>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriToolDetailCreatedDutyToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailCreatedDuty&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name);
}

@override
String toString() {
    return 'SesoriToolDetail.createdDuty(name: $name)';
}


}

/// @nodoc
abstract mixin class $SesoriToolDetailCreatedDutyCopyWith<$Res> implements $SesoriToolDetailCopyWith<$Res> {
  factory $SesoriToolDetailCreatedDutyCopyWith(SesoriToolDetailCreatedDuty value, $Res Function(SesoriToolDetailCreatedDuty) _then) = _$SesoriToolDetailCreatedDutyCopyWithImpl;
@useResult
$Res call({
 String name
});




}
/// @nodoc
class _$SesoriToolDetailCreatedDutyCopyWithImpl<$Res>
    implements $SesoriToolDetailCreatedDutyCopyWith<$Res> {
  _$SesoriToolDetailCreatedDutyCopyWithImpl(this._self, this._then);

  final SesoriToolDetailCreatedDuty _self;
  final $Res Function(SesoriToolDetailCreatedDuty) _then;

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? name = null,}) {
  return _then(SesoriToolDetailCreatedDuty(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc
@JsonSerializable()

class SesoriToolDetailStartedOneOffTask implements SesoriToolDetail {
  const SesoriToolDetailStartedOneOffTask({required this.sessionId, required this.projectId, required this.name, required this.harnessName,  String? $type}): $type = $type ?? 'startedOneOffTask';
  factory SesoriToolDetailStartedOneOffTask.fromJson(Map<String, dynamic> json) => _$SesoriToolDetailStartedOneOffTaskFromJson(json);

 final  String sessionId;
 final  String projectId;
 final  String name;
 final  String harnessName;

@JsonKey(name: 'kind')
final String $type;


/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriToolDetailStartedOneOffTaskCopyWith<SesoriToolDetailStartedOneOffTask> get copyWith => _$SesoriToolDetailStartedOneOffTaskCopyWithImpl<SesoriToolDetailStartedOneOffTask>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriToolDetailStartedOneOffTaskToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriToolDetailStartedOneOffTask&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.name, name) || other.name == name)&&(identical(other.harnessName, harnessName) || other.harnessName == harnessName));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,projectId,name,harnessName);
}

@override
String toString() {
    return 'SesoriToolDetail.startedOneOffTask(sessionId: $sessionId, projectId: $projectId, name: $name, harnessName: $harnessName)';
}


}

/// @nodoc
abstract mixin class $SesoriToolDetailStartedOneOffTaskCopyWith<$Res> implements $SesoriToolDetailCopyWith<$Res> {
  factory $SesoriToolDetailStartedOneOffTaskCopyWith(SesoriToolDetailStartedOneOffTask value, $Res Function(SesoriToolDetailStartedOneOffTask) _then) = _$SesoriToolDetailStartedOneOffTaskCopyWithImpl;
@useResult
$Res call({
 String sessionId, String projectId, String name, String harnessName
});




}
/// @nodoc
class _$SesoriToolDetailStartedOneOffTaskCopyWithImpl<$Res>
    implements $SesoriToolDetailStartedOneOffTaskCopyWith<$Res> {
  _$SesoriToolDetailStartedOneOffTaskCopyWithImpl(this._self, this._then);

  final SesoriToolDetailStartedOneOffTask _self;
  final $Res Function(SesoriToolDetailStartedOneOffTask) _then;

/// Create a copy of SesoriToolDetail
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? projectId = null,Object? name = null,Object? harnessName = null,}) {
  return _then(SesoriToolDetailStartedOneOffTask(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,harnessName: null == harnessName ? _self.harnessName : harnessName // ignore: cast_nullable_to_non_nullable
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
