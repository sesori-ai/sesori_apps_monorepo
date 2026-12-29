// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_launch.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionLaunch {

 String get launchId; String get projectId; String get pluginId; String? get bridgeId; DateTime get startedAt; Set<String> get followUpIds; List<LaunchFollowUp> get followUps;
/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionLaunchCopyWith<SessionLaunch> get copyWith => _$SessionLaunchCopyWithImpl<SessionLaunch>(this as SessionLaunch, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionLaunch;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionLaunch&&(identical(other.launchId, _this.launchId) || other.launchId == _this.launchId)&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.bridgeId, _this.bridgeId) || other.bridgeId == _this.bridgeId)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&const DeepCollectionEquality().equals(other.followUpIds, _this.followUpIds)&&const DeepCollectionEquality().equals(other.followUps, _this.followUps));
}


@override
int get hashCode {
  final _this = this as SessionLaunch;
  return Object.hash(runtimeType,_this.launchId,_this.projectId,_this.pluginId,_this.bridgeId,_this.startedAt,const DeepCollectionEquality().hash(_this.followUpIds),const DeepCollectionEquality().hash(_this.followUps));
}

@override
String toString() {
  final _this = this as SessionLaunch;
  return 'SessionLaunch(launchId: ${_this.launchId}, projectId: ${_this.projectId}, pluginId: ${_this.pluginId}, bridgeId: ${_this.bridgeId}, startedAt: ${_this.startedAt}, followUpIds: ${_this.followUpIds}, followUps: ${_this.followUps})';
}


}

/// @nodoc
abstract mixin class $SessionLaunchCopyWith<$Res>  {
  factory $SessionLaunchCopyWith(SessionLaunch value, $Res Function(SessionLaunch) _then) = _$SessionLaunchCopyWithImpl;
@useResult
$Res call({
 String launchId, String projectId, String pluginId, String? bridgeId, DateTime startedAt, Set<String> followUpIds, List<LaunchFollowUp> followUps
});




}
/// @nodoc
class _$SessionLaunchCopyWithImpl<$Res>
    implements $SessionLaunchCopyWith<$Res> {
  _$SessionLaunchCopyWithImpl(this._self, this._then);

  final SessionLaunch _self;
  final $Res Function(SessionLaunch) _then;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? launchId = null,Object? projectId = null,Object? pluginId = null,Object? bridgeId = freezed,Object? startedAt = null,Object? followUpIds = null,Object? followUps = null,}) {
  return _then(_self.copyWith(
launchId: null == launchId ? _self.launchId : launchId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,followUpIds: null == followUpIds ? _self.followUpIds : followUpIds // ignore: cast_nullable_to_non_nullable
as Set<String>,followUps: null == followUps ? _self.followUps : followUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,
  ));
}

}



/// @nodoc


class PendingSessionLaunch implements SessionLaunch {
  const PendingSessionLaunch({required this.launchId, required this.projectId, required this.pluginId, required this.bridgeId, required this.startedAt, required  Set<String> followUpIds, required  List<LaunchFollowUp> followUps, required this.title, required this.projectName, required this.submission}): _followUpIds = followUpIds,_followUps = followUps;
  

@override final  String launchId;
@override final  String projectId;
@override final  String pluginId;
@override final  String? bridgeId;
@override final  DateTime startedAt;
 final  Set<String> _followUpIds;
@override Set<String> get followUpIds {
  if (_followUpIds is EqualUnmodifiableSetView) return _followUpIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_followUpIds);
}

 final  List<LaunchFollowUp> _followUps;
@override List<LaunchFollowUp> get followUps {
  if (_followUps is EqualUnmodifiableListView) return _followUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_followUps);
}

 final  String? title;
 final  String? projectName;
 final  NewSessionSubmissionSnapshot submission;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PendingSessionLaunchCopyWith<PendingSessionLaunch> get copyWith => _$PendingSessionLaunchCopyWithImpl<PendingSessionLaunch>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PendingSessionLaunch&&(identical(other.launchId, launchId) || other.launchId == launchId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&const DeepCollectionEquality().equals(other.followUpIds, _followUpIds)&&const DeepCollectionEquality().equals(other.followUps, _followUps)&&(identical(other.title, title) || other.title == title)&&(identical(other.projectName, projectName) || other.projectName == projectName)&&(identical(other.submission, submission) || other.submission == submission));
}


@override
int get hashCode {
    return Object.hash(runtimeType,launchId,projectId,pluginId,bridgeId,startedAt,const DeepCollectionEquality().hash(_followUpIds),const DeepCollectionEquality().hash(_followUps),title,projectName,submission);
}

