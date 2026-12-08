// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'all_sessions_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AllSessionsRow {

 Session get session; ProjectSummary get project; bool get isRunning; bool get isUnseen; bool get isAwaitingInput; bool get isRetrying;/// A bridge stop cut the session's last turn off and the user has not
/// opened the session or sent anything since; never while it runs again.
 bool get isInterrupted; int get backgroundTaskCount;/// A send of the session into another, while it lasts: this app's own,
/// or one the bridge reports from any device.
 SessionSending? get sending;/// What the row says about Sesori waking the session again by itself.
 SessionScheduledMark get scheduledMark;/// The recurring task the row stands for, as the newest of its listed
/// runs, while the list folds each task's settled older runs into it.
/// Null for a row that stands for its session alone.
 AllSessionsTaskFold? get taskFold;
/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AllSessionsRowCopyWith<AllSessionsRow> get copyWith => _$AllSessionsRowCopyWithImpl<AllSessionsRow>(this as AllSessionsRow, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AllSessionsRow;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AllSessionsRow&&(identical(other.session, _this.session) || other.session == _this.session)&&(identical(other.project, _this.project) || other.project == _this.project)&&(identical(other.isRunning, _this.isRunning) || other.isRunning == _this.isRunning)&&(identical(other.isUnseen, _this.isUnseen) || other.isUnseen == _this.isUnseen)&&(identical(other.isAwaitingInput, _this.isAwaitingInput) || other.isAwaitingInput == _this.isAwaitingInput)&&(identical(other.isRetrying, _this.isRetrying) || other.isRetrying == _this.isRetrying)&&(identical(other.isInterrupted, _this.isInterrupted) || other.isInterrupted == _this.isInterrupted)&&(identical(other.backgroundTaskCount, _this.backgroundTaskCount) || other.backgroundTaskCount == _this.backgroundTaskCount)&&(identical(other.sending, _this.sending) || other.sending == _this.sending)&&(identical(other.scheduledMark, _this.scheduledMark) || other.scheduledMark == _this.scheduledMark)&&(identical(other.taskFold, _this.taskFold) || other.taskFold == _this.taskFold));
}


@override
int get hashCode {
  final _this = this as AllSessionsRow;
  return Object.hash(runtimeType,_this.session,_this.project,_this.isRunning,_this.isUnseen,_this.isAwaitingInput,_this.isRetrying,_this.isInterrupted,_this.backgroundTaskCount,_this.sending,_this.scheduledMark,_this.taskFold);
}

@override
String toString() {
  final _this = this as AllSessionsRow;
  return 'AllSessionsRow(session: ${_this.session}, project: ${_this.project}, isRunning: ${_this.isRunning}, isUnseen: ${_this.isUnseen}, isAwaitingInput: ${_this.isAwaitingInput}, isRetrying: ${_this.isRetrying}, isInterrupted: ${_this.isInterrupted}, backgroundTaskCount: ${_this.backgroundTaskCount}, sending: ${_this.sending}, scheduledMark: ${_this.scheduledMark}, taskFold: ${_this.taskFold})';
}


}

