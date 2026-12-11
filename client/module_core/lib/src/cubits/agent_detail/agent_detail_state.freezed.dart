// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'agent_detail_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AgentDetailState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentDetailState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentDetailState()';
}


}

/// @nodoc
class $AgentDetailStateCopyWith<$Res>  {
$AgentDetailStateCopyWith(AgentDetailState _, $Res Function(AgentDetailState) __);
}



/// @nodoc


class AgentDetailLoading implements AgentDetailState {
  const AgentDetailLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentDetailLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentDetailState.loading()';
}


}




/// @nodoc


class AgentDetailLoadFailed implements AgentDetailState {
  const AgentDetailLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentDetailLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentDetailState.loadFailed()';
}


}




/// @nodoc


class AgentDetailMissing implements AgentDetailState {
  const AgentDetailMissing();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentDetailMissing);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'AgentDetailState.missing()';
}


}




/// @nodoc


class AgentDetailLoaded implements AgentDetailState {
  const AgentDetailLoaded({required this.agent, required this.activity, required  List<SesoriAgentMessage> messages, required  List<SesoriWorkItem> openItems, required  List<SesoriWorkItem> blockedItems, required  List<SesoriWorkItem> doneItems, required  List<SessionWakeUp> wakeUps, required  List<SesoriPullRequest> pullRequests, required  List<SesoriCalendarDuty> recurring, required this.skills}): _messages = messages,_openItems = openItems,_blockedItems = blockedItems,_doneItems = doneItems,_wakeUps = wakeUps,_pullRequests = pullRequests,_recurring = recurring;
  

 final  SesoriAgentSummary agent;
 final  SesoriAgentActivity activity;
/// What it and Sesori said to each other, oldest first.
 final  List<SesoriAgentMessage> _messages;
/// What it and Sesori said to each other, oldest first.
 List<SesoriAgentMessage> get messages {
  if (_messages is EqualUnmodifiableListView) return _messages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_messages);
}

/// Its open work items, oldest first.
 final  List<SesoriWorkItem> _openItems;
/// Its open work items, oldest first.
 List<SesoriWorkItem> get openItems {
  if (_openItems is EqualUnmodifiableListView) return _openItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_openItems);
}

/// Its items that wait on something, oldest first.
 final  List<SesoriWorkItem> _blockedItems;
/// Its items that wait on something, oldest first.
 List<SesoriWorkItem> get blockedItems {
  if (_blockedItems is EqualUnmodifiableListView) return _blockedItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_blockedItems);
}

/// Its recently completed items, newest first.
 final  List<SesoriWorkItem> _doneItems;
/// Its recently completed items, newest first.
 List<SesoriWorkItem> get doneItems {
  if (_doneItems is EqualUnmodifiableListView) return _doneItems;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_doneItems);
}

/// The wake-ups it set for its session, soonest first.
 final  List<SessionWakeUp> _wakeUps;
/// The wake-ups it set for its session, soonest first.
 List<SessionWakeUp> get wakeUps {
  if (_wakeUps is EqualUnmodifiableListView) return _wakeUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_wakeUps);
}

/// The pull requests it watches, merged ones included.
 final  List<SesoriPullRequest> _pullRequests;
/// The pull requests it watches, merged ones included.
 List<SesoriPullRequest> get pullRequests {
  if (_pullRequests is EqualUnmodifiableListView) return _pullRequests;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_pullRequests);
}

/// The duties that add items to its list, oldest first.
 final  List<SesoriCalendarDuty> _recurring;
/// The duties that add items to its list, oldest first.
 List<SesoriCalendarDuty> get recurring {
  if (_recurring is EqualUnmodifiableListView) return _recurring;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recurring);
}

 final  SesoriAgentSkills skills;

