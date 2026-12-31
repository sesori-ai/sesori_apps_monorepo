// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sesori_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SesoriState {

/// Profiles in use, oldest first.
 List<SesoriProfileSummary> get profiles;/// Every harness that serves Sesori's tools, in presentation order.
 List<SesoriEligibleHarness> get eligibleHarnesses;/// Whether `POST /agents/:id/harness` and `POST /agents/:id/model` take a
/// profile's orchestrator, so the app can move Sesori to another harness
/// and set its model.
 bool get supportsOrchestratorHarness;/// Whether the bridge has the `/added-mcp-servers` routes.
 bool get supportsAddedMcpServers;/// Whether the bridge has the `/added-mcp-servers/sign-in` routes and keeps
/// such a sign-in going.
 bool get supportsAddedMcpSignIn;/// Whether the user may allow an MCP server setup request with another
/// sign-in than the one it names.
 bool get supportsAddedMcpSetupSignInChoice;
/// Create a copy of SesoriState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriStateCopyWith<SesoriState> get copyWith => _$SesoriStateCopyWithImpl<SesoriState>(this as SesoriState, _$identity);

  /// Serializes this SesoriState to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriState&&const DeepCollectionEquality().equals(other.profiles, _this.profiles)&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _this.eligibleHarnesses)&&(identical(other.supportsOrchestratorHarness, _this.supportsOrchestratorHarness) || other.supportsOrchestratorHarness == _this.supportsOrchestratorHarness)&&(identical(other.supportsAddedMcpServers, _this.supportsAddedMcpServers) || other.supportsAddedMcpServers == _this.supportsAddedMcpServers)&&(identical(other.supportsAddedMcpSignIn, _this.supportsAddedMcpSignIn) || other.supportsAddedMcpSignIn == _this.supportsAddedMcpSignIn)&&(identical(other.supportsAddedMcpSetupSignInChoice, _this.supportsAddedMcpSetupSignInChoice) || other.supportsAddedMcpSetupSignInChoice == _this.supportsAddedMcpSetupSignInChoice));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.profiles),const DeepCollectionEquality().hash(_this.eligibleHarnesses),_this.supportsOrchestratorHarness,_this.supportsAddedMcpServers,_this.supportsAddedMcpSignIn,_this.supportsAddedMcpSetupSignInChoice);
}

@override
String toString() {
  final _this = this as SesoriState;
  return 'SesoriState(profiles: ${_this.profiles}, eligibleHarnesses: ${_this.eligibleHarnesses}, supportsOrchestratorHarness: ${_this.supportsOrchestratorHarness}, supportsAddedMcpServers: ${_this.supportsAddedMcpServers}, supportsAddedMcpSignIn: ${_this.supportsAddedMcpSignIn}, supportsAddedMcpSetupSignInChoice: ${_this.supportsAddedMcpSetupSignInChoice})';
}


}