/// @nodoc
abstract mixin class $AllSessionsRowCopyWith<$Res>  {
  factory $AllSessionsRowCopyWith(AllSessionsRow value, $Res Function(AllSessionsRow) _then) = _$AllSessionsRowCopyWithImpl;
@useResult
$Res call({
 Session session, ProjectSummary project, bool isRunning, bool isUnseen, bool isAwaitingInput, bool isRetrying, bool isInterrupted, int backgroundTaskCount, SessionSending? sending, SessionScheduledMark scheduledMark, AllSessionsTaskFold? taskFold
});


$SessionCopyWith<$Res> get session;$ProjectSummaryCopyWith<$Res> get project;$SessionScheduledMarkCopyWith<$Res> get scheduledMark;$AllSessionsTaskFoldCopyWith<$Res>? get taskFold;

}
/// @nodoc
class _$AllSessionsRowCopyWithImpl<$Res>
    implements $AllSessionsRowCopyWith<$Res> {
  _$AllSessionsRowCopyWithImpl(this._self, this._then);

  final AllSessionsRow _self;
  final $Res Function(AllSessionsRow) _then;

/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? session = null,Object? project = null,Object? isRunning = null,Object? isUnseen = null,Object? isAwaitingInput = null,Object? isRetrying = null,Object? isInterrupted = null,Object? backgroundTaskCount = null,Object? sending = freezed,Object? scheduledMark = null,Object? taskFold = freezed,}) {
  return _then(AllSessionsRow(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session,project: null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as ProjectSummary,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,isUnseen: null == isUnseen ? _self.isUnseen : isUnseen // ignore: cast_nullable_to_non_nullable
as bool,isAwaitingInput: null == isAwaitingInput ? _self.isAwaitingInput : isAwaitingInput // ignore: cast_nullable_to_non_nullable
as bool,isRetrying: null == isRetrying ? _self.isRetrying : isRetrying // ignore: cast_nullable_to_non_nullable
as bool,isInterrupted: null == isInterrupted ? _self.isInterrupted : isInterrupted // ignore: cast_nullable_to_non_nullable
as bool,backgroundTaskCount: null == backgroundTaskCount ? _self.backgroundTaskCount : backgroundTaskCount // ignore: cast_nullable_to_non_nullable
as int,sending: freezed == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as SessionSending?,scheduledMark: null == scheduledMark ? _self.scheduledMark : scheduledMark // ignore: cast_nullable_to_non_nullable
as SessionScheduledMark,taskFold: freezed == taskFold ? _self.taskFold : taskFold // ignore: cast_nullable_to_non_nullable
as AllSessionsTaskFold?,
  ));
}
/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res> get session {
  
  return $SessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProjectSummaryCopyWith<$Res> get project {
  
  return $ProjectSummaryCopyWith<$Res>(_self.project, (value) {
    return _then(_self.copyWith(project: value));
  });
}/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionScheduledMarkCopyWith<$Res> get scheduledMark {
  
  return $SessionScheduledMarkCopyWith<$Res>(_self.scheduledMark, (value) {
    return _then(_self.copyWith(scheduledMark: value));
  });
}/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AllSessionsTaskFoldCopyWith<$Res>? get taskFold {
    if (_self.taskFold == null) {
    return null;
  }

  return $AllSessionsTaskFoldCopyWith<$Res>(_self.taskFold!, (value) {
    return _then(_self.copyWith(taskFold: value));
  });
}
}



/// @nodoc


class _AllSessionsRow implements AllSessionsRow {
  const _AllSessionsRow({required this.session, required this.project, required this.isRunning, required this.isUnseen, required this.isAwaitingInput, required this.isRetrying, required this.isInterrupted, required this.backgroundTaskCount, required this.sending, required this.scheduledMark, required this.taskFold});
  

@override final  Session session;
@override final  ProjectSummary project;
@override final  bool isRunning;
@override final  bool isUnseen;
@override final  bool isAwaitingInput;
@override final  bool isRetrying;
/// A bridge stop cut the session's last turn off and the user has not
/// opened the session or sent anything since; never while it runs again.
@override final  bool isInterrupted;
@override final  int backgroundTaskCount;
/// A send of the session into another, while it lasts: this app's own,
/// or one the bridge reports from any device.
@override final  SessionSending? sending;
/// What the row says about Sesori waking the session again by itself.
@override final  SessionScheduledMark scheduledMark;
/// The recurring task the row stands for, as the newest of its listed
/// runs, while the list folds each task's settled older runs into it.
/// Null for a row that stands for its session alone.
@override final  AllSessionsTaskFold? taskFold;

/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AllSessionsRowCopyWith<_AllSessionsRow> get copyWith => __$AllSessionsRowCopyWithImpl<_AllSessionsRow>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AllSessionsRow&&(identical(other.session, session) || other.session == session)&&(identical(other.project, project) || other.project == project)&&(identical(other.isRunning, isRunning) || other.isRunning == isRunning)&&(identical(other.isUnseen, isUnseen) || other.isUnseen == isUnseen)&&(identical(other.isAwaitingInput, isAwaitingInput) || other.isAwaitingInput == isAwaitingInput)&&(identical(other.isRetrying, isRetrying) || other.isRetrying == isRetrying)&&(identical(other.isInterrupted, isInterrupted) || other.isInterrupted == isInterrupted)&&(identical(other.backgroundTaskCount, backgroundTaskCount) || other.backgroundTaskCount == backgroundTaskCount)&&(identical(other.sending, sending) || other.sending == sending)&&(identical(other.scheduledMark, scheduledMark) || other.scheduledMark == scheduledMark)&&(identical(other.taskFold, taskFold) || other.taskFold == taskFold));
}


