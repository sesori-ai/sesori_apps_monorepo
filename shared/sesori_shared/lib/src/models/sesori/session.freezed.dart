// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SessionListResponse {

 List<Session> get items;
/// Create a copy of SessionListResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionListResponseCopyWith<SessionListResponse> get copyWith => _$SessionListResponseCopyWithImpl<SessionListResponse>(this as SessionListResponse, _$identity);

  /// Serializes this SessionListResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionListResponse;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionListResponse&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionListResponse;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as SessionListResponse;
  return 'SessionListResponse(items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $SessionListResponseCopyWith<$Res>  {
  factory $SessionListResponseCopyWith(SessionListResponse value, $Res Function(SessionListResponse) _then) = _$SessionListResponseCopyWithImpl;
@useResult
$Res call({
 List<Session> items
});




}
/// @nodoc
class _$SessionListResponseCopyWithImpl<$Res>
    implements $SessionListResponseCopyWith<$Res> {
  _$SessionListResponseCopyWithImpl(this._self, this._then);

  final SessionListResponse _self;
  final $Res Function(SessionListResponse) _then;

/// Create a copy of SessionListResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,}) {
  return _then(SessionListResponse(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<Session>,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SessionListResponse implements SessionListResponse {
  const _SessionListResponse({required  List<Session> items}): _items = items;
  factory _SessionListResponse.fromJson(Map<String, dynamic> json) => _$SessionListResponseFromJson(json);

 final  List<Session> _items;
@override List<Session> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of SessionListResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionListResponseCopyWith<_SessionListResponse> get copyWith => __$SessionListResponseCopyWithImpl<_SessionListResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionListResponseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionListResponse&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'SessionListResponse(items: $items)';
}


}

/// @nodoc
abstract mixin class _$SessionListResponseCopyWith<$Res> implements $SessionListResponseCopyWith<$Res> {
  factory _$SessionListResponseCopyWith(_SessionListResponse value, $Res Function(_SessionListResponse) _then) = __$SessionListResponseCopyWithImpl;
@override @useResult
$Res call({
 List<Session> items
});




}
/// @nodoc
class __$SessionListResponseCopyWithImpl<$Res>
    implements _$SessionListResponseCopyWith<$Res> {
  __$SessionListResponseCopyWithImpl(this._self, this._then);

  final _SessionListResponse _self;
  final $Res Function(_SessionListResponse) _then;

/// Create a copy of SessionListResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,}) {
  return _then(_SessionListResponse(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<Session>,
  ));
}


}


/// @nodoc
mixin _$SessionListRequest {

 String get projectId; int? get start; int? get limit;
/// Create a copy of SessionListRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionListRequestCopyWith<SessionListRequest> get copyWith => _$SessionListRequestCopyWithImpl<SessionListRequest>(this as SessionListRequest, _$identity);

  /// Serializes this SessionListRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionListRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionListRequest&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.start, _this.start) || other.start == _this.start)&&(identical(other.limit, _this.limit) || other.limit == _this.limit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionListRequest;
  return Object.hash(runtimeType,_this.projectId,_this.start,_this.limit);
}

@override
String toString() {
  final _this = this as SessionListRequest;
  return 'SessionListRequest(projectId: ${_this.projectId}, start: ${_this.start}, limit: ${_this.limit})';
}


}

