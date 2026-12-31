// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'agents_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AgentsState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentsState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentsState()';
}


}

/// @nodoc
class $AgentsStateCopyWith<$Res>  {
$AgentsStateCopyWith(AgentsState _, $Res Function(AgentsState) __);
}



/// @nodoc


class AgentsLoading implements AgentsState {
  const AgentsLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentsLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentsState.loading()';
}


}




/// @nodoc


class AgentsLoadFailed implements AgentsState {
  const AgentsLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentsLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentsState.loadFailed()';
}


}




/// @nodoc


class AgentsLoaded implements AgentsState {
  const AgentsLoaded({required this.sesori, required this.sesoriOutage, required  List<AgentsRow> agents, required  List<SesoriAgentSummary> retired}): _agents = agents,_retired = retired;
  

/// What Sesori, the profile's orchestrator, is doing; null while it
/// restarts.
 final  SesoriAgentActivity? sesori;
/// Why Sesori can't work right now, if the bridge knows of anything.
 final  SesoriAgentOutage? sesoriOutage;
/// The agents on the roster, oldest first.
 final  List<AgentsRow> _agents;
/// The agents on the roster, oldest first.
 List<AgentsRow> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}

/// The agents Sesori retired, oldest first; their pages still open.
 final  List<SesoriAgentSummary> _retired;
/// The agents Sesori retired, oldest first; their pages still open.
 List<SesoriAgentSummary> get retired {
  if (_retired is EqualUnmodifiableListView) return _retired;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_retired);
}


/// Create a copy of AgentsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentsLoadedCopyWith<AgentsLoaded> get copyWith => _$AgentsLoadedCopyWithImpl<AgentsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentsLoaded&&(identical(other.sesori, sesori) || other.sesori == sesori)&&(identical(other.sesoriOutage, sesoriOutage) || other.sesoriOutage == sesoriOutage)&&const DeepCollectionEquality().equals(other.agents, _agents)&&const DeepCollectionEquality().equals(other.retired, _retired));
}


@override
int get hashCode {
    return Object.hash(runtimeType,sesori,sesoriOutage,const DeepCollectionEquality().hash(_agents),const DeepCollectionEquality().hash(_retired));
}

@override
String toString() {
    return 'AgentsState.loaded(sesori: $sesori, sesoriOutage: $sesoriOutage, agents: $agents, retired: $retired)';
}


}

/// @nodoc
abstract mixin class $AgentsLoadedCopyWith<$Res> implements $AgentsStateCopyWith<$Res> {
  factory $AgentsLoadedCopyWith(AgentsLoaded value, $Res Function(AgentsLoaded) _then) = _$AgentsLoadedCopyWithImpl;
@useResult
$Res call({
 SesoriAgentActivity? sesori, SesoriAgentOutage? sesoriOutage, List<AgentsRow> agents, List<SesoriAgentSummary> retired
});


$SesoriAgentActivityCopyWith<$Res>? get sesori;$SesoriAgentOutageCopyWith<$Res>? get sesoriOutage;

}
/// @nodoc
class _$AgentsLoadedCopyWithImpl<$Res>
    implements $AgentsLoadedCopyWith<$Res> {
  _$AgentsLoadedCopyWithImpl(this._self, this._then);

  final AgentsLoaded _self;
  final $Res Function(AgentsLoaded) _then;

/// Create a copy of AgentsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? sesori = freezed,Object? sesoriOutage = freezed,Object? agents = null,Object? retired = null,}) {
  return _then(AgentsLoaded(
sesori: freezed == sesori ? _self.sesori : sesori // ignore: cast_nullable_to_non_nullable
as SesoriAgentActivity?,sesoriOutage: freezed == sesoriOutage ? _self.sesoriOutage : sesoriOutage // ignore: cast_nullable_to_non_nullable
as SesoriAgentOutage?,agents: null == agents ? _self._agents : agents // ignore: cast_nullable_to_non_nullable
as List<AgentsRow>,retired: null == retired ? _self._retired : retired // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,
  ));
}

/// Create a copy of AgentsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentActivityCopyWith<$Res>? get sesori {
    if (_self.sesori == null) {
    return null;
  }

  return $SesoriAgentActivityCopyWith<$Res>(_self.sesori!, (value) {
    return _then(_self.copyWith(sesori: value));
  });
}/// Create a copy of AgentsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentOutageCopyWith<$Res>? get sesoriOutage {
    if (_self.sesoriOutage == null) {
    return null;
  }

  return $SesoriAgentOutageCopyWith<$Res>(_self.sesoriOutage!, (value) {
    return _then(_self.copyWith(sesoriOutage: value));
  });
}
}

