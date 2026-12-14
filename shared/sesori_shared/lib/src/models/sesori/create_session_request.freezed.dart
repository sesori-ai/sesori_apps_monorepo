// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'create_session_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$CreateSessionRequest {

 String get projectId; String get pluginId; List<PromptPart> get parts; String? get agent; PromptModel? get model; String? get command;/// Source of [command] as the command picker listed it. Null for a plain
/// prompt and from clients that predate it; the bridge then records the
/// invocation as [CommandSource.unknown].
@JsonKey(unknownEnumValue: CommandSource.unknown) CommandSource? get commandSource; SessionVariant? get variant; bool get fastMode; bool get dedicatedWorktree;/// The added harness account the session runs on, or null for the
/// computer's own login.
 String? get accountId;
/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CreateSessionRequestCopyWith<CreateSessionRequest> get copyWith => _$CreateSessionRequestCopyWithImpl<CreateSessionRequest>(this as CreateSessionRequest, _$identity);

  /// Serializes this CreateSessionRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CreateSessionRequest;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CreateSessionRequest&&(identical(other.projectId, _this.projectId) || other.projectId == _this.projectId)&&(identical(other.pluginId, _this.pluginId) || other.pluginId == _this.pluginId)&&const DeepCollectionEquality().equals(other.parts, _this.parts)&&(identical(other.agent, _this.agent) || other.agent == _this.agent)&&(identical(other.model, _this.model) || other.model == _this.model)&&(identical(other.command, _this.command) || other.command == _this.command)&&(identical(other.commandSource, _this.commandSource) || other.commandSource == _this.commandSource)&&(identical(other.variant, _this.variant) || other.variant == _this.variant)&&(identical(other.fastMode, _this.fastMode) || other.fastMode == _this.fastMode)&&(identical(other.dedicatedWorktree, _this.dedicatedWorktree) || other.dedicatedWorktree == _this.dedicatedWorktree)&&(identical(other.accountId, _this.accountId) || other.accountId == _this.accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CreateSessionRequest;
  return Object.hash(runtimeType,_this.projectId,_this.pluginId,const DeepCollectionEquality().hash(_this.parts),_this.agent,_this.model,_this.command,_this.commandSource,_this.variant,_this.fastMode,_this.dedicatedWorktree,_this.accountId);
}

@override
String toString() {
  final _this = this as CreateSessionRequest;
  return 'CreateSessionRequest(projectId: ${_this.projectId}, pluginId: ${_this.pluginId}, parts: ${_this.parts}, agent: ${_this.agent}, model: ${_this.model}, command: ${_this.command}, commandSource: ${_this.commandSource}, variant: ${_this.variant}, fastMode: ${_this.fastMode}, dedicatedWorktree: ${_this.dedicatedWorktree}, accountId: ${_this.accountId})';
}


}

/// @nodoc
abstract mixin class $CreateSessionRequestCopyWith<$Res>  {
  factory $CreateSessionRequestCopyWith(CreateSessionRequest value, $Res Function(CreateSessionRequest) _then) = _$CreateSessionRequestCopyWithImpl;
@useResult
$Res call({
 String projectId, String pluginId, List<PromptPart> parts, String? agent, PromptModel? model, String? command,@JsonKey(unknownEnumValue: CommandSource.unknown) CommandSource? commandSource, SessionVariant? variant, bool fastMode, bool dedicatedWorktree, String? accountId
});


$PromptModelCopyWith<$Res>? get model;$SessionVariantCopyWith<$Res>? get variant;

}
/// @nodoc
class _$CreateSessionRequestCopyWithImpl<$Res>
    implements $CreateSessionRequestCopyWith<$Res> {
  _$CreateSessionRequestCopyWithImpl(this._self, this._then);

  final CreateSessionRequest _self;
  final $Res Function(CreateSessionRequest) _then;

/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? projectId = null,Object? pluginId = null,Object? parts = null,Object? agent = freezed,Object? model = freezed,Object? command = freezed,Object? commandSource = freezed,Object? variant = freezed,Object? fastMode = null,Object? dedicatedWorktree = null,Object? accountId = freezed,}) {
  return _then(CreateSessionRequest(
projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,parts: null == parts ? _self.parts : parts // ignore: cast_nullable_to_non_nullable
as List<PromptPart>,agent: freezed == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as PromptModel?,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,commandSource: freezed == commandSource ? _self.commandSource : commandSource // ignore: cast_nullable_to_non_nullable
as CommandSource?,variant: freezed == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as SessionVariant?,fastMode: null == fastMode ? _self.fastMode : fastMode // ignore: cast_nullable_to_non_nullable
as bool,dedicatedWorktree: null == dedicatedWorktree ? _self.dedicatedWorktree : dedicatedWorktree // ignore: cast_nullable_to_non_nullable
as bool,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PromptModelCopyWith<$Res>? get model {
    if (_self.model == null) {
    return null;
  }

  return $PromptModelCopyWith<$Res>(_self.model!, (value) {
    return _then(_self.copyWith(model: value));
  });
}/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionVariantCopyWith<$Res>? get variant {
    if (_self.variant == null) {
    return null;
  }

  return $SessionVariantCopyWith<$Res>(_self.variant!, (value) {
    return _then(_self.copyWith(variant: value));
  });
}
}



/// @nodoc
@JsonSerializable()

class _CreateSessionRequest implements CreateSessionRequest {
  const _CreateSessionRequest({required this.projectId, this.pluginId = legacyMissingPluginId, required  List<PromptPart> parts, required this.agent, required this.model, required this.command, @JsonKey(unknownEnumValue: CommandSource.unknown) required this.commandSource, required this.variant, this.fastMode = false, required this.dedicatedWorktree, required this.accountId}): _parts = parts;
  factory _CreateSessionRequest.fromJson(Map<String, dynamic> json) => _$CreateSessionRequestFromJson(json);

@override final  String projectId;
@override@JsonKey() final  String pluginId;
 final  List<PromptPart> _parts;
@override List<PromptPart> get parts {
  if (_parts is EqualUnmodifiableListView) return _parts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_parts);
}

@override final  String? agent;
@override final  PromptModel? model;
@override final  String? command;
/// Source of [command] as the command picker listed it. Null for a plain
/// prompt and from clients that predate it; the bridge then records the
/// invocation as [CommandSource.unknown].
@override@JsonKey(unknownEnumValue: CommandSource.unknown) final  CommandSource? commandSource;
@override final  SessionVariant? variant;
@override@JsonKey() final  bool fastMode;
@override final  bool dedicatedWorktree;
/// The added harness account the session runs on, or null for the
/// computer's own login.
@override final  String? accountId;

/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CreateSessionRequestCopyWith<_CreateSessionRequest> get copyWith => __$CreateSessionRequestCopyWithImpl<_CreateSessionRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CreateSessionRequestToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CreateSessionRequest&&(identical(other.projectId, projectId) || other.projectId == projectId)&&(identical(other.pluginId, pluginId) || other.pluginId == pluginId)&&const DeepCollectionEquality().equals(other.parts, _parts)&&(identical(other.agent, agent) || other.agent == agent)&&(identical(other.model, model) || other.model == model)&&(identical(other.command, command) || other.command == command)&&(identical(other.commandSource, commandSource) || other.commandSource == commandSource)&&(identical(other.variant, variant) || other.variant == variant)&&(identical(other.fastMode, fastMode) || other.fastMode == fastMode)&&(identical(other.dedicatedWorktree, dedicatedWorktree) || other.dedicatedWorktree == dedicatedWorktree)&&(identical(other.accountId, accountId) || other.accountId == accountId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,projectId,pluginId,const DeepCollectionEquality().hash(_parts),agent,model,command,commandSource,variant,fastMode,dedicatedWorktree,accountId);
}

@override
String toString() {
    return 'CreateSessionRequest(projectId: $projectId, pluginId: $pluginId, parts: $parts, agent: $agent, model: $model, command: $command, commandSource: $commandSource, variant: $variant, fastMode: $fastMode, dedicatedWorktree: $dedicatedWorktree, accountId: $accountId)';
}


}