/// @nodoc
abstract mixin class $SesoriStateCopyWith<$Res>  {
  factory $SesoriStateCopyWith(SesoriState value, $Res Function(SesoriState) _then) = _$SesoriStateCopyWithImpl;
@useResult
$Res call({
 List<SesoriProfileSummary> profiles, List<SesoriEligibleHarness> eligibleHarnesses, bool supportsOrchestratorHarness, bool supportsAddedMcpServers, bool supportsAddedMcpSignIn, bool supportsAddedMcpSetupSignInChoice
});




}
/// @nodoc
class _$SesoriStateCopyWithImpl<$Res>
    implements $SesoriStateCopyWith<$Res> {
  _$SesoriStateCopyWithImpl(this._self, this._then);

  final SesoriState _self;
  final $Res Function(SesoriState) _then;

/// Create a copy of SesoriState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? profiles = null,Object? eligibleHarnesses = null,Object? supportsOrchestratorHarness = null,Object? supportsAddedMcpServers = null,Object? supportsAddedMcpSignIn = null,Object? supportsAddedMcpSetupSignInChoice = null,}) {
  return _then(SesoriState(
profiles: null == profiles ? _self.profiles : profiles // ignore: cast_nullable_to_non_nullable
as List<SesoriProfileSummary>,eligibleHarnesses: null == eligibleHarnesses ? _self.eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,supportsOrchestratorHarness: null == supportsOrchestratorHarness ? _self.supportsOrchestratorHarness : supportsOrchestratorHarness // ignore: cast_nullable_to_non_nullable
as bool,supportsAddedMcpServers: null == supportsAddedMcpServers ? _self.supportsAddedMcpServers : supportsAddedMcpServers // ignore: cast_nullable_to_non_nullable
as bool,supportsAddedMcpSignIn: null == supportsAddedMcpSignIn ? _self.supportsAddedMcpSignIn : supportsAddedMcpSignIn // ignore: cast_nullable_to_non_nullable
as bool,supportsAddedMcpSetupSignInChoice: null == supportsAddedMcpSetupSignInChoice ? _self.supportsAddedMcpSetupSignInChoice : supportsAddedMcpSetupSignInChoice // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriState implements SesoriState {
  const _SesoriState({required  List<SesoriProfileSummary> profiles, required  List<SesoriEligibleHarness> eligibleHarnesses, this.supportsOrchestratorHarness = false, this.supportsAddedMcpServers = false, this.supportsAddedMcpSignIn = false, this.supportsAddedMcpSetupSignInChoice = false}): _profiles = profiles,_eligibleHarnesses = eligibleHarnesses;
  factory _SesoriState.fromJson(Map<String, dynamic> json) => _$SesoriStateFromJson(json);

/// Profiles in use, oldest first.
 final  List<SesoriProfileSummary> _profiles;
/// Profiles in use, oldest first.
@override List<SesoriProfileSummary> get profiles {
  if (_profiles is EqualUnmodifiableListView) return _profiles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_profiles);
}

/// Every harness that serves Sesori's tools, in presentation order.
 final  List<SesoriEligibleHarness> _eligibleHarnesses;
/// Every harness that serves Sesori's tools, in presentation order.
@override List<SesoriEligibleHarness> get eligibleHarnesses {
  if (_eligibleHarnesses is EqualUnmodifiableListView) return _eligibleHarnesses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_eligibleHarnesses);
}

/// Whether `POST /agents/:id/harness` and `POST /agents/:id/model` take a
/// profile's orchestrator, so the app can move Sesori to another harness
/// and set its model.
@override@JsonKey() final  bool supportsOrchestratorHarness;
/// Whether the bridge has the `/added-mcp-servers` routes.
@override@JsonKey() final  bool supportsAddedMcpServers;
/// Whether the bridge has the `/added-mcp-servers/sign-in` routes and keeps
/// such a sign-in going.
@override@JsonKey() final  bool supportsAddedMcpSignIn;
/// Whether the user may allow an MCP server setup request with another
/// sign-in than the one it names.
@override@JsonKey() final  bool supportsAddedMcpSetupSignInChoice;

/// Create a copy of SesoriState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriStateCopyWith<_SesoriState> get copyWith => __$SesoriStateCopyWithImpl<_SesoriState>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriStateToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriState&&const DeepCollectionEquality().equals(other.profiles, _profiles)&&const DeepCollectionEquality().equals(other.eligibleHarnesses, _eligibleHarnesses)&&(identical(other.supportsOrchestratorHarness, supportsOrchestratorHarness) || other.supportsOrchestratorHarness == supportsOrchestratorHarness)&&(identical(other.supportsAddedMcpServers, supportsAddedMcpServers) || other.supportsAddedMcpServers == supportsAddedMcpServers)&&(identical(other.supportsAddedMcpSignIn, supportsAddedMcpSignIn) || other.supportsAddedMcpSignIn == supportsAddedMcpSignIn)&&(identical(other.supportsAddedMcpSetupSignInChoice, supportsAddedMcpSetupSignInChoice) || other.supportsAddedMcpSetupSignInChoice == supportsAddedMcpSetupSignInChoice));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_profiles),const DeepCollectionEquality().hash(_eligibleHarnesses),supportsOrchestratorHarness,supportsAddedMcpServers,supportsAddedMcpSignIn,supportsAddedMcpSetupSignInChoice);
}

@override
String toString() {
    return 'SesoriState(profiles: $profiles, eligibleHarnesses: $eligibleHarnesses, supportsOrchestratorHarness: $supportsOrchestratorHarness, supportsAddedMcpServers: $supportsAddedMcpServers, supportsAddedMcpSignIn: $supportsAddedMcpSignIn, supportsAddedMcpSetupSignInChoice: $supportsAddedMcpSetupSignInChoice)';
}


}