@override
int get hashCode {
    return Object.hash(runtimeType,session,project,isRunning,isUnseen,isAwaitingInput,isRetrying,isInterrupted,backgroundTaskCount,sending,scheduledMark,taskFold);
}

@override
String toString() {
    return 'AllSessionsRow(session: $session, project: $project, isRunning: $isRunning, isUnseen: $isUnseen, isAwaitingInput: $isAwaitingInput, isRetrying: $isRetrying, isInterrupted: $isInterrupted, backgroundTaskCount: $backgroundTaskCount, sending: $sending, scheduledMark: $scheduledMark, taskFold: $taskFold)';
}


}

/// @nodoc
abstract mixin class _$AllSessionsRowCopyWith<$Res> implements $AllSessionsRowCopyWith<$Res> {
  factory _$AllSessionsRowCopyWith(_AllSessionsRow value, $Res Function(_AllSessionsRow) _then) = __$AllSessionsRowCopyWithImpl;
@override @useResult
$Res call({
 Session session, ProjectSummary project, bool isRunning, bool isUnseen, bool isAwaitingInput, bool isRetrying, bool isInterrupted, int backgroundTaskCount, SessionSending? sending, SessionScheduledMark scheduledMark, AllSessionsTaskFold? taskFold
});


@override $SessionCopyWith<$Res> get session;@override $ProjectSummaryCopyWith<$Res> get project;@override $SessionScheduledMarkCopyWith<$Res> get scheduledMark;@override $AllSessionsTaskFoldCopyWith<$Res>? get taskFold;

}
/// @nodoc
class __$AllSessionsRowCopyWithImpl<$Res>
    implements _$AllSessionsRowCopyWith<$Res> {
  __$AllSessionsRowCopyWithImpl(this._self, this._then);

  final _AllSessionsRow _self;
  final $Res Function(_AllSessionsRow) _then;

/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? session = null,Object? project = null,Object? isRunning = null,Object? isUnseen = null,Object? isAwaitingInput = null,Object? isRetrying = null,Object? isInterrupted = null,Object? backgroundTaskCount = null,Object? sending = freezed,Object? scheduledMark = null,Object? taskFold = freezed,}) {
  return _then(_AllSessionsRow(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as Session,project: null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as ProjectSummary,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,isUnseen: null == isUnseen ? _self.isUnseen : isUnseen // ignore: cast_nullable_to_non_nullable
as bool,isAwaitingInput: null == isAwaitingInput ? _self.isAwaitingInput : isAwaitingInput // ignore: cast_nullable_to_non_nullable
as bool,isRetrying: null == isRetrying ? _self.isRetrying : isRetrying // ignore: cast_nullable_to_non_nullable
as bool,isInterrupted: null == isInterrupted ? _self.isInterrupted : isInterrupted // ignore: cast_nullable_to_non_nullable
as bool,backgroundTaskCount: null == backgroundTaskCount ? _self.backgroundTaskCount : backgroundTaskCount // ignore: cast_nullable_to_non_nullable
as int,sending: freezed == sending ? _self.sending : sending // ignore: cast_nullable_to_non_nullable
as SessionSending?,scheduledMark: null == scheduledMark ? _self.scheduledMark : scheduledMark // ignore: cast_nullable_to_non_nullable
as SessionScheduledMark,taskFold: freezed == taskFold ? _self.taskFold : taskFold // ignore: cast_nullable_to_non_nullable
as AllSessionsTaskFold?,
  ));
}

/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionCopyWith<$Res> get session {
  
  return $SessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ProjectSummaryCopyWith<$Res> get project {
  
  return $ProjectSummaryCopyWith<$Res>(_self.project, (value) {
    return _then(_self.copyWith(project: value));
  });
}/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionScheduledMarkCopyWith<$Res> get scheduledMark {
  
  return $SessionScheduledMarkCopyWith<$Res>(_self.scheduledMark, (value) {
    return _then(_self.copyWith(scheduledMark: value));
  });
}/// Create a copy of AllSessionsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AllSessionsTaskFoldCopyWith<$Res>? get taskFold {
    if (_self.taskFold == null) {
    return null;
  }

  return $AllSessionsTaskFoldCopyWith<$Res>(_self.taskFold!, (value) {
    return _then(_self.copyWith(taskFold: value));
  });
}
}