@override
String toString() {
    return 'SessionLaunch.pending(launchId: $launchId, projectId: $projectId, pluginId: $pluginId, bridgeId: $bridgeId, startedAt: $startedAt, followUpIds: $followUpIds, followUps: $followUps, title: $title, projectName: $projectName, submission: $submission)';
}


}

/// @nodoc
abstract mixin class $PendingSessionLaunchCopyWith<$Res> implements $SessionLaunchCopyWith<$Res> {
  factory $PendingSessionLaunchCopyWith(PendingSessionLaunch value, $Res Function(PendingSessionLaunch) _then) = _$PendingSessionLaunchCopyWithImpl;
@override @useResult
$Res call({
 String launchId, String projectId, String pluginId, String? bridgeId, DateTime startedAt, Set<String> followUpIds, List<LaunchFollowUp> followUps, String? title, String? projectName, NewSessionSubmissionSnapshot submission
});


$NewSessionSubmissionSnapshotCopyWith<$Res> get submission;

}
/// @nodoc
class _$PendingSessionLaunchCopyWithImpl<$Res>
    implements $PendingSessionLaunchCopyWith<$Res> {
  _$PendingSessionLaunchCopyWithImpl(this._self, this._then);

  final PendingSessionLaunch _self;
  final $Res Function(PendingSessionLaunch) _then;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? launchId = null,Object? projectId = null,Object? pluginId = null,Object? bridgeId = freezed,Object? startedAt = null,Object? followUpIds = null,Object? followUps = null,Object? title = freezed,Object? projectName = freezed,Object? submission = null,}) {
  return _then(PendingSessionLaunch(
launchId: null == launchId ? _self.launchId : launchId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,followUpIds: null == followUpIds ? _self._followUpIds : followUpIds // ignore: cast_nullable_to_non_nullable
as Set<String>,followUps: null == followUps ? _self._followUps : followUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,projectName: freezed == projectName ? _self.projectName : projectName // ignore: cast_nullable_to_non_nullable
as String?,submission: null == submission ? _self.submission : submission // ignore: cast_nullable_to_non_nullable
as NewSessionSubmissionSnapshot,
  ));
}

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NewSessionSubmissionSnapshotCopyWith<$Res> get submission {
  
  return $NewSessionSubmissionSnapshotCopyWith<$Res>(_self.submission, (value) {
    return _then(_self.copyWith(submission: value));
  });
}
}

/// @nodoc


class ReleasedPendingSessionLaunch implements SessionLaunch {
  const ReleasedPendingSessionLaunch({required this.launchId, required this.projectId, required this.pluginId, required this.bridgeId, required this.startedAt, required  Set<String> followUpIds, required  List<LaunchFollowUp> followUps, required this.title, required this.projectName}): _followUpIds = followUpIds,_followUps = followUps;
  

@override final  String launchId;
@override final  String projectId;
@override final  String pluginId;
@override final  String? bridgeId;
@override final  DateTime startedAt;
 final  Set<String> _followUpIds;
@override Set<String> get followUpIds {
  if (_followUpIds is EqualUnmodifiableSetView) return _followUpIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_followUpIds);
}

 final  List<LaunchFollowUp> _followUps;
@override List<LaunchFollowUp> get followUps {
  if (_followUps is EqualUnmodifiableListView) return _followUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_followUps);
}

 final  String? title;
 final  String? projectName;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReleasedPendingSessionLaunchCopyWith<ReleasedPendingSessionLaunch> get copyWith => _$ReleasedPendingSessionLaunchCopyWithImpl<ReleasedPendingSessionLaunch>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReleasedPendingSessionLaunch&&(identical(other.launchId, launchId) || other.launchId == launchId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&const DeepCollectionEquality().equals(other.followUpIds, _followUpIds)&&const DeepCollectionEquality().equals(other.followUps, _followUps)&&(identical(other.title, title) || other.title == title)&&(identical(other.projectName, projectName) || other.projectName == projectName));
}


@override
int get hashCode {
    return Object.hash(runtimeType,launchId,projectId,pluginId,bridgeId,startedAt,const DeepCollectionEquality().hash(_followUpIds),const DeepCollectionEquality().hash(_followUps),title,projectName);
}

@override
String toString() {
    return 'SessionLaunch.pendingReleased(launchId: $launchId, projectId: $projectId, pluginId: $pluginId, bridgeId: $bridgeId, startedAt: $startedAt, followUpIds: $followUpIds, followUps: $followUps, title: $title, projectName: $projectName)';
}


}

