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
  const AgentDetailLoaded({required this.agent, required this.projectId, required this.account, required this.model, required this.canSetModel, required  List<HarnessAccountSummary> accounts, required this.computerAccountEmail, required  List<SesoriEligibleHarness> harnesses, required this.activity, required  List<SesoriWorkItem> openItems, required  List<SesoriWorkItem> blockedItems, required  List<SesoriWorkItem> doneItems, required  List<SessionWakeUp> wakeUps, required  List<SesoriPullRequest> pullRequests, required  List<SesoriCalendarDuty> recurring, required this.skills, required  List<SesoriAgentWorktree> worktrees}): _accounts = accounts,_harnesses = harnesses,_openItems = openItems,_blockedItems = blockedItems,_doneItems = doneItems,_wakeUps = wakeUps,_pullRequests = pullRequests,_recurring = recurring,_worktrees = worktrees;
  

 final  SesoriAgentSummary agent;
/// The project its session belongs to, which opens the session.
 final  String projectId;
/// The added account its session runs on; null on the computer's own
/// login.
 final  HarnessAccountSummary? account;
/// The model and effort its next turn runs on, or null when its session
/// has none stored yet.
 final  AgentModel? model;
/// Whether the bridge can set [model] from the app.
 final  bool canSetModel;
/// The added accounts of its harness it can switch to, beside the
/// computer's own login; empty when there are none or the bridge cannot
/// switch it.
 final  List<HarnessAccountSummary> _accounts;
/// The added accounts of its harness it can switch to, beside the
/// computer's own login; empty when there are none or the bridge cannot
/// switch it.
 List<HarnessAccountSummary> get accounts {
  if (_accounts is EqualUnmodifiableListView) return _accounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_accounts);
}

/// The email the computer's own login keeps, when its harness says.
 final  String? computerAccountEmail;
/// The harnesses the agent can move to, its own included; empty from a
/// bridge that cannot move it.
 final  List<SesoriEligibleHarness> _harnesses;
/// The harnesses the agent can move to, its own included; empty from a
/// bridge that cannot move it.
 List<SesoriEligibleHarness> get harnesses {
  if (_harnesses is EqualUnmodifiableListView) return _harnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_harnesses);
}

 final  SesoriAgentActivity activity;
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
/// The worktrees it made with `create_worktree`, oldest first, each with
/// what the bridge's cleanup would do with it. Empty until they load,
/// after the page first shows.
 final  List<SesoriAgentWorktree> _worktrees;
/// The worktrees it made with `create_worktree`, oldest first, each with
/// what the bridge's cleanup would do with it. Empty until they load,
/// after the page first shows.
 List<SesoriAgentWorktree> get worktrees {
  if (_worktrees is EqualUnmodifiableListView) return _worktrees;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_worktrees);
}


/// Create a copy of AgentDetailState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AgentDetailLoadedCopyWith<AgentDetailLoaded> get copyWith => _$AgentDetailLoadedCopyWithImpl<AgentDetailLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AgentDetailLoaded&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.account, account) || other.account == account)&&(identical(other.model, model) || other.model == model)&&(identical(other.canSetModel, canSetModel) || other.canSetModel == canSetModel)&&const DeepCollectionEquality().equals(other.accounts, _accounts)&&(identical(other.computerAccountEmail, computerAccountEmail) || other.computerAccountEmail == computerAccountEmail)&&const DeepCollectionEquality().equals(other.harnesses, _harnesses)&&(identical(other.activity, activity) || other.activity == activity)&&const DeepCollectionEquality().equals(other.openItems, _openItems)&&const DeepCollectionEquality().equals(other.blockedItems, _blockedItems)&&const DeepCollectionEquality().equals(other.doneItems, _doneItems)&&const DeepCollectionEquality().equals(other.wakeUps, _wakeUps)&&const DeepCollectionEquality().equals(other.pullRequests, _pullRequests)&&const DeepCollectionEquality().equals(other.recurring, _recurring)&&(identical(other.skills, skills) || other.skills == skills)&&const DeepCollectionEquality().equals(other.worktrees, _worktrees));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agent,projectId,account,model,canSetModel,const DeepCollectionEquality().hash(_accounts),computerAccountEmail,const DeepCollectionEquality().hash(_harnesses),activity,const DeepCollectionEquality().hash(_openItems),const DeepCollectionEquality().hash(_blockedItems),const DeepCollectionEquality().hash(_doneItems),const DeepCollectionEquality().hash(_wakeUps),const DeepCollectionEquality().hash(_pullRequests),const DeepCollectionEquality().hash(_recurring),skills,const DeepCollectionEquality().hash(_worktrees));
}

