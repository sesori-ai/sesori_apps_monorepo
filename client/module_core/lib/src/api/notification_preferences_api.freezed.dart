// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_preferences_api.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$NotificationPreferencesApiRecord {

 String get deviceId; NotificationPreferencesApiNotifications get notifications; DateTime? get updatedAt;
/// Create a copy of NotificationPreferencesApiRecord
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencesApiRecordCopyWith<NotificationPreferencesApiRecord> get copyWith => _$NotificationPreferencesApiRecordCopyWithImpl<NotificationPreferencesApiRecord>(this as NotificationPreferencesApiRecord, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NotificationPreferencesApiRecord;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencesApiRecord&&(identical(other.deviceId, _this.deviceId) || other.deviceId == _this.deviceId)&&(identical(other.notifications, _this.notifications) || other.notifications == _this.notifications)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NotificationPreferencesApiRecord;
  return Object.hash(runtimeType,_this.deviceId,_this.notifications,_this.updatedAt);
}

@override
String toString() {
  final _this = this as NotificationPreferencesApiRecord;
  return 'NotificationPreferencesApiRecord(deviceId: ${_this.deviceId}, notifications: ${_this.notifications}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencesApiRecordCopyWith<$Res>  {
  factory $NotificationPreferencesApiRecordCopyWith(NotificationPreferencesApiRecord value, $Res Function(NotificationPreferencesApiRecord) _then) = _$NotificationPreferencesApiRecordCopyWithImpl;
@useResult
$Res call({
 String deviceId, NotificationPreferencesApiNotifications notifications, DateTime? updatedAt
});


$NotificationPreferencesApiNotificationsCopyWith<$Res> get notifications;

}
/// @nodoc
class _$NotificationPreferencesApiRecordCopyWithImpl<$Res>
    implements $NotificationPreferencesApiRecordCopyWith<$Res> {
  _$NotificationPreferencesApiRecordCopyWithImpl(this._self, this._then);

  final NotificationPreferencesApiRecord _self;
  final $Res Function(NotificationPreferencesApiRecord) _then;

/// Create a copy of NotificationPreferencesApiRecord
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? deviceId = null,Object? notifications = null,Object? updatedAt = freezed,}) {
  return _then(NotificationPreferencesApiRecord(
deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,notifications: null == notifications ? _self.notifications : notifications // ignore: cast_nullable_to_non_nullable
as NotificationPreferencesApiNotifications,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of NotificationPreferencesApiRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NotificationPreferencesApiNotificationsCopyWith<$Res> get notifications {
  
  return $NotificationPreferencesApiNotificationsCopyWith<$Res>(_self.notifications, (value) {
    return _then(_self.copyWith(notifications: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _NotificationPreferencesApiRecord implements NotificationPreferencesApiRecord {
  const _NotificationPreferencesApiRecord({required this.deviceId, required this.notifications, required this.updatedAt});
  factory _NotificationPreferencesApiRecord.fromJson(Map<String, dynamic> json) => _$NotificationPreferencesApiRecordFromJson(json);

@override final  String deviceId;
@override final  NotificationPreferencesApiNotifications notifications;
@override final  DateTime? updatedAt;

/// Create a copy of NotificationPreferencesApiRecord
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationPreferencesApiRecordCopyWith<_NotificationPreferencesApiRecord> get copyWith => __$NotificationPreferencesApiRecordCopyWithImpl<_NotificationPreferencesApiRecord>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationPreferencesApiRecord&&(identical(other.deviceId, deviceId) || other.deviceId == deviceId)&&(identical(other.notifications, notifications) || other.notifications == notifications)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,deviceId,notifications,updatedAt);
}

@override
String toString() {
    return 'NotificationPreferencesApiRecord(deviceId: $deviceId, notifications: $notifications, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$NotificationPreferencesApiRecordCopyWith<$Res> implements $NotificationPreferencesApiRecordCopyWith<$Res> {
  factory _$NotificationPreferencesApiRecordCopyWith(_NotificationPreferencesApiRecord value, $Res Function(_NotificationPreferencesApiRecord) _then) = __$NotificationPreferencesApiRecordCopyWithImpl;
@override @useResult
$Res call({
 String deviceId, NotificationPreferencesApiNotifications notifications, DateTime? updatedAt
});


@override $NotificationPreferencesApiNotificationsCopyWith<$Res> get notifications;

}
/// @nodoc
class __$NotificationPreferencesApiRecordCopyWithImpl<$Res>
    implements _$NotificationPreferencesApiRecordCopyWith<$Res> {
  __$NotificationPreferencesApiRecordCopyWithImpl(this._self, this._then);

  final _NotificationPreferencesApiRecord _self;
  final $Res Function(_NotificationPreferencesApiRecord) _then;

/// Create a copy of NotificationPreferencesApiRecord
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? deviceId = null,Object? notifications = null,Object? updatedAt = freezed,}) {
  return _then(_NotificationPreferencesApiRecord(
deviceId: null == deviceId ? _self.deviceId : deviceId // ignore: cast_nullable_to_non_nullable
as String,notifications: null == notifications ? _self.notifications : notifications // ignore: cast_nullable_to_non_nullable
as NotificationPreferencesApiNotifications,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of NotificationPreferencesApiRecord
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NotificationPreferencesApiNotificationsCopyWith<$Res> get notifications {
  
  return $NotificationPreferencesApiNotificationsCopyWith<$Res>(_self.notifications, (value) {
    return _then(_self.copyWith(notifications: value));
  });
}
}


/// @nodoc
mixin _$NotificationPreferencesApiNotifications {

 bool get aiInteraction; bool get connectionStatus; bool get systemUpdate; bool get agentRequested; bool get agentUrgent;@JsonKey(unknownEnumValue: NotificationInboxThreshold.unknown) NotificationInboxThreshold get inboxThreshold;
/// Create a copy of NotificationPreferencesApiNotifications
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencesApiNotificationsCopyWith<NotificationPreferencesApiNotifications> get copyWith => _$NotificationPreferencesApiNotificationsCopyWithImpl<NotificationPreferencesApiNotifications>(this as NotificationPreferencesApiNotifications, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as NotificationPreferencesApiNotifications;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencesApiNotifications&&(identical(other.aiInteraction, _this.aiInteraction) || other.aiInteraction == _this.aiInteraction)&&(identical(other.connectionStatus, _this.connectionStatus) || other.connectionStatus == _this.connectionStatus)&&(identical(other.systemUpdate, _this.systemUpdate) || other.systemUpdate == _this.systemUpdate)&&(identical(other.agentRequested, _this.agentRequested) || other.agentRequested == _this.agentRequested)&&(identical(other.agentUrgent, _this.agentUrgent) || other.agentUrgent == _this.agentUrgent)&&(identical(other.inboxThreshold, _this.inboxThreshold) || other.inboxThreshold == _this.inboxThreshold));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as NotificationPreferencesApiNotifications;
  return Object.hash(runtimeType,_this.aiInteraction,_this.connectionStatus,_this.systemUpdate,_this.agentRequested,_this.agentUrgent,_this.inboxThreshold);
}

@override
String toString() {
  final _this = this as NotificationPreferencesApiNotifications;
  return 'NotificationPreferencesApiNotifications(aiInteraction: ${_this.aiInteraction}, connectionStatus: ${_this.connectionStatus}, systemUpdate: ${_this.systemUpdate}, agentRequested: ${_this.agentRequested}, agentUrgent: ${_this.agentUrgent}, inboxThreshold: ${_this.inboxThreshold})';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencesApiNotificationsCopyWith<$Res>  {
  factory $NotificationPreferencesApiNotificationsCopyWith(NotificationPreferencesApiNotifications value, $Res Function(NotificationPreferencesApiNotifications) _then) = _$NotificationPreferencesApiNotificationsCopyWithImpl;
@useResult
$Res call({
 bool aiInteraction, bool connectionStatus, bool systemUpdate, bool agentRequested, bool agentUrgent,@JsonKey(unknownEnumValue: NotificationInboxThreshold.unknown) NotificationInboxThreshold inboxThreshold
});




}
/// @nodoc
class _$NotificationPreferencesApiNotificationsCopyWithImpl<$Res>
    implements $NotificationPreferencesApiNotificationsCopyWith<$Res> {
  _$NotificationPreferencesApiNotificationsCopyWithImpl(this._self, this._then);

  final NotificationPreferencesApiNotifications _self;
  final $Res Function(NotificationPreferencesApiNotifications) _then;

/// Create a copy of NotificationPreferencesApiNotifications
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? aiInteraction = null,Object? connectionStatus = null,Object? systemUpdate = null,Object? agentRequested = null,Object? agentUrgent = null,Object? inboxThreshold = null,}) {
  return _then(NotificationPreferencesApiNotifications(
aiInteraction: null == aiInteraction ? _self.aiInteraction : aiInteraction // ignore: cast_nullable_to_non_nullable
as bool,connectionStatus: null == connectionStatus ? _self.connectionStatus : connectionStatus // ignore: cast_nullable_to_non_nullable
as bool,systemUpdate: null == systemUpdate ? _self.systemUpdate : systemUpdate // ignore: cast_nullable_to_non_nullable
as bool,agentRequested: null == agentRequested ? _self.agentRequested : agentRequested // ignore: cast_nullable_to_non_nullable
as bool,agentUrgent: null == agentUrgent ? _self.agentUrgent : agentUrgent // ignore: cast_nullable_to_non_nullable
as bool,inboxThreshold: null == inboxThreshold ? _self.inboxThreshold : inboxThreshold // ignore: cast_nullable_to_non_nullable
as NotificationInboxThreshold,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _NotificationPreferencesApiNotifications implements NotificationPreferencesApiNotifications {
  const _NotificationPreferencesApiNotifications({required this.aiInteraction, required this.connectionStatus, required this.systemUpdate, required this.agentRequested, required this.agentUrgent, @JsonKey(unknownEnumValue: NotificationInboxThreshold.unknown) required this.inboxThreshold});
  factory _NotificationPreferencesApiNotifications.fromJson(Map<String, dynamic> json) => _$NotificationPreferencesApiNotificationsFromJson(json);

@override final  bool aiInteraction;
@override final  bool connectionStatus;
@override final  bool systemUpdate;
@override final  bool agentRequested;
@override final  bool agentUrgent;
@override@JsonKey(unknownEnumValue: NotificationInboxThreshold.unknown) final  NotificationInboxThreshold inboxThreshold;

/// Create a copy of NotificationPreferencesApiNotifications
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NotificationPreferencesApiNotificationsCopyWith<_NotificationPreferencesApiNotifications> get copyWith => __$NotificationPreferencesApiNotificationsCopyWithImpl<_NotificationPreferencesApiNotifications>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _NotificationPreferencesApiNotifications&&(identical(other.aiInteraction, aiInteraction) || other.aiInteraction == aiInteraction)&&(identical(other.connectionStatus, connectionStatus) || other.connectionStatus == connectionStatus)&&(identical(other.systemUpdate, systemUpdate) || other.systemUpdate == systemUpdate)&&(identical(other.agentRequested, agentRequested) || other.agentRequested == agentRequested)&&(identical(other.agentUrgent, agentUrgent) || other.agentUrgent == agentUrgent)&&(identical(other.inboxThreshold, inboxThreshold) || other.inboxThreshold == inboxThreshold));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,aiInteraction,connectionStatus,systemUpdate,agentRequested,agentUrgent,inboxThreshold);
}

@override
String toString() {
    return 'NotificationPreferencesApiNotifications(aiInteraction: $aiInteraction, connectionStatus: $connectionStatus, systemUpdate: $systemUpdate, agentRequested: $agentRequested, agentUrgent: $agentUrgent, inboxThreshold: $inboxThreshold)';
}


}

/// @nodoc
abstract mixin class _$NotificationPreferencesApiNotificationsCopyWith<$Res> implements $NotificationPreferencesApiNotificationsCopyWith<$Res> {
  factory _$NotificationPreferencesApiNotificationsCopyWith(_NotificationPreferencesApiNotifications value, $Res Function(_NotificationPreferencesApiNotifications) _then) = __$NotificationPreferencesApiNotificationsCopyWithImpl;
@override @useResult
$Res call({
 bool aiInteraction, bool connectionStatus, bool systemUpdate, bool agentRequested, bool agentUrgent,@JsonKey(unknownEnumValue: NotificationInboxThreshold.unknown) NotificationInboxThreshold inboxThreshold
});




}
/// @nodoc
class __$NotificationPreferencesApiNotificationsCopyWithImpl<$Res>
    implements _$NotificationPreferencesApiNotificationsCopyWith<$Res> {
  __$NotificationPreferencesApiNotificationsCopyWithImpl(this._self, this._then);

  final _NotificationPreferencesApiNotifications _self;
  final $Res Function(_NotificationPreferencesApiNotifications) _then;

/// Create a copy of NotificationPreferencesApiNotifications
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? aiInteraction = null,Object? connectionStatus = null,Object? systemUpdate = null,Object? agentRequested = null,Object? agentUrgent = null,Object? inboxThreshold = null,}) {
  return _then(_NotificationPreferencesApiNotifications(
aiInteraction: null == aiInteraction ? _self.aiInteraction : aiInteraction // ignore: cast_nullable_to_non_nullable
as bool,connectionStatus: null == connectionStatus ? _self.connectionStatus : connectionStatus // ignore: cast_nullable_to_non_nullable
as bool,systemUpdate: null == systemUpdate ? _self.systemUpdate : systemUpdate // ignore: cast_nullable_to_non_nullable
as bool,agentRequested: null == agentRequested ? _self.agentRequested : agentRequested // ignore: cast_nullable_to_non_nullable
as bool,agentUrgent: null == agentUrgent ? _self.agentUrgent : agentUrgent // ignore: cast_nullable_to_non_nullable
as bool,inboxThreshold: null == inboxThreshold ? _self.inboxThreshold : inboxThreshold // ignore: cast_nullable_to_non_nullable
as NotificationInboxThreshold,
  ));
}


}

/// @nodoc
mixin _$NotificationPreferencePatchApiRequest {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencePatchApiRequest);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NotificationPreferencePatchApiRequest()';
}


}

/// @nodoc
class $NotificationPreferencePatchApiRequestCopyWith<$Res>  {
$NotificationPreferencePatchApiRequestCopyWith(NotificationPreferencePatchApiRequest _, $Res Function(NotificationPreferencePatchApiRequest) __);
}



/// @nodoc


class NotificationPreferencePatchAiInteraction extends NotificationPreferencePatchApiRequest {
  const NotificationPreferencePatchAiInteraction({required this.enabled}): super._();
  

 final  bool enabled;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencePatchAiInteractionCopyWith<NotificationPreferencePatchAiInteraction> get copyWith => _$NotificationPreferencePatchAiInteractionCopyWithImpl<NotificationPreferencePatchAiInteraction>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencePatchAiInteraction&&(identical(other.enabled, enabled) || other.enabled == enabled));
}


@override
int get hashCode {
    return Object.hash(runtimeType,enabled);
}

@override
String toString() {
    return 'NotificationPreferencePatchApiRequest.aiInteraction(enabled: $enabled)';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencePatchAiInteractionCopyWith<$Res> implements $NotificationPreferencePatchApiRequestCopyWith<$Res> {
  factory $NotificationPreferencePatchAiInteractionCopyWith(NotificationPreferencePatchAiInteraction value, $Res Function(NotificationPreferencePatchAiInteraction) _then) = _$NotificationPreferencePatchAiInteractionCopyWithImpl;
@useResult
$Res call({
 bool enabled
});




}
/// @nodoc
class _$NotificationPreferencePatchAiInteractionCopyWithImpl<$Res>
    implements $NotificationPreferencePatchAiInteractionCopyWith<$Res> {
  _$NotificationPreferencePatchAiInteractionCopyWithImpl(this._self, this._then);

  final NotificationPreferencePatchAiInteraction _self;
  final $Res Function(NotificationPreferencePatchAiInteraction) _then;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? enabled = null,}) {
  return _then(NotificationPreferencePatchAiInteraction(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class NotificationPreferencePatchConnectionStatus extends NotificationPreferencePatchApiRequest {
  const NotificationPreferencePatchConnectionStatus({required this.enabled}): super._();
  

 final  bool enabled;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencePatchConnectionStatusCopyWith<NotificationPreferencePatchConnectionStatus> get copyWith => _$NotificationPreferencePatchConnectionStatusCopyWithImpl<NotificationPreferencePatchConnectionStatus>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencePatchConnectionStatus&&(identical(other.enabled, enabled) || other.enabled == enabled));
}


@override
int get hashCode {
    return Object.hash(runtimeType,enabled);
}

@override
String toString() {
    return 'NotificationPreferencePatchApiRequest.connectionStatus(enabled: $enabled)';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencePatchConnectionStatusCopyWith<$Res> implements $NotificationPreferencePatchApiRequestCopyWith<$Res> {
  factory $NotificationPreferencePatchConnectionStatusCopyWith(NotificationPreferencePatchConnectionStatus value, $Res Function(NotificationPreferencePatchConnectionStatus) _then) = _$NotificationPreferencePatchConnectionStatusCopyWithImpl;
@useResult
$Res call({
 bool enabled
});




}
/// @nodoc
class _$NotificationPreferencePatchConnectionStatusCopyWithImpl<$Res>
    implements $NotificationPreferencePatchConnectionStatusCopyWith<$Res> {
  _$NotificationPreferencePatchConnectionStatusCopyWithImpl(this._self, this._then);

  final NotificationPreferencePatchConnectionStatus _self;
  final $Res Function(NotificationPreferencePatchConnectionStatus) _then;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? enabled = null,}) {
  return _then(NotificationPreferencePatchConnectionStatus(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class NotificationPreferencePatchSystemUpdate extends NotificationPreferencePatchApiRequest {
  const NotificationPreferencePatchSystemUpdate({required this.enabled}): super._();
  

 final  bool enabled;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencePatchSystemUpdateCopyWith<NotificationPreferencePatchSystemUpdate> get copyWith => _$NotificationPreferencePatchSystemUpdateCopyWithImpl<NotificationPreferencePatchSystemUpdate>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencePatchSystemUpdate&&(identical(other.enabled, enabled) || other.enabled == enabled));
}


@override
int get hashCode {
    return Object.hash(runtimeType,enabled);
}

@override
String toString() {
    return 'NotificationPreferencePatchApiRequest.systemUpdate(enabled: $enabled)';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencePatchSystemUpdateCopyWith<$Res> implements $NotificationPreferencePatchApiRequestCopyWith<$Res> {
  factory $NotificationPreferencePatchSystemUpdateCopyWith(NotificationPreferencePatchSystemUpdate value, $Res Function(NotificationPreferencePatchSystemUpdate) _then) = _$NotificationPreferencePatchSystemUpdateCopyWithImpl;
@useResult
$Res call({
 bool enabled
});




}
/// @nodoc
class _$NotificationPreferencePatchSystemUpdateCopyWithImpl<$Res>
    implements $NotificationPreferencePatchSystemUpdateCopyWith<$Res> {
  _$NotificationPreferencePatchSystemUpdateCopyWithImpl(this._self, this._then);

  final NotificationPreferencePatchSystemUpdate _self;
  final $Res Function(NotificationPreferencePatchSystemUpdate) _then;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? enabled = null,}) {
  return _then(NotificationPreferencePatchSystemUpdate(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class NotificationPreferencePatchAgentRequested extends NotificationPreferencePatchApiRequest {
  const NotificationPreferencePatchAgentRequested({required this.enabled}): super._();
  

 final  bool enabled;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencePatchAgentRequestedCopyWith<NotificationPreferencePatchAgentRequested> get copyWith => _$NotificationPreferencePatchAgentRequestedCopyWithImpl<NotificationPreferencePatchAgentRequested>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencePatchAgentRequested&&(identical(other.enabled, enabled) || other.enabled == enabled));
}


@override
int get hashCode {
    return Object.hash(runtimeType,enabled);
}

@override
String toString() {
    return 'NotificationPreferencePatchApiRequest.agentRequested(enabled: $enabled)';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencePatchAgentRequestedCopyWith<$Res> implements $NotificationPreferencePatchApiRequestCopyWith<$Res> {
  factory $NotificationPreferencePatchAgentRequestedCopyWith(NotificationPreferencePatchAgentRequested value, $Res Function(NotificationPreferencePatchAgentRequested) _then) = _$NotificationPreferencePatchAgentRequestedCopyWithImpl;
@useResult
$Res call({
 bool enabled
});




}
/// @nodoc
class _$NotificationPreferencePatchAgentRequestedCopyWithImpl<$Res>
    implements $NotificationPreferencePatchAgentRequestedCopyWith<$Res> {
  _$NotificationPreferencePatchAgentRequestedCopyWithImpl(this._self, this._then);

  final NotificationPreferencePatchAgentRequested _self;
  final $Res Function(NotificationPreferencePatchAgentRequested) _then;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? enabled = null,}) {
  return _then(NotificationPreferencePatchAgentRequested(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class NotificationPreferencePatchAgentUrgent extends NotificationPreferencePatchApiRequest {
  const NotificationPreferencePatchAgentUrgent({required this.enabled}): super._();
  

 final  bool enabled;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencePatchAgentUrgentCopyWith<NotificationPreferencePatchAgentUrgent> get copyWith => _$NotificationPreferencePatchAgentUrgentCopyWithImpl<NotificationPreferencePatchAgentUrgent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencePatchAgentUrgent&&(identical(other.enabled, enabled) || other.enabled == enabled));
}


@override
int get hashCode {
    return Object.hash(runtimeType,enabled);
}

@override
String toString() {
    return 'NotificationPreferencePatchApiRequest.agentUrgent(enabled: $enabled)';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencePatchAgentUrgentCopyWith<$Res> implements $NotificationPreferencePatchApiRequestCopyWith<$Res> {
  factory $NotificationPreferencePatchAgentUrgentCopyWith(NotificationPreferencePatchAgentUrgent value, $Res Function(NotificationPreferencePatchAgentUrgent) _then) = _$NotificationPreferencePatchAgentUrgentCopyWithImpl;
@useResult
$Res call({
 bool enabled
});




}
/// @nodoc
class _$NotificationPreferencePatchAgentUrgentCopyWithImpl<$Res>
    implements $NotificationPreferencePatchAgentUrgentCopyWith<$Res> {
  _$NotificationPreferencePatchAgentUrgentCopyWithImpl(this._self, this._then);

  final NotificationPreferencePatchAgentUrgent _self;
  final $Res Function(NotificationPreferencePatchAgentUrgent) _then;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? enabled = null,}) {
  return _then(NotificationPreferencePatchAgentUrgent(
enabled: null == enabled ? _self.enabled : enabled // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class NotificationPreferencePatchInboxThreshold extends NotificationPreferencePatchApiRequest {
  const NotificationPreferencePatchInboxThreshold({required this.threshold}): super._();
  

 final  NotificationInboxThreshold threshold;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationPreferencePatchInboxThresholdCopyWith<NotificationPreferencePatchInboxThreshold> get copyWith => _$NotificationPreferencePatchInboxThresholdCopyWithImpl<NotificationPreferencePatchInboxThreshold>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationPreferencePatchInboxThreshold&&(identical(other.threshold, threshold) || other.threshold == threshold));
}


@override
int get hashCode {
    return Object.hash(runtimeType,threshold);
}

@override
String toString() {
    return 'NotificationPreferencePatchApiRequest.inboxThreshold(threshold: $threshold)';
}


}

/// @nodoc
abstract mixin class $NotificationPreferencePatchInboxThresholdCopyWith<$Res> implements $NotificationPreferencePatchApiRequestCopyWith<$Res> {
  factory $NotificationPreferencePatchInboxThresholdCopyWith(NotificationPreferencePatchInboxThreshold value, $Res Function(NotificationPreferencePatchInboxThreshold) _then) = _$NotificationPreferencePatchInboxThresholdCopyWithImpl;
@useResult
$Res call({
 NotificationInboxThreshold threshold
});




}
/// @nodoc
class _$NotificationPreferencePatchInboxThresholdCopyWithImpl<$Res>
    implements $NotificationPreferencePatchInboxThresholdCopyWith<$Res> {
  _$NotificationPreferencePatchInboxThresholdCopyWithImpl(this._self, this._then);

  final NotificationPreferencePatchInboxThreshold _self;
  final $Res Function(NotificationPreferencePatchInboxThreshold) _then;

/// Create a copy of NotificationPreferencePatchApiRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? threshold = null,}) {
  return _then(NotificationPreferencePatchInboxThreshold(
threshold: null == threshold ? _self.threshold : threshold // ignore: cast_nullable_to_non_nullable
as NotificationInboxThreshold,
  ));
}


}

// dart format on
