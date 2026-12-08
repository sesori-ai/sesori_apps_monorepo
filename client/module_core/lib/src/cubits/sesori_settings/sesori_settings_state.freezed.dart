// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_settings_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SesoriSettingsState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsState()';
}


}

/// @nodoc
class $SesoriSettingsStateCopyWith<$Res>  {
$SesoriSettingsStateCopyWith(SesoriSettingsState _, $Res Function(SesoriSettingsState) __);
}



/// @nodoc


class SesoriSettingsClosed implements SesoriSettingsState {
  const SesoriSettingsClosed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsClosed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsState.closed()';
}


}




/// @nodoc


class SesoriSettingsOpen implements SesoriSettingsState {
  const SesoriSettingsOpen({required this.profileName, required this.pluginId, required this.checkIns, required this.agents});
  

 final  String profileName;
/// The harness Sesori runs on in the open profile.
 final  String pluginId;
 final  SesoriCheckIns checkIns;
 final  SesoriSettingsAgents agents;

/// Create a copy of SesoriSettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSettingsOpenCopyWith<SesoriSettingsOpen> get copyWith => _$SesoriSettingsOpenCopyWithImpl<SesoriSettingsOpen>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsOpen&&(identical(other.profileName, profileName) || other.profileName == profileName)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.checkIns, checkIns) || other.checkIns == checkIns)&&(identical(other.agents, agents) || other.agents == agents));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profileName,pluginId,checkIns,agents);
}

@override
String toString() {
    return 'SesoriSettingsState.open(profileName: $profileName, pluginId: $pluginId, checkIns: $checkIns, agents: $agents)';
}


}

/// @nodoc
abstract mixin class $SesoriSettingsOpenCopyWith<$Res> implements $SesoriSettingsStateCopyWith<$Res> {
  factory $SesoriSettingsOpenCopyWith(SesoriSettingsOpen value, $Res Function(SesoriSettingsOpen) _then) = _$SesoriSettingsOpenCopyWithImpl;
@useResult
$Res call({
 String profileName, String pluginId, SesoriCheckIns checkIns, SesoriSettingsAgents agents
});


$SesoriCheckInsCopyWith<$Res> get checkIns;$SesoriSettingsAgentsCopyWith<$Res> get agents;

}
/// @nodoc
class _$SesoriSettingsOpenCopyWithImpl<$Res>
    implements $SesoriSettingsOpenCopyWith<$Res> {
  _$SesoriSettingsOpenCopyWithImpl(this._self, this._then);

  final SesoriSettingsOpen _self;
  final $Res Function(SesoriSettingsOpen) _then;

/// Create a copy of SesoriSettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profileName = null,Object? pluginId = null,Object? checkIns = null,Object? agents = null,}) {
  return _then(SesoriSettingsOpen(
profileName: null == profileName ? _self.profileName : profileName // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,checkIns: null == checkIns ? _self.checkIns : checkIns // ignore: cast_nullable_to_non_nullable
as SesoriCheckIns,agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as SesoriSettingsAgents,
  ));
}

/// Create a copy of SesoriSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriCheckInsCopyWith<$Res> get checkIns {
  
  return $SesoriCheckInsCopyWith<$Res>(_self.checkIns, (value) {
    return _then(_self.copyWith(checkIns: value));
  });
}/// Create a copy of SesoriSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriSettingsAgentsCopyWith<$Res> get agents {
  
  return $SesoriSettingsAgentsCopyWith<$Res>(_self.agents, (value) {
    return _then(_self.copyWith(agents: value));
  });
}
}

/// @nodoc
mixin _$SesoriCheckIns {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriCheckIns);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriCheckIns()';
}


}

/// @nodoc
class $SesoriCheckInsCopyWith<$Res>  {
$SesoriCheckInsCopyWith(SesoriCheckIns _, $Res Function(SesoriCheckIns) __);
}



/// @nodoc


