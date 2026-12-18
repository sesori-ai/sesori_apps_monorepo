// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_agent_loads.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriAgentRoster {

 List<SesoriAgentSummary> get agents; Map<String, int> get nextDueAt;
/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentRosterCopyWith<SesoriAgentRoster> get copyWith => _$SesoriAgentRosterCopyWithImpl<SesoriAgentRoster>(this as SesoriAgentRoster, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriAgentRoster;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentRoster&&const DeepCollectionEquality().equals(other.agents, _this.agents)&&const DeepCollectionEquality().equals(other.nextDueAt, _this.nextDueAt));
}


@override
int get hashCode {
  final _this = this as SesoriAgentRoster;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.agents),const DeepCollectionEquality().hash(_this.nextDueAt));
}

@override
String toString() {
  final _this = this as SesoriAgentRoster;
  return 'SesoriAgentRoster(agents: ${_this.agents}, nextDueAt: ${_this.nextDueAt})';
}


}

/// @nodoc
abstract mixin class $SesoriAgentRosterCopyWith<$Res>  {
  factory $SesoriAgentRosterCopyWith(SesoriAgentRoster value, $Res Function(SesoriAgentRoster) _then) = _$SesoriAgentRosterCopyWithImpl;
@useResult
$Res call({
 List<SesoriAgentSummary> agents, Map<String, int> nextDueAt
});




}
/// @nodoc
class _$SesoriAgentRosterCopyWithImpl<$Res>
    implements $SesoriAgentRosterCopyWith<$Res> {
  _$SesoriAgentRosterCopyWithImpl(this._self, this._then);

  final SesoriAgentRoster _self;
  final $Res Function(SesoriAgentRoster) _then;

/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agents = null,Object? nextDueAt = null,}) {
  return _then(SesoriAgentRoster(
agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,nextDueAt: null == nextDueAt ? _self.nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as Map<String, int>,
  ));
}

}



/// @nodoc


class _SesoriAgentRoster implements SesoriAgentRoster {
  const _SesoriAgentRoster({required  List<SesoriAgentSummary> agents, required  Map<String, int> nextDueAt}): _agents = agents,_nextDueAt = nextDueAt;
  

 final  List<SesoriAgentSummary> _agents;
@override List<SesoriAgentSummary> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}

 final  Map<String, int> _nextDueAt;
@override Map<String, int> get nextDueAt {
  if (_nextDueAt is EqualUnmodifiableMapView) return _nextDueAt;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_nextDueAt);
}


/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriAgentRosterCopyWith<_SesoriAgentRoster> get copyWith => __$SesoriAgentRosterCopyWithImpl<_SesoriAgentRoster>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriAgentRoster&&const DeepCollectionEquality().equals(other.agents, _agents)&&const DeepCollectionEquality().equals(other.nextDueAt, _nextDueAt));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_agents),const DeepCollectionEquality().hash(_nextDueAt));
}

@override
String toString() {
    return 'SesoriAgentRoster(agents: $agents, nextDueAt: $nextDueAt)';
}


}

/// @nodoc
abstract mixin class _$SesoriAgentRosterCopyWith<$Res> implements $SesoriAgentRosterCopyWith<$Res> {
  factory _$SesoriAgentRosterCopyWith(_SesoriAgentRoster value, $Res Function(_SesoriAgentRoster) _then) = __$SesoriAgentRosterCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriAgentSummary> agents, Map<String, int> nextDueAt
});




}
/// @nodoc
class __$SesoriAgentRosterCopyWithImpl<$Res>
    implements _$SesoriAgentRosterCopyWith<$Res> {
  __$SesoriAgentRosterCopyWithImpl(this._self, this._then);

  final _SesoriAgentRoster _self;
  final $Res Function(_SesoriAgentRoster) _then;

/// Create a copy of SesoriAgentRoster
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agents = null,Object? nextDueAt = null,}) {
  return _then(_SesoriAgentRoster(
agents: null == agents ? _self._agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,nextDueAt: null == nextDueAt ? _self._nextDueAt : nextDueAt // ignore: cast_nullable_to_non_nullable
as Map<String, int>,
  ));
}


}

/// @nodoc
mixin _$SesoriAgentPage {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentPage);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentPage()';
}


}

