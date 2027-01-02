// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'restart_impact.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RestartImpact {

/// The shell commands running in the background, which nobody starts again.
 int get commandCount;/// The short names of at most two of them. Never a command's own text,
/// which can hold a key: one without a safe name is only counted.
 List<String> get commandNames; int get subAgentCount;/// Whether the agents of all [subAgentCount] sub-agents may be able to
/// resume them; otherwise some may have to be started again.
 bool get subAgentsResumable;/// The approvals and questions waiting for the user, which the agent has
/// to ask again.
 int get requestCount;/// The secrets kept only until a restart.
 int get secretCount;/// The duty scripts running now.
 int get scheduledJobCount;/// The names of at most two of them.
 List<String> get scheduledJobNames;/// The harnesses at work whose commands the bridge can't see.
 List<String> get unseenPluginIds;/// Whether Sesori or one of its agents is in the middle of a turn, which
/// goes on after the restart and repeats the step it was in.
 bool get agentTurnRunning;/// The chats in the middle of a turn that aren't Sesori's, an agent's or a
/// one-off task's, so nobody goes on with them after the restart.
 int get cutOffChatCount;
/// Create a copy of RestartImpact
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RestartImpactCopyWith<RestartImpact> get copyWith => _$RestartImpactCopyWithImpl<RestartImpact>(this as RestartImpact, _$identity);

  /// Serializes this RestartImpact to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RestartImpact;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RestartImpact&&(identical(other.commandCount, _this.commandCount) || other.commandCount == _this.commandCount)&&const DeepCollectionEquality().equals(other.commandNames, _this.commandNames)&&(identical(other.subAgentCount, _this.subAgentCount) || other.subAgentCount == _this.subAgentCount)&&(identical(other.subAgentsResumable, _this.subAgentsResumable) || other.subAgentsResumable == _this.subAgentsResumable)&&(identical(other.requestCount, _this.requestCount) || other.requestCount == _this.requestCount)&&(identical(other.secretCount, _this.secretCount) || other.secretCount == _this.secretCount)&&(identical(other.scheduledJobCount, _this.scheduledJobCount) || other.scheduledJobCount == _this.scheduledJobCount)&&const DeepCollectionEquality().equals(other.scheduledJobNames, _this.scheduledJobNames)&&const DeepCollectionEquality().equals(other.unseenPluginIds, _this.unseenPluginIds)&&(identical(other.agentTurnRunning, _this.agentTurnRunning) || other.agentTurnRunning == _this.agentTurnRunning)&&(identical(other.cutOffChatCount, _this.cutOffChatCount) || other.cutOffChatCount == _this.cutOffChatCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RestartImpact;
  return Object.hash(runtimeType,_this.commandCount,const DeepCollectionEquality().hash(_this.commandNames),_this.subAgentCount,_this.subAgentsResumable,_this.requestCount,_this.secretCount,_this.scheduledJobCount,const DeepCollectionEquality().hash(_this.scheduledJobNames),const DeepCollectionEquality().hash(_this.unseenPluginIds),_this.agentTurnRunning,_this.cutOffChatCount);
}

@override
String toString() {
  final _this = this as RestartImpact;
  return 'RestartImpact(commandCount: ${_this.commandCount}, commandNames: ${_this.commandNames}, subAgentCount: ${_this.subAgentCount}, subAgentsResumable: ${_this.subAgentsResumable}, requestCount: ${_this.requestCount}, secretCount: ${_this.secretCount}, scheduledJobCount: ${_this.scheduledJobCount}, scheduledJobNames: ${_this.scheduledJobNames}, unseenPluginIds: ${_this.unseenPluginIds}, agentTurnRunning: ${_this.agentTurnRunning}, cutOffChatCount: ${_this.cutOffChatCount})';
}


}

