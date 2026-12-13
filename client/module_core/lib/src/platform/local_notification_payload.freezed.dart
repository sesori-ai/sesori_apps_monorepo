// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'local_notification_payload.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$LocalNotificationPayload {

 String? get sessionId; String? get projectId; String? get sessionTitle; String? get accountId; String? get bridgeId;/// The agent that sent an agent notification; null for Sesori's own and
/// for every other notification.
 String? get agentId;
/// Create a copy of LocalNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocalNotificationPayloadCopyWith<LocalNotificationPayload> get copyWith => _$LocalNotificationPayloadCopyWithImpl<LocalNotificationPayload>(this as LocalNotificationPayload, _$identity);

  /// Serializes this LocalNotificationPayload to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as LocalNotificationPayload;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LocalNotificationPayload&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.sessionTitle, _this.sessionTitle) || other.sessionTitle == _this.sessionTitle)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as LocalNotificationPayload;
  return Object.hash(runtimeType,_this.sessionId,_this.projectId,_this.sessionTitle,_this.accountId,_this.bridgeId,_this.agentId);
}

@override
String toString() {
  final _this = this as LocalNotificationPayload;
  return 'LocalNotificationPayload(sessionId: ${_this.sessionId}, projectId: ${_this.projectId}, sessionTitle: ${_this.sessionTitle}, accountId: ${_this.accountId}, bridgeId: ${_this.bridgeId}, agentId: ${_this.agentId})';
}


}

/// @nodoc
abstract mixin class $LocalNotificationPayloadCopyWith<$Res>  {
  factory $LocalNotificationPayloadCopyWith(LocalNotificationPayload value, $Res Function(LocalNotificationPayload) _then) = _$LocalNotificationPayloadCopyWithImpl;
@useResult
$Res call({
 String? sessionId, String? projectId, String? sessionTitle, String? accountId, String? bridgeId, String? agentId
});




}
/// @nodoc
class _$LocalNotificationPayloadCopyWithImpl<$Res>
    implements $LocalNotificationPayloadCopyWith<$Res> {
  _$LocalNotificationPayloadCopyWithImpl(this._self, this._then);

  final LocalNotificationPayload _self;
  final $Res Function(LocalNotificationPayload) _then;

/// Create a copy of LocalNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = freezed,Object? projectId = freezed,Object? sessionTitle = freezed,Object? accountId = freezed,Object? bridgeId = freezed,Object? agentId = freezed,}) {
  return _then(LocalNotificationPayload(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,sessionTitle: freezed == sessionTitle ? _self.sessionTitle : sessionTitle // ignore: cast_nullable_to_non_nullable
as String?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _LocalNotificationPayload implements LocalNotificationPayload {
  const _LocalNotificationPayload({required this.sessionId, required this.projectId, required this.sessionTitle, required this.accountId, required this.bridgeId, required this.agentId});
  factory _LocalNotificationPayload.fromJson(Map<String, dynamic> json) => _$LocalNotificationPayloadFromJson(json);

@override final  String? sessionId;
@override final  String? projectId;
@override final  String? sessionTitle;
@override final  String? accountId;
@override final  String? bridgeId;
/// The agent that sent an agent notification; null for Sesori's own and
/// for every other notification.
@override final  String? agentId;

/// Create a copy of LocalNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LocalNotificationPayloadCopyWith<_LocalNotificationPayload> get copyWith => __$LocalNotificationPayloadCopyWithImpl<_LocalNotificationPayload>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LocalNotificationPayloadToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _LocalNotificationPayload&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.sessionTitle, sessionTitle) || other.sessionTitle == sessionTitle)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.agentId, agentId) || other.agentId == agentId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,projectId,sessionTitle,accountId,bridgeId,agentId);
}

@override
String toString() {
    return 'LocalNotificationPayload(sessionId: $sessionId, projectId: $projectId, sessionTitle: $sessionTitle, accountId: $accountId, bridgeId: $bridgeId, agentId: $agentId)';
}


}

/// @nodoc
abstract mixin class _$LocalNotificationPayloadCopyWith<$Res> implements $LocalNotificationPayloadCopyWith<$Res> {
  factory _$LocalNotificationPayloadCopyWith(_LocalNotificationPayload value, $Res Function(_LocalNotificationPayload) _then) = __$LocalNotificationPayloadCopyWithImpl;
@override @useResult
$Res call({
 String? sessionId, String? projectId, String? sessionTitle, String? accountId, String? bridgeId, String? agentId
});




}
/// @nodoc
class __$LocalNotificationPayloadCopyWithImpl<$Res>
    implements _$LocalNotificationPayloadCopyWith<$Res> {
  __$LocalNotificationPayloadCopyWithImpl(this._self, this._then);

  final _LocalNotificationPayload _self;
  final $Res Function(_LocalNotificationPayload) _then;

/// Create a copy of LocalNotificationPayload
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = freezed,Object? projectId = freezed,Object? sessionTitle = freezed,Object? accountId = freezed,Object? bridgeId = freezed,Object? agentId = freezed,}) {
  return _then(_LocalNotificationPayload(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,sessionTitle: freezed == sessionTitle ? _self.sessionTitle : sessionTitle // ignore: cast_nullable_to_non_nullable
as String?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,agentId: freezed == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