/// @nodoc
class $SesoriAgentPageCopyWith<$Res>  {
$SesoriAgentPageCopyWith(SesoriAgentPage _, $Res Function(SesoriAgentPage) __);
}



/// @nodoc


class SesoriAgentPageFound implements SesoriAgentPage {
  const SesoriAgentPageFound({required this.agent, required this.projectId, required this.canSetModel, required  Map<String, List<HarnessAccountSummary>> accounts, required  List<SesoriEligibleHarness> harnesses, required  List<SesoriWorkItem> work, required  List<SessionWakeUp> wakeUps, required this.pullRequests, required  List<SesoriCalendarDuty> recurring, required this.skills}): _accounts = accounts,_harnesses = harnesses,_work = work,_wakeUps = wakeUps,_recurring = recurring;
  

 final  SesoriAgentSummary agent;
/// The project its session belongs to, which opens the session.
 final  String projectId;
/// Whether the bridge can set the agent's model from the app.
 final  bool canSetModel;
/// The added accounts it can run on beside the computer's own login, by
/// harness plugin id, for its harness and the ones in [harnesses]; empty
/// when the bridge cannot switch its account.
 final  Map<String, List<HarnessAccountSummary>> _accounts;
/// The added accounts it can run on beside the computer's own login, by
/// harness plugin id, for its harness and the ones in [harnesses]; empty
/// when the bridge cannot switch its account.
 Map<String, List<HarnessAccountSummary>> get accounts {
  if (_accounts is EqualUnmodifiableMapView) return _accounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_accounts);
}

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

 final  List<SesoriWorkItem> _work;
 List<SesoriWorkItem> get work {
  if (_work is EqualUnmodifiableListView) return _work;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_work);
}

/// The wake-ups it set for its session, soonest first.
 final  List<SessionWakeUp> _wakeUps;
/// The wake-ups it set for its session, soonest first.
 List<SessionWakeUp> get wakeUps {
  if (_wakeUps is EqualUnmodifiableListView) return _wakeUps;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_wakeUps);
}

 final  ApiResponse<List<SesoriPullRequest>> pullRequests;
 final  List<SesoriCalendarDuty> _recurring;
 List<SesoriCalendarDuty> get recurring {
  if (_recurring is EqualUnmodifiableListView) return _recurring;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_recurring);
}

 final  SesoriAgentSkills skills;

/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriAgentPageFoundCopyWith<SesoriAgentPageFound> get copyWith => _$SesoriAgentPageFoundCopyWithImpl<SesoriAgentPageFound>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentPageFound&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.canSetModel, canSetModel) || other.canSetModel == canSetModel)&&const DeepCollectionEquality().equals(other.accounts, _accounts)&&const DeepCollectionEquality().equals(other.harnesses, _harnesses)&&const DeepCollectionEquality().equals(other.work, _work)&&const DeepCollectionEquality().equals(other.wakeUps, _wakeUps)&&(identical(other.pullRequests, pullRequests) || other.pullRequests == pullRequests)&&const DeepCollectionEquality().equals(other.recurring, _recurring)&&(identical(other.skills, skills) || other.skills == skills));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agent,projectId,canSetModel,const DeepCollectionEquality().hash(_accounts),const DeepCollectionEquality().hash(_harnesses),const DeepCollectionEquality().hash(_work),const DeepCollectionEquality().hash(_wakeUps),pullRequests,const DeepCollectionEquality().hash(_recurring),skills);
}

@override
String toString() {
    return 'SesoriAgentPage.found(agent: $agent, projectId: $projectId, canSetModel: $canSetModel, accounts: $accounts, harnesses: $harnesses, work: $work, wakeUps: $wakeUps, pullRequests: $pullRequests, recurring: $recurring, skills: $skills)';
}


}