/// @nodoc
abstract mixin class _$SesoriStateCopyWith<$Res> implements $SesoriStateCopyWith<$Res> {
  factory _$SesoriStateCopyWith(_SesoriState value, $Res Function(_SesoriState) _then) = __$SesoriStateCopyWithImpl;
@override @useResult
$Res call({
 List<SesoriProfileSummary> profiles, List<SesoriEligibleHarness> eligibleHarnesses, bool supportsOrchestratorHarness, bool supportsAddedMcpServers, bool supportsAddedMcpSignIn, bool supportsAddedMcpSetupSignInChoice
});




}
/// @nodoc
class __$SesoriStateCopyWithImpl<$Res>
    implements _$SesoriStateCopyWith<$Res> {
  __$SesoriStateCopyWithImpl(this._self, this._then);

  final _SesoriState _self;
  final $Res Function(_SesoriState) _then;

/// Create a copy of SesoriState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? profiles = null,Object? eligibleHarnesses = null,Object? supportsOrchestratorHarness = null,Object? supportsAddedMcpServers = null,Object? supportsAddedMcpSignIn = null,Object? supportsAddedMcpSetupSignInChoice = null,}) {
  return _then(_SesoriState(
profiles: null == profiles ? _self._profiles : profiles // ignore: cast_nullable_to_non_nullable
as List<SesoriProfileSummary>,eligibleHarnesses: null == eligibleHarnesses ? _self._eligibleHarnesses : eligibleHarnesses // ignore: cast_nullable_to_non_nullable
as List<SesoriEligibleHarness>,supportsOrchestratorHarness: null == supportsOrchestratorHarness ? _self.supportsOrchestratorHarness : supportsOrchestratorHarness // ignore: cast_nullable_to_non_nullable
as bool,supportsAddedMcpServers: null == supportsAddedMcpServers ? _self.supportsAddedMcpServers : supportsAddedMcpServers // ignore: cast_nullable_to_non_nullable
as bool,supportsAddedMcpSignIn: null == supportsAddedMcpSignIn ? _self.supportsAddedMcpSignIn : supportsAddedMcpSignIn // ignore: cast_nullable_to_non_nullable
as bool,supportsAddedMcpSetupSignInChoice: null == supportsAddedMcpSetupSignInChoice ? _self.supportsAddedMcpSetupSignInChoice : supportsAddedMcpSetupSignInChoice // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SesoriProfileSummary {

 String get id; String get name;/// The harness Sesori runs on in this profile, kept while its
/// orchestrator is missing.
 String get pluginId;/// How many of the profile's questions and To-dos wait for the user.
 int get openCount;/// How many agents work for the profile's orchestrator.
 int get agentCount;/// How many skills the profile's agents have learned or been given.
 int get skillCount;/// Whether any of the profile's agents has a completed item on its work
/// list.
 bool get hasCompletedAgentWork;/// The session the profile's chat shows, or null while the profile has no
/// orchestrator: setup failed after storing it, and the bridge starts a
/// new one at its next start.
 SesoriOrchestratorSummary? get orchestrator;
/// Create a copy of SesoriProfileSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriProfileSummaryCopyWith<SesoriProfileSummary> get copyWith => _$SesoriProfileSummaryCopyWithImpl<SesoriProfileSummary>(this as SesoriProfileSummary, _$identity);

  /// Serializes this SesoriProfileSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriProfileSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriProfileSummary&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.openCount, _this.openCount) || other.openCount == _this.openCount)&&(identical(other.agentCount, _this.agentCount) || other.agentCount == _this.agentCount)&&(identical(other.skillCount, _this.skillCount) || other.skillCount == _this.skillCount)&&(identical(other.hasCompletedAgentWork, _this.hasCompletedAgentWork) || other.hasCompletedAgentWork == _this.hasCompletedAgentWork)&&(identical(other.orchestrator, _this.orchestrator) || other.orchestrator == _this.orchestrator));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriProfileSummary;
  return Object.hash(runtimeType,_this.id,_this.name,_this.pluginId,_this.openCount,_this.agentCount,_this.skillCount,_this.hasCompletedAgentWork,_this.orchestrator);
}

@override
String toString() {
  final _this = this as SesoriProfileSummary;
  return 'SesoriProfileSummary(id: ${_this.id}, name: ${_this.name}, pluginId: ${_this.pluginId}, openCount: ${_this.openCount}, agentCount: ${_this.agentCount}, skillCount: ${_this.skillCount}, hasCompletedAgentWork: ${_this.hasCompletedAgentWork}, orchestrator: ${_this.orchestrator})';
}


}

/// @nodoc
abstract mixin class $SesoriProfileSummaryCopyWith<$Res>  {
  factory $SesoriProfileSummaryCopyWith(SesoriProfileSummary value, $Res Function(SesoriProfileSummary) _then) = _$SesoriProfileSummaryCopyWithImpl;
@useResult
$Res call({
 String id, String name, String pluginId, int openCount, int agentCount, int skillCount, bool hasCompletedAgentWork, SesoriOrchestratorSummary? orchestrator
});


$SesoriOrchestratorSummaryCopyWith<$Res>? get orchestrator;

}
/// @nodoc
class _$SesoriProfileSummaryCopyWithImpl<$Res>
    implements $SesoriProfileSummaryCopyWith<$Res> {
  _$SesoriProfileSummaryCopyWithImpl(this._self, this._then);

  final SesoriProfileSummary _self;
  final $Res Function(SesoriProfileSummary) _then;

/// Create a copy of SesoriProfileSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? pluginId = null,Object? openCount = null,Object? agentCount = null,Object? skillCount = null,Object? hasCompletedAgentWork = null,Object? orchestrator = freezed,}) {
  return _then(SesoriProfileSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,openCount: null == openCount ? _self.openCount : openCount // ignore: cast_nullable_to_non_nullable
as int,agentCount: null == agentCount ? _self.agentCount : agentCount // ignore: cast_nullable_to_non_nullable
as int,skillCount: null == skillCount ? _self.skillCount : skillCount // ignore: cast_nullable_to_non_nullable
as int,hasCompletedAgentWork: null == hasCompletedAgentWork ? _self.hasCompletedAgentWork : hasCompletedAgentWork // ignore: cast_nullable_to_non_nullable
as bool,orchestrator: freezed == orchestrator ? _self.orchestrator : orchestrator // ignore: cast_nullable_to_non_nullable
as SesoriOrchestratorSummary?,
  ));
}
/// Create a copy of SesoriProfileSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriOrchestratorSummaryCopyWith<$Res>? get orchestrator {
    if (_self.orchestrator == null) {
    return null;
  }

  return $SesoriOrchestratorSummaryCopyWith<$Res>(_self.orchestrator!, (value) {
    return _then(_self.copyWith(orchestrator: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _SesoriProfileSummary implements SesoriProfileSummary {
  const _SesoriProfileSummary({required this.id, required this.name, required this.pluginId, required this.openCount, required this.agentCount, required this.skillCount, this.hasCompletedAgentWork = false, required this.orchestrator});
  factory _SesoriProfileSummary.fromJson(Map<String, dynamic> json) => _$SesoriProfileSummaryFromJson(json);

@override final  String id;
@override final  String name;
/// The harness Sesori runs on in this profile, kept while its
/// orchestrator is missing.
@override final  String pluginId;
/// How many of the profile's questions and To-dos wait for the user.
@override final  int openCount;
/// How many agents work for the profile's orchestrator.
@override final  int agentCount;
/// How many skills the profile's agents have learned or been given.
@override final  int skillCount;
/// Whether any of the profile's agents has a completed item on its work
/// list.
@override@JsonKey() final  bool hasCompletedAgentWork;
/// The session the profile's chat shows, or null while the profile has no
/// orchestrator: setup failed after storing it, and the bridge starts a
/// new one at its next start.
@override final  SesoriOrchestratorSummary? orchestrator;

/// Create a copy of SesoriProfileSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriProfileSummaryCopyWith<_SesoriProfileSummary> get copyWith => __$SesoriProfileSummaryCopyWithImpl<_SesoriProfileSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriProfileSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriProfileSummary&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.openCount, openCount) || other.openCount == openCount)&&(identical(other.agentCount, agentCount) || other.agentCount == agentCount)&&(identical(other.skillCount, skillCount) || other.skillCount == skillCount)&&(identical(other.hasCompletedAgentWork, hasCompletedAgentWork) || other.hasCompletedAgentWork == hasCompletedAgentWork)&&(identical(other.orchestrator, orchestrator) || other.orchestrator == orchestrator));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,pluginId,openCount,agentCount,skillCount,hasCompletedAgentWork,orchestrator);
}

@override
String toString() {
    return 'SesoriProfileSummary(id: $id, name: $name, pluginId: $pluginId, openCount: $openCount, agentCount: $agentCount, skillCount: $skillCount, hasCompletedAgentWork: $hasCompletedAgentWork, orchestrator: $orchestrator)';
}


}

/// @nodoc
abstract mixin class _$SesoriProfileSummaryCopyWith<$Res> implements $SesoriProfileSummaryCopyWith<$Res> {
  factory _$SesoriProfileSummaryCopyWith(_SesoriProfileSummary value, $Res Function(_SesoriProfileSummary) _then) = __$SesoriProfileSummaryCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String pluginId, int openCount, int agentCount, int skillCount, bool hasCompletedAgentWork, SesoriOrchestratorSummary? orchestrator
});


@override $SesoriOrchestratorSummaryCopyWith<$Res>? get orchestrator;

}
/// @nodoc
class __$SesoriProfileSummaryCopyWithImpl<$Res>
    implements _$SesoriProfileSummaryCopyWith<$Res> {
  __$SesoriProfileSummaryCopyWithImpl(this._self, this._then);

  final _SesoriProfileSummary _self;
  final $Res Function(_SesoriProfileSummary) _then;

/// Create a copy of SesoriProfileSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? pluginId = null,Object? openCount = null,Object? agentCount = null,Object? skillCount = null,Object? hasCompletedAgentWork = null,Object? orchestrator = freezed,}) {
  return _then(_SesoriProfileSummary(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,openCount: null == openCount ? _self.openCount : openCount // ignore: cast_nullable_to_non_nullable
as int,agentCount: null == agentCount ? _self.agentCount : agentCount // ignore: cast_nullable_to_non_nullable
as int,skillCount: null == skillCount ? _self.skillCount : skillCount // ignore: cast_nullable_to_non_nullable
as int,hasCompletedAgentWork: null == hasCompletedAgentWork ? _self.hasCompletedAgentWork : hasCompletedAgentWork // ignore: cast_nullable_to_non_nullable
as bool,orchestrator: freezed == orchestrator ? _self.orchestrator : orchestrator // ignore: cast_nullable_to_non_nullable
as SesoriOrchestratorSummary?,
  ));
}

/// Create a copy of SesoriProfileSummary
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SesoriOrchestratorSummaryCopyWith<$Res>? get orchestrator {
    if (_self.orchestrator == null) {
    return null;
  }

  return $SesoriOrchestratorSummaryCopyWith<$Res>(_self.orchestrator!, (value) {
    return _then(_self.copyWith(orchestrator: value));
  });
}
}


