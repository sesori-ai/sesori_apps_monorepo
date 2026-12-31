// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_data.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NotificationData {

@JsonKey(unknownEnumValue: NotificationCategory.unknown) NotificationCategory get category;@JsonKey(unknownEnumValue: NotificationEventType.unknown) NotificationEventType? get eventType; String? get sessionId; String? get projectId; String? get bridgeId; String? get taskId; String? get agentId; String? get inboxItemId;@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind? get inboxItemKind; String? get profileId;
/// Create a copy of NotificationData
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationDataCopyWith<NotificationData> get copyWith => _$NotificationDataCopyWithImpl<NotificationData>(this as NotificationData, _$identity);

  /// Serializes this NotificationData to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as NotificationData;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationData&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.eventType, _this.eventType) || other.eventType == _this.eventType)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.inboxItemId, _this.inboxItemId) || other.inboxItemId == _this.inboxItemId)&&(identical(other.inboxItemKind, _this.inboxItemKind) || other.inboxItemKind == _this.inboxItemKind)&&(identical(other.profileId, _this.profileId) || other.profileId == _this.profileId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NotificationData;
  return Object.hash(runtimeType,_this.category,_this.eventType,_this.sessionId,_this.projectId,_this.bridgeId,_this.taskId,_this.agentId,_this.inboxItemId,_this.inboxItemKind,_this.profileId);
}

@override
String toString() {
  final _this = this as NotificationData;
  return 'NotificationData(category: ${_this.category}, eventType: ${_this.eventType}, sessionId: ${_this.sessionId}, projectId: ${_this.projectId}, bridgeId: ${_this.bridgeId}, taskId: ${_this.taskId}, agentId: ${_this.agentId}, inboxItemId: ${_this.inboxItemId}, inboxItemKind: ${_this.inboxItemKind}, profileId: ${_this.profileId})';
}


}

/// @nodoc
abstract mixin class $NotificationDataCopyWith<$Res>  {
  factory $NotificationDataCopyWith(NotificationData value, $Res Function(NotificationData) _then) = _$NotificationDataCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: NotificationCategory.unknown) NotificationCategory category,@JsonKey(unknownEnumValue: NotificationEventType.unknown) NotificationEventType? eventType, String? sessionId, String? projectId, String? bridgeId, String? taskId, String? agentId, String? inboxItemId,@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind? inboxItemKind, String? profileId
});




}
/// @nodoc
class _$NotificationDataCopyWithImpl<$Res>
    implements $NotificationDataCopyWith<$Res> {
  _$NotificationDataCopyWithImpl(this._self, this._then);

  final NotificationData _self;
  final $Res Function(NotificationData) _then;

/// Create a copy of NotificationData
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? category = null,Object? eventType = freezed,Object? sessionId = freezed,Object? projectId = freezed,Object? bridgeId = freezed,Object? taskId = freezed,Object? agentId = freezed,Object? inboxItemId = freezed,Object? inboxItemKind = freezed,Object? profileId = freezed,}) {
  return _then(NotificationData(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NotificationCategory,eventType: freezed == eventType ? _self.eventType : eventType // ignore: cast_nullable_to_non_nullable
as NotificationEventType?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,taskId: freezed == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String?,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,inboxItemId: freezed == inboxItemId ? _self.inboxItemId : inboxItemId // ignore: cast_nullable_to_non_nullable
as String?,inboxItemKind: freezed == inboxItemKind ? _self.inboxItemKind : inboxItemKind // ignore: cast_nullable_to_non_nullable
as SesoriInboxItemKind?,profileId: freezed == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _NotificationData implements NotificationData {
  const _NotificationData({@JsonKey(unknownEnumValue: NotificationCategory.unknown) required this.category, @JsonKey(unknownEnumValue: NotificationEventType.unknown) required this.eventType, required this.sessionId, required this.projectId, required this.bridgeId, required this.taskId, required this.agentId, required this.inboxItemId, @JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) required this.inboxItemKind, required this.profileId});
  factory _NotificationData.fromJson(Map<String, dynamic> json) => _$NotificationDataFromJson(json);

@override@JsonKey(unknownEnumValue: NotificationCategory.unknown) final  NotificationCategory category;
@override@JsonKey(unknownEnumValue: NotificationEventType.unknown) final  NotificationEventType? eventType;
@override final  String? sessionId;
@override final  String? projectId;
@override final  String? bridgeId;
@override final  String? taskId;
@override final  String? agentId;
@override final  String? inboxItemId;
@override@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) final  SesoriInboxItemKind? inboxItemKind;
@override final  String? profileId;

/// Create a copy of NotificationData
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationDataCopyWith<_NotificationData> get copyWith => __$NotificationDataCopyWithImpl<_NotificationData>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NotificationDataToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationData&&(identical(other.category, category) || other.category == category)&&(identical(other.eventType, eventType) || other.eventType == eventType)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.taskId, taskId) || other.taskId == taskId)&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.inboxItemId, inboxItemId) || other.inboxItemId == inboxItemId)&&(identical(other.inboxItemKind, inboxItemKind) || other.inboxItemKind == inboxItemKind)&&(identical(other.profileId, profileId) || other.profileId == profileId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,category,eventType,sessionId,projectId,bridgeId,taskId,agentId,inboxItemId,inboxItemKind,profileId);
}

@override
String toString() {
    return 'NotificationData(category: $category, eventType: $eventType, sessionId: $sessionId, projectId: $projectId, bridgeId: $bridgeId, taskId: $taskId, agentId: $agentId, inboxItemId: $inboxItemId, inboxItemKind: $inboxItemKind, profileId: $profileId)';
}


}

/// @nodoc
abstract mixin class _$NotificationDataCopyWith<$Res> implements $NotificationDataCopyWith<$Res> {
  factory _$NotificationDataCopyWith(_NotificationData value, $Res Function(_NotificationData) _then) = __$NotificationDataCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: NotificationCategory.unknown) NotificationCategory category,@JsonKey(unknownEnumValue: NotificationEventType.unknown) NotificationEventType? eventType, String? sessionId, String? projectId, String? bridgeId, String? taskId, String? agentId, String? inboxItemId,@JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) SesoriInboxItemKind? inboxItemKind, String? profileId
});




}
/// @nodoc
class __$NotificationDataCopyWithImpl<$Res>
    implements _$NotificationDataCopyWith<$Res> {
  __$NotificationDataCopyWithImpl(this._self, this._then);

  final _NotificationData _self;
  final $Res Function(_NotificationData) _then;

/// Create a copy of NotificationData
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? category = null,Object? eventType = freezed,Object? sessionId = freezed,Object? projectId = freezed,Object? bridgeId = freezed,Object? taskId = freezed,Object? agentId = freezed,Object? inboxItemId = freezed,Object? inboxItemKind = freezed,Object? profileId = freezed,}) {
  return _then(_NotificationData(
category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as NotificationCategory,eventType: freezed == eventType ? _self.eventType : eventType // ignore: cast_nullable_to_non_nullable
as NotificationEventType?,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,taskId: freezed == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String?,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,inboxItemId: freezed == inboxItemId ? _self.inboxItemId : inboxItemId // ignore: cast_nullable_to_non_nullable
as String?,inboxItemKind: freezed == inboxItemKind ? _self.inboxItemKind : inboxItemKind // ignore: cast_nullable_to_non_nullable
as SesoriInboxItemKind?,profileId: freezed == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
