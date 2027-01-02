// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_open_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$NotificationOpenTarget {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationOpenTarget);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NotificationOpenTarget()';
}


}

/// @nodoc
class $NotificationOpenTargetCopyWith<$Res>  {
$NotificationOpenTargetCopyWith(NotificationOpenTarget _, $Res Function(NotificationOpenTarget) __);
}



/// @nodoc


class NotificationOpenSession implements NotificationOpenTarget {
  const NotificationOpenSession({required this.projectId, required this.sessionId, required this.sessionTitle});
  

 final  String projectId;
 final  String sessionId;
 final  String? sessionTitle;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationOpenSessionCopyWith<NotificationOpenSession> get copyWith => _$NotificationOpenSessionCopyWithImpl<NotificationOpenSession>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationOpenSession&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sessionTitle, sessionTitle) || other.sessionTitle == sessionTitle));
}


@override
int get hashCode {
    return Object.hash(runtimeType,projectId,sessionId,sessionTitle);
}

@override
String toString() {
    return 'NotificationOpenTarget.session(projectId: $projectId, sessionId: $sessionId, sessionTitle: $sessionTitle)';
}


}

/// @nodoc
abstract mixin class $NotificationOpenSessionCopyWith<$Res> implements $NotificationOpenTargetCopyWith<$Res> {
  factory $NotificationOpenSessionCopyWith(NotificationOpenSession value, $Res Function(NotificationOpenSession) _then) = _$NotificationOpenSessionCopyWithImpl;
@useResult
$Res call({
 String projectId, String sessionId, String? sessionTitle
});




}
/// @nodoc
class _$NotificationOpenSessionCopyWithImpl<$Res>
    implements $NotificationOpenSessionCopyWith<$Res> {
  _$NotificationOpenSessionCopyWithImpl(this._self, this._then);

  final NotificationOpenSession _self;
  final $Res Function(NotificationOpenSession) _then;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? projectId = null,Object? sessionId = null,Object? sessionTitle = freezed,}) {
  return _then(NotificationOpenSession(
projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionTitle: freezed == sessionTitle ? _self.sessionTitle : sessionTitle // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class NotificationOpenAgent implements NotificationOpenTarget {
  const NotificationOpenAgent({required this.agentId});
  

 final  String agentId;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationOpenAgentCopyWith<NotificationOpenAgent> get copyWith => _$NotificationOpenAgentCopyWithImpl<NotificationOpenAgent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationOpenAgent&&(identical(other.agentId, agentId) || other.agentId == agentId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agentId);
}

@override
String toString() {
    return 'NotificationOpenTarget.agent(agentId: $agentId)';
}


}

/// @nodoc
abstract mixin class $NotificationOpenAgentCopyWith<$Res> implements $NotificationOpenTargetCopyWith<$Res> {
  factory $NotificationOpenAgentCopyWith(NotificationOpenAgent value, $Res Function(NotificationOpenAgent) _then) = _$NotificationOpenAgentCopyWithImpl;
@useResult
$Res call({
 String agentId
});




}
/// @nodoc
class _$NotificationOpenAgentCopyWithImpl<$Res>
    implements $NotificationOpenAgentCopyWith<$Res> {
  _$NotificationOpenAgentCopyWithImpl(this._self, this._then);

  final NotificationOpenAgent _self;
  final $Res Function(NotificationOpenAgent) _then;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,}) {
  return _then(NotificationOpenAgent(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class NotificationOpenInboxItem implements NotificationOpenTarget {
  const NotificationOpenInboxItem({required this.kind, required this.itemId, required this.profileId});
  

 final  SesoriInboxItemKind kind;
 final  String itemId;
 final  String profileId;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationOpenInboxItemCopyWith<NotificationOpenInboxItem> get copyWith => _$NotificationOpenInboxItemCopyWithImpl<NotificationOpenInboxItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationOpenInboxItem&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.profileId, profileId) || other.profileId == profileId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,kind,itemId,profileId);
}

@override
String toString() {
    return 'NotificationOpenTarget.inboxItem(kind: $kind, itemId: $itemId, profileId: $profileId)';
}


}

/// @nodoc
abstract mixin class $NotificationOpenInboxItemCopyWith<$Res> implements $NotificationOpenTargetCopyWith<$Res> {
  factory $NotificationOpenInboxItemCopyWith(NotificationOpenInboxItem value, $Res Function(NotificationOpenInboxItem) _then) = _$NotificationOpenInboxItemCopyWithImpl;
@useResult
$Res call({
 SesoriInboxItemKind kind, String itemId, String profileId
});




}
/// @nodoc
class _$NotificationOpenInboxItemCopyWithImpl<$Res>
    implements $NotificationOpenInboxItemCopyWith<$Res> {
  _$NotificationOpenInboxItemCopyWithImpl(this._self, this._then);

  final NotificationOpenInboxItem _self;
  final $Res Function(NotificationOpenInboxItem) _then;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? itemId = null,Object? profileId = null,}) {
  return _then(NotificationOpenInboxItem(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SesoriInboxItemKind,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,profileId: null == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class NotificationOpenInbox implements NotificationOpenTarget {
  const NotificationOpenInbox({required this.profileId});
  

 final  String? profileId;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NotificationOpenInboxCopyWith<NotificationOpenInbox> get copyWith => _$NotificationOpenInboxCopyWithImpl<NotificationOpenInbox>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationOpenInbox&&(identical(other.profileId, profileId) || other.profileId == profileId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profileId);
}

@override
String toString() {
    return 'NotificationOpenTarget.inbox(profileId: $profileId)';
}


}

/// @nodoc
abstract mixin class $NotificationOpenInboxCopyWith<$Res> implements $NotificationOpenTargetCopyWith<$Res> {
  factory $NotificationOpenInboxCopyWith(NotificationOpenInbox value, $Res Function(NotificationOpenInbox) _then) = _$NotificationOpenInboxCopyWithImpl;
@useResult
$Res call({
 String? profileId
});




}
/// @nodoc
class _$NotificationOpenInboxCopyWithImpl<$Res>
    implements $NotificationOpenInboxCopyWith<$Res> {
  _$NotificationOpenInboxCopyWithImpl(this._self, this._then);

  final NotificationOpenInbox _self;
  final $Res Function(NotificationOpenInbox) _then;

/// Create a copy of NotificationOpenTarget
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profileId = freezed,}) {
  return _then(NotificationOpenInbox(
profileId: freezed == profileId ? _self.profileId : profileId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class NotificationOpenHome implements NotificationOpenTarget {
  const NotificationOpenHome();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is NotificationOpenHome);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'NotificationOpenTarget.home()';
}


}




// dart format on