/// @nodoc
abstract mixin class $SesoriAgentPageFoundCopyWith<$Res> implements $SesoriAgentPageCopyWith<$Res> {
  factory $SesoriAgentPageFoundCopyWith(SesoriAgentPageFound value, $Res Function(SesoriAgentPageFound) _then) = _$SesoriAgentPageFoundCopyWithImpl;
@useResult
$Res call({
 SesoriAgentSummary agent, String projectId, bool canSetModel, Map<String, List<HarnessAccountSummary>> accounts, List<SesoriEligibleHarness> harnesses, List<SesoriWorkItem> work, List<SessionWakeUp> wakeUps, ApiResponse<List<SesoriPullRequest>> pullRequests, List<SesoriCalendarDuty> recurring, SesoriAgentSkills skills
});


$SesoriAgentSummaryCopyWith<$Res> get agent;$ApiResponseCopyWith<List<SesoriPullRequest>, $Res> get pullRequests;$SesoriAgentSkillsCopyWith<$Res> get skills;

}
/// @nodoc
class _$SesoriAgentPageFoundCopyWithImpl<$Res>
    implements $SesoriAgentPageFoundCopyWith<$Res> {
  _$SesoriAgentPageFoundCopyWithImpl(this._self, this._then);

  final SesoriAgentPageFound _self;
  final $Res Function(SesoriAgentPageFound) _then;

/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agent = null,Object? projectId = null,Object? canSetModel = null,Object? accounts = null,Object? harnesses = null,Object? work = null,Object? wakeUps = null,Object? pullRequests = null,Object? recurring = null,Object? skills = null,}) {
  return _then(SesoriAgentPageFound(
agent: null == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as SesoriAgentSummary,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,canSetModel: null == canSetModel ? _self.canSetModel : canSetModel // ignore: cast_nullable_to_non_nullable
as bool,accounts: null == accounts ? _self._accounts : accounts // ignore: cast_nullable_to_non_nullable
as Map<String, List<HarnessAccountSummary>>,harnesses: null == harnesses ? _self._harnesses : harnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,work: null == work ? _self._work : work // ignore: cast_nullable_to_non_nullable
as List<SesoriWorkItem>,wakeUps: null == wakeUps ? _self._wakeUps : wakeUps // ignore: cast_nullable_to_non_nullable
as List<SessionWakeUp>,pullRequests: null == pullRequests ? _self.pullRequests : pullRequests // ignore: cast_nullable_to_non_nullable
as ApiResponse<List<SesoriPullRequest>>,recurring: null == recurring ? _self._recurring : recurring // ignore: cast_nullable_to_non_nullable
as List<SesoriCalendarDuty>,skills: null == skills ? _self.skills : skills // ignore: cast_nullable_to_non_nullable
as SesoriAgentSkills,
  ));
}

/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSummaryCopyWith<$Res> get agent {
  
  return $SesoriAgentSummaryCopyWith<$Res>(_self.agent, (value) {
    return _then(_self.copyWith(agent: value));
  });
}/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$ApiResponseCopyWith<List<SesoriPullRequest>, $Res> get pullRequests {
  
  return $ApiResponseCopyWith<List<SesoriPullRequest>, $Res>(_self.pullRequests, (value) {
    return _then(_self.copyWith(pullRequests: value));
  });
}/// Create a copy of SesoriAgentPage
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriAgentSkillsCopyWith<$Res> get skills {
  
  return $SesoriAgentSkillsCopyWith<$Res>(_self.skills, (value) {
    return _then(_self.copyWith(skills: value));
  });
}
}

/// @nodoc


class SesoriAgentPageMissing implements SesoriAgentPage {
  const SesoriAgentPageMissing();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriAgentPageMissing);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriAgentPage.missing()';
}


}




/// @nodoc
mixin _$SesoriOrchestratorAi {

/// The session this was read from; a change made for another one, such
/// as before Sesori moved, does not apply here.
 String get sessionId;/// The harness its session runs on.
 String get pluginId;/// The model and effort it runs on, or null while its session has none
/// stored.
 AgentModel? get model;/// The added account it runs on, or null on the computer's own login.
 String? get accountId;/// The added accounts it can run on beside the computer's own login, by
/// harness plugin id, for its harness and every harness it can move to.
 Map<String, List<HarnessAccountSummary>> get accounts;
/// Create a copy of SesoriOrchestratorAi
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriOrchestratorAiCopyWith<SesoriOrchestratorAi> get copyWith => _$SesoriOrchestratorAiCopyWithImpl<SesoriOrchestratorAi>(this as SesoriOrchestratorAi, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriOrchestratorAi;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriOrchestratorAi&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId)&&const DeepCollectionEquality().equals(other.accounts, _this.accounts));
}


