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
  const SesoriSettingsOpen({required this.profileName, required this.pluginId, required this.ai, required this.checkIns, required this.agents, required this.supportsAddedMcpServers});
  

 final  String profileName;
/// The harness Sesori runs on in the open profile.
 final  String pluginId;
/// How its AI sheet opens.
 final  SesoriSettingsAi ai;
 final  SesoriCheckIns checkIns;
 final  SesoriSettingsAgents agents;
/// Whether the computer's Sesori has Settings › MCP servers.
 final  bool supportsAddedMcpServers;

/// Create a copy of SesoriSettingsState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSettingsOpenCopyWith<SesoriSettingsOpen> get copyWith => _$SesoriSettingsOpenCopyWithImpl<SesoriSettingsOpen>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsOpen&&(identical(other.profileName, profileName) || other.profileName == profileName)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.ai, ai) || other.ai == ai)&&(identical(other.checkIns, checkIns) || other.checkIns == checkIns)&&(identical(other.agents, agents) || other.agents == agents)&&(identical(other.supportsAddedMcpServers, supportsAddedMcpServers) || other.supportsAddedMcpServers == supportsAddedMcpServers));
}


@override
int get hashCode {
    return Object.hash(runtimeType,profileName,pluginId,ai,checkIns,agents,supportsAddedMcpServers);
}

@override
String toString() {
    return 'SesoriSettingsState.open(profileName: $profileName, pluginId: $pluginId, ai: $ai, checkIns: $checkIns, agents: $agents, supportsAddedMcpServers: $supportsAddedMcpServers)';
}


}

/// @nodoc
abstract mixin class $SesoriSettingsOpenCopyWith<$Res> implements $SesoriSettingsStateCopyWith<$Res> {
  factory $SesoriSettingsOpenCopyWith(SesoriSettingsOpen value, $Res Function(SesoriSettingsOpen) _then) = _$SesoriSettingsOpenCopyWithImpl;
@useResult
$Res call({
 String profileName, String pluginId, SesoriSettingsAi ai, SesoriCheckIns checkIns, SesoriSettingsAgents agents, bool supportsAddedMcpServers
});


$SesoriSettingsAiCopyWith<$Res> get ai;$SesoriCheckInsCopyWith<$Res> get checkIns;$SesoriSettingsAgentsCopyWith<$Res> get agents;

}
/// @nodoc
class _$SesoriSettingsOpenCopyWithImpl<$Res>
    implements $SesoriSettingsOpenCopyWith<$Res> {
  _$SesoriSettingsOpenCopyWithImpl(this._self, this._then);

  final SesoriSettingsOpen _self;
  final $Res Function(SesoriSettingsOpen) _then;

/// Create a copy of SesoriSettingsState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? profileName = null,Object? pluginId = null,Object? ai = null,Object? checkIns = null,Object? agents = null,Object? supportsAddedMcpServers = null,}) {
  return _then(SesoriSettingsOpen(
profileName: null == profileName ? _self.profileName : profileName // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,ai: null == ai ? _self.ai : ai // ignore: cast_nullable_to_non_nullable
as SesoriSettingsAi,checkIns: null == checkIns ? _self.checkIns : checkIns // ignore: cast_nullable_to_non_nullable
as SesoriCheckIns,agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as SesoriSettingsAgents,supportsAddedMcpServers: null == supportsAddedMcpServers ? _self.supportsAddedMcpServers : supportsAddedMcpServers // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of SesoriSettingsState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriSettingsAiCopyWith<$Res> get ai {
  
  return $SesoriSettingsAiCopyWith<$Res>(_self.ai, (value) {
    return _then(_self.copyWith(ai: value));
  });
}/// Create a copy of SesoriSettingsState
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
mixin _$SesoriSettingsAi {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAi);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsAi()';
}


}

/// @nodoc
class $SesoriSettingsAiCopyWith<$Res>  {
$SesoriSettingsAiCopyWith(SesoriSettingsAi _, $Res Function(SesoriSettingsAi) __);
}



/// @nodoc


class SesoriSettingsAiOlderBridge implements SesoriSettingsAi {
  const SesoriSettingsAiOlderBridge();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAiOlderBridge);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsAi.olderBridge()';
}


}




/// @nodoc


class SesoriSettingsAiMissing implements SesoriSettingsAi {
  const SesoriSettingsAiMissing();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAiMissing);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SesoriSettingsAi.missing()';
}


}




/// @nodoc