/// @nodoc
mixin _$SesoriOrchestratorSummary {

 String get agentId; String get projectId; String get sessionId;/// Which of the orchestrator's sessions [sessionId] is: one more on each move,
/// so of two reports the higher number names the newer session.
 int get sessionNumber;
/// Create a copy of SesoriOrchestratorSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriOrchestratorSummaryCopyWith<SesoriOrchestratorSummary> get copyWith => _$SesoriOrchestratorSummaryCopyWithImpl<SesoriOrchestratorSummary>(this as SesoriOrchestratorSummary, _$identity);

  /// Serializes this SesoriOrchestratorSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriOrchestratorSummary;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriOrchestratorSummary&&(identical(other.agentId, _this.agentId) || other.agentId == _this.agentId)&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.sessionNumber, _this.sessionNumber) || other.sessionNumber == _this.sessionNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriOrchestratorSummary;
  return Object.hash(runtimeType,_this.agentId,_this.projectId,_this.sessionId,_this.sessionNumber);
}

@override
String toString() {
  final _this = this as SesoriOrchestratorSummary;
  return 'SesoriOrchestratorSummary(agentId: ${_this.agentId}, projectId: ${_this.projectId}, sessionId: ${_this.sessionId}, sessionNumber: ${_this.sessionNumber})';
}


}