/// @nodoc
mixin _$AllSessionsTaskFold {

 String get taskId;/// Archived with the row, so the task leaves the list until its next run.
 List<Session> get foldedRuns;
/// Create a copy of AllSessionsTaskFold
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AllSessionsTaskFoldCopyWith<AllSessionsTaskFold> get copyWith => _$AllSessionsTaskFoldCopyWithImpl<AllSessionsTaskFold>(this as AllSessionsTaskFold, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AllSessionsTaskFold;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AllSessionsTaskFold&&(identical(other.taskId, _this.taskId) || other.taskId == _this.taskId)&&const DeepCollectionEquality().equals(other.foldedRuns, _this.foldedRuns));
}


@override
int get hashCode {
  final _this = this as AllSessionsTaskFold;
  return Object.hash(runtimeType,_this.taskId,const DeepCollectionEquality().hash(_this.foldedRuns));
}

@override
String toString() {
  final _this = this as AllSessionsTaskFold;
  return 'AllSessionsTaskFold(taskId: ${_this.taskId}, foldedRuns: ${_this.foldedRuns})';
}


}

/// @nodoc
abstract mixin class $AllSessionsTaskFoldCopyWith<$Res>  {
  factory $AllSessionsTaskFoldCopyWith(AllSessionsTaskFold value, $Res Function(AllSessionsTaskFold) _then) = _$AllSessionsTaskFoldCopyWithImpl;
@useResult
$Res call({
 String taskId, List<Session> foldedRuns
});




}
/// @nodoc
class _$AllSessionsTaskFoldCopyWithImpl<$Res>
    implements $AllSessionsTaskFoldCopyWith<$Res> {
  _$AllSessionsTaskFoldCopyWithImpl(this._self, this._then);

  final AllSessionsTaskFold _self;
  final $Res Function(AllSessionsTaskFold) _then;

/// Create a copy of AllSessionsTaskFold
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? taskId = null,Object? foldedRuns = null,}) {
  return _then(AllSessionsTaskFold(
taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,foldedRuns: null == foldedRuns ? _self.foldedRuns : foldedRuns // ignore: cast_nullable_to_non_nullable
as List<Session>,
  ));
}

}



/// @nodoc


class _AllSessionsTaskFold implements AllSessionsTaskFold {
  const _AllSessionsTaskFold({required this.taskId, required  List<Session> foldedRuns}): _foldedRuns = foldedRuns;
  

@override final  String taskId;
/// Archived with the row, so the task leaves the list until its next run.
 final  List<Session> _foldedRuns;
/// Archived with the row, so the task leaves the list until its next run.
@override List<Session> get foldedRuns {
  if (_foldedRuns is EqualUnmodifiableListView) return _foldedRuns;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_foldedRuns);
}


/// Create a copy of AllSessionsTaskFold
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AllSessionsTaskFoldCopyWith<_AllSessionsTaskFold> get copyWith => __$AllSessionsTaskFoldCopyWithImpl<_AllSessionsTaskFold>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AllSessionsTaskFold&&(identical(other.taskId, taskId) || other.taskId == taskId)&&const DeepCollectionEquality().equals(other.foldedRuns, _foldedRuns));
}


@override
int get hashCode {
    return Object.hash(runtimeType,taskId,const DeepCollectionEquality().hash(_foldedRuns));
}

@override
String toString() {
    return 'AllSessionsTaskFold(taskId: $taskId, foldedRuns: $foldedRuns)';
}


}

/// @nodoc
abstract mixin class _$AllSessionsTaskFoldCopyWith<$Res> implements $AllSessionsTaskFoldCopyWith<$Res> {
  factory _$AllSessionsTaskFoldCopyWith(_AllSessionsTaskFold value, $Res Function(_AllSessionsTaskFold) _then) = __$AllSessionsTaskFoldCopyWithImpl;
@override @useResult
$Res call({
 String taskId, List<Session> foldedRuns
});




}
/// @nodoc
class __$AllSessionsTaskFoldCopyWithImpl<$Res>
    implements _$AllSessionsTaskFoldCopyWith<$Res> {
  __$AllSessionsTaskFoldCopyWithImpl(this._self, this._then);

  final _AllSessionsTaskFold _self;
  final $Res Function(_AllSessionsTaskFold) _then;

/// Create a copy of AllSessionsTaskFold
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? taskId = null,Object? foldedRuns = null,}) {
  return _then(_AllSessionsTaskFold(
taskId: null == taskId ? _self.taskId : taskId // ignore: cast_nullable_to_non_nullable
as String,foldedRuns: null == foldedRuns ? _self._foldedRuns : foldedRuns // ignore: cast_nullable_to_non_nullable
as List<Session>,
  ));
}


}