/// @nodoc
abstract mixin class $ReleasedPendingSessionLaunchCopyWith<$Res> implements $SessionLaunchCopyWith<$Res> {
  factory $ReleasedPendingSessionLaunchCopyWith(ReleasedPendingSessionLaunch value, $Res Function(ReleasedPendingSessionLaunch) _then) = _$ReleasedPendingSessionLaunchCopyWithImpl;
@override @useResult
$Res call({
 String launchId, String projectId, String pluginId, String? bridgeId, DateTime startedAt, Set<String> followUpIds, List<LaunchFollowUp> followUps, String? title, String? projectName
});




}
/// @nodoc
class _$ReleasedPendingSessionLaunchCopyWithImpl<$Res>
    implements $ReleasedPendingSessionLaunchCopyWith<$Res> {
  _$ReleasedPendingSessionLaunchCopyWithImpl(this._self, this._then);

  final ReleasedPendingSessionLaunch _self;
  final $Res Function(ReleasedPendingSessionLaunch) _then;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? launchId = null,Object? projectId = null,Object? pluginId = null,Object? bridgeId = freezed,Object? startedAt = null,Object? followUpIds = null,Object? followUps = null,Object? title = freezed,Object? projectName = freezed,}) {
  return _then(ReleasedPendingSessionLaunch(
launchId: null == launchId ? _self.launchId : launchId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,followUpIds: null == followUpIds ? _self._followUpIds : followUpIds // ignore: cast_nullable_to_non_nullable
as Set<String>,followUps: null == followUps ? _self._followUps : followUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,projectName: freezed == projectName ? _self.projectName : projectName // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class CreatedSessionLaunch implements SessionLaunch {
  const CreatedSessionLaunch({required this.launchId, required this.projectId, required this.pluginId, required this.bridgeId, required this.startedAt, required  Set<String> followUpIds, required  List<LaunchFollowUp> followUps, required this.session, required this.submission, required this.composer}): _followUpIds = followUpIds,_followUps = followUps;
  

@override final  String launchId;
@override final  String projectId;
@override final  String pluginId;
@override final  String? bridgeId;
@override final  DateTime startedAt;
 final  Set<String> _followUpIds;
@override Set<String> get followUpIds {
  if (_followUpIds is EqualUnmodifiableSetView) return _followUpIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_followUpIds);
}

 final  List<LaunchFollowUp> _followUps;
@override List<LaunchFollowUp> get followUps {
  if (_followUps is EqualUnmodifiableListView) return _followUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_followUps);
}

 final  Session session;
 final  NewSessionSubmissionSnapshot submission;
/// Null until the composing route hands its composer over, which it does
/// as it learns the session exists.
 final  SessionLaunchComposer? composer;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreatedSessionLaunchCopyWith<CreatedSessionLaunch> get copyWith => _$CreatedSessionLaunchCopyWithImpl<CreatedSessionLaunch>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CreatedSessionLaunch&&(identical(other.launchId, launchId) || other.launchId == launchId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&const DeepCollectionEquality().equals(other.followUpIds, _followUpIds)&&const DeepCollectionEquality().equals(other.followUps, _followUps)&&(identical(other.session, session) || other.session == session)&&(identical(other.submission, submission) || other.submission == submission)&&(identical(other.composer, composer) || other.composer == composer));
}


@override
int get hashCode {
    return Object.hash(runtimeType,launchId,projectId,pluginId,bridgeId,startedAt,const DeepCollectionEquality().hash(_followUpIds),const DeepCollectionEquality().hash(_followUps),session,submission,composer);
}

@override
String toString() {
    return 'SessionLaunch.created(launchId: $launchId, projectId: $projectId, pluginId: $pluginId, bridgeId: $bridgeId, startedAt: $startedAt, followUpIds: $followUpIds, followUps: $followUps, session: $session, submission: $submission, composer: $composer)';
}


}

/// @nodoc
abstract mixin class $CreatedSessionLaunchCopyWith<$Res> implements $SessionLaunchCopyWith<$Res> {
  factory $CreatedSessionLaunchCopyWith(CreatedSessionLaunch value, $Res Function(CreatedSessionLaunch) _then) = _$CreatedSessionLaunchCopyWithImpl;
@override @useResult
$Res call({
 String launchId, String projectId, String pluginId, String? bridgeId, DateTime startedAt, Set<String> followUpIds, List<LaunchFollowUp> followUps, Session session, NewSessionSubmissionSnapshot submission, SessionLaunchComposer? composer
});


$SessionCopyWith<$Res> get session;$NewSessionSubmissionSnapshotCopyWith<$Res> get submission;

}
/// @nodoc
class _$CreatedSessionLaunchCopyWithImpl<$Res>
    implements $CreatedSessionLaunchCopyWith<$Res> {
  _$CreatedSessionLaunchCopyWithImpl(this._self, this._then);

  final CreatedSessionLaunch _self;
  final $Res Function(CreatedSessionLaunch) _then;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? launchId = null,Object? projectId = null,Object? pluginId = null,Object? bridgeId = freezed,Object? startedAt = null,Object? followUpIds = null,Object? followUps = null,Object? session = null,Object? submission = null,Object? composer = freezed,}) {
  return _then(CreatedSessionLaunch(
launchId: null == launchId ? _self.launchId : launchId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,followUpIds: null == followUpIds ? _self._followUpIds : followUpIds // ignore: cast_nullable_to_non_nullable
as Set<String>,followUps: null == followUps ? _self._followUps : followUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session,submission: null == submission ? _self.submission : submission // ignore: cast_nullable_to_non_nullable
as NewSessionSubmissionSnapshot,composer: freezed == composer ? _self.composer : composer // ignore: cast_nullable_to_non_nullable
as SessionLaunchComposer?,
  ));
}

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res> get session {
  
  return $SessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$NewSessionSubmissionSnapshotCopyWith<$Res> get submission {
  
  return $NewSessionSubmissionSnapshotCopyWith<$Res>(_self.submission, (value) {
    return _then(_self.copyWith(submission: value));
  });
}
}