/// @nodoc
abstract mixin class $SesoriOrchestratorSummaryCopyWith<$Res>  {
  factory $SesoriOrchestratorSummaryCopyWith(SesoriOrchestratorSummary value, $Res Function(SesoriOrchestratorSummary) _then) = _$SesoriOrchestratorSummaryCopyWithImpl;
@useResult
$Res call({
 String agentId, String projectId, String sessionId, int sessionNumber
});




}
/// @nodoc
class _$SesoriOrchestratorSummaryCopyWithImpl<$Res>
    implements $SesoriOrchestratorSummaryCopyWith<$Res> {
  _$SesoriOrchestratorSummaryCopyWithImpl(this._self, this._then);

  final SesoriOrchestratorSummary _self;
  final $Res Function(SesoriOrchestratorSummary) _then;

/// Create a copy of SesoriOrchestratorSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? agentId = null,Object? projectId = null,Object? sessionId = null,Object? sessionNumber = null,}) {
  return _then(SesoriOrchestratorSummary(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionNumber: null == sessionNumber ? _self.sessionNumber : sessionNumber // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriOrchestratorSummary implements SesoriOrchestratorSummary {
  const _SesoriOrchestratorSummary({required this.agentId, required this.projectId, required this.sessionId, required this.sessionNumber});
  factory _SesoriOrchestratorSummary.fromJson(Map<String, dynamic> json) => _$SesoriOrchestratorSummaryFromJson(json);

@override final  String agentId;
@override final  String projectId;
@override final  String sessionId;
/// Which of the orchestrator's sessions [sessionId] is: one more on each move,
/// so of two reports the higher number names the newer session.
@override final  int sessionNumber;

/// Create a copy of SesoriOrchestratorSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriOrchestratorSummaryCopyWith<_SesoriOrchestratorSummary> get copyWith => __$SesoriOrchestratorSummaryCopyWithImpl<_SesoriOrchestratorSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriOrchestratorSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriOrchestratorSummary&&(identical(other.agentId, agentId) || other.agentId == agentId)&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.sessionNumber, sessionNumber) || other.sessionNumber == sessionNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,agentId,projectId,sessionId,sessionNumber);
}

@override
String toString() {
    return 'SesoriOrchestratorSummary(agentId: $agentId, projectId: $projectId, sessionId: $sessionId, sessionNumber: $sessionNumber)';
}


}

/// @nodoc
abstract mixin class _$SesoriOrchestratorSummaryCopyWith<$Res> implements $SesoriOrchestratorSummaryCopyWith<$Res> {
  factory _$SesoriOrchestratorSummaryCopyWith(_SesoriOrchestratorSummary value, $Res Function(_SesoriOrchestratorSummary) _then) = __$SesoriOrchestratorSummaryCopyWithImpl;
@override @useResult
$Res call({
 String agentId, String projectId, String sessionId, int sessionNumber
});




}
/// @nodoc
class __$SesoriOrchestratorSummaryCopyWithImpl<$Res>
    implements _$SesoriOrchestratorSummaryCopyWith<$Res> {
  __$SesoriOrchestratorSummaryCopyWithImpl(this._self, this._then);

  final _SesoriOrchestratorSummary _self;
  final $Res Function(_SesoriOrchestratorSummary) _then;

/// Create a copy of SesoriOrchestratorSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? agentId = null,Object? projectId = null,Object? sessionId = null,Object? sessionNumber = null,}) {
  return _then(_SesoriOrchestratorSummary(
agentId: null == agentId ? _self.agentId : agentId // ignore: cast_nullable_to_non_nullable
as String,projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,sessionNumber: null == sessionNumber ? _self.sessionNumber : sessionNumber // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$SesoriEligibleHarness {

 String get pluginId;/// The harness's display name.
 String get name;/// Whether Sesori can start on it now: it is enabled and set up.
 bool get available;/// Why Sesori cannot start on it now; null while it is [available].
@JsonKey(unknownEnumValue: SesoriHarnessUnavailableReason.unknown) SesoriHarnessUnavailableReason? get unavailableReason;
/// Create a copy of SesoriEligibleHarness
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SesoriEligibleHarnessCopyWith<SesoriEligibleHarness> get copyWith => _$SesoriEligibleHarnessCopyWithImpl<SesoriEligibleHarness>(this as SesoriEligibleHarness, _$identity);

  /// Serializes this SesoriEligibleHarness to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SesoriEligibleHarness;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SesoriEligibleHarness&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.available, _this.available) || other.available == _this.available)&&(identical(other.unavailableReason, _this.unavailableReason) || other.unavailableReason == _this.unavailableReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SesoriEligibleHarness;
  return Object.hash(runtimeType,_this.pluginId,_this.name,_this.available,_this.unavailableReason);
}

@override
String toString() {
  final _this = this as SesoriEligibleHarness;
  return 'SesoriEligibleHarness(pluginId: ${_this.pluginId}, name: ${_this.name}, available: ${_this.available}, unavailableReason: ${_this.unavailableReason})';
}


}

/// @nodoc
abstract mixin class $SesoriEligibleHarnessCopyWith<$Res>  {
  factory $SesoriEligibleHarnessCopyWith(SesoriEligibleHarness value, $Res Function(SesoriEligibleHarness) _then) = _$SesoriEligibleHarnessCopyWithImpl;
@useResult
$Res call({
 String pluginId, String name, bool available,@JsonKey(unknownEnumValue: SesoriHarnessUnavailableReason.unknown) SesoriHarnessUnavailableReason? unavailableReason
});




}
/// @nodoc
class _$SesoriEligibleHarnessCopyWithImpl<$Res>
    implements $SesoriEligibleHarnessCopyWith<$Res> {
  _$SesoriEligibleHarnessCopyWithImpl(this._self, this._then);

  final SesoriEligibleHarness _self;
  final $Res Function(SesoriEligibleHarness) _then;

/// Create a copy of SesoriEligibleHarness
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pluginId = null,Object? name = null,Object? available = null,Object? unavailableReason = freezed,}) {
  return _then(SesoriEligibleHarness(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,unavailableReason: freezed == unavailableReason ? _self.unavailableReason : unavailableReason // ignore: cast_nullable_to_non_nullable
as SesoriHarnessUnavailableReason?,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _SesoriEligibleHarness implements SesoriEligibleHarness {
  const _SesoriEligibleHarness({required this.pluginId, required this.name, required this.available, @JsonKey(unknownEnumValue: SesoriHarnessUnavailableReason.unknown) required this.unavailableReason});
  factory _SesoriEligibleHarness.fromJson(Map<String, dynamic> json) => _$SesoriEligibleHarnessFromJson(json);

@override final  String pluginId;
/// The harness's display name.
@override final  String name;
/// Whether Sesori can start on it now: it is enabled and set up.
@override final  bool available;
/// Why Sesori cannot start on it now; null while it is [available].
@override@JsonKey(unknownEnumValue: SesoriHarnessUnavailableReason.unknown) final  SesoriHarnessUnavailableReason? unavailableReason;

/// Create a copy of SesoriEligibleHarness
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SesoriEligibleHarnessCopyWith<_SesoriEligibleHarness> get copyWith => __$SesoriEligibleHarnessCopyWithImpl<_SesoriEligibleHarness>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SesoriEligibleHarnessToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SesoriEligibleHarness&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&(identical(other.name, name) || other.name == name)&&(identical(other.available, available) || other.available == available)&&(identical(other.unavailableReason, unavailableReason) || other.unavailableReason == unavailableReason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,pluginId,name,available,unavailableReason);
}

@override
String toString() {
    return 'SesoriEligibleHarness(pluginId: $pluginId, name: $name, available: $available, unavailableReason: $unavailableReason)';
}


}

/// @nodoc
abstract mixin class _$SesoriEligibleHarnessCopyWith<$Res> implements $SesoriEligibleHarnessCopyWith<$Res> {
  factory _$SesoriEligibleHarnessCopyWith(_SesoriEligibleHarness value, $Res Function(_SesoriEligibleHarness) _then) = __$SesoriEligibleHarnessCopyWithImpl;
@override @useResult
$Res call({
 String pluginId, String name, bool available,@JsonKey(unknownEnumValue: SesoriHarnessUnavailableReason.unknown) SesoriHarnessUnavailableReason? unavailableReason
});




}
/// @nodoc
class __$SesoriEligibleHarnessCopyWithImpl<$Res>
    implements _$SesoriEligibleHarnessCopyWith<$Res> {
  __$SesoriEligibleHarnessCopyWithImpl(this._self, this._then);

  final _SesoriEligibleHarness _self;
  final $Res Function(_SesoriEligibleHarness) _then;

/// Create a copy of SesoriEligibleHarness
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pluginId = null,Object? name = null,Object? available = null,Object? unavailableReason = freezed,}) {
  return _then(_SesoriEligibleHarness(
pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,unavailableReason: freezed == unavailableReason ? _self.unavailableReason : unavailableReason // ignore: cast_nullable_to_non_nullable
as SesoriHarnessUnavailableReason?,
  ));
}


}

// dart format on