/// @nodoc
abstract mixin class $RestartImpactCopyWith<$Res>  {
  factory $RestartImpactCopyWith(RestartImpact value, $Res Function(RestartImpact) _then) = _$RestartImpactCopyWithImpl;
@useResult
$Res call({
 int commandCount, List<String> commandNames, int subAgentCount, bool subAgentsResumable, int requestCount, int secretCount, int scheduledJobCount, List<String> scheduledJobNames, List<String> unseenPluginIds, bool agentTurnRunning, int cutOffChatCount
});




}
/// @nodoc
class _$RestartImpactCopyWithImpl<$Res>
    implements $RestartImpactCopyWith<$Res> {
  _$RestartImpactCopyWithImpl(this._self, this._then);

  final RestartImpact _self;
  final $Res Function(RestartImpact) _then;

/// Create a copy of RestartImpact
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? commandCount = null,Object? commandNames = null,Object? subAgentCount = null,Object? subAgentsResumable = null,Object? requestCount = null,Object? secretCount = null,Object? scheduledJobCount = null,Object? scheduledJobNames = null,Object? unseenPluginIds = null,Object? agentTurnRunning = null,Object? cutOffChatCount = null,}) {
  return _then(RestartImpact(
commandCount: null == commandCount ? _self.commandCount : commandCount // ignore: cast_nullable_to_non_nullable
as int,commandNames: null == commandNames ? _self.commandNames : commandNames // ignore: cast_nullable_to_non_nullable
as List<String>,subAgentCount: null == subAgentCount ? _self.subAgentCount : subAgentCount // ignore: cast_nullable_to_non_nullable
as int,subAgentsResumable: null == subAgentsResumable ? _self.subAgentsResumable : subAgentsResumable // ignore: cast_nullable_to_non_nullable
as bool,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,secretCount: null == secretCount ? _self.secretCount : secretCount // ignore: cast_nullable_to_non_nullable
as int,scheduledJobCount: null == scheduledJobCount ? _self.scheduledJobCount : scheduledJobCount // ignore: cast_nullable_to_non_nullable
as int,scheduledJobNames: null == scheduledJobNames ? _self.scheduledJobNames : scheduledJobNames // ignore: cast_nullable_to_non_nullable
as List<String>,unseenPluginIds: null == unseenPluginIds ? _self.unseenPluginIds : unseenPluginIds // ignore: cast_nullable_to_non_nullable
as List<String>,agentTurnRunning: null == agentTurnRunning ? _self.agentTurnRunning : agentTurnRunning // ignore: cast_nullable_to_non_nullable
as bool,cutOffChatCount: null == cutOffChatCount ? _self.cutOffChatCount : cutOffChatCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}



/// @nodoc
@JsonSerializable()

class _RestartImpact implements RestartImpact {
  const _RestartImpact({required this.commandCount, required  List<String> commandNames, required this.subAgentCount, required this.subAgentsResumable, required this.requestCount, required this.secretCount, required this.scheduledJobCount, required  List<String> scheduledJobNames, required  List<String> unseenPluginIds, required this.agentTurnRunning, this.cutOffChatCount = 0}): _commandNames = commandNames,_scheduledJobNames = scheduledJobNames,_unseenPluginIds = unseenPluginIds;
  factory _RestartImpact.fromJson(Map<String, dynamic> json) => _$RestartImpactFromJson(json);

/// The shell commands running in the background, which nobody starts again.
@override final  int commandCount;
/// The short names of at most two of them. Never a command's own text,
/// which can hold a key: one without a safe name is only counted.
 final  List<String> _commandNames;
/// The short names of at most two of them. Never a command's own text,
/// which can hold a key: one without a safe name is only counted.
@override List<String> get commandNames {
  if (_commandNames is EqualUnmodifiableListView) return _commandNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_commandNames);
}

@override final  int subAgentCount;
/// Whether the agents of all [subAgentCount] sub-agents may be able to
/// resume them; otherwise some may have to be started again.
@override final  bool subAgentsResumable;
/// The approvals and questions waiting for the user, which the agent has
/// to ask again.
@override final  int requestCount;
/// The secrets kept only until a restart.
@override final  int secretCount;
/// The duty scripts running now.
@override final  int scheduledJobCount;
/// The names of at most two of them.
 final  List<String> _scheduledJobNames;
/// The names of at most two of them.
@override List<String> get scheduledJobNames {
  if (_scheduledJobNames is EqualUnmodifiableListView) return _scheduledJobNames;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_scheduledJobNames);
}

/// The harnesses at work whose commands the bridge can't see.
 final  List<String> _unseenPluginIds;
/// The harnesses at work whose commands the bridge can't see.
@override List<String> get unseenPluginIds {
  if (_unseenPluginIds is EqualUnmodifiableListView) return _unseenPluginIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_unseenPluginIds);
}

/// Whether Sesori or one of its agents is in the middle of a turn, which
/// goes on after the restart and repeats the step it was in.
@override final  bool agentTurnRunning;
/// The chats in the middle of a turn that aren't Sesori's, an agent's or a
/// one-off task's, so nobody goes on with them after the restart.
@override@JsonKey() final  int cutOffChatCount;