/// @nodoc
mixin _$SessionListChipCounts {

 int get all; int get running; int get unread;
/// Create a copy of SessionListChipCounts
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionListChipCountsCopyWith<SessionListChipCounts> get copyWith => _$SessionListChipCountsCopyWithImpl<SessionListChipCounts>(this as SessionListChipCounts, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionListChipCounts;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionListChipCounts&&(identical(other.all, _this.all) || other.all == _this.all)&&(identical(other.running, _this.running) || other.running == _this.running)&&(identical(other.unread, _this.unread) || other.unread == _this.unread));
}


@override
int get hashCode {
  final _this = this as SessionListChipCounts;
  return Object.hash(runtimeType,_this.all,_this.running,_this.unread);
}

@override
String toString() {
  final _this = this as SessionListChipCounts;
  return 'SessionListChipCounts(all: ${_this.all}, running: ${_this.running}, unread: ${_this.unread})';
}


}

/// @nodoc
abstract mixin class $SessionListChipCountsCopyWith<$Res>  {
  factory $SessionListChipCountsCopyWith(SessionListChipCounts value, $Res Function(SessionListChipCounts) _then) = _$SessionListChipCountsCopyWithImpl;
@useResult
$Res call({
 int all, int running, int unread
});




}
/// @nodoc
class _$SessionListChipCountsCopyWithImpl<$Res>
    implements $SessionListChipCountsCopyWith<$Res> {
  _$SessionListChipCountsCopyWithImpl(this._self, this._then);

  final SessionListChipCounts _self;
  final $Res Function(SessionListChipCounts) _then;

/// Create a copy of SessionListChipCounts
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? all = null,Object? running = null,Object? unread = null,}) {
  return _then(SessionListChipCounts(
all: null == all ? _self.all : all // ignore: cast_nullable_to_non_nullable
as int,running: null == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as int,unread: null == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc


class _SessionListChipCounts extends SessionListChipCounts {
  const _SessionListChipCounts({required this.all, required this.running, required this.unread}): super._();
  

@override final  int all;
@override final  int running;
@override final  int unread;

/// Create a copy of SessionListChipCounts
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionListChipCountsCopyWith<_SessionListChipCounts> get copyWith => __$SessionListChipCountsCopyWithImpl<_SessionListChipCounts>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionListChipCounts&&(identical(other.all, all) || other.all == all)&&(identical(other.running, running) || other.running == running)&&(identical(other.unread, unread) || other.unread == unread));
}


@override
int get hashCode {
    return Object.hash(runtimeType,all,running,unread);
}

@override
String toString() {
    return 'SessionListChipCounts(all: $all, running: $running, unread: $unread)';
}


}

/// @nodoc
abstract mixin class _$SessionListChipCountsCopyWith<$Res> implements $SessionListChipCountsCopyWith<$Res> {
  factory _$SessionListChipCountsCopyWith(_SessionListChipCounts value, $Res Function(_SessionListChipCounts) _then) = __$SessionListChipCountsCopyWithImpl;
@override @useResult
$Res call({
 int all, int running, int unread
});




}
/// @nodoc
class __$SessionListChipCountsCopyWithImpl<$Res>
    implements _$SessionListChipCountsCopyWith<$Res> {
  __$SessionListChipCountsCopyWithImpl(this._self, this._then);

  final _SessionListChipCounts _self;
  final $Res Function(_SessionListChipCounts) _then;

/// Create a copy of SessionListChipCounts
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? all = null,Object? running = null,Object? unread = null,}) {
  return _then(_SessionListChipCounts(
all: null == all ? _self.all : all // ignore: cast_nullable_to_non_nullable
as int,running: null == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as int,unread: null == unread ? _self.unread : unread // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$AllSessionsState {

/// The project the list is filtered to, or null for every project.
 String? get projectId; String get query; SessionListQuickFilter get quickFilter;/// The loaded sessions, newest first, by last update (archived: by archive
/// time) and never by status, narrowed by the filter, the query, the chip
/// and the hidden sessions. Date headings are the presentation's, over
/// this order.
///
/// Without a query or a chip, each recurring task's runs fold into one
/// row, its newest run's; an older run keeps its own row while it is
/// pinned, works, waits for the user or was cut off.
 List<AllSessionsRow> get rows;/// The bridge's counts under the filter and the query. A hidden session
/// stays counted until the change that hides it reaches the bridge.
 SessionListChipCounts get counts;/// The page after [rows], or null when every matching session is listed.
 SessionWindowLoadMore? get loadMore;/// Whether [rows] are the previous search, filter or chip narrowed to
/// this one until the bridge answers: rows it lacks may still come.
 bool get awaitingAnswer;/// Whether any session of a listed project waits for the user's answer,
/// whether or not the filter, the query, the chip or the loaded pages list
/// it. A hidden session, such as one inside its archive's Undo window,
/// does not count.
 bool get anySessionAwaitingInput;/// Why the sessions could not be loaded, with none to show.
 RemoteFailureReason? get failure;/// Whether the project list or the sessions are still loading for the
/// first time, or a retry after a failure has not answered yet.
 bool get isLoading;/// The bridge's "No project" project, or null on a bridge without one.
 String? get scratchProjectId;/// The new-session default: the filter, otherwise [scratchProjectId],
/// otherwise the project of the newest session, otherwise null. On a
/// bridge without [scratchProjectId] and without a filter, the default
/// stays null until the newest session is known, so a consumer that holds
/// the first default it sees never holds a guess. The newest session is
/// read only while nothing narrows the list, and kept through a search or
/// a chip.
 String? get defaultProjectId;
/// Create a copy of AllSessionsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AllSessionsStateCopyWith<AllSessionsState> get copyWith => _$AllSessionsStateCopyWithImpl<AllSessionsState>(this as AllSessionsState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AllSessionsState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AllSessionsState&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.quickFilter, _this.quickFilter) || other.quickFilter == _this.quickFilter)&&const DeepCollectionEquality().equals(other.rows, _this.rows)&&(identical(other.counts, _this.counts) || other.counts == _this.counts)&&(identical(other.loadMore, _this.loadMore) || other.loadMore == _this.loadMore)&&(identical(other.awaitingAnswer, _this.awaitingAnswer) || other.awaitingAnswer == _this.awaitingAnswer)&&(identical(other.anySessionAwaitingInput, _this.anySessionAwaitingInput) || other.anySessionAwaitingInput == _this.anySessionAwaitingInput)&&(identical(other.failure, _this.failure) || other.failure == _this.failure)&&(identical(other.isLoading, _this.isLoading) || other.isLoading == _this.isLoading)&&(identical(other.scratchProjectId, _this.scratchProjectId) || other.scratchProjectId == _this.scratchProjectId)&&(identical(other.defaultProjectId, _this.defaultProjectId) || other.defaultProjectId == _this.defaultProjectId));
}


@override
int get hashCode {
  final _this = this as AllSessionsState;
  return Object.hash(runtimeType,_this.projectId,_this.query,_this.quickFilter,const DeepCollectionEquality().hash(_this.rows),_this.counts,_this.loadMore,_this.awaitingAnswer,_this.anySessionAwaitingInput,_this.failure,_this.isLoading,_this.scratchProjectId,_this.defaultProjectId);
}

@override
String toString() {
  final _this = this as AllSessionsState;
  return 'AllSessionsState(projectId: ${_this.projectId}, query: ${_this.query}, quickFilter: ${_this.quickFilter}, rows: ${_this.rows}, counts: ${_this.counts}, loadMore: ${_this.loadMore}, awaitingAnswer: ${_this.awaitingAnswer}, anySessionAwaitingInput: ${_this.anySessionAwaitingInput}, failure: ${_this.failure}, isLoading: ${_this.isLoading}, scratchProjectId: ${_this.scratchProjectId}, defaultProjectId: ${_this.defaultProjectId})';
}


}

/// @nodoc
abstract mixin class $AllSessionsStateCopyWith<$Res>  {
  factory $AllSessionsStateCopyWith(AllSessionsState value, $Res Function(AllSessionsState) _then) = _$AllSessionsStateCopyWithImpl;
@useResult
$Res call({
 String? projectId, String query, SessionListQuickFilter quickFilter, List<AllSessionsRow> rows, SessionListChipCounts counts, SessionWindowLoadMore? loadMore, bool awaitingAnswer, bool anySessionAwaitingInput, RemoteFailureReason? failure, bool isLoading, String? scratchProjectId, String? defaultProjectId
});


$SessionListChipCountsCopyWith<$Res> get counts;

}
/// @nodoc
class _$AllSessionsStateCopyWithImpl<$Res>
    implements $AllSessionsStateCopyWith<$Res> {
  _$AllSessionsStateCopyWithImpl(this._self, this._then);

  final AllSessionsState _self;
  final $Res Function(AllSessionsState) _then;

/// Create a copy of AllSessionsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? projectId = freezed,Object? query = null,Object? quickFilter = null,Object? rows = null,Object? counts = null,Object? loadMore = freezed,Object? awaitingAnswer = null,Object? anySessionAwaitingInput = null,Object? failure = freezed,Object? isLoading = null,Object? scratchProjectId = freezed,Object? defaultProjectId = freezed,}) {
  return _then(AllSessionsState(
projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,quickFilter: null == quickFilter ? _self.quickFilter : quickFilter // ignore: cast_nullable_to_non_nullable
as SessionListQuickFilter,rows: null == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as List<AllSessionsRow>,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as SessionListChipCounts,loadMore: freezed == loadMore ? _self.loadMore : loadMore // ignore: cast_nullable_to_non_nullable
as SessionWindowLoadMore?,awaitingAnswer: null == awaitingAnswer ? _self.awaitingAnswer : awaitingAnswer // ignore: cast_nullable_to_non_nullable
as bool,anySessionAwaitingInput: null == anySessionAwaitingInput ? _self.anySessionAwaitingInput : anySessionAwaitingInput // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as RemoteFailureReason?,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,scratchProjectId: freezed == scratchProjectId ? _self.scratchProjectId : scratchProjectId // ignore: cast_nullable_to_non_nullable
as String?,defaultProjectId: freezed == defaultProjectId ? _self.defaultProjectId : defaultProjectId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of AllSessionsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionListChipCountsCopyWith<$Res> get counts {
  
  return $SessionListChipCountsCopyWith<$Res>(_self.counts, (value) {
    return _then(_self.copyWith(counts: value));
  });
}
}



/// @nodoc


class _AllSessionsState implements AllSessionsState {
  const _AllSessionsState({required this.projectId, required this.query, required this.quickFilter, required this.rows, required this.counts, required this.loadMore, required this.awaitingAnswer, required this.anySessionAwaitingInput, required this.failure, required this.isLoading, required this.scratchProjectId, required this.defaultProjectId});
  

/// The project the list is filtered to, or null for every project.
@override final  String? projectId;
@override final  String query;
@override final  SessionListQuickFilter quickFilter;
/// The loaded sessions, newest first, by last update (archived: by archive
/// time) and never by status, narrowed by the filter, the query, the chip
/// and the hidden sessions. Date headings are the presentation's, over
/// this order.
///
/// Without a query or a chip, each recurring task's runs fold into one
/// row, its newest run's; an older run keeps its own row while it is
/// pinned, works, waits for the user or was cut off.
@override final  List<AllSessionsRow> rows;
/// The bridge's counts under the filter and the query. A hidden session
/// stays counted until the change that hides it reaches the bridge.
@override final  SessionListChipCounts counts;
/// The page after [rows], or null when every matching session is listed.
@override final  SessionWindowLoadMore? loadMore;
/// Whether [rows] are the previous search, filter or chip narrowed to
/// this one until the bridge answers: rows it lacks may still come.
@override final  bool awaitingAnswer;
/// Whether any session of a listed project waits for the user's answer,
/// whether or not the filter, the query, the chip or the loaded pages list
/// it. A hidden session, such as one inside its archive's Undo window,
/// does not count.
@override final  bool anySessionAwaitingInput;
/// Why the sessions could not be loaded, with none to show.
@override final  RemoteFailureReason? failure;
/// Whether the project list or the sessions are still loading for the
/// first time, or a retry after a failure has not answered yet.
@override final  bool isLoading;
/// The bridge's "No project" project, or null on a bridge without one.
@override final  String? scratchProjectId;
/// The new-session default: the filter, otherwise [scratchProjectId],
/// otherwise the project of the newest session, otherwise null. On a
/// bridge without [scratchProjectId] and without a filter, the default
/// stays null until the newest session is known, so a consumer that holds
/// the first default it sees never holds a guess. The newest session is
/// read only while nothing narrows the list, and kept through a search or
/// a chip.
@override final  String? defaultProjectId;

/// Create a copy of AllSessionsState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AllSessionsStateCopyWith<_AllSessionsState> get copyWith => __$AllSessionsStateCopyWithImpl<_AllSessionsState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AllSessionsState&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.query, query) || other.query == query)&&(identical(other.quickFilter, quickFilter) || other.quickFilter == quickFilter)&&const DeepCollectionEquality().equals(other.rows, rows)&&(identical(other.counts, counts) || other.counts == counts)&&(identical(other.loadMore, loadMore) || other.loadMore == loadMore)&&(identical(other.awaitingAnswer, awaitingAnswer) || other.awaitingAnswer == awaitingAnswer)&&(identical(other.anySessionAwaitingInput, anySessionAwaitingInput) || other.anySessionAwaitingInput == anySessionAwaitingInput)&&(identical(other.failure, failure) || other.failure == failure)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.scratchProjectId, scratchProjectId) || other.scratchProjectId == scratchProjectId)&&(identical(other.defaultProjectId, defaultProjectId) || other.defaultProjectId == defaultProjectId));
}


@override
int get hashCode {
    return Object.hash(runtimeType,projectId,query,quickFilter,const DeepCollectionEquality().hash(rows),counts,loadMore,awaitingAnswer,anySessionAwaitingInput,failure,isLoading,scratchProjectId,defaultProjectId);
}

@override
String toString() {
    return 'AllSessionsState(projectId: $projectId, query: $query, quickFilter: $quickFilter, rows: $rows, counts: $counts, loadMore: $loadMore, awaitingAnswer: $awaitingAnswer, anySessionAwaitingInput: $anySessionAwaitingInput, failure: $failure, isLoading: $isLoading, scratchProjectId: $scratchProjectId, defaultProjectId: $defaultProjectId)';
}


}

/// @nodoc
abstract mixin class _$AllSessionsStateCopyWith<$Res> implements $AllSessionsStateCopyWith<$Res> {
  factory _$AllSessionsStateCopyWith(_AllSessionsState value, $Res Function(_AllSessionsState) _then) = __$AllSessionsStateCopyWithImpl;
@override @useResult
$Res call({
 String? projectId, String query, SessionListQuickFilter quickFilter, List<AllSessionsRow> rows, SessionListChipCounts counts, SessionWindowLoadMore? loadMore, bool awaitingAnswer, bool anySessionAwaitingInput, RemoteFailureReason? failure, bool isLoading, String? scratchProjectId, String? defaultProjectId
});


@override $SessionListChipCountsCopyWith<$Res> get counts;

}
/// @nodoc
class __$AllSessionsStateCopyWithImpl<$Res>
    implements _$AllSessionsStateCopyWith<$Res> {
  __$AllSessionsStateCopyWithImpl(this._self, this._then);

  final _AllSessionsState _self;
  final $Res Function(_AllSessionsState) _then;

/// Create a copy of AllSessionsState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? projectId = freezed,Object? query = null,Object? quickFilter = null,Object? rows = null,Object? counts = null,Object? loadMore = freezed,Object? awaitingAnswer = null,Object? anySessionAwaitingInput = null,Object? failure = freezed,Object? isLoading = null,Object? scratchProjectId = freezed,Object? defaultProjectId = freezed,}) {
  return _then(_AllSessionsState(
projectId: freezed == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String?,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as String,quickFilter: null == quickFilter ? _self.quickFilter : quickFilter // ignore: cast_nullable_to_non_nullable
as SessionListQuickFilter,rows: null == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as List<AllSessionsRow>,counts: null == counts ? _self.counts : counts // ignore: cast_nullable_to_non_nullable
as SessionListChipCounts,loadMore: freezed == loadMore ? _self.loadMore : loadMore // ignore: cast_nullable_to_non_nullable
as SessionWindowLoadMore?,awaitingAnswer: null == awaitingAnswer ? _self.awaitingAnswer : awaitingAnswer // ignore: cast_nullable_to_non_nullable
as bool,anySessionAwaitingInput: null == anySessionAwaitingInput ? _self.anySessionAwaitingInput : anySessionAwaitingInput // ignore: cast_nullable_to_non_nullable
as bool,failure: freezed == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as RemoteFailureReason?,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,scratchProjectId: freezed == scratchProjectId ? _self.scratchProjectId : scratchProjectId // ignore: cast_nullable_to_non_nullable
as String?,defaultProjectId: freezed == defaultProjectId ? _self.defaultProjectId : defaultProjectId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of AllSessionsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionListChipCountsCopyWith<$Res> get counts {
  
  return $SessionListChipCountsCopyWith<$Res>(_self.counts, (value) {
    return _then(_self.copyWith(counts: value));
  });
}
}

// dart format on