@override
int get hashCode {
  final _this = this as SesoriOrchestratorAi;
  return Object.hash(runtimeType,_this.sessionId,_this.pluginId,_this.model,_this.accountId,const DeepCollectionEquality().hash(_this.accounts));
}

@override
String toString() {
  final _this = this as SesoriOrchestratorAi;
  return 'SesoriOrchestratorAi(sessionId: ${_this.sessionId}, pluginId: ${_this.pluginId}, model: ${_this.model}, accountId: ${_this.accountId}, accounts: ${_this.accounts})';
}


}

/// @nodoc
abstract mixin class $SesoriOrchestratorAiCopyWith<$Res>  {
  factory $SesoriOrchestratorAiCopyWith(SesoriOrchestratorAi value, $Res Function(SesoriOrchestratorAi) _then) = _$SesoriOrchestratorAiCopyWithImpl;
@useResult
$Res call({
 String sessionId, String pluginId, AgentModel? model, String? accountId, Map<String, List<HarnessAccountSummary>> accounts
});


$AgentModelCopyWith<$Res>? get model;

}
/// @nodoc
class _$SesoriOrchestratorAiCopyWithImpl<$Res>
    implements $SesoriOrchestratorAiCopyWith<$Res> {
  _$SesoriOrchestratorAiCopyWithImpl(this._self, this._then);

  final SesoriOrchestratorAi _self;
  final $Res Function(SesoriOrchestratorAi) _then;

/// Create a copy of SesoriOrchestratorAi
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? pluginId = null,Object? model = freezed,Object? accountId = freezed,Object? accounts = null,}) {
  return _then(SesoriOrchestratorAi(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,accounts: null == accounts ? _self.accounts : accounts // ignore: cast_nullable_to_non_nullable
as Map<String, List<HarnessAccountSummary>>,
  ));
}
/// Create a copy of SesoriOrchestratorAi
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


class _SesoriOrchestratorAi implements SesoriOrchestratorAi {
  const _SesoriOrchestratorAi({required this.sessionId, required this.pluginId, required this.model, required this.accountId, required  Map<String, List<HarnessAccountSummary>> accounts}): _accounts = accounts;
  

/// The session this was read from; a change made for another one, such
/// as before Sesori moved, does not apply here.
@override final  String sessionId;
/// The harness its session runs on.
@override final  String pluginId;
/// The model and effort it runs on, or null while its session has none
/// stored.
@override final  AgentModel? model;
/// The added account it runs on, or null on the computer's own login.
@override final  String? accountId;
/// The added accounts it can run on beside the computer's own login, by
/// harness plugin id, for its harness and every harness it can move to.
 final  Map<String, List<HarnessAccountSummary>> _accounts;
/// The added accounts it can run on beside the computer's own login, by
/// harness plugin id, for its harness and every harness it can move to.
@override Map<String, List<HarnessAccountSummary>> get accounts {
  if (_accounts is EqualUnmodifiableMapView) return _accounts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_accounts);
}


/// Create a copy of SesoriOrchestratorAi
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriOrchestratorAiCopyWith<_SesoriOrchestratorAi> get copyWith => __$SesoriOrchestratorAiCopyWithImpl<_SesoriOrchestratorAi>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriOrchestratorAi&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.model, model) || other.model == model)&&(identical(other.accountId, accountId) || other.accountId == accountId)&&const DeepCollectionEquality().equals(other.accounts, _accounts));
}


@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,pluginId,model,accountId,const DeepCollectionEquality().hash(_accounts));
}

@override
String toString() {
    return 'SesoriOrchestratorAi(sessionId: $sessionId, pluginId: $pluginId, model: $model, accountId: $accountId, accounts: $accounts)';
}


}

/// @nodoc
abstract mixin class _$SesoriOrchestratorAiCopyWith<$Res> implements $SesoriOrchestratorAiCopyWith<$Res> {
  factory _$SesoriOrchestratorAiCopyWith(_SesoriOrchestratorAi value, $Res Function(_SesoriOrchestratorAi) _then) = __$SesoriOrchestratorAiCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String pluginId, AgentModel? model, String? accountId, Map<String, List<HarnessAccountSummary>> accounts
});