/// @nodoc
abstract mixin class _$CreateSessionRequestCopyWith<$Res> implements $CreateSessionRequestCopyWith<$Res> {
  factory _$CreateSessionRequestCopyWith(_CreateSessionRequest value, $Res Function(_CreateSessionRequest) _then) = __$CreateSessionRequestCopyWithImpl;
@override @useResult
$Res call({
 String projectId, String pluginId, List<PromptPart> parts, String? agent, PromptModel? model, String? command,@JsonKey(unknownEnumValue: CommandSource.unknown) CommandSource? commandSource, SessionVariant? variant, bool fastMode, bool dedicatedWorktree, String? accountId
});


@override $PromptModelCopyWith<$Res>? get model;@override $SessionVariantCopyWith<$Res>? get variant;

}
/// @nodoc
class __$CreateSessionRequestCopyWithImpl<$Res>
    implements _$CreateSessionRequestCopyWith<$Res> {
  __$CreateSessionRequestCopyWithImpl(this._self, this._then);

  final _CreateSessionRequest _self;
  final $Res Function(_CreateSessionRequest) _then;

/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? projectId = null,Object? pluginId = null,Object? parts = null,Object? agent = freezed,Object? model = freezed,Object? command = freezed,Object? commandSource = freezed,Object? variant = freezed,Object? fastMode = null,Object? dedicatedWorktree = null,Object? accountId = freezed,}) {
  return _then(_CreateSessionRequest(
projectId: null == projectId ? _self.projectId : projectId // ignore: cast_nullable_to_non_nullable
as String,pluginId: null == pluginId ? _self.pluginId : pluginId // ignore: cast_nullable_to_non_nullable
as String,parts: null == parts ? _self._parts : parts // ignore: cast_nullable_to_non_nullable
as List<PromptPart>,agent: freezed == agent ? _self.agent : agent // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as PromptModel?,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,commandSource: freezed == commandSource ? _self.commandSource : commandSource // ignore: cast_nullable_to_non_nullable
as CommandSource?,variant: freezed == variant ? _self.variant : variant // ignore: cast_nullable_to_non_nullable
as SessionVariant?,fastMode: null == fastMode ? _self.fastMode : fastMode // ignore: cast_nullable_to_non_nullable
as bool,dedicatedWorktree: null == dedicatedWorktree ? _self.dedicatedWorktree : dedicatedWorktree // ignore: cast_nullable_to_non_nullable
as bool,accountId: freezed == accountId ? _self.accountId : accountId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$PromptModelCopyWith<$Res>? get model {
    if (_self.model == null) {
    return null;
  }

  return $PromptModelCopyWith<$Res>(_self.model!, (value) {
    return _then(_self.copyWith(model: value));
  });
}/// Create a copy of CreateSessionRequest
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SessionVariantCopyWith<$Res>? get variant {
    if (_self.variant == null) {
    return null;
  }

  return $SessionVariantCopyWith<$Res>(_self.variant!, (value) {
    return _then(_self.copyWith(variant: value));
  });
}
}

// dart format on