/// @nodoc
mixin _$AgentsRow {

 SesoriAgentSummary get agent; SesoriAgentActivity get activity;/// When its next scheduled duty fires, in UTC milliseconds; null when it
/// has none, or the calendar could not be read.
 int? get nextDueAt;
/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentsRowCopyWith<AgentsRow> get copyWith => _$AgentsRowCopyWithImpl<AgentsRow>(this as AgentsRow, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as AgentsRow;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentsRow&&(identical(other.agent, _this.agent) || other.agent == _this.agent)&&(identical(other.activity, _this.activity) || other.activity == _this.activity)&&(identical(other.nextDueAt, _this.nextDueAt) || other.nextDueAt == _this.nextDueAt));
}


@override
int get hashCode {
  final _this = this as AgentsRow;
  return Object.hash(runtimeType,_this.agent,_this.activity,_this.nextDueAt);
}

@override
String toString() {
  final _this = this as AgentsRow;
  return 'AgentsRow(agent: ${_this.agent}, activity: ${_this.activity}, nextDueAt: ${_this.nextDueAt})';
}


}

/// @nodoc
abstract mixin class $AgentsRowCopyWith<$Res>  {
  factory $AgentsRowCopyWith(AgentsRow value, $Res Function(AgentsRow) _then) = _$AgentsRowCopyWithImpl;
@useResult
$Res call({
 SesoriAgentSummary agent, SesoriAgentActivity activity, int? nextDueAt
});


$SesoriAgentSummaryCopyWith<$Res> get agent;$SesoriAgentActivityCopyWith<$Res> get activity;

}
/// @nodoc
class _$AgentsRowCopyWithImpl<$Res>
    implements $AgentsRowCopyWith<$Res> {
  _$AgentsRowCopyWithImpl(this._self, this._then);

  final AgentsRow _self;
  final $Res Function(AgentsRow) _then;

/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agent = null,Object? activity = null,Object? nextDueAt = freezed,}) {
  return _then(AgentsRow(
agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as SesoriAgentSummary,activity: null == activity ? _self.activity : activity // ignore: cast_nullable_to_non_nullable
as SesoriAgentActivity,nextDueAt: freezed == nextDueAt ? _self.nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}
/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSummaryCopyWith<$Res> get agent {
  
  return $SesoriAgentSummaryCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
  });
}/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentActivityCopyWith<$Res> get activity {
  
  return $SesoriAgentActivityCopyWith<$Res>(_self.activity, (value) {
    return _then(_self.copyWith(activity: value));
  });
}
}



/// @nodoc


class _AgentsRow implements AgentsRow {
  const _AgentsRow({required this.agent, required this.activity, required this.nextDueAt});
  

@override final  SesoriAgentSummary agent;
@override final  SesoriAgentActivity activity;
/// When its next scheduled duty fires, in UTC milliseconds; null when it
/// has none, or the calendar could not be read.
@override final  int? nextDueAt;

/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AgentsRowCopyWith<_AgentsRow> get copyWith => __$AgentsRowCopyWithImpl<_AgentsRow>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AgentsRow&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.activity, activity) || other.activity == activity)&&(identical(other.nextDueAt, nextDueAt) || other.nextDueAt == nextDueAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agent,activity,nextDueAt);
}

@override
String toString() {
    return 'AgentsRow(agent: $agent, activity: $activity, nextDueAt: $nextDueAt)';
}


}

/// @nodoc
abstract mixin class _$AgentsRowCopyWith<$Res> implements $AgentsRowCopyWith<$Res> {
  factory _$AgentsRowCopyWith(_AgentsRow value, $Res Function(_AgentsRow) _then) = __$AgentsRowCopyWithImpl;
@override @useResult
$Res call({
 SesoriAgentSummary agent, SesoriAgentActivity activity, int? nextDueAt
});


@override $SesoriAgentSummaryCopyWith<$Res> get agent;@override $SesoriAgentActivityCopyWith<$Res> get activity;

}
/// @nodoc
class __$AgentsRowCopyWithImpl<$Res>
    implements _$AgentsRowCopyWith<$Res> {
  __$AgentsRowCopyWithImpl(this._self, this._then);

  final _AgentsRow _self;
  final $Res Function(_AgentsRow) _then;

/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agent = null,Object? activity = null,Object? nextDueAt = freezed,}) {
  return _then(_AgentsRow(
agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as SesoriAgentSummary,activity: null == activity ? _self.activity : activity // ignore: cast_nullable_to_non_nullable
as SesoriAgentActivity,nextDueAt: freezed == nextDueAt ? _self.nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSummaryCopyWith<$Res> get agent {
  
  return $SesoriAgentSummaryCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
  });
}/// Create a copy of AgentsRow
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentActivityCopyWith<$Res> get activity {
  
  return $SesoriAgentActivityCopyWith<$Res>(_self.activity, (value) {
    return _then(_self.copyWith(activity: value));
  });
}
}

// dart format on