@override $AgentModelCopyWith<$Res>? get model;

}
/// @nodoc
class __$SesoriOrchestratorAiCopyWithImpl<$Res>
    implements _$SesoriOrchestratorAiCopyWith<$Res> {
  __$SesoriOrchestratorAiCopyWithImpl(this._self, this._then);

  final _SesoriOrchestratorAi _self;
  final $Res Function(_SesoriOrchestratorAi) _then;

/// Create a copy of SesoriOrchestratorAi
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? pluginId = null,Object? model = freezed,Object? accountId = freezed,Object? accounts = null,}) {
  return _then(_SesoriOrchestratorAi(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as AgentModel?,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,accounts: null == accounts ? _self._accounts : accounts // ignore: cast_nullable_to_non_nullable
as Map<String, List<HarnessAccountSummary>>,
  ));
}

/// Create a copy of SesoriOrchestratorAi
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
mixin _$SesoriProfileCalendar {

 SesoriCalendar get calendar; Map<String, String> get agentNames;
/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriProfileCalendarCopyWith<SesoriProfileCalendar> get copyWith => _$SesoriProfileCalendarCopyWithImpl<SesoriProfileCalendar>(this as SesoriProfileCalendar, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriProfileCalendar;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriProfileCalendar&&(identical(other.calendar, _this.calendar) || other.calendar == _this.calendar)&&const DeepCollectionEquality().equals(other.agentNames, _this.agentNames));
}


@override
int get hashCode {
  final _this = this as SesoriProfileCalendar;
  return Object.hash(runtimeType,_this.calendar,const DeepCollectionEquality().hash(_this.agentNames));
}

@override
String toString() {
  final _this = this as SesoriProfileCalendar;
  return 'SesoriProfileCalendar(calendar: ${_this.calendar}, agentNames: ${_this.agentNames})';
}


}

/// @nodoc
abstract mixin class $SesoriProfileCalendarCopyWith<$Res>  {
  factory $SesoriProfileCalendarCopyWith(SesoriProfileCalendar value, $Res Function(SesoriProfileCalendar) _then) = _$SesoriProfileCalendarCopyWithImpl;
@useResult
$Res call({
 SesoriCalendar calendar, Map<String, String> agentNames
});


$SesoriCalendarCopyWith<$Res> get calendar;

}
/// @nodoc
class _$SesoriProfileCalendarCopyWithImpl<$Res>
    implements $SesoriProfileCalendarCopyWith<$Res> {
  _$SesoriProfileCalendarCopyWithImpl(this._self, this._then);

  final SesoriProfileCalendar _self;
  final $Res Function(SesoriProfileCalendar) _then;

/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? calendar = null,Object? agentNames = null,}) {
  return _then(SesoriProfileCalendar(
calendar: null == calendar ? _self.calendar : calendar // ignore: cast_nullable_to_non_nullable
as SesoriCalendar,agentNames: null == agentNames ? _self.agentNames : agentNames // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}
/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriCalendarCopyWith<$Res> get calendar {
  
  return $SesoriCalendarCopyWith<$Res>(_self.calendar, (value) {
    return _then(_self.copyWith(calendar: value));
  });
}
}



/// @nodoc


class _SesoriProfileCalendar implements SesoriProfileCalendar {
  const _SesoriProfileCalendar({required this.calendar, required  Map<String, String> agentNames}): _agentNames = agentNames;
  

@override final  SesoriCalendar calendar;
 final  Map<String, String> _agentNames;
@override Map<String, String> get agentNames {
  if (_agentNames is EqualUnmodifiableMapView) return _agentNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_agentNames);
}


/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriProfileCalendarCopyWith<_SesoriProfileCalendar> get copyWith => __$SesoriProfileCalendarCopyWithImpl<_SesoriProfileCalendar>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriProfileCalendar&&(identical(other.calendar, calendar) || other.calendar == calendar)&&const DeepCollectionEquality().equals(other.agentNames, _agentNames));
}


@override
int get hashCode {
    return Object.hash(runtimeType,calendar,const DeepCollectionEquality().hash(_agentNames));
}

@override
String toString() {
    return 'SesoriProfileCalendar(calendar: $calendar, agentNames: $agentNames)';
}


}