class SesoriCheckInsLoading implements SesoriCheckIns {
  const SesoriCheckInsLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriCheckInsLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriCheckIns.loading()';
}


}




/// @nodoc


class SesoriCheckInsLoadFailed implements SesoriCheckIns {
  const SesoriCheckInsLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriCheckInsLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriCheckIns.loadFailed()';
}


}




/// @nodoc


class SesoriCheckInsLoaded implements SesoriCheckIns {
  const SesoriCheckInsLoaded({required this.settings, required this.problem});
  

/// As last edited. An edit saves once the edits settle.
 final  CheckInSettings settings;
/// Why the settings shown are not saved, or null when they are or soon
/// will be.
 final  SesoriCheckInsProblem? problem;

/// Create a copy of SesoriCheckIns
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriCheckInsLoadedCopyWith<SesoriCheckInsLoaded> get copyWith => _$SesoriCheckInsLoadedCopyWithImpl<SesoriCheckInsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriCheckInsLoaded&&(identical(other.settings, settings) || other.settings == settings)&&(identical(other.problem, problem) || other.problem == problem));
}


@override
int get hashCode {
    return Object.hash(runtimeType,settings,problem);
}

@override
String toString() {
    return 'SesoriCheckIns.loaded(settings: $settings, problem: $problem)';
}


}

/// @nodoc
abstract mixin class $SesoriCheckInsLoadedCopyWith<$Res> implements $SesoriCheckInsCopyWith<$Res> {
  factory $SesoriCheckInsLoadedCopyWith(SesoriCheckInsLoaded value, $Res Function(SesoriCheckInsLoaded) _then) = _$SesoriCheckInsLoadedCopyWithImpl;
@useResult
$Res call({
 CheckInSettings settings, SesoriCheckInsProblem? problem
});


$CheckInSettingsCopyWith<$Res> get settings;

}
/// @nodoc
class _$SesoriCheckInsLoadedCopyWithImpl<$Res>
    implements $SesoriCheckInsLoadedCopyWith<$Res> {
  _$SesoriCheckInsLoadedCopyWithImpl(this._self, this._then);

  final SesoriCheckInsLoaded _self;
  final $Res Function(SesoriCheckInsLoaded) _then;

/// Create a copy of SesoriCheckIns
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? settings = null,Object? problem = freezed,}) {
  return _then(SesoriCheckInsLoaded(
settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as CheckInSettings,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as SesoriCheckInsProblem?,
  ));
}

/// Create a copy of SesoriCheckIns
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CheckInSettingsCopyWith<$Res> get settings {
  
  return $CheckInSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}
}

/// @nodoc
mixin _$SesoriSettingsAgents {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAgents);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsAgents()';
}


}

/// @nodoc
class $SesoriSettingsAgentsCopyWith<$Res>  {
$SesoriSettingsAgentsCopyWith(SesoriSettingsAgents _, $Res Function(SesoriSettingsAgents) __);
}



/// @nodoc


class SesoriSettingsAgentsLoading implements SesoriSettingsAgents {
  const SesoriSettingsAgentsLoading();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAgentsLoading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsAgents.loading()';
}


}




/// @nodoc


class SesoriSettingsAgentsLoadFailed implements SesoriSettingsAgents {
  const SesoriSettingsAgentsLoadFailed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAgentsLoadFailed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsAgents.loadFailed()';
}


}




/// @nodoc


class SesoriSettingsAgentsLoaded implements SesoriSettingsAgents {
  const SesoriSettingsAgentsLoaded({required  List<SesoriAgentSummary> agents, required  List<SesoriSkill> everyone, required  List<SesoriSkill> sesoriOnly, required  Map<String, List<SesoriSkill>> byAgent}): _agents = agents,_everyone = everyone,_sesoriOnly = sesoriOnly,_byAgent = byAgent;
  

/// Oldest first, without Sesori.
 final  List<SesoriAgentSummary> _agents;
/// Oldest first, without Sesori.
 List<SesoriAgentSummary> get agents {
  if (_agents is EqualUnmodifiableListView) return _agents;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_agents);
}