/// Create a copy of AgentDetailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentDetailLoadedCopyWith<AgentDetailLoaded> get copyWith => _$AgentDetailLoadedCopyWithImpl<AgentDetailLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentDetailLoaded&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.activity, activity) || other.activity == activity)&&const DeepCollectionEquality().equals(other.messages, _messages)&&const DeepCollectionEquality().equals(other.openItems, _openItems)&&const DeepCollectionEquality().equals(other.blockedItems, _blockedItems)&&const DeepCollectionEquality().equals(other.doneItems, _doneItems)&&const DeepCollectionEquality().equals(other.wakeUps, _wakeUps)&&const DeepCollectionEquality().equals(other.pullRequests, _pullRequests)&&const DeepCollectionEquality().equals(other.recurring, _recurring)&&(identical(other.skills, skills) || other.skills == skills));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agent,activity,const DeepCollectionEquality().hash(_messages),const DeepCollectionEquality().hash(_openItems),const DeepCollectionEquality().hash(_blockedItems),const DeepCollectionEquality().hash(_doneItems),const DeepCollectionEquality().hash(_wakeUps),const DeepCollectionEquality().hash(_pullRequests),const DeepCollectionEquality().hash(_recurring),skills);
}

@override
String toString() {
    return 'AgentDetailState.loaded(agent: $agent, activity: $activity, messages: $messages, openItems: $openItems, blockedItems: $blockedItems, doneItems: $doneItems, wakeUps: $wakeUps, pullRequests: $pullRequests, recurring: $recurring, skills: $skills)';
}


}

/// @nodoc
abstract mixin class $AgentDetailLoadedCopyWith<$Res> implements $AgentDetailStateCopyWith<$Res> {
  factory $AgentDetailLoadedCopyWith(AgentDetailLoaded value, $Res Function(AgentDetailLoaded) _then) = _$AgentDetailLoadedCopyWithImpl;
@useResult
$Res call({
 SesoriAgentSummary agent, SesoriAgentActivity activity, List<SesoriAgentMessage> messages, List<SesoriWorkItem> openItems, List<SesoriWorkItem> blockedItems, List<SesoriWorkItem> doneItems, List<SessionWakeUp> wakeUps, List<SesoriPullRequest> pullRequests, List<SesoriCalendarDuty> recurring, SesoriAgentSkills skills
});


$SesoriAgentSummaryCopyWith<$Res> get agent;$SesoriAgentActivityCopyWith<$Res> get activity;$SesoriAgentSkillsCopyWith<$Res> get skills;

}
/// @nodoc
class _$AgentDetailLoadedCopyWithImpl<$Res>
    implements $AgentDetailLoadedCopyWith<$Res> {
  _$AgentDetailLoadedCopyWithImpl(this._self, this._then);

  final AgentDetailLoaded _self;
  final $Res Function(AgentDetailLoaded) _then;

/// Create a copy of AgentDetailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agent = null,Object? activity = null,Object? messages = null,Object? openItems = null,Object? blockedItems = null,Object? doneItems = null,Object? wakeUps = null,Object? pullRequests = null,Object? recurring = null,Object? skills = null,}) {
  return _then(AgentDetailLoaded(
agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as SesoriAgentSummary,activity: null == activity ? _self.activity : activity // ignore: cast_nullable_to_non_nullable
as SesoriAgentActivity,messages: null == messages ? _self._messages : messages // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentMessage>,openItems: null == openItems ? _self._openItems : openItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,blockedItems: null == blockedItems ? _self._blockedItems : blockedItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,doneItems: null == doneItems ? _self._doneItems : doneItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,wakeUps: null == wakeUps ? _self._wakeUps : wakeUps // ignore: cast_nullable_to_non_nullable
as List<SessionWakeUp>,pullRequests: null == pullRequests ? _self._pullRequests : pullRequests // ignore: cast_nullable_to_non_nullable
as List<SesoriPullRequest>,recurring: null == recurring ? _self._recurring : recurring // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,skills: null == skills ? _self.skills : skills // ignore: cast_nullable_to_non_nullable
as SesoriAgentSkills,
  ));
}

/// Create a copy of AgentDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSummaryCopyWith<$Res> get agent {
  
  return $SesoriAgentSummaryCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
  });
}/// Create a copy of AgentDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentActivityCopyWith<$Res> get activity {
  
  return $SesoriAgentActivityCopyWith<$Res>(_self.activity, (value) {
    return _then(_self.copyWith(activity: value));
  });
}/// Create a copy of AgentDetailState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSkillsCopyWith<$Res> get skills {
  
  return $SesoriAgentSkillsCopyWith<$Res>(_self.skills, (value) {
    return _then(_self.copyWith(skills: value));
  });
}
}

// dart format on