/// @nodoc
abstract mixin class _$SesoriProfileCalendarCopyWith<$Res> implements $SesoriProfileCalendarCopyWith<$Res> {
  factory _$SesoriProfileCalendarCopyWith(_SesoriProfileCalendar value, $Res Function(_SesoriProfileCalendar) _then) = __$SesoriProfileCalendarCopyWithImpl;
@override @useResult
$Res call({
 SesoriCalendar calendar, Map<String, String> agentNames
});


@override $SesoriCalendarCopyWith<$Res> get calendar;

}
/// @nodoc
class __$SesoriProfileCalendarCopyWithImpl<$Res>
    implements _$SesoriProfileCalendarCopyWith<$Res> {
  __$SesoriProfileCalendarCopyWithImpl(this._self, this._then);

  final _SesoriProfileCalendar _self;
  final $Res Function(_SesoriProfileCalendar) _then;

/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? calendar = null,Object? agentNames = null,}) {
  return _then(_SesoriProfileCalendar(
calendar: null == calendar ? _self.calendar : calendar // ignore: cast_nullable_to_non_nullable
as SesoriCalendar,agentNames: null == agentNames ? _self._agentNames : agentNames // ignore: cast_nullable_to_non_nullable
as Map<String, String>,
  ));
}

/// Create a copy of SesoriProfileCalendar
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriCalendarCopyWith<$Res> get calendar {
  
  return $SesoriCalendarCopyWith<$Res>(_self.calendar, (value) {
    return _then(_self.copyWith(calendar: value));
  });
}
}

/// @nodoc
mixin _$SesoriProfileSkills {

/// Oldest first, without Sesori.
 List<SesoriAgentSummary> get agents;/// The skills Sesori and every agent load, newest first.
 List<SesoriSkill> get everyone;/// The skills only Sesori loads, newest first.
 List<SesoriSkill> get sesoriOnly;/// Each agent's own skills, newest first, by agent id, with an entry for
/// every agent.
 Map<String, List<SesoriSkill>> get byAgent;
/// Create a copy of SesoriProfileSkills
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriProfileSkillsCopyWith<SesoriProfileSkills> get copyWith => _$SesoriProfileSkillsCopyWithImpl<SesoriProfileSkills>(this as SesoriProfileSkills, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SesoriProfileSkills;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriProfileSkills&&const DeepCollectionEquality().equals(other.agents, _this.agents)&&const DeepCollectionEquality().equals(other.everyone, _this.everyone)&&const DeepCollectionEquality().equals(other.sesoriOnly, _this.sesoriOnly)&&const DeepCollectionEquality().equals(other.byAgent, _this.byAgent));
}


@override
int get hashCode {
  final _this = this as SesoriProfileSkills;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.agents),const DeepCollectionEquality().hash(_this.everyone),const DeepCollectionEquality().hash(_this.sesoriOnly),const DeepCollectionEquality().hash(_this.byAgent));
}

@override
String toString() {
  final _this = this as SesoriProfileSkills;
  return 'SesoriProfileSkills(agents: ${_this.agents}, everyone: ${_this.everyone}, sesoriOnly: ${_this.sesoriOnly}, byAgent: ${_this.byAgent})';
}


}

/// @nodoc
abstract mixin class $SesoriProfileSkillsCopyWith<$Res>  {
  factory $SesoriProfileSkillsCopyWith(SesoriProfileSkills value, $Res Function(SesoriProfileSkills) _then) = _$SesoriProfileSkillsCopyWithImpl;
@useResult
$Res call({
 List<SesoriAgentSummary> agents, List<SesoriSkill> everyone, List<SesoriSkill> sesoriOnly, Map<String, List<SesoriSkill>> byAgent
});




}
/// @nodoc
class _$SesoriProfileSkillsCopyWithImpl<$Res>
    implements $SesoriProfileSkillsCopyWith<$Res> {
  _$SesoriProfileSkillsCopyWithImpl(this._self, this._then);

  final SesoriProfileSkills _self;
  final $Res Function(SesoriProfileSkills) _then;

/// Create a copy of SesoriProfileSkills
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agents = null,Object? everyone = null,Object? sesoriOnly = null,Object? byAgent = null,}) {
  return _then(SesoriProfileSkills(
agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,everyone: null == everyone ? _self.everyone : everyone // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,sesoriOnly: null == sesoriOnly ? _self.sesoriOnly : sesoriOnly // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,byAgent: null == byAgent ? _self.byAgent : byAgent // ignore: cast_nullable_to_non_nullable
as Map<String, List<SesoriSkill>>,
  ));
}

}