/// The skills Sesori and every agent load, newest first.
 final  List<SesoriSkill> _everyone;
/// The skills Sesori and every agent load, newest first.
 List<SesoriSkill> get everyone {
  if (_everyone is EqualUnmodifiableListView) return _everyone;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_everyone);
}

/// The skills only Sesori loads, newest first.
 final  List<SesoriSkill> _sesoriOnly;
/// The skills only Sesori loads, newest first.
 List<SesoriSkill> get sesoriOnly {
  if (_sesoriOnly is EqualUnmodifiableListView) return _sesoriOnly;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sesoriOnly);
}

/// Each agent's own skills, newest first, by agent id, with an entry for
/// every agent.
 final  Map<String, List<SesoriSkill>> _byAgent;
/// Each agent's own skills, newest first, by agent id, with an entry for
/// every agent.
 Map<String, List<SesoriSkill>> get byAgent {
  if (_byAgent is EqualUnmodifiableMapView) return _byAgent;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_byAgent);
}


/// Create a copy of SesoriSettingsAgents
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSettingsAgentsLoadedCopyWith<SesoriSettingsAgentsLoaded> get copyWith => _$SesoriSettingsAgentsLoadedCopyWithImpl<SesoriSettingsAgentsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAgentsLoaded&&const DeepCollectionEquality().equals(other.agents, _agents)&&const DeepCollectionEquality().equals(other.everyone, _everyone)&&const DeepCollectionEquality().equals(other.sesoriOnly, _sesoriOnly)&&const DeepCollectionEquality().equals(other.byAgent, _byAgent));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_agents),const DeepCollectionEquality().hash(_everyone),const DeepCollectionEquality().hash(_sesoriOnly),const DeepCollectionEquality().hash(_byAgent));
}

@override
String toString() {
    return 'SesoriSettingsAgents.loaded(agents: $agents, everyone: $everyone, sesoriOnly: $sesoriOnly, byAgent: $byAgent)';
}


}

/// @nodoc
abstract mixin class $SesoriSettingsAgentsLoadedCopyWith<$Res> implements $SesoriSettingsAgentsCopyWith<$Res> {
  factory $SesoriSettingsAgentsLoadedCopyWith(SesoriSettingsAgentsLoaded value, $Res Function(SesoriSettingsAgentsLoaded) _then) = _$SesoriSettingsAgentsLoadedCopyWithImpl;
@useResult
$Res call({
 List<SesoriAgentSummary> agents, List<SesoriSkill> everyone, List<SesoriSkill> sesoriOnly, Map<String, List<SesoriSkill>> byAgent
});




}
/// @nodoc
class _$SesoriSettingsAgentsLoadedCopyWithImpl<$Res>
    implements $SesoriSettingsAgentsLoadedCopyWith<$Res> {
  _$SesoriSettingsAgentsLoadedCopyWithImpl(this._self, this._then);

  final SesoriSettingsAgentsLoaded _self;
  final $Res Function(SesoriSettingsAgentsLoaded) _then;

/// Create a copy of SesoriSettingsAgents
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agents = null,Object? everyone = null,Object? sesoriOnly = null,Object? byAgent = null,}) {
  return _then(SesoriSettingsAgentsLoaded(
agents: null == agents ? _self._agents : agents // ignore: cast_nullable_to_non_nullable
as List<SesoriAgentSummary>,everyone: null == everyone ? _self._everyone : everyone // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,sesoriOnly: null == sesoriOnly ? _self._sesoriOnly : sesoriOnly // ignore: cast_nullable_to_non_nullable
as List<SesoriSkill>,byAgent: null == byAgent ? _self._byAgent : byAgent // ignore: cast_nullable_to_non_nullable
as Map<String, List<SesoriSkill>>,
  ));
}


}

// dart format on