@override
String toString() {
    return 'AgentDetailState.loaded(agent: $agent, projectId: $projectId, account: $account, model: $model, canSetModel: $canSetModel, accounts: $accounts, computerAccountEmail: $computerAccountEmail, harnesses: $harnesses, activity: $activity, openItems: $openItems, blockedItems: $blockedItems, doneItems: $doneItems, wakeUps: $wakeUps, pullRequests: $pullRequests, recurring: $recurring, skills: $skills, worktrees: $worktrees)';
}


}

/// @nodoc
abstract mixin class $AgentDetailLoadedCopyWith<$Res> implements $AgentDetailStateCopyWith<$Res> {
  factory $AgentDetailLoadedCopyWith(AgentDetailLoaded value, $Res Function(AgentDetailLoaded) _then) = _$AgentDetailLoadedCopyWithImpl;
@useResult
$Res call({
 SesoriAgentSummary agent, String projectId, HarnessAccountSummary? account, AgentModel? model, bool canSetModel, List<HarnessAccountSummary> accounts, String? computerAccountEmail, List<SesoriEligibleHarness> harnesses, SesoriAgentActivity activity, List<SesoriWorkItem> openItems, List<SesoriWorkItem> blockedItems, List<SesoriWorkItem> doneItems, List<SessionWakeUp> wakeUps, List<SesoriPullRequest> pullRequests, List<SesoriCalendarDuty> recurring, SesoriAgentSkills skills, List<SesoriAgentWorktree> worktrees
});


$SesoriAgentSummaryCopyWith<$Res> get agent;$HarnessAccountSummaryCopyWith<$Res>? get account;$AgentModelCopyWith<$Res>? get model;$SesoriAgentActivityCopyWith<$Res> get activity;$SesoriAgentSkillsCopyWith<$Res> get skills;

}
/// @nodoc
class _$AgentDetailLoadedCopyWithImpl<$Res>
    implements $AgentDetailLoadedCopyWith<$Res> {
  _$AgentDetailLoadedCopyWithImpl(this._self, this._then);

  final AgentDetailLoaded _self;
  final $Res Function(AgentDetailLoaded) _then;

/// Create a copy of AgentDetailState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agent = null,Object? projectId = null,Object? account = freezed,Object? model = freezed,Object? canSetModel = null,Object? accounts = null,Object? computerAccountEmail = freezed,Object? harnesses = null,Object? activity = null,Object? openItems = null,Object? blockedItems = null,Object? doneItems = null,Object? wakeUps = null,Object? pullRequests = null,Object? recurring = null,Object? skills = null,Object? worktrees = null,}) {
  return _then(AgentDetailLoaded(
agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as SesoriAgentSummary,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,account: freezed == account ? _self.account : account // ignore: cast_nullable_to_non_nullable
as HarnessAccountSummary?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,canSetModel: null == canSetModel ? _self.canSetModel : canSetModel // ignore: cast_nullable_to_non_nullable
as bool,accounts: null == accounts ? _self._accounts : accounts // ignore: cast_nullable_to_non_nullable
as List<HarnessAccountSummary>,computerAccountEmail: freezed == computerAccountEmail ? _self.computerAccountEmail : computerAccountEmail // ignore: cast_nullable_to_non_nullable
as String?,harnesses: null == harnesses ? _self._harnesses : harnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,activity: null == activity ? _self.activity : activity // ignore: cast_nullable_to_non_nullable
as SesoriAgentActivity,openItems: null == openItems ? _self._openItems : openItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,blockedItems: null == blockedItems ? _self._blockedItems : blockedItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,doneItems: null == doneItems ? _self._doneItems : doneItems // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,wakeUps: null == wakeUps ? _self._wakeUps : wakeUps // ignore: cast_nullable_to_non_nullable
as List<SessionWakeUp>,pullRequests: null == pullRequests ? _self._pullRequests : pullRequests // ignore: cast_nullable_to_non_nullable
as List<SesoriPullRequest>,recurring: null == recurring ? _self._recurring : recurring // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,skills: null == skills ? _self.skills : skills // ignore: cast_nullable_to_non_nullable
as SesoriAgentSkills,worktrees: null == worktrees ? _self._worktrees : worktrees // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentWorktree>,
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
$HarnessAccountSummaryCopyWith<$Res>? get account {
    if (_self.account == null) {
    return null;
  }

  return $HarnessAccountSummaryCopyWith<$Res>(_self.account!, (value) {
    return _then(_self.copyWith(account: value));
  });
}/// Create a copy of AgentDetailState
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