/// @nodoc


class ReconcilingSessionLaunch implements SessionLaunch {
  const ReconcilingSessionLaunch({required this.launchId, required this.projectId, required this.pluginId, required this.bridgeId, required this.startedAt, required  Set<String> followUpIds, required  List<LaunchFollowUp> followUps, required this.session}): _followUpIds = followUpIds,_followUps = followUps;
  

@override final  String launchId;
@override final  String projectId;
@override final  String pluginId;
@override final  String? bridgeId;
@override final  DateTime startedAt;
 final  Set<String> _followUpIds;
@override Set<String> get followUpIds {
  if (_followUpIds is EqualUnmodifiableSetView) return _followUpIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_followUpIds);
}

 final  List<LaunchFollowUp> _followUps;
@override List<LaunchFollowUp> get followUps {
  if (_followUps is EqualUnmodifiableListView) return _followUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_followUps);
}

 final  Session session;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReconcilingSessionLaunchCopyWith<ReconcilingSessionLaunch> get copyWith => _$ReconcilingSessionLaunchCopyWithImpl<ReconcilingSessionLaunch>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ReconcilingSessionLaunch&&(identical(other.launchId, launchId) || other.launchId == launchId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.bridgeId, bridgeId) || other.bridgeId == bridgeId)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&const DeepCollectionEquality().equals(other.followUpIds, _followUpIds)&&const DeepCollectionEquality().equals(other.followUps, _followUps)&&(identical(other.session, session) || other.session == session));
}


@override
int get hashCode {
    return Object.hash(runtimeType,launchId,projectId,pluginId,bridgeId,startedAt,const DeepCollectionEquality().hash(_followUpIds),const DeepCollectionEquality().hash(_followUps),session);
}

@override
String toString() {
    return 'SessionLaunch.reconciling(launchId: $launchId, projectId: $projectId, pluginId: $pluginId, bridgeId: $bridgeId, startedAt: $startedAt, followUpIds: $followUpIds, followUps: $followUps, session: $session)';
}


}

/// @nodoc
abstract mixin class $ReconcilingSessionLaunchCopyWith<$Res> implements $SessionLaunchCopyWith<$Res> {
  factory $ReconcilingSessionLaunchCopyWith(ReconcilingSessionLaunch value, $Res Function(ReconcilingSessionLaunch) _then) = _$ReconcilingSessionLaunchCopyWithImpl;
@override @useResult
$Res call({
 String launchId, String projectId, String pluginId, String? bridgeId, DateTime startedAt, Set<String> followUpIds, List<LaunchFollowUp> followUps, Session session
});


$SessionCopyWith<$Res> get session;

}
/// @nodoc
class _$ReconcilingSessionLaunchCopyWithImpl<$Res>
    implements $ReconcilingSessionLaunchCopyWith<$Res> {
  _$ReconcilingSessionLaunchCopyWithImpl(this._self, this._then);

  final ReconcilingSessionLaunch _self;
  final $Res Function(ReconcilingSessionLaunch) _then;

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? launchId = null,Object? projectId = null,Object? pluginId = null,Object? bridgeId = freezed,Object? startedAt = null,Object? followUpIds = null,Object? followUps = null,Object? session = null,}) {
  return _then(ReconcilingSessionLaunch(
launchId: null == launchId ? _self.launchId : launchId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,bridgeId: freezed == bridgeId ? _self.bridgeId : bridgeId // ignore: cast_nullable_to_non_nullable
as String?,startedAt: null == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime,followUpIds: null == followUpIds ? _self._followUpIds : followUpIds // ignore: cast_nullable_to_non_nullable
as Set<String>,followUps: null == followUps ? _self._followUps : followUps // ignore: cast_nullable_to_non_nullable
as List<LaunchFollowUp>,session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session,
  ));
}

/// Create a copy of SessionLaunch
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res> get session {
  
  return $SessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}
}

// dart format on