/// @nodoc
abstract mixin class $SessionListRequestCopyWith<$Res>  {
  factory $SessionListRequestCopyWith(SessionListRequest value, $Res Function(SessionListRequest) _then) = _$SessionListRequestCopyWithImpl;
@useResult
$Res call({
 String projectId, int? start, int? limit
});




}
/// @nodoc
class _$SessionListRequestCopyWithImpl<$Res>
    implements $SessionListRequestCopyWith<$Res> {
  _$SessionListRequestCopyWithImpl(this._self, this._then);

  final SessionListRequest _self;
  final $Res Function(SessionListRequest) _then;

/// Create a copy of SessionListRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? projectId = null,Object? start = freezed,Object? limit = freezed,}) {
  return _then(SessionListRequest(
projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,start: freezed == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as int?,limit: freezed == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SessionListRequest implements SessionListRequest {
  const _SessionListRequest({required this.projectId, required this.start, required this.limit});
  factory _SessionListRequest.fromJson(Map<String, dynamic> json) => _$SessionListRequestFromJson(json);

@override final  String projectId;
@override final  int? start;
@override final  int? limit;

/// Create a copy of SessionListRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionListRequestCopyWith<_SessionListRequest> get copyWith => __$SessionListRequestCopyWithImpl<_SessionListRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionListRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionListRequest&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.start, start) || other.start == start)&&(identical(other.limit, limit) || other.limit == limit));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,projectId,start,limit);
}

@override
String toString() {
    return 'SessionListRequest(projectId: $projectId, start: $start, limit: $limit)';
}


}

/// @nodoc
abstract mixin class _$SessionListRequestCopyWith<$Res> implements $SessionListRequestCopyWith<$Res> {
  factory _$SessionListRequestCopyWith(_SessionListRequest value, $Res Function(_SessionListRequest) _then) = __$SessionListRequestCopyWithImpl;
@override @useResult
$Res call({
 String projectId, int? start, int? limit
});




}
/// @nodoc
class __$SessionListRequestCopyWithImpl<$Res>
    implements _$SessionListRequestCopyWith<$Res> {
  __$SessionListRequestCopyWithImpl(this._self, this._then);

  final _SessionListRequest _self;
  final $Res Function(_SessionListRequest) _then;

/// Create a copy of SessionListRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? projectId = null,Object? start = freezed,Object? limit = freezed,}) {
  return _then(_SessionListRequest(
projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,start: freezed == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as int?,limit: freezed == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$Session {

 String get id; String get pluginId; String get projectID; String get directory; String? get parentID; String? get title; SessionTime? get time; SessionPromptDefaults? get promptDefaults; String? get branchName; bool get hasWorktree; bool get unseen; int? get lastUserActivityAt; SessionAutoContinuationView? get autoContinuation;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) SessionApprovalMode? get approvalOverride; int? get pinOrder; SessionScheduledTaskMark? get scheduledTask; SessionInterruption? get interruption; SessionForkOrigin? get forkedFrom; List<SessionWakeUp> get wakeUps; SessionArming get arming; List<SessionPullRequestWatch> get pullRequestWatches; String? get accountId;
/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionCopyWith<Session> get copyWith => _$SessionCopyWithImpl<Session>(this as Session, _$identity);

  /// Serializes this Session to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Session;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Session&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.projectID, _this.projectID) || other.projectID == _this.projectID)&&(identical(other.directory, _this.directory) || other.directory == _this.directory)&&(identical(other.parentID, _this.parentID) || other.parentID == _this.parentID)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.time, _this.time) || other.time == _this.time)&&(identical(other.promptDefaults, _this.promptDefaults) || other.promptDefaults == _this.promptDefaults)&&(identical(other.branchName, _this.branchName) || other.branchName == _this.branchName)&&(identical(other.hasWorktree, _this.hasWorktree) || other.hasWorktree == _this.hasWorktree)&&(identical(other.unseen, _this.unseen) || other.unseen == _this.unseen)&&(identical(other.lastUserActivityAt, _this.lastUserActivityAt) || other.lastUserActivityAt == _this.lastUserActivityAt)&&(identical(other.autoContinuation, _this.autoContinuation) || other.autoContinuation == _this.autoContinuation)&&(identical(other.approvalOverride, _this.approvalOverride) || other.approvalOverride == _this.approvalOverride)&&(identical(other.pinOrder, _this.pinOrder) || other.pinOrder == _this.pinOrder)&&(identical(other.scheduledTask, _this.scheduledTask) || other.scheduledTask == _this.scheduledTask)&&(identical(other.interruption, _this.interruption) || other.interruption == _this.interruption)&&(identical(other.forkedFrom, _this.forkedFrom) || other.forkedFrom == _this.forkedFrom)&&const DeepCollectionEquality().equals(other.wakeUps, _this.wakeUps)&&(identical(other.arming, _this.arming) || other.arming == _this.arming)&&const DeepCollectionEquality().equals(other.pullRequestWatches, _this.pullRequestWatches)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Session;
  return Object.hashAll([runtimeType,_this.id,_this.pluginId,_this.projectID,_this.directory,_this.parentID,_this.title,_this.time,_this.promptDefaults,_this.branchName,_this.hasWorktree,_this.unseen,_this.lastUserActivityAt,_this.autoContinuation,_this.approvalOverride,_this.pinOrder,_this.scheduledTask,_this.interruption,_this.forkedFrom,const DeepCollectionEquality().hash(_this.wakeUps),_this.arming,const DeepCollectionEquality().hash(_this.pullRequestWatches),_this.accountId]);
}

@override
String toString() {
  final _this = this as Session;
  return 'Session(id: ${_this.id}, pluginId: ${_this.pluginId}, projectID: ${_this.projectID}, directory: ${_this.directory}, parentID: ${_this.parentID}, title: ${_this.title}, time: ${_this.time}, promptDefaults: ${_this.promptDefaults}, branchName: ${_this.branchName}, hasWorktree: ${_this.hasWorktree}, unseen: ${_this.unseen}, lastUserActivityAt: ${_this.lastUserActivityAt}, autoContinuation: ${_this.autoContinuation}, approvalOverride: ${_this.approvalOverride}, pinOrder: ${_this.pinOrder}, scheduledTask: ${_this.scheduledTask}, interruption: ${_this.interruption}, forkedFrom: ${_this.forkedFrom}, wakeUps: ${_this.wakeUps}, arming: ${_this.arming}, pullRequestWatches: ${_this.pullRequestWatches}, accountId: ${_this.accountId})';
}


}

/// @nodoc
abstract mixin class $SessionCopyWith<$Res>  {
  factory $SessionCopyWith(Session value, $Res Function(Session) _then) = _$SessionCopyWithImpl;
@useResult
$Res call({
 String id, String pluginId, String projectID, String directory, String? parentID, String? title, SessionTime? time, SessionPromptDefaults? promptDefaults, String? branchName, bool hasWorktree, bool unseen, int? lastUserActivityAt, SessionAutoContinuationView? autoContinuation,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) SessionApprovalMode? approvalOverride, int? pinOrder, SessionScheduledTaskMark? scheduledTask, SessionInterruption? interruption, SessionForkOrigin? forkedFrom, List<SessionWakeUp> wakeUps, SessionArming arming, List<SessionPullRequestWatch> pullRequestWatches, String? accountId
});


$SessionTimeCopyWith<$Res>? get time;$SessionPromptDefaultsCopyWith<$Res>? get promptDefaults;$SessionScheduledTaskMarkCopyWith<$Res>? get scheduledTask;$SessionInterruptionCopyWith<$Res>? get interruption;$SessionForkOriginCopyWith<$Res>? get forkedFrom;$SessionArmingCopyWith<$Res> get arming;

}
/// @nodoc
class _$SessionCopyWithImpl<$Res>
    implements $SessionCopyWith<$Res> {
  _$SessionCopyWithImpl(this._self, this._then);

  final Session _self;
  final $Res Function(Session) _then;

/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? pluginId = null,Object? projectID = null,Object? directory = null,Object? parentID = freezed,Object? title = freezed,Object? time = freezed,Object? promptDefaults = freezed,Object? branchName = freezed,Object? hasWorktree = null,Object? unseen = null,Object? lastUserActivityAt = freezed,Object? autoContinuation = freezed,Object? approvalOverride = freezed,Object? pinOrder = freezed,Object? scheduledTask = freezed,Object? interruption = freezed,Object? forkedFrom = freezed,Object? wakeUps = null,Object? arming = null,Object? pullRequestWatches = null,Object? accountId = freezed,}) {
  return _then(Session(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,projectID: null == projectID ? _self.projectID : projectID // ignore: cast_nullable_to_non_nullable
as String,directory: null == directory ? _self.directory : directory // ignore: cast_nullable_to_non_nullable
as String,parentID: freezed == parentID ? _self.parentID : parentID // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,time: freezed == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as SessionTime?,promptDefaults: freezed == promptDefaults ? _self.promptDefaults : promptDefaults // ignore: cast_nullable_to_non_nullable
as SessionPromptDefaults?,branchName: freezed == branchName ? _self.branchName : branchName // ignore: cast_nullable_to_non_nullable
as String?,hasWorktree: null == hasWorktree ? _self.hasWorktree : hasWorktree // ignore: cast_nullable_to_non_nullable
as bool,unseen: null == unseen ? _self.unseen : unseen // ignore: cast_nullable_to_non_nullable
as bool,lastUserActivityAt: freezed == lastUserActivityAt ? _self.lastUserActivityAt : lastUserActivityAt // ignore: cast_nullable_to_non_nullable
as int?,autoContinuation: freezed == autoContinuation ? _self.autoContinuation : autoContinuation // ignore: cast_nullable_to_non_nullable
as SessionAutoContinuationView?,approvalOverride: freezed == approvalOverride ? _self.approvalOverride : approvalOverride // ignore: cast_nullable_to_non_nullable
as SessionApprovalMode?,pinOrder: freezed == pinOrder ? _self.pinOrder : pinOrder // ignore: cast_nullable_to_non_nullable
as int?,scheduledTask: freezed == scheduledTask ? _self.scheduledTask : scheduledTask // ignore: cast_nullable_to_non_nullable
as SessionScheduledTaskMark?,interruption: freezed == interruption ? _self.interruption : interruption // ignore: cast_nullable_to_non_nullable
as SessionInterruption?,forkedFrom: freezed == forkedFrom ? _self.forkedFrom : forkedFrom // ignore: cast_nullable_to_non_nullable
as SessionForkOrigin?,wakeUps: null == wakeUps ? _self.wakeUps : wakeUps // ignore: cast_nullable_to_non_nullable
as List<SessionWakeUp>,arming: null == arming ? _self.arming : arming // ignore: cast_nullable_to_non_nullable
as SessionArming,pullRequestWatches: null == pullRequestWatches ? _self.pullRequestWatches : pullRequestWatches // ignore: cast_nullable_to_non_nullable
as List<SessionPullRequestWatch>,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionTimeCopyWith<$Res>? get time {
    if (_self.time == null) {
    return null;
  }

  return $SessionTimeCopyWith<$Res>(_self.time!, (value) {
    return _then(_self.copyWith(time: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionPromptDefaultsCopyWith<$Res>? get promptDefaults {
    if (_self.promptDefaults == null) {
    return null;
  }

  return $SessionPromptDefaultsCopyWith<$Res>(_self.promptDefaults!, (value) {
    return _then(_self.copyWith(promptDefaults: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionScheduledTaskMarkCopyWith<$Res>? get scheduledTask {
    if (_self.scheduledTask == null) {
    return null;
  }

  return $SessionScheduledTaskMarkCopyWith<$Res>(_self.scheduledTask!, (value) {
    return _then(_self.copyWith(scheduledTask: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionInterruptionCopyWith<$Res>? get interruption {
    if (_self.interruption == null) {
    return null;
  }

  return $SessionInterruptionCopyWith<$Res>(_self.interruption!, (value) {
    return _then(_self.copyWith(interruption: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionForkOriginCopyWith<$Res>? get forkedFrom {
    if (_self.forkedFrom == null) {
    return null;
  }

  return $SessionForkOriginCopyWith<$Res>(_self.forkedFrom!, (value) {
    return _then(_self.copyWith(forkedFrom: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionArmingCopyWith<$Res> get arming {
  
  return $SessionArmingCopyWith<$Res>(_self.arming, (value) {
    return _then(_self.copyWith(arming: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _Session extends Session {
  const _Session({required this.id, this.pluginId = legacyMissingPluginId, required this.projectID, required this.directory, required this.parentID, required this.title, required this.time, required this.promptDefaults, required this.branchName, this.hasWorktree = false, this.unseen = false, required this.lastUserActivityAt, required this.autoContinuation, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) required this.approvalOverride, required this.pinOrder, required this.scheduledTask, required this.interruption, required this.forkedFrom,  List<SessionWakeUp> wakeUps = const <SessionWakeUp>[], this.arming = const SessionArming.unreported(),  List<SessionPullRequestWatch> pullRequestWatches = const <SessionPullRequestWatch>[], required this.accountId}): _wakeUps = wakeUps,_pullRequestWatches = pullRequestWatches,super._();
  factory _Session.fromJson(Map<String, dynamic> json) => _$SessionFromJson(json);

@override final  String id;
@override@JsonKey() final  String pluginId;
@override final  String projectID;
@override final  String directory;
@override final  String? parentID;
@override final  String? title;
@override final  SessionTime? time;
@override final  SessionPromptDefaults? promptDefaults;
@override final  String? branchName;
@override@JsonKey() final  bool hasWorktree;
@override@JsonKey() final  bool unseen;
@override final  int? lastUserActivityAt;
@override final  SessionAutoContinuationView? autoContinuation;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  SessionApprovalMode? approvalOverride;
@override final  int? pinOrder;
@override final  SessionScheduledTaskMark? scheduledTask;
@override final  SessionInterruption? interruption;
@override final  SessionForkOrigin? forkedFrom;
 final  List<SessionWakeUp> _wakeUps;
@override@JsonKey() List<SessionWakeUp> get wakeUps {
  if (_wakeUps is EqualUnmodifiableListView) return _wakeUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_wakeUps);
}

@override@JsonKey() final  SessionArming arming;
 final  List<SessionPullRequestWatch> _pullRequestWatches;
@override@JsonKey() List<SessionPullRequestWatch> get pullRequestWatches {
  if (_pullRequestWatches is EqualUnmodifiableListView) return _pullRequestWatches;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pullRequestWatches);
}

@override final  String? accountId;

/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionCopyWith<_Session> get copyWith => __$SessionCopyWithImpl<_Session>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Session&&(identical(other.id, id) || other.id == id)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.projectID, projectID) || other.projectID == projectID)&&(identical(other.directory, directory) || other.directory == directory)&&(identical(other.parentID, parentID) || other.parentID == parentID)&&(identical(other.title, title) || other.title == title)&&(identical(other.time, time) || other.time == time)&&(identical(other.promptDefaults, promptDefaults) || other.promptDefaults == promptDefaults)&&(identical(other.branchName, branchName) || other.branchName == branchName)&&(identical(other.hasWorktree, hasWorktree) || other.hasWorktree == hasWorktree)&&(identical(other.unseen, unseen) || other.unseen == unseen)&&(identical(other.lastUserActivityAt, lastUserActivityAt) || other.lastUserActivityAt == lastUserActivityAt)&&(identical(other.autoContinuation, autoContinuation) || other.autoContinuation == autoContinuation)&&(identical(other.approvalOverride, approvalOverride) || other.approvalOverride == approvalOverride)&&(identical(other.pinOrder, pinOrder) || other.pinOrder == pinOrder)&&(identical(other.scheduledTask, scheduledTask) || other.scheduledTask == scheduledTask)&&(identical(other.interruption, interruption) || other.interruption == interruption)&&(identical(other.forkedFrom, forkedFrom) || other.forkedFrom == forkedFrom)&&const DeepCollectionEquality().equals(other.wakeUps, _wakeUps)&&(identical(other.arming, arming) || other.arming == arming)&&const DeepCollectionEquality().equals(other.pullRequestWatches, _pullRequestWatches)&&(identical(other.accountId, accountId) || other.accountId == accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,pluginId,projectID,directory,parentID,title,time,promptDefaults,branchName,hasWorktree,unseen,lastUserActivityAt,autoContinuation,approvalOverride,pinOrder,scheduledTask,interruption,forkedFrom,const DeepCollectionEquality().hash(_wakeUps),arming,const DeepCollectionEquality().hash(_pullRequestWatches),accountId]);
}

@override
String toString() {
    return 'Session(id: $id, pluginId: $pluginId, projectID: $projectID, directory: $directory, parentID: $parentID, title: $title, time: $time, promptDefaults: $promptDefaults, branchName: $branchName, hasWorktree: $hasWorktree, unseen: $unseen, lastUserActivityAt: $lastUserActivityAt, autoContinuation: $autoContinuation, approvalOverride: $approvalOverride, pinOrder: $pinOrder, scheduledTask: $scheduledTask, interruption: $interruption, forkedFrom: $forkedFrom, wakeUps: $wakeUps, arming: $arming, pullRequestWatches: $pullRequestWatches, accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class _$SessionCopyWith<$Res> implements $SessionCopyWith<$Res> {
  factory _$SessionCopyWith(_Session value, $Res Function(_Session) _then) = __$SessionCopyWithImpl;
@override @useResult
$Res call({
 String id, String pluginId, String projectID, String directory, String? parentID, String? title, SessionTime? time, SessionPromptDefaults? promptDefaults, String? branchName, bool hasWorktree, bool unseen, int? lastUserActivityAt, SessionAutoContinuationView? autoContinuation,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) SessionApprovalMode? approvalOverride, int? pinOrder, SessionScheduledTaskMark? scheduledTask, SessionInterruption? interruption, SessionForkOrigin? forkedFrom, List<SessionWakeUp> wakeUps, SessionArming arming, List<SessionPullRequestWatch> pullRequestWatches, String? accountId
});


@override $SessionTimeCopyWith<$Res>? get time;@override $SessionPromptDefaultsCopyWith<$Res>? get promptDefaults;@override $SessionScheduledTaskMarkCopyWith<$Res>? get scheduledTask;@override $SessionInterruptionCopyWith<$Res>? get interruption;@override $SessionForkOriginCopyWith<$Res>? get forkedFrom;@override $SessionArmingCopyWith<$Res> get arming;

}
/// @nodoc
class __$SessionCopyWithImpl<$Res>
    implements _$SessionCopyWith<$Res> {
  __$SessionCopyWithImpl(this._self, this._then);

  final _Session _self;
  final $Res Function(_Session) _then;

/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? pluginId = null,Object? projectID = null,Object? directory = null,Object? parentID = freezed,Object? title = freezed,Object? time = freezed,Object? promptDefaults = freezed,Object? branchName = freezed,Object? hasWorktree = null,Object? unseen = null,Object? lastUserActivityAt = freezed,Object? autoContinuation = freezed,Object? approvalOverride = freezed,Object? pinOrder = freezed,Object? scheduledTask = freezed,Object? interruption = freezed,Object? forkedFrom = freezed,Object? wakeUps = null,Object? arming = null,Object? pullRequestWatches = null,Object? accountId = freezed,}) {
  return _then(_Session(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,projectID: null == projectID ? _self.projectID : projectID // ignore: cast_nullable_to_non_nullable
as String,directory: null == directory ? _self.directory : directory // ignore: cast_nullable_to_non_nullable
as String,parentID: freezed == parentID ? _self.parentID : parentID // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,time: freezed == time ? _self.time : time // ignore: cast_nullable_to_non_nullable
as SessionTime?,promptDefaults: freezed == promptDefaults ? _self.promptDefaults : promptDefaults // ignore: cast_nullable_to_non_nullable
as SessionPromptDefaults?,branchName: freezed == branchName ? _self.branchName : branchName // ignore: cast_nullable_to_non_nullable
as String?,hasWorktree: null == hasWorktree ? _self.hasWorktree : hasWorktree // ignore: cast_nullable_to_non_nullable
as bool,unseen: null == unseen ? _self.unseen : unseen // ignore: cast_nullable_to_non_nullable
as bool,lastUserActivityAt: freezed == lastUserActivityAt ? _self.lastUserActivityAt : lastUserActivityAt // ignore: cast_nullable_to_non_nullable
as int?,autoContinuation: freezed == autoContinuation ? _self.autoContinuation : autoContinuation // ignore: cast_nullable_to_non_nullable
as SessionAutoContinuationView?,approvalOverride: freezed == approvalOverride ? _self.approvalOverride : approvalOverride // ignore: cast_nullable_to_non_nullable
as SessionApprovalMode?,pinOrder: freezed == pinOrder ? _self.pinOrder : pinOrder // ignore: cast_nullable_to_non_nullable
as int?,scheduledTask: freezed == scheduledTask ? _self.scheduledTask : scheduledTask // ignore: cast_nullable_to_non_nullable
as SessionScheduledTaskMark?,interruption: freezed == interruption ? _self.interruption : interruption // ignore: cast_nullable_to_non_nullable
as SessionInterruption?,forkedFrom: freezed == forkedFrom ? _self.forkedFrom : forkedFrom // ignore: cast_nullable_to_non_nullable
as SessionForkOrigin?,wakeUps: null == wakeUps ? _self._wakeUps : wakeUps // ignore: cast_nullable_to_non_nullable
as List<SessionWakeUp>,arming: null == arming ? _self.arming : arming // ignore: cast_nullable_to_non_nullable
as SessionArming,pullRequestWatches: null == pullRequestWatches ? _self._pullRequestWatches : pullRequestWatches // ignore: cast_nullable_to_non_nullable
as List<SessionPullRequestWatch>,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionTimeCopyWith<$Res>? get time {
    if (_self.time == null) {
    return null;
  }

  return $SessionTimeCopyWith<$Res>(_self.time!, (value) {
    return _then(_self.copyWith(time: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionPromptDefaultsCopyWith<$Res>? get promptDefaults {
    if (_self.promptDefaults == null) {
    return null;
  }

  return $SessionPromptDefaultsCopyWith<$Res>(_self.promptDefaults!, (value) {
    return _then(_self.copyWith(promptDefaults: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionScheduledTaskMarkCopyWith<$Res>? get scheduledTask {
    if (_self.scheduledTask == null) {
    return null;
  }

  return $SessionScheduledTaskMarkCopyWith<$Res>(_self.scheduledTask!, (value) {
    return _then(_self.copyWith(scheduledTask: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionInterruptionCopyWith<$Res>? get interruption {
    if (_self.interruption == null) {
    return null;
  }

  return $SessionInterruptionCopyWith<$Res>(_self.interruption!, (value) {
    return _then(_self.copyWith(interruption: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionForkOriginCopyWith<$Res>? get forkedFrom {
    if (_self.forkedFrom == null) {
    return null;
  }

  return $SessionForkOriginCopyWith<$Res>(_self.forkedFrom!, (value) {
    return _then(_self.copyWith(forkedFrom: value));
  });
}/// Create a copy of Session
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionArmingCopyWith<$Res> get arming {
  
  return $SessionArmingCopyWith<$Res>(_self.arming, (value) {
    return _then(_self.copyWith(arming: value));
  });
}
}


/// @nodoc
mixin _$SessionForkOrigin {

/// The origin's id, or null once the origin was deleted.
 String? get sessionId;/// The origin's displayed title when the fork was made, or null when it
/// was untitled. A later rename of the origin is not reflected.
 String? get title;
/// Create a copy of SessionForkOrigin
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionForkOriginCopyWith<SessionForkOrigin> get copyWith => _$SessionForkOriginCopyWithImpl<SessionForkOrigin>(this as SessionForkOrigin, _$identity);

  /// Serializes this SessionForkOrigin to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionForkOrigin;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionForkOrigin&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.title, _this.title) || other.title == _this.title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionForkOrigin;
  return Object.hash(runtimeType,_this.sessionId,_this.title);
}

@override
String toString() {
  final _this = this as SessionForkOrigin;
  return 'SessionForkOrigin(sessionId: ${_this.sessionId}, title: ${_this.title})';
}


}

/// @nodoc
abstract mixin class $SessionForkOriginCopyWith<$Res>  {
  factory $SessionForkOriginCopyWith(SessionForkOrigin value, $Res Function(SessionForkOrigin) _then) = _$SessionForkOriginCopyWithImpl;
@useResult
$Res call({
 String? sessionId, String? title
});




}
/// @nodoc
class _$SessionForkOriginCopyWithImpl<$Res>
    implements $SessionForkOriginCopyWith<$Res> {
  _$SessionForkOriginCopyWithImpl(this._self, this._then);

  final SessionForkOrigin _self;
  final $Res Function(SessionForkOrigin) _then;

/// Create a copy of SessionForkOrigin
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = freezed,Object? title = freezed,}) {
  return _then(SessionForkOrigin(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SessionForkOrigin implements SessionForkOrigin {
  const _SessionForkOrigin({required this.sessionId, required this.title});
  factory _SessionForkOrigin.fromJson(Map<String, dynamic> json) => _$SessionForkOriginFromJson(json);

/// The origin's id, or null once the origin was deleted.
@override final  String? sessionId;
/// The origin's displayed title when the fork was made, or null when it
/// was untitled. A later rename of the origin is not reflected.
@override final  String? title;

/// Create a copy of SessionForkOrigin
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionForkOriginCopyWith<_SessionForkOrigin> get copyWith => __$SessionForkOriginCopyWithImpl<_SessionForkOrigin>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionForkOriginToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionForkOrigin&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.title, title) || other.title == title));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,title);
}

@override
String toString() {
    return 'SessionForkOrigin(sessionId: $sessionId, title: $title)';
}


}

/// @nodoc
abstract mixin class _$SessionForkOriginCopyWith<$Res> implements $SessionForkOriginCopyWith<$Res> {
  factory _$SessionForkOriginCopyWith(_SessionForkOrigin value, $Res Function(_SessionForkOrigin) _then) = __$SessionForkOriginCopyWithImpl;
@override @useResult
$Res call({
 String? sessionId, String? title
});




}
/// @nodoc
class __$SessionForkOriginCopyWithImpl<$Res>
    implements _$SessionForkOriginCopyWith<$Res> {
  __$SessionForkOriginCopyWithImpl(this._self, this._then);

  final _SessionForkOrigin _self;
  final $Res Function(_SessionForkOrigin) _then;

/// Create a copy of SessionForkOrigin
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = freezed,Object? title = freezed,}) {
  return _then(_SessionForkOrigin(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$SessionPromptDefaults {

 String? get agent; AgentModel? get model;/// Whether the session's turns run in the backend's fast mode.
 bool get fastMode;
/// Create a copy of SessionPromptDefaults
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionPromptDefaultsCopyWith<SessionPromptDefaults> get copyWith => _$SessionPromptDefaultsCopyWithImpl<SessionPromptDefaults>(this as SessionPromptDefaults, _$identity);

  /// Serializes this SessionPromptDefaults to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionPromptDefaults;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionPromptDefaults&&(identical(other.agent, _this.agent) || other.agent == _this.agent)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.fastMode, _this.fastMode) || other.fastMode == _this.fastMode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionPromptDefaults;
  return Object.hash(runtimeType,_this.agent,_this.model,_this.fastMode);
}

@override
String toString() {
  final _this = this as SessionPromptDefaults;
  return 'SessionPromptDefaults(agent: ${_this.agent}, model: ${_this.model}, fastMode: ${_this.fastMode})';
}


}

/// @nodoc
abstract mixin class $SessionPromptDefaultsCopyWith<$Res>  {
  factory $SessionPromptDefaultsCopyWith(SessionPromptDefaults value, $Res Function(SessionPromptDefaults) _then) = _$SessionPromptDefaultsCopyWithImpl;
@useResult
$Res call({
 String? agent, AgentModel? model, bool fastMode
});


$AgentModelCopyWith<$Res>? get model;

}
/// @nodoc
class _$SessionPromptDefaultsCopyWithImpl<$Res>
    implements $SessionPromptDefaultsCopyWith<$Res> {
  _$SessionPromptDefaultsCopyWithImpl(this._self, this._then);

  final SessionPromptDefaults _self;
  final $Res Function(SessionPromptDefaults) _then;

/// Create a copy of SessionPromptDefaults
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agent = freezed,Object? model = freezed,Object? fastMode = null,}) {
  return _then(SessionPromptDefaults(
agent: freezed == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,fastMode: null == fastMode ? _self.fastMode : fastMode // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}
/// Create a copy of SessionPromptDefaults
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get model {
    if (_self.model == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.model!, (value) {
    return _then(_self.copyWith(model: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SessionPromptDefaults implements SessionPromptDefaults {
  const _SessionPromptDefaults({required this.agent, required this.model, this.fastMode = false});
  factory _SessionPromptDefaults.fromJson(Map<String, dynamic> json) => _$SessionPromptDefaultsFromJson(json);

@override final  String? agent;
@override final  AgentModel? model;
/// Whether the session's turns run in the backend's fast mode.
@override@JsonKey() final  bool fastMode;

/// Create a copy of SessionPromptDefaults
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionPromptDefaultsCopyWith<_SessionPromptDefaults> get copyWith => __$SessionPromptDefaultsCopyWithImpl<_SessionPromptDefaults>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionPromptDefaultsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionPromptDefaults&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.model, model) || other.model == model)&&(identical(other.fastMode, fastMode) || other.fastMode == fastMode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agent,model,fastMode);
}

@override
String toString() {
    return 'SessionPromptDefaults(agent: $agent, model: $model, fastMode: $fastMode)';
}


}

/// @nodoc
abstract mixin class _$SessionPromptDefaultsCopyWith<$Res> implements $SessionPromptDefaultsCopyWith<$Res> {
  factory _$SessionPromptDefaultsCopyWith(_SessionPromptDefaults value, $Res Function(_SessionPromptDefaults) _then) = __$SessionPromptDefaultsCopyWithImpl;
@override @useResult
$Res call({
 String? agent, AgentModel? model, bool fastMode
});


@override $AgentModelCopyWith<$Res>? get model;

}
/// @nodoc
class __$SessionPromptDefaultsCopyWithImpl<$Res>
    implements _$SessionPromptDefaultsCopyWith<$Res> {
  __$SessionPromptDefaultsCopyWithImpl(this._self, this._then);

  final _SessionPromptDefaults _self;
  final $Res Function(_SessionPromptDefaults) _then;

/// Create a copy of SessionPromptDefaults
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agent = freezed,Object? model = freezed,Object? fastMode = null,}) {
  return _then(_SessionPromptDefaults(
agent: freezed == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,fastMode: null == fastMode ? _self.fastMode : fastMode // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of SessionPromptDefaults
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AgentModelCopyWith<$Res>? get model {
    if (_self.model == null) {
    return null;
  }

  return $AgentModelCopyWith<$Res>(_self.model!, (value) {
    return _then(_self.copyWith(model: value));
  });
}
}


/// @nodoc
mixin _$SessionTime {

 int get created; int get updated; int? get archived;
/// Create a copy of SessionTime
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionTimeCopyWith<SessionTime> get copyWith => _$SessionTimeCopyWithImpl<SessionTime>(this as SessionTime, _$identity);

  /// Serializes this SessionTime to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionTime;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionTime&&(identical(other.created, _this.created) || other.created == _this.created)&&(identical(other.updated, _this.updated) || other.updated == _this.updated)&&(identical(other.archived, _this.archived) || other.archived == _this.archived));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionTime;
  return Object.hash(runtimeType,_this.created,_this.updated,_this.archived);
}

@override
String toString() {
  final _this = this as SessionTime;
  return 'SessionTime(created: ${_this.created}, updated: ${_this.updated}, archived: ${_this.archived})';
}


}

/// @nodoc
abstract mixin class $SessionTimeCopyWith<$Res>  {
  factory $SessionTimeCopyWith(SessionTime value, $Res Function(SessionTime) _then) = _$SessionTimeCopyWithImpl;
@useResult
$Res call({
 int created, int updated, int? archived
});




}
/// @nodoc
class _$SessionTimeCopyWithImpl<$Res>
    implements $SessionTimeCopyWith<$Res> {
  _$SessionTimeCopyWithImpl(this._self, this._then);

  final SessionTime _self;
  final $Res Function(SessionTime) _then;

/// Create a copy of SessionTime
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? created = null,Object? updated = null,Object? archived = freezed,}) {
  return _then(SessionTime(
created: null == created ? _self.created : created // ignore: cast_nullable_to_non_nullable
as int,updated: null == updated ? _self.updated : updated // ignore: cast_nullable_to_non_nullable
as int,archived: freezed == archived ? _self.archived : archived // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SessionTime implements SessionTime {
  const _SessionTime({required this.created, required this.updated, required this.archived});
  factory _SessionTime.fromJson(Map<String, dynamic> json) => _$SessionTimeFromJson(json);

@override final  int created;
@override final  int updated;
@override final  int? archived;

/// Create a copy of SessionTime
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionTimeCopyWith<_SessionTime> get copyWith => __$SessionTimeCopyWithImpl<_SessionTime>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionTimeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionTime&&(identical(other.created, created) || other.created == created)&&(identical(other.updated, updated) || other.updated == updated)&&(identical(other.archived, archived) || other.archived == archived));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,created,updated,archived);
}

@override
String toString() {
    return 'SessionTime(created: $created, updated: $updated, archived: $archived)';
}


}

/// @nodoc
abstract mixin class _$SessionTimeCopyWith<$Res> implements $SessionTimeCopyWith<$Res> {
  factory _$SessionTimeCopyWith(_SessionTime value, $Res Function(_SessionTime) _then) = __$SessionTimeCopyWithImpl;
@override @useResult
$Res call({
 int created, int updated, int? archived
});




}
/// @nodoc
class __$SessionTimeCopyWithImpl<$Res>
    implements _$SessionTimeCopyWith<$Res> {
  __$SessionTimeCopyWithImpl(this._self, this._then);

  final _SessionTime _self;
  final $Res Function(_SessionTime) _then;

/// Create a copy of SessionTime
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? created = null,Object? updated = null,Object? archived = freezed,}) {
  return _then(_SessionTime(
created: null == created ? _self.created : created // ignore: cast_nullable_to_non_nullable
as int,updated: null == updated ? _self.updated : updated // ignore: cast_nullable_to_non_nullable
as int,archived: freezed == archived ? _self.archived : archived // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$SessionIdRequest {

 String get sessionId;
/// Create a copy of SessionIdRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionIdRequestCopyWith<SessionIdRequest> get copyWith => _$SessionIdRequestCopyWithImpl<SessionIdRequest>(this as SessionIdRequest, _$identity);

  /// Serializes this SessionIdRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionIdRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionIdRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionIdRequest;
  return Object.hash(runtimeType,_this.sessionId);
}

@override
String toString() {
  final _this = this as SessionIdRequest;
  return 'SessionIdRequest(sessionId: ${_this.sessionId})';
}


}

/// @nodoc
abstract mixin class $SessionIdRequestCopyWith<$Res>  {
  factory $SessionIdRequestCopyWith(SessionIdRequest value, $Res Function(SessionIdRequest) _then) = _$SessionIdRequestCopyWithImpl;
@useResult
$Res call({
 String sessionId
});




}
/// @nodoc
class _$SessionIdRequestCopyWithImpl<$Res>
    implements $SessionIdRequestCopyWith<$Res> {
  _$SessionIdRequestCopyWithImpl(this._self, this._then);

  final SessionIdRequest _self;
  final $Res Function(SessionIdRequest) _then;

/// Create a copy of SessionIdRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,}) {
  return _then(SessionIdRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SessionIdRequest implements SessionIdRequest {
  const _SessionIdRequest({required this.sessionId});
  factory _SessionIdRequest.fromJson(Map<String, dynamic> json) => _$SessionIdRequestFromJson(json);

@override final  String sessionId;

/// Create a copy of SessionIdRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionIdRequestCopyWith<_SessionIdRequest> get copyWith => __$SessionIdRequestCopyWithImpl<_SessionIdRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionIdRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionIdRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId);
}

@override
String toString() {
    return 'SessionIdRequest(sessionId: $sessionId)';
}


}

/// @nodoc
abstract mixin class _$SessionIdRequestCopyWith<$Res> implements $SessionIdRequestCopyWith<$Res> {
  factory _$SessionIdRequestCopyWith(_SessionIdRequest value, $Res Function(_SessionIdRequest) _then) = __$SessionIdRequestCopyWithImpl;
@override @useResult
$Res call({
 String sessionId
});




}
/// @nodoc
class __$SessionIdRequestCopyWithImpl<$Res>
    implements _$SessionIdRequestCopyWith<$Res> {
  __$SessionIdRequestCopyWithImpl(this._self, this._then);

  final _SessionIdRequest _self;
  final $Res Function(_SessionIdRequest) _then;

/// Create a copy of SessionIdRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,}) {
  return _then(_SessionIdRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SessionMessagesRequest {

 String get sessionId;/// Maximum messages to return, newest-first from [before]. Null means the
/// full transcript.
 int? get limit;/// Exclusive cursor: return messages ordered strictly before this one.
/// Null starts from the newest message.
 int? get before; MessageAttachmentDelivery get attachmentDelivery;/// Serve the transcript from the bridge's store alone, never fetching it
/// from the harness. The reply reports whether the store was behind the
/// harness through `awaitingHarnessSync`.
///
/// This is what a client asks for when it cannot afford to wake the
/// harness — because it is disabled, needs authentication, or is simply
/// slow right after a start.
 bool get storedOnly;/// Whether finished tools arrive with their output and error, or as
/// summaries whose detail the app fetches when a row expands.
 ToolOutputDelivery get toolOutputDelivery;/// The app refetches the open page when the bridge sends
/// `session.history-refreshed`, so a transcript that is behind its harness
/// can be served from the store at once while the bridge re-reads it.
 bool get backgroundRefresh;
/// Create a copy of SessionMessagesRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionMessagesRequestCopyWith<SessionMessagesRequest> get copyWith => _$SessionMessagesRequestCopyWithImpl<SessionMessagesRequest>(this as SessionMessagesRequest, _$identity);

  /// Serializes this SessionMessagesRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionMessagesRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionMessagesRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.limit, _this.limit) || other.limit == _this.limit)&&(identical(other.before, _this.before) || other.before == _this.before)&&(identical(other.attachmentDelivery, _this.attachmentDelivery) || other.attachmentDelivery == _this.attachmentDelivery)&&(identical(other.storedOnly, _this.storedOnly) || other.storedOnly == _this.storedOnly)&&(identical(other.toolOutputDelivery, _this.toolOutputDelivery) || other.toolOutputDelivery == _this.toolOutputDelivery)&&(identical(other.backgroundRefresh, _this.backgroundRefresh) || other.backgroundRefresh == _this.backgroundRefresh));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionMessagesRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.limit,_this.before,_this.attachmentDelivery,_this.storedOnly,_this.toolOutputDelivery,_this.backgroundRefresh);
}

@override
String toString() {
  final _this = this as SessionMessagesRequest;
  return 'SessionMessagesRequest(sessionId: ${_this.sessionId}, limit: ${_this.limit}, before: ${_this.before}, attachmentDelivery: ${_this.attachmentDelivery}, storedOnly: ${_this.storedOnly}, toolOutputDelivery: ${_this.toolOutputDelivery}, backgroundRefresh: ${_this.backgroundRefresh})';
}


}

/// @nodoc
abstract mixin class $SessionMessagesRequestCopyWith<$Res>  {
  factory $SessionMessagesRequestCopyWith(SessionMessagesRequest value, $Res Function(SessionMessagesRequest) _then) = _$SessionMessagesRequestCopyWithImpl;
@useResult
$Res call({
 String sessionId, int? limit, int? before, MessageAttachmentDelivery attachmentDelivery, bool storedOnly, ToolOutputDelivery toolOutputDelivery, bool backgroundRefresh
});




}
/// @nodoc
class _$SessionMessagesRequestCopyWithImpl<$Res>
    implements $SessionMessagesRequestCopyWith<$Res> {
  _$SessionMessagesRequestCopyWithImpl(this._self, this._then);

  final SessionMessagesRequest _self;
  final $Res Function(SessionMessagesRequest) _then;

/// Create a copy of SessionMessagesRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? limit = freezed,Object? before = freezed,Object? attachmentDelivery = null,Object? storedOnly = null,Object? toolOutputDelivery = null,Object? backgroundRefresh = null,}) {
  return _then(SessionMessagesRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,limit: freezed == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int?,before: freezed == before ? _self.before : before // ignore: cast_nullable_to_non_nullable
as int?,attachmentDelivery: null == attachmentDelivery ? _self.attachmentDelivery : attachmentDelivery // ignore: cast_nullable_to_non_nullable
as MessageAttachmentDelivery,storedOnly: null == storedOnly ? _self.storedOnly : storedOnly // ignore: cast_nullable_to_non_nullable
as bool,toolOutputDelivery: null == toolOutputDelivery ? _self.toolOutputDelivery : toolOutputDelivery // ignore: cast_nullable_to_non_nullable
as ToolOutputDelivery,backgroundRefresh: null == backgroundRefresh ? _self.backgroundRefresh : backgroundRefresh // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SessionMessagesRequest implements SessionMessagesRequest {
  const _SessionMessagesRequest({required this.sessionId, required this.limit, required this.before, this.attachmentDelivery = MessageAttachmentDelivery.inline, this.storedOnly = false, this.toolOutputDelivery = ToolOutputDelivery.inline, this.backgroundRefresh = false});
  factory _SessionMessagesRequest.fromJson(Map<String, dynamic> json) => _$SessionMessagesRequestFromJson(json);

@override final  String sessionId;
/// Maximum messages to return, newest-first from [before]. Null means the
/// full transcript.
@override final  int? limit;
/// Exclusive cursor: return messages ordered strictly before this one.
/// Null starts from the newest message.
@override final  int? before;
@override@JsonKey() final  MessageAttachmentDelivery attachmentDelivery;
/// Serve the transcript from the bridge's store alone, never fetching it
/// from the harness. The reply reports whether the store was behind the
/// harness through `awaitingHarnessSync`.
///
/// This is what a client asks for when it cannot afford to wake the
/// harness — because it is disabled, needs authentication, or is simply
/// slow right after a start.
@override@JsonKey() final  bool storedOnly;
/// Whether finished tools arrive with their output and error, or as
/// summaries whose detail the app fetches when a row expands.
@override@JsonKey() final  ToolOutputDelivery toolOutputDelivery;
/// The app refetches the open page when the bridge sends
/// `session.history-refreshed`, so a transcript that is behind its harness
/// can be served from the store at once while the bridge re-reads it.
@override@JsonKey() final  bool backgroundRefresh;

/// Create a copy of SessionMessagesRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionMessagesRequestCopyWith<_SessionMessagesRequest> get copyWith => __$SessionMessagesRequestCopyWithImpl<_SessionMessagesRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionMessagesRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionMessagesRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.limit, limit) || other.limit == limit)&&(identical(other.before, before) || other.before == before)&&(identical(other.attachmentDelivery, attachmentDelivery) || other.attachmentDelivery == attachmentDelivery)&&(identical(other.storedOnly, storedOnly) || other.storedOnly == storedOnly)&&(identical(other.toolOutputDelivery, toolOutputDelivery) || other.toolOutputDelivery == toolOutputDelivery)&&(identical(other.backgroundRefresh, backgroundRefresh) || other.backgroundRefresh == backgroundRefresh));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,limit,before,attachmentDelivery,storedOnly,toolOutputDelivery,backgroundRefresh);
}

@override
String toString() {
    return 'SessionMessagesRequest(sessionId: $sessionId, limit: $limit, before: $before, attachmentDelivery: $attachmentDelivery, storedOnly: $storedOnly, toolOutputDelivery: $toolOutputDelivery, backgroundRefresh: $backgroundRefresh)';
}


}

/// @nodoc
abstract mixin class _$SessionMessagesRequestCopyWith<$Res> implements $SessionMessagesRequestCopyWith<$Res> {
  factory _$SessionMessagesRequestCopyWith(_SessionMessagesRequest value, $Res Function(_SessionMessagesRequest) _then) = __$SessionMessagesRequestCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, int? limit, int? before, MessageAttachmentDelivery attachmentDelivery, bool storedOnly, ToolOutputDelivery toolOutputDelivery, bool backgroundRefresh
});




}
/// @nodoc
class __$SessionMessagesRequestCopyWithImpl<$Res>
    implements _$SessionMessagesRequestCopyWith<$Res> {
  __$SessionMessagesRequestCopyWithImpl(this._self, this._then);

  final _SessionMessagesRequest _self;
  final $Res Function(_SessionMessagesRequest) _then;

/// Create a copy of SessionMessagesRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? limit = freezed,Object? before = freezed,Object? attachmentDelivery = null,Object? storedOnly = null,Object? toolOutputDelivery = null,Object? backgroundRefresh = null,}) {
  return _then(_SessionMessagesRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,limit: freezed == limit ? _self.limit : limit // ignore: cast_nullable_to_non_nullable
as int?,before: freezed == before ? _self.before : before // ignore: cast_nullable_to_non_nullable
as int?,attachmentDelivery: null == attachmentDelivery ? _self.attachmentDelivery : attachmentDelivery // ignore: cast_nullable_to_non_nullable
as MessageAttachmentDelivery,storedOnly: null == storedOnly ? _self.storedOnly : storedOnly // ignore: cast_nullable_to_non_nullable
as bool,toolOutputDelivery: null == toolOutputDelivery ? _self.toolOutputDelivery : toolOutputDelivery // ignore: cast_nullable_to_non_nullable
as ToolOutputDelivery,backgroundRefresh: null == backgroundRefresh ? _self.backgroundRefresh : backgroundRefresh // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SessionMessagesThroughRequest {

 String get sessionId; int get throughSeq; int get before; MessageAttachmentDelivery get attachmentDelivery; bool get storedOnly; ToolOutputDelivery get toolOutputDelivery;
/// Create a copy of SessionMessagesThroughRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionMessagesThroughRequestCopyWith<SessionMessagesThroughRequest> get copyWith => _$SessionMessagesThroughRequestCopyWithImpl<SessionMessagesThroughRequest>(this as SessionMessagesThroughRequest, _$identity);

  /// Serializes this SessionMessagesThroughRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SessionMessagesThroughRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionMessagesThroughRequest&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.throughSeq, _this.throughSeq) || other.throughSeq == _this.throughSeq)&&(identical(other.before, _this.before) || other.before == _this.before)&&(identical(other.attachmentDelivery, _this.attachmentDelivery) || other.attachmentDelivery == _this.attachmentDelivery)&&(identical(other.storedOnly, _this.storedOnly) || other.storedOnly == _this.storedOnly)&&(identical(other.toolOutputDelivery, _this.toolOutputDelivery) || other.toolOutputDelivery == _this.toolOutputDelivery));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SessionMessagesThroughRequest;
  return Object.hash(runtimeType,_this.sessionId,_this.throughSeq,_this.before,_this.attachmentDelivery,_this.storedOnly,_this.toolOutputDelivery);
}

@override
String toString() {
  final _this = this as SessionMessagesThroughRequest;
  return 'SessionMessagesThroughRequest(sessionId: ${_this.sessionId}, throughSeq: ${_this.throughSeq}, before: ${_this.before}, attachmentDelivery: ${_this.attachmentDelivery}, storedOnly: ${_this.storedOnly}, toolOutputDelivery: ${_this.toolOutputDelivery})';
}


}

/// @nodoc
abstract mixin class $SessionMessagesThroughRequestCopyWith<$Res>  {
  factory $SessionMessagesThroughRequestCopyWith(SessionMessagesThroughRequest value, $Res Function(SessionMessagesThroughRequest) _then) = _$SessionMessagesThroughRequestCopyWithImpl;
@useResult
$Res call({
 String sessionId, int throughSeq, int before, MessageAttachmentDelivery attachmentDelivery, bool storedOnly, ToolOutputDelivery toolOutputDelivery
});




}
/// @nodoc
class _$SessionMessagesThroughRequestCopyWithImpl<$Res>
    implements $SessionMessagesThroughRequestCopyWith<$Res> {
  _$SessionMessagesThroughRequestCopyWithImpl(this._self, this._then);

  final SessionMessagesThroughRequest _self;
  final $Res Function(SessionMessagesThroughRequest) _then;

/// Create a copy of SessionMessagesThroughRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? throughSeq = null,Object? before = null,Object? attachmentDelivery = null,Object? storedOnly = null,Object? toolOutputDelivery = null,}) {
  return _then(SessionMessagesThroughRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,throughSeq: null == throughSeq ? _self.throughSeq : throughSeq // ignore: cast_nullable_to_non_nullable
as int,before: null == before ? _self.before : before // ignore: cast_nullable_to_non_nullable
as int,attachmentDelivery: null == attachmentDelivery ? _self.attachmentDelivery : attachmentDelivery // ignore: cast_nullable_to_non_nullable
as MessageAttachmentDelivery,storedOnly: null == storedOnly ? _self.storedOnly : storedOnly // ignore: cast_nullable_to_non_nullable
as bool,toolOutputDelivery: null == toolOutputDelivery ? _self.toolOutputDelivery : toolOutputDelivery // ignore: cast_nullable_to_non_nullable
as ToolOutputDelivery,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SessionMessagesThroughRequest implements SessionMessagesThroughRequest {
  const _SessionMessagesThroughRequest({required this.sessionId, required this.throughSeq, required this.before, required this.attachmentDelivery, required this.storedOnly, required this.toolOutputDelivery});
  factory _SessionMessagesThroughRequest.fromJson(Map<String, dynamic> json) => _$SessionMessagesThroughRequestFromJson(json);

@override final  String sessionId;
@override final  int throughSeq;
@override final  int before;
@override final  MessageAttachmentDelivery attachmentDelivery;
@override final  bool storedOnly;
@override final  ToolOutputDelivery toolOutputDelivery;

/// Create a copy of SessionMessagesThroughRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionMessagesThroughRequestCopyWith<_SessionMessagesThroughRequest> get copyWith => __$SessionMessagesThroughRequestCopyWithImpl<_SessionMessagesThroughRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SessionMessagesThroughRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionMessagesThroughRequest&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.throughSeq, throughSeq) || other.throughSeq == throughSeq)&&(identical(other.before, before) || other.before == before)&&(identical(other.attachmentDelivery, attachmentDelivery) || other.attachmentDelivery == attachmentDelivery)&&(identical(other.storedOnly, storedOnly) || other.storedOnly == storedOnly)&&(identical(other.toolOutputDelivery, toolOutputDelivery) || other.toolOutputDelivery == toolOutputDelivery));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,throughSeq,before,attachmentDelivery,storedOnly,toolOutputDelivery);
}

@override
String toString() {
    return 'SessionMessagesThroughRequest(sessionId: $sessionId, throughSeq: $throughSeq, before: $before, attachmentDelivery: $attachmentDelivery, storedOnly: $storedOnly, toolOutputDelivery: $toolOutputDelivery)';
}


}

/// @nodoc
abstract mixin class _$SessionMessagesThroughRequestCopyWith<$Res> implements $SessionMessagesThroughRequestCopyWith<$Res> {
  factory _$SessionMessagesThroughRequestCopyWith(_SessionMessagesThroughRequest value, $Res Function(_SessionMessagesThroughRequest) _then) = __$SessionMessagesThroughRequestCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, int throughSeq, int before, MessageAttachmentDelivery attachmentDelivery, bool storedOnly, ToolOutputDelivery toolOutputDelivery
});




}
/// @nodoc
class __$SessionMessagesThroughRequestCopyWithImpl<$Res>
    implements _$SessionMessagesThroughRequestCopyWith<$Res> {
  __$SessionMessagesThroughRequestCopyWithImpl(this._self, this._then);

  final _SessionMessagesThroughRequest _self;
  final $Res Function(_SessionMessagesThroughRequest) _then;

/// Create a copy of SessionMessagesThroughRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? throughSeq = null,Object? before = null,Object? attachmentDelivery = null,Object? storedOnly = null,Object? toolOutputDelivery = null,}) {
  return _then(_SessionMessagesThroughRequest(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,throughSeq: null == throughSeq ? _self.throughSeq : throughSeq // ignore: cast_nullable_to_non_nullable
as int,before: null == before ? _self.before : before // ignore: cast_nullable_to_non_nullable
as int,attachmentDelivery: null == attachmentDelivery ? _self.attachmentDelivery : attachmentDelivery // ignore: cast_nullable_to_non_nullable
as MessageAttachmentDelivery,storedOnly: null == storedOnly ? _self.storedOnly : storedOnly // ignore: cast_nullable_to_non_nullable
as bool,toolOutputDelivery: null == toolOutputDelivery ? _self.toolOutputDelivery : toolOutputDelivery // ignore: cast_nullable_to_non_nullable
as ToolOutputDelivery,
  ));
}


}

// dart format on