/// Create a copy of RestartImpact
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestartImpactCopyWith<_RestartImpact> get copyWith => __$RestartImpactCopyWithImpl<_RestartImpact>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RestartImpactToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestartImpact&&(identical(other.commandCount, commandCount) || other.commandCount == commandCount)&&const DeepCollectionEquality().equals(other.commandNames, _commandNames)&&(identical(other.subAgentCount, subAgentCount) || other.subAgentCount == subAgentCount)&&(identical(other.subAgentsResumable, subAgentsResumable) || other.subAgentsResumable == subAgentsResumable)&&(identical(other.requestCount, requestCount) || other.requestCount == requestCount)&&(identical(other.secretCount, secretCount) || other.secretCount == secretCount)&&(identical(other.scheduledJobCount, scheduledJobCount) || other.scheduledJobCount == scheduledJobCount)&&const DeepCollectionEquality().equals(other.scheduledJobNames, _scheduledJobNames)&&const DeepCollectionEquality().equals(other.unseenPluginIds, _unseenPluginIds)&&(identical(other.agentTurnRunning, agentTurnRunning) || other.agentTurnRunning == agentTurnRunning)&&(identical(other.cutOffChatCount, cutOffChatCount) || other.cutOffChatCount == cutOffChatCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,commandCount,const DeepCollectionEquality().hash(_commandNames),subAgentCount,subAgentsResumable,requestCount,secretCount,scheduledJobCount,const DeepCollectionEquality().hash(_scheduledJobNames),const DeepCollectionEquality().hash(_unseenPluginIds),agentTurnRunning,cutOffChatCount);
}

@override
String toString() {
    return 'RestartImpact(commandCount: $commandCount, commandNames: $commandNames, subAgentCount: $subAgentCount, subAgentsResumable: $subAgentsResumable, requestCount: $requestCount, secretCount: $secretCount, scheduledJobCount: $scheduledJobCount, scheduledJobNames: $scheduledJobNames, unseenPluginIds: $unseenPluginIds, agentTurnRunning: $agentTurnRunning, cutOffChatCount: $cutOffChatCount)';
}


}

/// @nodoc
abstract mixin class _$RestartImpactCopyWith<$Res> implements $RestartImpactCopyWith<$Res> {
  factory _$RestartImpactCopyWith(_RestartImpact value, $Res Function(_RestartImpact) _then) = __$RestartImpactCopyWithImpl;
@override @useResult
$Res call({
 int commandCount, List<String> commandNames, int subAgentCount, bool subAgentsResumable, int requestCount, int secretCount, int scheduledJobCount, List<String> scheduledJobNames, List<String> unseenPluginIds, bool agentTurnRunning, int cutOffChatCount
});




}
/// @nodoc
class __$RestartImpactCopyWithImpl<$Res>
    implements _$RestartImpactCopyWith<$Res> {
  __$RestartImpactCopyWithImpl(this._self, this._then);

  final _RestartImpact _self;
  final $Res Function(_RestartImpact) _then;

/// Create a copy of RestartImpact
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? commandCount = null,Object? commandNames = null,Object? subAgentCount = null,Object? subAgentsResumable = null,Object? requestCount = null,Object? secretCount = null,Object? scheduledJobCount = null,Object? scheduledJobNames = null,Object? unseenPluginIds = null,Object? agentTurnRunning = null,Object? cutOffChatCount = null,}) {
  return _then(_RestartImpact(
commandCount: null == commandCount ? _self.commandCount : commandCount // ignore: cast_nullable_to_non_nullable
as int,commandNames: null == commandNames ? _self._commandNames : commandNames // ignore: cast_nullable_to_non_nullable
as List<String>,subAgentCount: null == subAgentCount ? _self.subAgentCount : subAgentCount // ignore: cast_nullable_to_non_nullable
as int,subAgentsResumable: null == subAgentsResumable ? _self.subAgentsResumable : subAgentsResumable // ignore: cast_nullable_to_non_nullable
as bool,requestCount: null == requestCount ? _self.requestCount : requestCount // ignore: cast_nullable_to_non_nullable
as int,secretCount: null == secretCount ? _self.secretCount : secretCount // ignore: cast_nullable_to_non_nullable
as int,scheduledJobCount: null == scheduledJobCount ? _self.scheduledJobCount : scheduledJobCount // ignore: cast_nullable_to_non_nullable
as int,scheduledJobNames: null == scheduledJobNames ? _self._scheduledJobNames : scheduledJobNames // ignore: cast_nullable_to_non_nullable
as List<String>,unseenPluginIds: null == unseenPluginIds ? _self._unseenPluginIds : unseenPluginIds // ignore: cast_nullable_to_non_nullable
as List<String>,agentTurnRunning: null == agentTurnRunning ? _self.agentTurnRunning : agentTurnRunning // ignore: cast_nullable_to_non_nullable
as bool,cutOffChatCount: null == cutOffChatCount ? _self.cutOffChatCount : cutOffChatCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