/// @nodoc


class _SesoriProfileSkills implements SesoriProfileSkills {
  const _SesoriProfileSkills({required  List<SesoriAgentSummary> agents, required  List<SesoriSkill> everyone, required  List<SesoriSkill> sesoriOnly, required  Map<String, List<SesoriSkill>> byAgent}): _agents = agents,_everyone = everyone,_sesoriOnly = sesoriOnly,_byAgent = byAgent;
  

/// Oldest first, without Sesori.
 final  List<SesoriAgentSummary> _agents;
/// Oldest first, without Sesori.
@override List<SesoriAgentSummary> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}

/// The skills Sesori and every agent load, newest first.
 final  List<SesoriSkill> _everyone;
/// The skills Sesori and every agent load, newest first.
@override List<SesoriSkill> get everyone {
  if (_everyone is EqualUnmodifiableListView) return _everyone;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_everyone);
}

/// The skills only Sesori loads, newest first.
 final  List<SesoriSkill> _sesoriOnly;
/// The skills only Sesori loads, newest first.
@override List<SesoriSkill> get sesoriOnly {
  if (_sesoriOnly is EqualUnmodifiableListView) return _sesoriOnly;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sesoriOnly);
}

/// Each agent's own skills, newest first, by agent id, with an entry for
/// every agent.
 final  Map<String, List<SesoriSkill>> _byAgent;
/// Each agent's own skills, newest first, by agent id, with an entry for
/// every agent.
@override Map<String, List<SesoriSkill>> get byAgent {
  if (_byAgent is EqualUnmodifiableMapView) return _byAgent;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_byAgent);
}


/// Create a copy of SesoriProfileSkills
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriProfileSkillsCopyWith<_SesoriProfileSkills> get copyWith => __$SesoriProfileSkillsCopyWithImpl<_SesoriProfileSkills>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriProfileSkills&&const DeepCollectionEquality().equals(other.agents, _agents)&&const DeepCollectionEquality().equals(other.everyone, _everyone)&&const DeepCollectionEquality().equals(other.sesoriOnly, _sesoriOnly)&&const DeepCollectionEquality().equals(other.byAgent, _byAgent));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_agents),const DeepCollectionEquality().hash(_everyone),const DeepCollectionEquality().hash(_sesoriOnly),const DeepCollectionEquality().hash(_byAgent));
}

@override
String toString() {
    return 'SesoriProfileSkills(agents: $agents, everyone: $everyone, sesoriOnly: $sesoriOnly, byAgent: $byAgent)';
}


}

/// @nodoc
abstract mixin class _$SesoriProfileSkillsCopyWith<$Res> implements $SesoriProfileSkillsCopyWith<$Res> {
  factory _$SesoriProfileSkillsCopyWith(_SesoriProfileSkills value, $Res Function(_SesoriProfileSkills) _then) = __$SesoriProfileSkillsCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriAgentSummary> agents, List<SesoriSkill> everyone, List<SesoriSkill> sesoriOnly, Map<String, List<SesoriSkill>> byAgent
});




}
/// @nodoc
class __$SesoriProfileSkillsCopyWithImpl<$Res>
    implements _$SesoriProfileSkillsCopyWith<$Res> {
  __$SesoriProfileSkillsCopyWithImpl(this._self, this._then);

  final _SesoriProfileSkills _self;
  final $Res Function(_SesoriProfileSkills) _then;

/// Create a copy of SesoriProfileSkills
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agents = null,Object? everyone = null,Object? sesoriOnly = null,Object? byAgent = null,}) {
  return _then(_SesoriProfileSkills(
agents: null == agents ? _self._agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,everyone: null == everyone ? _self._everyone : everyone // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,sesoriOnly: null == sesoriOnly ? _self._sesoriOnly : sesoriOnly // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,byAgent: null == byAgent ? _self._byAgent : byAgent // ignore: cast_nullable_to_non_nullable
as Map<String, List<SesoriSkill>>,
  ));
}


}

// dart format on