class SesoriSettingsAiReady implements SesoriSettingsAi {
  const SesoriSettingsAiReady({required this.agentId, required this.projectId, required  List<SesoriEligibleHarness> harnesses}): _harnesses = harnesses;
  

/// Sesori's agent id, the target of its [SesoriAiWrites].
 final  String agentId;
/// The project Sesori's chat runs in, whose models the sheet lists.
 final  String projectId;
/// The harnesses Sesori can move to, its own included.
 final  List<SesoriEligibleHarness> _harnesses;
/// The harnesses Sesori can move to, its own included.
 List<SesoriEligibleHarness> get harnesses {
  if (_harnesses is EqualUnmodifiableListView) return _harnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_harnesses);
}


/// Create a copy of SesoriSettingsAi
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSettingsAiReadyCopyWith<SesoriSettingsAiReady> get copyWith => _$SesoriSettingsAiReadyCopyWithImpl<SesoriSettingsAiReady>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAiReady&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&const DeepCollectionEquality().equals(other.harnesses, _harnesses));
}


@override
int get hashCode {
    return Object.hash(runtimeType,agentId,projectId,const DeepCollectionEquality().hash(_harnesses));
}

@override
String toString() {
    return 'SesoriSettingsAi.ready(agentId: $agentId, projectId: $projectId, harnesses: $harnesses)';
}


}

/// @nodoc
abstract mixin class $SesoriSettingsAiReadyCopyWith<$Res> implements $SesoriSettingsAiCopyWith<$Res> {
  factory $SesoriSettingsAiReadyCopyWith(SesoriSettingsAiReady value, $Res Function(SesoriSettingsAiReady) _then) = _$SesoriSettingsAiReadyCopyWithImpl;
@useResult
$Res call({
 String agentId, String projectId, List<SesoriEligibleHarness> harnesses
});




}
/// @nodoc
class _$SesoriSettingsAiReadyCopyWithImpl<$Res>
    implements $SesoriSettingsAiReadyCopyWith<$Res> {
  _$SesoriSettingsAiReadyCopyWithImpl(this._self, this._then);

  final SesoriSettingsAiReady _self;
  final $Res Function(SesoriSettingsAiReady) _then;

/// Create a copy of SesoriSettingsAi
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? projectId = null,Object? harnesses = null,}) {
  return _then(SesoriSettingsAiReady(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,harnesses: null == harnesses ? _self._harnesses : harnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,
  ));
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
  const SesoriSettingsAgentsLoaded({required this.skills});
  

 final  SesoriProfileSkills skills;

/// Create a copy of SesoriSettingsAgents
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriSettingsAgentsLoadedCopyWith<SesoriSettingsAgentsLoaded> get copyWith => _$SesoriSettingsAgentsLoadedCopyWithImpl<SesoriSettingsAgentsLoaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriSettingsAgentsLoaded&&(identical(other.skills, skills) || other.skills == skills));
}


@override
int get hashCode {
    return Object.hash(runtimeType,skills);
}

@override
String toString() {
    return 'SesoriSettingsAgents.loaded(skills: $skills)';
}


}

/// @nodoc
abstract mixin class $SesoriSettingsAgentsLoadedCopyWith<$Res> implements $SesoriSettingsAgentsCopyWith<$Res> {
  factory $SesoriSettingsAgentsLoadedCopyWith(SesoriSettingsAgentsLoaded value, $Res Function(SesoriSettingsAgentsLoaded) _then) = _$SesoriSettingsAgentsLoadedCopyWithImpl;
@useResult
$Res call({
 SesoriProfileSkills skills
});


$SesoriProfileSkillsCopyWith<$Res> get skills;

}
/// @nodoc
class _$SesoriSettingsAgentsLoadedCopyWithImpl<$Res>
    implements $SesoriSettingsAgentsLoadedCopyWith<$Res> {
  _$SesoriSettingsAgentsLoadedCopyWithImpl(this._self, this._then);

  final SesoriSettingsAgentsLoaded _self;
  final $Res Function(SesoriSettingsAgentsLoaded) _then;

/// Create a copy of SesoriSettingsAgents
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? skills = null,}) {
  return _then(SesoriSettingsAgentsLoaded(
skills: null == skills ? _self.skills : skills // ignore: cast_nullable_to_non_nullable
as SesoriProfileSkills,
  ));
}

/// Create a copy of SesoriSettingsAgents
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriProfileSkillsCopyWith<$Res> get skills {
  
  return $SesoriProfileSkillsCopyWith<$Res>(_self.skills, (value) {
    return _then(_self.copyWith(skills: value));
  });
}
}

// dart format on
