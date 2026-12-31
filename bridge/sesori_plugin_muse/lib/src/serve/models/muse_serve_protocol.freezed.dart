// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'muse_serve_protocol.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MuseClientInfo {

 String get name; String get version;

  /// Serializes this MuseClientInfo to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseClientInfo implements MuseClientInfo {
  const _MuseClientInfo({required this.name, required this.version});
  

@override final  String name;
@override final  String version;


@override
Map<String, dynamic> toJson() {
  return _$MuseClientInfoToJson(this, );
}





}




/// @nodoc
mixin _$MuseClientCapabilities {

 bool get experimentalApi;/// Absent means capable, so it is always sent: the plugin has no dialog
/// for Muse's ask-the-user requests.
 bool get userInputDialogs; List<MuseCapability> get requestedCapabilities;

  /// Serializes this MuseClientCapabilities to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseClientCapabilities implements MuseClientCapabilities {
  const _MuseClientCapabilities({required this.experimentalApi, required this.userInputDialogs, required  List<MuseCapability> requestedCapabilities}): _requestedCapabilities = requestedCapabilities;
  

@override final  bool experimentalApi;
/// Absent means capable, so it is always sent: the plugin has no dialog
/// for Muse's ask-the-user requests.
@override final  bool userInputDialogs;
 final  List<MuseCapability> _requestedCapabilities;
@override List<MuseCapability> get requestedCapabilities {
  if (_requestedCapabilities is EqualUnmodifiableListView) return _requestedCapabilities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_requestedCapabilities);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseClientCapabilitiesToJson(this, );
}





}




/// @nodoc
mixin _$MuseInitializeParams {

 MuseClientInfo get clientInfo; MuseClientCapabilities get capabilities;

  /// Serializes this MuseInitializeParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseInitializeParams implements MuseInitializeParams {
  const _MuseInitializeParams({required this.clientInfo, required this.capabilities});
  

@override final  MuseClientInfo clientInfo;
@override final  MuseClientCapabilities capabilities;


@override
Map<String, dynamic> toJson() {
  return _$MuseInitializeParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionMcpServer {

 MuseMcpTransport get transport; String get url; Map<String, String> get headers;

  /// Serializes this MuseSessionMcpServer to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionMcpServer implements MuseSessionMcpServer {
  const _MuseSessionMcpServer({required this.transport, required this.url, required  Map<String, String> headers}): _headers = headers;
  

@override final  MuseMcpTransport transport;
@override final  String url;
 final  Map<String, String> _headers;
@override Map<String, String> get headers {
  if (_headers is EqualUnmodifiableMapView) return _headers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_headers);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseSessionMcpServerToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionConfig {

/// Experimental in 1.4.28: admits exactly [mcpServers] without trusting
/// the workspace. Needs the `sessionMcp` capability and
/// `MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION=on` on the process.
 bool get admitSessionMcpServers; Map<String, MuseSessionMcpServer> get mcpServers;

  /// Serializes this MuseSessionConfig to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionConfig implements MuseSessionConfig {
  const _MuseSessionConfig({required this.admitSessionMcpServers, required  Map<String, MuseSessionMcpServer> mcpServers}): _mcpServers = mcpServers;
  

/// Experimental in 1.4.28: admits exactly [mcpServers] without trusting
/// the workspace. Needs the `sessionMcp` capability and
/// `MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION=on` on the process.
@override final  bool admitSessionMcpServers;
 final  Map<String, MuseSessionMcpServer> _mcpServers;
@override Map<String, MuseSessionMcpServer> get mcpServers {
  if (_mcpServers is EqualUnmodifiableMapView) return _mcpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_mcpServers);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseSessionConfigToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionStartParams {

 String get commandId; String get workspaceRoot; MuseSessionConfig? get config;

  /// Serializes this MuseSessionStartParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionStartParams implements MuseSessionStartParams {
  const _MuseSessionStartParams({required this.commandId, required this.workspaceRoot, required this.config});
  

@override final  String commandId;
@override final  String workspaceRoot;
@override final  MuseSessionConfig? config;


@override
Map<String, dynamic> toJson() {
  return _$MuseSessionStartParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionResumeParams {

 String get commandId; String get sessionId; MuseHistoryPreference get history; MuseSessionConfig? get config;

  /// Serializes this MuseSessionResumeParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionResumeParams implements MuseSessionResumeParams {
  const _MuseSessionResumeParams({required this.commandId, required this.sessionId, required this.history, required this.config});
  

@override final  String commandId;
@override final  String sessionId;
@override final  MuseHistoryPreference history;
@override final  MuseSessionConfig? config;


@override
Map<String, dynamic> toJson() {
  return _$MuseSessionResumeParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionReadParams {

 String get sessionId;/// Muse 1.4.28 leaves the items out unless this is `false`.
 bool get excludeItems;

  /// Serializes this MuseSessionReadParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionReadParams implements MuseSessionReadParams {
  const _MuseSessionReadParams({required this.sessionId, required this.excludeItems});
  

@override final  String sessionId;
/// Muse 1.4.28 leaves the items out unless this is `false`.
@override final  bool excludeItems;


@override
Map<String, dynamic> toJson() {
  return _$MuseSessionReadParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionListParams {

 String? get workspaceRoot; String? get cursor;

  /// Serializes this MuseSessionListParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionListParams implements MuseSessionListParams {
  const _MuseSessionListParams({required this.workspaceRoot, required this.cursor});
  

@override final  String? workspaceRoot;
@override final  String? cursor;


@override
Map<String, dynamic> toJson() {
  return _$MuseSessionListParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseTurnInputPart {



  /// Serializes this MuseTurnInputPart to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class MuseTextInputPart implements MuseTurnInputPart {
  const MuseTextInputPart({required this.text,  String? $type}): $type = $type ?? 'text';
  

 final  String text;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseTextInputPartToJson(this, );
}





}




/// @nodoc
@JsonSerializable(createFactory: false)

class MuseImageInputPart implements MuseTurnInputPart {
  const MuseImageInputPart({required this.base64Data, required this.mediaType,  String? $type}): $type = $type ?? 'image';
  

 final  String base64Data;
 final  String mediaType;

@JsonKey(name: 'type')
final String $type;



@override
Map<String, dynamic> toJson() {
  return _$MuseImageInputPartToJson(this, );
}





}




/// @nodoc
mixin _$MuseTurnStartParams {

 String get commandId; String get sessionId; List<MuseTurnInputPart> get input;

  /// Serializes this MuseTurnStartParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseTurnStartParams implements MuseTurnStartParams {
  const _MuseTurnStartParams({required this.commandId, required this.sessionId, required  List<MuseTurnInputPart> input}): _input = input;
  

@override final  String commandId;
@override final  String sessionId;
 final  List<MuseTurnInputPart> _input;
@override List<MuseTurnInputPart> get input {
  if (_input is EqualUnmodifiableListView) return _input;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_input);
}



@override
Map<String, dynamic> toJson() {
  return _$MuseTurnStartParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseTurnInterruptParams {

 String get commandId; String get sessionId; String get turnId;

  /// Serializes this MuseTurnInterruptParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseTurnInterruptParams implements MuseTurnInterruptParams {
  const _MuseTurnInterruptParams({required this.commandId, required this.sessionId, required this.turnId});
  

@override final  String commandId;
@override final  String sessionId;
@override final  String turnId;


@override
Map<String, dynamic> toJson() {
  return _$MuseTurnInterruptParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionCompactParams {

 String get commandId; String get sessionId;

  /// Serializes this MuseSessionCompactParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionCompactParams implements MuseSessionCompactParams {
  const _MuseSessionCompactParams({required this.commandId, required this.sessionId});
  

@override final  String commandId;
@override final  String sessionId;


@override
Map<String, dynamic> toJson() {
  return _$MuseSessionCompactParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseModelListParams {

 String? get sessionId;

  /// Serializes this MuseModelListParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseModelListParams implements MuseModelListParams {
  const _MuseModelListParams({required this.sessionId});
  

@override final  String? sessionId;


@override
Map<String, dynamic> toJson() {
  return _$MuseModelListParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseModelSelection {

 String get modelId;

  /// Serializes this MuseModelSelection to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseModelSelection implements MuseModelSelection {
  const _MuseModelSelection({required this.modelId});
  

@override final  String modelId;


@override
Map<String, dynamic> toJson() {
  return _$MuseModelSelectionToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionSetModelParams {

 String get commandId; String get sessionId; MuseModelSelection get model;

  /// Serializes this MuseSessionSetModelParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionSetModelParams implements MuseSessionSetModelParams {
  const _MuseSessionSetModelParams({required this.commandId, required this.sessionId, required this.model});
  

@override final  String commandId;
@override final  String sessionId;
@override final  MuseModelSelection model;


@override
Map<String, dynamic> toJson() {
  return _$MuseSessionSetModelParamsToJson(this, );
}





}




/// @nodoc
mixin _$MuseSessionSetReasoningEffortParams {

 String get commandId; String get sessionId; MuseReasoningEffort get reasoningEffort;

  /// Serializes this MuseSessionSetReasoningEffortParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseSessionSetReasoningEffortParams implements MuseSessionSetReasoningEffortParams {
  const _MuseSessionSetReasoningEffortParams({required this.commandId, required this.sessionId, required this.reasoningEffort});
  

@override final  String commandId;
@override final  String sessionId;
@override final  MuseReasoningEffort reasoningEffort;


@override
Map<String, dynamic> toJson() {
  return _$MuseSessionSetReasoningEffortParamsToJson(this, );
}





}





/// @nodoc
mixin _$MuseApprovalRequirementRef {

 String get approvalId; int get sourceIndex;

  /// Serializes this MuseApprovalRequirementRef to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable()

class _MuseApprovalRequirementRef implements MuseApprovalRequirementRef {
  const _MuseApprovalRequirementRef({required this.approvalId, required this.sourceIndex});
  factory _MuseApprovalRequirementRef.fromJson(Map<String, dynamic> json) => _$MuseApprovalRequirementRefFromJson(json);

@override final  String approvalId;
@override final  int sourceIndex;


@override
Map<String, dynamic> toJson() {
  return _$MuseApprovalRequirementRefToJson(this, );
}





}




/// @nodoc
mixin _$MuseApprovalDecideParams {

 String get commandId; String get sessionId; String get approvalId; String get choiceId; MuseApprovalRequirementRef get requirementId;

  /// Serializes this MuseApprovalDecideParams to a JSON map.
  Map<String, dynamic> toJson();






}





/// @nodoc
@JsonSerializable(createFactory: false)

class _MuseApprovalDecideParams implements MuseApprovalDecideParams {
  const _MuseApprovalDecideParams({required this.commandId, required this.sessionId, required this.approvalId, required this.choiceId, required this.requirementId});
  

@override final  String commandId;
@override final  String sessionId;
@override final  String approvalId;
@override final  String choiceId;
@override final  MuseApprovalRequirementRef requirementId;


@override
Map<String, dynamic> toJson() {
  return _$MuseApprovalDecideParamsToJson(this, );
}





}





/// @nodoc
mixin _$MuseInitializeResult {

@JsonKey(unknownEnumValue: MuseCapability.unknown) List<MuseCapability> get grantedCapabilities;
/// Create a copy of MuseInitializeResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseInitializeResultCopyWith<MuseInitializeResult> get copyWith => _$MuseInitializeResultCopyWithImpl<MuseInitializeResult>(this as MuseInitializeResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseInitializeResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseInitializeResult&&const DeepCollectionEquality().equals(other.grantedCapabilities, _this.grantedCapabilities));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseInitializeResult;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.grantedCapabilities));
}

@override
String toString() {
  final _this = this as MuseInitializeResult;
  return 'MuseInitializeResult(grantedCapabilities: ${_this.grantedCapabilities})';
}


}

/// @nodoc
abstract mixin class $MuseInitializeResultCopyWith<$Res>  {
  factory $MuseInitializeResultCopyWith(MuseInitializeResult value, $Res Function(MuseInitializeResult) _then) = _$MuseInitializeResultCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: MuseCapability.unknown) List<MuseCapability> grantedCapabilities
});




}
/// @nodoc
class _$MuseInitializeResultCopyWithImpl<$Res>
    implements $MuseInitializeResultCopyWith<$Res> {
  _$MuseInitializeResultCopyWithImpl(this._self, this._then);

  final MuseInitializeResult _self;
  final $Res Function(MuseInitializeResult) _then;

/// Create a copy of MuseInitializeResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? grantedCapabilities = null,}) {
  return _then(MuseInitializeResult(
grantedCapabilities: null == grantedCapabilities ? _self.grantedCapabilities : grantedCapabilities // ignore: cast_nullable_to_non_nullable
as List<MuseCapability>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseInitializeResult implements MuseInitializeResult {
  const _MuseInitializeResult({@JsonKey(unknownEnumValue: MuseCapability.unknown)  List<MuseCapability> grantedCapabilities = const <MuseCapability>[]}): _grantedCapabilities = grantedCapabilities;
  factory _MuseInitializeResult.fromJson(Map<String, dynamic> json) => _$MuseInitializeResultFromJson(json);

 final  List<MuseCapability> _grantedCapabilities;
@override@JsonKey(unknownEnumValue: MuseCapability.unknown) List<MuseCapability> get grantedCapabilities {
  if (_grantedCapabilities is EqualUnmodifiableListView) return _grantedCapabilities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_grantedCapabilities);
}


/// Create a copy of MuseInitializeResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseInitializeResultCopyWith<_MuseInitializeResult> get copyWith => __$MuseInitializeResultCopyWithImpl<_MuseInitializeResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseInitializeResult&&const DeepCollectionEquality().equals(other.grantedCapabilities, _grantedCapabilities));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_grantedCapabilities));
}

@override
String toString() {
    return 'MuseInitializeResult(grantedCapabilities: $grantedCapabilities)';
}


}

/// @nodoc
abstract mixin class _$MuseInitializeResultCopyWith<$Res> implements $MuseInitializeResultCopyWith<$Res> {
  factory _$MuseInitializeResultCopyWith(_MuseInitializeResult value, $Res Function(_MuseInitializeResult) _then) = __$MuseInitializeResultCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: MuseCapability.unknown) List<MuseCapability> grantedCapabilities
});




}
/// @nodoc
class __$MuseInitializeResultCopyWithImpl<$Res>
    implements _$MuseInitializeResultCopyWith<$Res> {
  __$MuseInitializeResultCopyWithImpl(this._self, this._then);

  final _MuseInitializeResult _self;
  final $Res Function(_MuseInitializeResult) _then;

/// Create a copy of MuseInitializeResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? grantedCapabilities = null,}) {
  return _then(_MuseInitializeResult(
grantedCapabilities: null == grantedCapabilities ? _self._grantedCapabilities : grantedCapabilities // ignore: cast_nullable_to_non_nullable
as List<MuseCapability>,
  ));
}


}


/// @nodoc
mixin _$MuseSession {

 String get sessionId; String? get workspaceRoot; String? get modelId;/// Muse's session name: a generated two-word name (`"vivid-umbra"`) until
/// renamed. Muse's ACP facade used it as the title, so it stays the title.
 String? get name; String? get updatedAt;
/// Create a copy of MuseSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionCopyWith<MuseSession> get copyWith => _$MuseSessionCopyWithImpl<MuseSession>(this as MuseSession, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSession;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSession&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.workspaceRoot, _this.workspaceRoot) || other.workspaceRoot == _this.workspaceRoot)&&(identical(other.modelId, _this.modelId) || other.modelId == _this.modelId)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSession;
  return Object.hash(runtimeType,_this.sessionId,_this.workspaceRoot,_this.modelId,_this.name,_this.updatedAt);
}

@override
String toString() {
  final _this = this as MuseSession;
  return 'MuseSession(sessionId: ${_this.sessionId}, workspaceRoot: ${_this.workspaceRoot}, modelId: ${_this.modelId}, name: ${_this.name}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $MuseSessionCopyWith<$Res>  {
  factory $MuseSessionCopyWith(MuseSession value, $Res Function(MuseSession) _then) = _$MuseSessionCopyWithImpl;
@useResult
$Res call({
 String sessionId, String? workspaceRoot, String? modelId, String? name, String? updatedAt
});




}
/// @nodoc
class _$MuseSessionCopyWithImpl<$Res>
    implements $MuseSessionCopyWith<$Res> {
  _$MuseSessionCopyWithImpl(this._self, this._then);

  final MuseSession _self;
  final $Res Function(MuseSession) _then;

/// Create a copy of MuseSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? workspaceRoot = freezed,Object? modelId = freezed,Object? name = freezed,Object? updatedAt = freezed,}) {
  return _then(MuseSession(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,workspaceRoot: freezed == workspaceRoot ? _self.workspaceRoot : workspaceRoot // ignore: cast_nullable_to_non_nullable
as String?,modelId: freezed == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSession implements MuseSession {
  const _MuseSession({required this.sessionId, required this.workspaceRoot, required this.modelId, required this.name, required this.updatedAt});
  factory _MuseSession.fromJson(Map<String, dynamic> json) => _$MuseSessionFromJson(json);

@override final  String sessionId;
@override final  String? workspaceRoot;
@override final  String? modelId;
/// Muse's session name: a generated two-word name (`"vivid-umbra"`) until
/// renamed. Muse's ACP facade used it as the title, so it stays the title.
@override final  String? name;
@override final  String? updatedAt;

/// Create a copy of MuseSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionCopyWith<_MuseSession> get copyWith => __$MuseSessionCopyWithImpl<_MuseSession>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSession&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.workspaceRoot, workspaceRoot) || other.workspaceRoot == workspaceRoot)&&(identical(other.modelId, modelId) || other.modelId == modelId)&&(identical(other.name, name) || other.name == name)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,workspaceRoot,modelId,name,updatedAt);
}

@override
String toString() {
    return 'MuseSession(sessionId: $sessionId, workspaceRoot: $workspaceRoot, modelId: $modelId, name: $name, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionCopyWith<$Res> implements $MuseSessionCopyWith<$Res> {
  factory _$MuseSessionCopyWith(_MuseSession value, $Res Function(_MuseSession) _then) = __$MuseSessionCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String? workspaceRoot, String? modelId, String? name, String? updatedAt
});




}
/// @nodoc
class __$MuseSessionCopyWithImpl<$Res>
    implements _$MuseSessionCopyWith<$Res> {
  __$MuseSessionCopyWithImpl(this._self, this._then);

  final _MuseSession _self;
  final $Res Function(_MuseSession) _then;

/// Create a copy of MuseSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? workspaceRoot = freezed,Object? modelId = freezed,Object? name = freezed,Object? updatedAt = freezed,}) {
  return _then(_MuseSession(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,workspaceRoot: freezed == workspaceRoot ? _self.workspaceRoot : workspaceRoot // ignore: cast_nullable_to_non_nullable
as String?,modelId: freezed == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String?,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MuseSessionStartResult {

 MuseSession get session;/// Experimental echo of the servers admitted from `config.mcpServers`.
 List<String> get admittedSessionMcpServers;
/// Create a copy of MuseSessionStartResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionStartResultCopyWith<MuseSessionStartResult> get copyWith => _$MuseSessionStartResultCopyWithImpl<MuseSessionStartResult>(this as MuseSessionStartResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionStartResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionStartResult&&(identical(other.session, _this.session) || other.session == _this.session)&&const DeepCollectionEquality().equals(other.admittedSessionMcpServers, _this.admittedSessionMcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionStartResult;
  return Object.hash(runtimeType,_this.session,const DeepCollectionEquality().hash(_this.admittedSessionMcpServers));
}

@override
String toString() {
  final _this = this as MuseSessionStartResult;
  return 'MuseSessionStartResult(session: ${_this.session}, admittedSessionMcpServers: ${_this.admittedSessionMcpServers})';
}


}

/// @nodoc
abstract mixin class $MuseSessionStartResultCopyWith<$Res>  {
  factory $MuseSessionStartResultCopyWith(MuseSessionStartResult value, $Res Function(MuseSessionStartResult) _then) = _$MuseSessionStartResultCopyWithImpl;
@useResult
$Res call({
 MuseSession session, List<String> admittedSessionMcpServers
});


$MuseSessionCopyWith<$Res> get session;

}
/// @nodoc
class _$MuseSessionStartResultCopyWithImpl<$Res>
    implements $MuseSessionStartResultCopyWith<$Res> {
  _$MuseSessionStartResultCopyWithImpl(this._self, this._then);

  final MuseSessionStartResult _self;
  final $Res Function(MuseSessionStartResult) _then;

/// Create a copy of MuseSessionStartResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? session = null,Object? admittedSessionMcpServers = null,}) {
  return _then(MuseSessionStartResult(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as MuseSession,admittedSessionMcpServers: null == admittedSessionMcpServers ? _self.admittedSessionMcpServers : admittedSessionMcpServers // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of MuseSessionStartResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionCopyWith<$Res> get session {
  
  return $MuseSessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionStartResult implements MuseSessionStartResult {
  const _MuseSessionStartResult({required this.session,  List<String> admittedSessionMcpServers = const <String>[]}): _admittedSessionMcpServers = admittedSessionMcpServers;
  factory _MuseSessionStartResult.fromJson(Map<String, dynamic> json) => _$MuseSessionStartResultFromJson(json);

@override final  MuseSession session;
/// Experimental echo of the servers admitted from `config.mcpServers`.
 final  List<String> _admittedSessionMcpServers;
/// Experimental echo of the servers admitted from `config.mcpServers`.
@override@JsonKey() List<String> get admittedSessionMcpServers {
  if (_admittedSessionMcpServers is EqualUnmodifiableListView) return _admittedSessionMcpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_admittedSessionMcpServers);
}


/// Create a copy of MuseSessionStartResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionStartResultCopyWith<_MuseSessionStartResult> get copyWith => __$MuseSessionStartResultCopyWithImpl<_MuseSessionStartResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionStartResult&&(identical(other.session, session) || other.session == session)&&const DeepCollectionEquality().equals(other.admittedSessionMcpServers, _admittedSessionMcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,session,const DeepCollectionEquality().hash(_admittedSessionMcpServers));
}

@override
String toString() {
    return 'MuseSessionStartResult(session: $session, admittedSessionMcpServers: $admittedSessionMcpServers)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionStartResultCopyWith<$Res> implements $MuseSessionStartResultCopyWith<$Res> {
  factory _$MuseSessionStartResultCopyWith(_MuseSessionStartResult value, $Res Function(_MuseSessionStartResult) _then) = __$MuseSessionStartResultCopyWithImpl;
@override @useResult
$Res call({
 MuseSession session, List<String> admittedSessionMcpServers
});


@override $MuseSessionCopyWith<$Res> get session;

}
/// @nodoc
class __$MuseSessionStartResultCopyWithImpl<$Res>
    implements _$MuseSessionStartResultCopyWith<$Res> {
  __$MuseSessionStartResultCopyWithImpl(this._self, this._then);

  final _MuseSessionStartResult _self;
  final $Res Function(_MuseSessionStartResult) _then;

/// Create a copy of MuseSessionStartResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? session = null,Object? admittedSessionMcpServers = null,}) {
  return _then(_MuseSessionStartResult(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as MuseSession,admittedSessionMcpServers: null == admittedSessionMcpServers ? _self._admittedSessionMcpServers : admittedSessionMcpServers // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of MuseSessionStartResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionCopyWith<$Res> get session {
  
  return $MuseSessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}
}


/// @nodoc
mixin _$MuseShellResult {

 String get output;
/// Create a copy of MuseShellResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseShellResultCopyWith<MuseShellResult> get copyWith => _$MuseShellResultCopyWithImpl<MuseShellResult>(this as MuseShellResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseShellResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseShellResult&&(identical(other.output, _this.output) || other.output == _this.output));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseShellResult;
  return Object.hash(runtimeType,_this.output);
}

@override
String toString() {
  final _this = this as MuseShellResult;
  return 'MuseShellResult(output: ${_this.output})';
}


}

/// @nodoc
abstract mixin class $MuseShellResultCopyWith<$Res>  {
  factory $MuseShellResultCopyWith(MuseShellResult value, $Res Function(MuseShellResult) _then) = _$MuseShellResultCopyWithImpl;
@useResult
$Res call({
 String output
});




}
/// @nodoc
class _$MuseShellResultCopyWithImpl<$Res>
    implements $MuseShellResultCopyWith<$Res> {
  _$MuseShellResultCopyWithImpl(this._self, this._then);

  final MuseShellResult _self;
  final $Res Function(MuseShellResult) _then;

/// Create a copy of MuseShellResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? output = null,}) {
  return _then(MuseShellResult(
output: null == output ? _self.output : output // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseShellResult implements MuseShellResult {
  const _MuseShellResult({required this.output});
  factory _MuseShellResult.fromJson(Map<String, dynamic> json) => _$MuseShellResultFromJson(json);

@override final  String output;

/// Create a copy of MuseShellResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseShellResultCopyWith<_MuseShellResult> get copyWith => __$MuseShellResultCopyWithImpl<_MuseShellResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseShellResult&&(identical(other.output, output) || other.output == output));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,output);
}

@override
String toString() {
    return 'MuseShellResult(output: $output)';
}


}

/// @nodoc
abstract mixin class _$MuseShellResultCopyWith<$Res> implements $MuseShellResultCopyWith<$Res> {
  factory _$MuseShellResultCopyWith(_MuseShellResult value, $Res Function(_MuseShellResult) _then) = __$MuseShellResultCopyWithImpl;
@override @useResult
$Res call({
 String output
});




}
/// @nodoc
class __$MuseShellResultCopyWithImpl<$Res>
    implements _$MuseShellResultCopyWith<$Res> {
  __$MuseShellResultCopyWithImpl(this._self, this._then);

  final _MuseShellResult _self;
  final $Res Function(_MuseShellResult) _then;

/// Create a copy of MuseShellResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? output = null,}) {
  return _then(_MuseShellResult(
output: null == output ? _self.output : output // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseToolDisplayLabel {

 String get active; String get done; String get neutral;
/// Create a copy of MuseToolDisplayLabel
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseToolDisplayLabelCopyWith<MuseToolDisplayLabel> get copyWith => _$MuseToolDisplayLabelCopyWithImpl<MuseToolDisplayLabel>(this as MuseToolDisplayLabel, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseToolDisplayLabel;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseToolDisplayLabel&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.done, _this.done) || other.done == _this.done)&&(identical(other.neutral, _this.neutral) || other.neutral == _this.neutral));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseToolDisplayLabel;
  return Object.hash(runtimeType,_this.active,_this.done,_this.neutral);
}

@override
String toString() {
  final _this = this as MuseToolDisplayLabel;
  return 'MuseToolDisplayLabel(active: ${_this.active}, done: ${_this.done}, neutral: ${_this.neutral})';
}


}

/// @nodoc
abstract mixin class $MuseToolDisplayLabelCopyWith<$Res>  {
  factory $MuseToolDisplayLabelCopyWith(MuseToolDisplayLabel value, $Res Function(MuseToolDisplayLabel) _then) = _$MuseToolDisplayLabelCopyWithImpl;
@useResult
$Res call({
 String active, String done, String neutral
});




}
/// @nodoc
class _$MuseToolDisplayLabelCopyWithImpl<$Res>
    implements $MuseToolDisplayLabelCopyWith<$Res> {
  _$MuseToolDisplayLabelCopyWithImpl(this._self, this._then);

  final MuseToolDisplayLabel _self;
  final $Res Function(MuseToolDisplayLabel) _then;

/// Create a copy of MuseToolDisplayLabel
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? active = null,Object? done = null,Object? neutral = null,}) {
  return _then(MuseToolDisplayLabel(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as String,done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as String,neutral: null == neutral ? _self.neutral : neutral // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseToolDisplayLabel implements MuseToolDisplayLabel {
  const _MuseToolDisplayLabel({required this.active, required this.done, required this.neutral});
  factory _MuseToolDisplayLabel.fromJson(Map<String, dynamic> json) => _$MuseToolDisplayLabelFromJson(json);

@override final  String active;
@override final  String done;
@override final  String neutral;

/// Create a copy of MuseToolDisplayLabel
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseToolDisplayLabelCopyWith<_MuseToolDisplayLabel> get copyWith => __$MuseToolDisplayLabelCopyWithImpl<_MuseToolDisplayLabel>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseToolDisplayLabel&&(identical(other.active, active) || other.active == active)&&(identical(other.done, done) || other.done == done)&&(identical(other.neutral, neutral) || other.neutral == neutral));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,active,done,neutral);
}

@override
String toString() {
    return 'MuseToolDisplayLabel(active: $active, done: $done, neutral: $neutral)';
}


}

/// @nodoc
abstract mixin class _$MuseToolDisplayLabelCopyWith<$Res> implements $MuseToolDisplayLabelCopyWith<$Res> {
  factory _$MuseToolDisplayLabelCopyWith(_MuseToolDisplayLabel value, $Res Function(_MuseToolDisplayLabel) _then) = __$MuseToolDisplayLabelCopyWithImpl;
@override @useResult
$Res call({
 String active, String done, String neutral
});




}
/// @nodoc
class __$MuseToolDisplayLabelCopyWithImpl<$Res>
    implements _$MuseToolDisplayLabelCopyWith<$Res> {
  __$MuseToolDisplayLabelCopyWithImpl(this._self, this._then);

  final _MuseToolDisplayLabel _self;
  final $Res Function(_MuseToolDisplayLabel) _then;

/// Create a copy of MuseToolDisplayLabel
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? active = null,Object? done = null,Object? neutral = null,}) {
  return _then(_MuseToolDisplayLabel(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as String,done: null == done ? _self.done : done // ignore: cast_nullable_to_non_nullable
as String,neutral: null == neutral ? _self.neutral : neutral // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseItem {

 String get itemId;@JsonKey(unknownEnumValue: MuseItemKind.unknown) MuseItemKind get kind;@JsonKey(unknownEnumValue: MuseItemStatus.unknown) MuseItemStatus get status; String? get turnId;/// `userMessage` prompt or `agentMessage` reply.
 String? get text;/// `reasoning` summary parts.
 List<String>? get summary;/// `toolCall` fields.
 String? get tool; String? get args; String? get callId; String? get visibleOutput; String? get failureReason; MuseToolDisplayLabel? get displayLabel;/// `compaction` fields, set on the terminal item: [reason] says why it
/// was a no-op or failed (`"no_compactable_history"`).
@JsonKey(unknownEnumValue: MuseCompactionOutcome.unknown) MuseCompactionOutcome? get outcome; String? get reason;
/// Create a copy of MuseItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseItemCopyWith<MuseItem> get copyWith => _$MuseItemCopyWithImpl<MuseItem>(this as MuseItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseItem&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.turnId, _this.turnId) || other.turnId == _this.turnId)&&(identical(other.text, _this.text) || other.text == _this.text)&&const DeepCollectionEquality().equals(other.summary, _this.summary)&&(identical(other.tool, _this.tool) || other.tool == _this.tool)&&(identical(other.args, _this.args) || other.args == _this.args)&&(identical(other.callId, _this.callId) || other.callId == _this.callId)&&(identical(other.visibleOutput, _this.visibleOutput) || other.visibleOutput == _this.visibleOutput)&&(identical(other.failureReason, _this.failureReason) || other.failureReason == _this.failureReason)&&(identical(other.displayLabel, _this.displayLabel) || other.displayLabel == _this.displayLabel)&&(identical(other.outcome, _this.outcome) || other.outcome == _this.outcome)&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseItem;
  return Object.hash(runtimeType,_this.itemId,_this.kind,_this.status,_this.turnId,_this.text,const DeepCollectionEquality().hash(_this.summary),_this.tool,_this.args,_this.callId,_this.visibleOutput,_this.failureReason,_this.displayLabel,_this.outcome,_this.reason);
}

@override
String toString() {
  final _this = this as MuseItem;
  return 'MuseItem(itemId: ${_this.itemId}, kind: ${_this.kind}, status: ${_this.status}, turnId: ${_this.turnId}, text: ${_this.text}, summary: ${_this.summary}, tool: ${_this.tool}, args: ${_this.args}, callId: ${_this.callId}, visibleOutput: ${_this.visibleOutput}, failureReason: ${_this.failureReason}, displayLabel: ${_this.displayLabel}, outcome: ${_this.outcome}, reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $MuseItemCopyWith<$Res>  {
  factory $MuseItemCopyWith(MuseItem value, $Res Function(MuseItem) _then) = _$MuseItemCopyWithImpl;
@useResult
$Res call({
 String itemId,@JsonKey(unknownEnumValue: MuseItemKind.unknown) MuseItemKind kind,@JsonKey(unknownEnumValue: MuseItemStatus.unknown) MuseItemStatus status, String? turnId, String? text, List<String>? summary, String? tool, String? args, String? callId, String? visibleOutput, String? failureReason, MuseToolDisplayLabel? displayLabel,@JsonKey(unknownEnumValue: MuseCompactionOutcome.unknown) MuseCompactionOutcome? outcome, String? reason
});


$MuseToolDisplayLabelCopyWith<$Res>? get displayLabel;

}
/// @nodoc
class _$MuseItemCopyWithImpl<$Res>
    implements $MuseItemCopyWith<$Res> {
  _$MuseItemCopyWithImpl(this._self, this._then);

  final MuseItem _self;
  final $Res Function(MuseItem) _then;

/// Create a copy of MuseItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? itemId = null,Object? kind = null,Object? status = null,Object? turnId = freezed,Object? text = freezed,Object? summary = freezed,Object? tool = freezed,Object? args = freezed,Object? callId = freezed,Object? visibleOutput = freezed,Object? failureReason = freezed,Object? displayLabel = freezed,Object? outcome = freezed,Object? reason = freezed,}) {
  return _then(MuseItem(
itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as MuseItemKind,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MuseItemStatus,turnId: freezed == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as List<String>?,tool: freezed == tool ? _self.tool : tool // ignore: cast_nullable_to_non_nullable
as String?,args: freezed == args ? _self.args : args // ignore: cast_nullable_to_non_nullable
as String?,callId: freezed == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String?,visibleOutput: freezed == visibleOutput ? _self.visibleOutput : visibleOutput // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,displayLabel: freezed == displayLabel ? _self.displayLabel : displayLabel // ignore: cast_nullable_to_non_nullable
as MuseToolDisplayLabel?,outcome: freezed == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MuseCompactionOutcome?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}
/// Create a copy of MuseItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseToolDisplayLabelCopyWith<$Res>? get displayLabel {
    if (_self.displayLabel == null) {
    return null;
  }

  return $MuseToolDisplayLabelCopyWith<$Res>(_self.displayLabel!, (value) {
    return _then(_self.copyWith(displayLabel: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseItem implements MuseItem {
  const _MuseItem({required this.itemId, @JsonKey(unknownEnumValue: MuseItemKind.unknown) required this.kind, @JsonKey(unknownEnumValue: MuseItemStatus.unknown) required this.status, required this.turnId, required this.text, required  List<String>? summary, required this.tool, required this.args, required this.callId, required this.visibleOutput, required this.failureReason, required this.displayLabel, @JsonKey(unknownEnumValue: MuseCompactionOutcome.unknown) required this.outcome, required this.reason}): _summary = summary;
  factory _MuseItem.fromJson(Map<String, dynamic> json) => _$MuseItemFromJson(json);

@override final  String itemId;
@override@JsonKey(unknownEnumValue: MuseItemKind.unknown) final  MuseItemKind kind;
@override@JsonKey(unknownEnumValue: MuseItemStatus.unknown) final  MuseItemStatus status;
@override final  String? turnId;
/// `userMessage` prompt or `agentMessage` reply.
@override final  String? text;
/// `reasoning` summary parts.
 final  List<String>? _summary;
/// `reasoning` summary parts.
@override List<String>? get summary {
  final value = _summary;
  if (value == null) return null;
  if (_summary is EqualUnmodifiableListView) return _summary;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

/// `toolCall` fields.
@override final  String? tool;
@override final  String? args;
@override final  String? callId;
@override final  String? visibleOutput;
@override final  String? failureReason;
@override final  MuseToolDisplayLabel? displayLabel;
/// `compaction` fields, set on the terminal item: [reason] says why it
/// was a no-op or failed (`"no_compactable_history"`).
@override@JsonKey(unknownEnumValue: MuseCompactionOutcome.unknown) final  MuseCompactionOutcome? outcome;
@override final  String? reason;

/// Create a copy of MuseItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseItemCopyWith<_MuseItem> get copyWith => __$MuseItemCopyWithImpl<_MuseItem>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseItem&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.status, status) || other.status == status)&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.text, text) || other.text == text)&&const DeepCollectionEquality().equals(other.summary, _summary)&&(identical(other.tool, tool) || other.tool == tool)&&(identical(other.args, args) || other.args == args)&&(identical(other.callId, callId) || other.callId == callId)&&(identical(other.visibleOutput, visibleOutput) || other.visibleOutput == visibleOutput)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&(identical(other.displayLabel, displayLabel) || other.displayLabel == displayLabel)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,itemId,kind,status,turnId,text,const DeepCollectionEquality().hash(_summary),tool,args,callId,visibleOutput,failureReason,displayLabel,outcome,reason);
}

@override
String toString() {
    return 'MuseItem(itemId: $itemId, kind: $kind, status: $status, turnId: $turnId, text: $text, summary: $summary, tool: $tool, args: $args, callId: $callId, visibleOutput: $visibleOutput, failureReason: $failureReason, displayLabel: $displayLabel, outcome: $outcome, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$MuseItemCopyWith<$Res> implements $MuseItemCopyWith<$Res> {
  factory _$MuseItemCopyWith(_MuseItem value, $Res Function(_MuseItem) _then) = __$MuseItemCopyWithImpl;
@override @useResult
$Res call({
 String itemId,@JsonKey(unknownEnumValue: MuseItemKind.unknown) MuseItemKind kind,@JsonKey(unknownEnumValue: MuseItemStatus.unknown) MuseItemStatus status, String? turnId, String? text, List<String>? summary, String? tool, String? args, String? callId, String? visibleOutput, String? failureReason, MuseToolDisplayLabel? displayLabel,@JsonKey(unknownEnumValue: MuseCompactionOutcome.unknown) MuseCompactionOutcome? outcome, String? reason
});


@override $MuseToolDisplayLabelCopyWith<$Res>? get displayLabel;

}
/// @nodoc
class __$MuseItemCopyWithImpl<$Res>
    implements _$MuseItemCopyWith<$Res> {
  __$MuseItemCopyWithImpl(this._self, this._then);

  final _MuseItem _self;
  final $Res Function(_MuseItem) _then;

/// Create a copy of MuseItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? itemId = null,Object? kind = null,Object? status = null,Object? turnId = freezed,Object? text = freezed,Object? summary = freezed,Object? tool = freezed,Object? args = freezed,Object? callId = freezed,Object? visibleOutput = freezed,Object? failureReason = freezed,Object? displayLabel = freezed,Object? outcome = freezed,Object? reason = freezed,}) {
  return _then(_MuseItem(
itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as MuseItemKind,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MuseItemStatus,turnId: freezed == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String?,text: freezed == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String?,summary: freezed == summary ? _self._summary : summary // ignore: cast_nullable_to_non_nullable
as List<String>?,tool: freezed == tool ? _self.tool : tool // ignore: cast_nullable_to_non_nullable
as String?,args: freezed == args ? _self.args : args // ignore: cast_nullable_to_non_nullable
as String?,callId: freezed == callId ? _self.callId : callId // ignore: cast_nullable_to_non_nullable
as String?,visibleOutput: freezed == visibleOutput ? _self.visibleOutput : visibleOutput // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,displayLabel: freezed == displayLabel ? _self.displayLabel : displayLabel // ignore: cast_nullable_to_non_nullable
as MuseToolDisplayLabel?,outcome: freezed == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as MuseCompactionOutcome?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

/// Create a copy of MuseItem
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseToolDisplayLabelCopyWith<$Res>? get displayLabel {
    if (_self.displayLabel == null) {
    return null;
  }

  return $MuseToolDisplayLabelCopyWith<$Res>(_self.displayLabel!, (value) {
    return _then(_self.copyWith(displayLabel: value));
  });
}
}


/// @nodoc
mixin _$MuseSessionHistory {

@JsonKey(unknownEnumValue: MuseHistoryMode.unknown) MuseHistoryMode get mode; List<MuseItem>? get items;
/// Create a copy of MuseSessionHistory
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionHistoryCopyWith<MuseSessionHistory> get copyWith => _$MuseSessionHistoryCopyWithImpl<MuseSessionHistory>(this as MuseSessionHistory, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionHistory;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionHistory&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionHistory;
  return Object.hash(runtimeType,_this.mode,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as MuseSessionHistory;
  return 'MuseSessionHistory(mode: ${_this.mode}, items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $MuseSessionHistoryCopyWith<$Res>  {
  factory $MuseSessionHistoryCopyWith(MuseSessionHistory value, $Res Function(MuseSessionHistory) _then) = _$MuseSessionHistoryCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: MuseHistoryMode.unknown) MuseHistoryMode mode, List<MuseItem>? items
});




}
/// @nodoc
class _$MuseSessionHistoryCopyWithImpl<$Res>
    implements $MuseSessionHistoryCopyWith<$Res> {
  _$MuseSessionHistoryCopyWithImpl(this._self, this._then);

  final MuseSessionHistory _self;
  final $Res Function(MuseSessionHistory) _then;

/// Create a copy of MuseSessionHistory
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? mode = null,Object? items = freezed,}) {
  return _then(MuseSessionHistory(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as MuseHistoryMode,items: freezed == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<MuseItem>?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionHistory implements MuseSessionHistory {
  const _MuseSessionHistory({@JsonKey(unknownEnumValue: MuseHistoryMode.unknown) required this.mode, required  List<MuseItem>? items}): _items = items;
  factory _MuseSessionHistory.fromJson(Map<String, dynamic> json) => _$MuseSessionHistoryFromJson(json);

@override@JsonKey(unknownEnumValue: MuseHistoryMode.unknown) final  MuseHistoryMode mode;
 final  List<MuseItem>? _items;
@override List<MuseItem>? get items {
  final value = _items;
  if (value == null) return null;
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of MuseSessionHistory
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionHistoryCopyWith<_MuseSessionHistory> get copyWith => __$MuseSessionHistoryCopyWithImpl<_MuseSessionHistory>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionHistory&&(identical(other.mode, mode) || other.mode == mode)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,mode,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'MuseSessionHistory(mode: $mode, items: $items)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionHistoryCopyWith<$Res> implements $MuseSessionHistoryCopyWith<$Res> {
  factory _$MuseSessionHistoryCopyWith(_MuseSessionHistory value, $Res Function(_MuseSessionHistory) _then) = __$MuseSessionHistoryCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: MuseHistoryMode.unknown) MuseHistoryMode mode, List<MuseItem>? items
});




}
/// @nodoc
class __$MuseSessionHistoryCopyWithImpl<$Res>
    implements _$MuseSessionHistoryCopyWith<$Res> {
  __$MuseSessionHistoryCopyWithImpl(this._self, this._then);

  final _MuseSessionHistory _self;
  final $Res Function(_MuseSessionHistory) _then;

/// Create a copy of MuseSessionHistory
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? mode = null,Object? items = freezed,}) {
  return _then(_MuseSessionHistory(
mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as MuseHistoryMode,items: freezed == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<MuseItem>?,
  ));
}


}


/// @nodoc
mixin _$MuseSessionResumeResult {

 MuseSession get session; MuseSessionHistory get history; List<String> get admittedSessionMcpServers;
/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionResumeResultCopyWith<MuseSessionResumeResult> get copyWith => _$MuseSessionResumeResultCopyWithImpl<MuseSessionResumeResult>(this as MuseSessionResumeResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionResumeResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionResumeResult&&(identical(other.session, _this.session) || other.session == _this.session)&&(identical(other.history, _this.history) || other.history == _this.history)&&const DeepCollectionEquality().equals(other.admittedSessionMcpServers, _this.admittedSessionMcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionResumeResult;
  return Object.hash(runtimeType,_this.session,_this.history,const DeepCollectionEquality().hash(_this.admittedSessionMcpServers));
}

@override
String toString() {
  final _this = this as MuseSessionResumeResult;
  return 'MuseSessionResumeResult(session: ${_this.session}, history: ${_this.history}, admittedSessionMcpServers: ${_this.admittedSessionMcpServers})';
}


}

/// @nodoc
abstract mixin class $MuseSessionResumeResultCopyWith<$Res>  {
  factory $MuseSessionResumeResultCopyWith(MuseSessionResumeResult value, $Res Function(MuseSessionResumeResult) _then) = _$MuseSessionResumeResultCopyWithImpl;
@useResult
$Res call({
 MuseSession session, MuseSessionHistory history, List<String> admittedSessionMcpServers
});


$MuseSessionCopyWith<$Res> get session;$MuseSessionHistoryCopyWith<$Res> get history;

}
/// @nodoc
class _$MuseSessionResumeResultCopyWithImpl<$Res>
    implements $MuseSessionResumeResultCopyWith<$Res> {
  _$MuseSessionResumeResultCopyWithImpl(this._self, this._then);

  final MuseSessionResumeResult _self;
  final $Res Function(MuseSessionResumeResult) _then;

/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? session = null,Object? history = null,Object? admittedSessionMcpServers = null,}) {
  return _then(MuseSessionResumeResult(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as MuseSession,history: null == history ? _self.history : history // ignore: cast_nullable_to_non_nullable
as MuseSessionHistory,admittedSessionMcpServers: null == admittedSessionMcpServers ? _self.admittedSessionMcpServers : admittedSessionMcpServers // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionCopyWith<$Res> get session {
  
  return $MuseSessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionHistoryCopyWith<$Res> get history {
  
  return $MuseSessionHistoryCopyWith<$Res>(_self.history, (value) {
    return _then(_self.copyWith(history: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionResumeResult implements MuseSessionResumeResult {
  const _MuseSessionResumeResult({required this.session, required this.history,  List<String> admittedSessionMcpServers = const <String>[]}): _admittedSessionMcpServers = admittedSessionMcpServers;
  factory _MuseSessionResumeResult.fromJson(Map<String, dynamic> json) => _$MuseSessionResumeResultFromJson(json);

@override final  MuseSession session;
@override final  MuseSessionHistory history;
 final  List<String> _admittedSessionMcpServers;
@override@JsonKey() List<String> get admittedSessionMcpServers {
  if (_admittedSessionMcpServers is EqualUnmodifiableListView) return _admittedSessionMcpServers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_admittedSessionMcpServers);
}


/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionResumeResultCopyWith<_MuseSessionResumeResult> get copyWith => __$MuseSessionResumeResultCopyWithImpl<_MuseSessionResumeResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionResumeResult&&(identical(other.session, session) || other.session == session)&&(identical(other.history, history) || other.history == history)&&const DeepCollectionEquality().equals(other.admittedSessionMcpServers, _admittedSessionMcpServers));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,session,history,const DeepCollectionEquality().hash(_admittedSessionMcpServers));
}

@override
String toString() {
    return 'MuseSessionResumeResult(session: $session, history: $history, admittedSessionMcpServers: $admittedSessionMcpServers)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionResumeResultCopyWith<$Res> implements $MuseSessionResumeResultCopyWith<$Res> {
  factory _$MuseSessionResumeResultCopyWith(_MuseSessionResumeResult value, $Res Function(_MuseSessionResumeResult) _then) = __$MuseSessionResumeResultCopyWithImpl;
@override @useResult
$Res call({
 MuseSession session, MuseSessionHistory history, List<String> admittedSessionMcpServers
});


@override $MuseSessionCopyWith<$Res> get session;@override $MuseSessionHistoryCopyWith<$Res> get history;

}
/// @nodoc
class __$MuseSessionResumeResultCopyWithImpl<$Res>
    implements _$MuseSessionResumeResultCopyWith<$Res> {
  __$MuseSessionResumeResultCopyWithImpl(this._self, this._then);

  final _MuseSessionResumeResult _self;
  final $Res Function(_MuseSessionResumeResult) _then;

/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? session = null,Object? history = null,Object? admittedSessionMcpServers = null,}) {
  return _then(_MuseSessionResumeResult(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as MuseSession,history: null == history ? _self.history : history // ignore: cast_nullable_to_non_nullable
as MuseSessionHistory,admittedSessionMcpServers: null == admittedSessionMcpServers ? _self._admittedSessionMcpServers : admittedSessionMcpServers // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionCopyWith<$Res> get session {
  
  return $MuseSessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of MuseSessionResumeResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionHistoryCopyWith<$Res> get history {
  
  return $MuseSessionHistoryCopyWith<$Res>(_self.history, (value) {
    return _then(_self.copyWith(history: value));
  });
}
}


/// @nodoc
mixin _$MuseSessionReadResult {

 MuseSession get session; MuseSessionHistory get history;
/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionReadResultCopyWith<MuseSessionReadResult> get copyWith => _$MuseSessionReadResultCopyWithImpl<MuseSessionReadResult>(this as MuseSessionReadResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionReadResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionReadResult&&(identical(other.session, _this.session) || other.session == _this.session)&&(identical(other.history, _this.history) || other.history == _this.history));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionReadResult;
  return Object.hash(runtimeType,_this.session,_this.history);
}

@override
String toString() {
  final _this = this as MuseSessionReadResult;
  return 'MuseSessionReadResult(session: ${_this.session}, history: ${_this.history})';
}


}

/// @nodoc
abstract mixin class $MuseSessionReadResultCopyWith<$Res>  {
  factory $MuseSessionReadResultCopyWith(MuseSessionReadResult value, $Res Function(MuseSessionReadResult) _then) = _$MuseSessionReadResultCopyWithImpl;
@useResult
$Res call({
 MuseSession session, MuseSessionHistory history
});


$MuseSessionCopyWith<$Res> get session;$MuseSessionHistoryCopyWith<$Res> get history;

}
/// @nodoc
class _$MuseSessionReadResultCopyWithImpl<$Res>
    implements $MuseSessionReadResultCopyWith<$Res> {
  _$MuseSessionReadResultCopyWithImpl(this._self, this._then);

  final MuseSessionReadResult _self;
  final $Res Function(MuseSessionReadResult) _then;

/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? session = null,Object? history = null,}) {
  return _then(MuseSessionReadResult(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as MuseSession,history: null == history ? _self.history : history // ignore: cast_nullable_to_non_nullable
as MuseSessionHistory,
  ));
}
/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionCopyWith<$Res> get session {
  
  return $MuseSessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionHistoryCopyWith<$Res> get history {
  
  return $MuseSessionHistoryCopyWith<$Res>(_self.history, (value) {
    return _then(_self.copyWith(history: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionReadResult implements MuseSessionReadResult {
  const _MuseSessionReadResult({required this.session, required this.history});
  factory _MuseSessionReadResult.fromJson(Map<String, dynamic> json) => _$MuseSessionReadResultFromJson(json);

@override final  MuseSession session;
@override final  MuseSessionHistory history;

/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionReadResultCopyWith<_MuseSessionReadResult> get copyWith => __$MuseSessionReadResultCopyWithImpl<_MuseSessionReadResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionReadResult&&(identical(other.session, session) || other.session == session)&&(identical(other.history, history) || other.history == history));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,session,history);
}

@override
String toString() {
    return 'MuseSessionReadResult(session: $session, history: $history)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionReadResultCopyWith<$Res> implements $MuseSessionReadResultCopyWith<$Res> {
  factory _$MuseSessionReadResultCopyWith(_MuseSessionReadResult value, $Res Function(_MuseSessionReadResult) _then) = __$MuseSessionReadResultCopyWithImpl;
@override @useResult
$Res call({
 MuseSession session, MuseSessionHistory history
});


@override $MuseSessionCopyWith<$Res> get session;@override $MuseSessionHistoryCopyWith<$Res> get history;

}
/// @nodoc
class __$MuseSessionReadResultCopyWithImpl<$Res>
    implements _$MuseSessionReadResultCopyWith<$Res> {
  __$MuseSessionReadResultCopyWithImpl(this._self, this._then);

  final _MuseSessionReadResult _self;
  final $Res Function(_MuseSessionReadResult) _then;

/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? session = null,Object? history = null,}) {
  return _then(_MuseSessionReadResult(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as MuseSession,history: null == history ? _self.history : history // ignore: cast_nullable_to_non_nullable
as MuseSessionHistory,
  ));
}

/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionCopyWith<$Res> get session {
  
  return $MuseSessionCopyWith<$Res>(_self.session, (value) {
    return _then(_self.copyWith(session: value));
  });
}/// Create a copy of MuseSessionReadResult
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseSessionHistoryCopyWith<$Res> get history {
  
  return $MuseSessionHistoryCopyWith<$Res>(_self.history, (value) {
    return _then(_self.copyWith(history: value));
  });
}
}


/// @nodoc
mixin _$MuseSessionListResult {

 List<MuseSession> get sessions; String? get nextCursor;
/// Create a copy of MuseSessionListResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionListResultCopyWith<MuseSessionListResult> get copyWith => _$MuseSessionListResultCopyWithImpl<MuseSessionListResult>(this as MuseSessionListResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionListResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionListResult&&const DeepCollectionEquality().equals(other.sessions, _this.sessions)&&(identical(other.nextCursor, _this.nextCursor) || other.nextCursor == _this.nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionListResult;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.sessions),_this.nextCursor);
}

@override
String toString() {
  final _this = this as MuseSessionListResult;
  return 'MuseSessionListResult(sessions: ${_this.sessions}, nextCursor: ${_this.nextCursor})';
}


}

/// @nodoc
abstract mixin class $MuseSessionListResultCopyWith<$Res>  {
  factory $MuseSessionListResultCopyWith(MuseSessionListResult value, $Res Function(MuseSessionListResult) _then) = _$MuseSessionListResultCopyWithImpl;
@useResult
$Res call({
 List<MuseSession> sessions, String? nextCursor
});




}
/// @nodoc
class _$MuseSessionListResultCopyWithImpl<$Res>
    implements $MuseSessionListResultCopyWith<$Res> {
  _$MuseSessionListResultCopyWithImpl(this._self, this._then);

  final MuseSessionListResult _self;
  final $Res Function(MuseSessionListResult) _then;

/// Create a copy of MuseSessionListResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessions = null,Object? nextCursor = freezed,}) {
  return _then(MuseSessionListResult(
sessions: null == sessions ? _self.sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<MuseSession>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionListResult implements MuseSessionListResult {
  const _MuseSessionListResult({required  List<MuseSession> sessions, required this.nextCursor}): _sessions = sessions;
  factory _MuseSessionListResult.fromJson(Map<String, dynamic> json) => _$MuseSessionListResultFromJson(json);

 final  List<MuseSession> _sessions;
@override List<MuseSession> get sessions {
  if (_sessions is EqualUnmodifiableListView) return _sessions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_sessions);
}

@override final  String? nextCursor;

/// Create a copy of MuseSessionListResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionListResultCopyWith<_MuseSessionListResult> get copyWith => __$MuseSessionListResultCopyWithImpl<_MuseSessionListResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionListResult&&const DeepCollectionEquality().equals(other.sessions, _sessions)&&(identical(other.nextCursor, nextCursor) || other.nextCursor == nextCursor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_sessions),nextCursor);
}

@override
String toString() {
    return 'MuseSessionListResult(sessions: $sessions, nextCursor: $nextCursor)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionListResultCopyWith<$Res> implements $MuseSessionListResultCopyWith<$Res> {
  factory _$MuseSessionListResultCopyWith(_MuseSessionListResult value, $Res Function(_MuseSessionListResult) _then) = __$MuseSessionListResultCopyWithImpl;
@override @useResult
$Res call({
 List<MuseSession> sessions, String? nextCursor
});




}
/// @nodoc
class __$MuseSessionListResultCopyWithImpl<$Res>
    implements _$MuseSessionListResultCopyWith<$Res> {
  __$MuseSessionListResultCopyWithImpl(this._self, this._then);

  final _MuseSessionListResult _self;
  final $Res Function(_MuseSessionListResult) _then;

/// Create a copy of MuseSessionListResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessions = null,Object? nextCursor = freezed,}) {
  return _then(_MuseSessionListResult(
sessions: null == sessions ? _self._sessions : sessions // ignore: cast_nullable_to_non_nullable
as List<MuseSession>,nextCursor: freezed == nextCursor ? _self.nextCursor : nextCursor // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MuseTurnStartResult {

 String get turnId;
/// Create a copy of MuseTurnStartResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseTurnStartResultCopyWith<MuseTurnStartResult> get copyWith => _$MuseTurnStartResultCopyWithImpl<MuseTurnStartResult>(this as MuseTurnStartResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseTurnStartResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseTurnStartResult&&(identical(other.turnId, _this.turnId) || other.turnId == _this.turnId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseTurnStartResult;
  return Object.hash(runtimeType,_this.turnId);
}

@override
String toString() {
  final _this = this as MuseTurnStartResult;
  return 'MuseTurnStartResult(turnId: ${_this.turnId})';
}


}

/// @nodoc
abstract mixin class $MuseTurnStartResultCopyWith<$Res>  {
  factory $MuseTurnStartResultCopyWith(MuseTurnStartResult value, $Res Function(MuseTurnStartResult) _then) = _$MuseTurnStartResultCopyWithImpl;
@useResult
$Res call({
 String turnId
});




}
/// @nodoc
class _$MuseTurnStartResultCopyWithImpl<$Res>
    implements $MuseTurnStartResultCopyWith<$Res> {
  _$MuseTurnStartResultCopyWithImpl(this._self, this._then);

  final MuseTurnStartResult _self;
  final $Res Function(MuseTurnStartResult) _then;

/// Create a copy of MuseTurnStartResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? turnId = null,}) {
  return _then(MuseTurnStartResult(
turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseTurnStartResult implements MuseTurnStartResult {
  const _MuseTurnStartResult({required this.turnId});
  factory _MuseTurnStartResult.fromJson(Map<String, dynamic> json) => _$MuseTurnStartResultFromJson(json);

@override final  String turnId;

/// Create a copy of MuseTurnStartResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseTurnStartResultCopyWith<_MuseTurnStartResult> get copyWith => __$MuseTurnStartResultCopyWithImpl<_MuseTurnStartResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseTurnStartResult&&(identical(other.turnId, turnId) || other.turnId == turnId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,turnId);
}

@override
String toString() {
    return 'MuseTurnStartResult(turnId: $turnId)';
}


}

/// @nodoc
abstract mixin class _$MuseTurnStartResultCopyWith<$Res> implements $MuseTurnStartResultCopyWith<$Res> {
  factory _$MuseTurnStartResultCopyWith(_MuseTurnStartResult value, $Res Function(_MuseTurnStartResult) _then) = __$MuseTurnStartResultCopyWithImpl;
@override @useResult
$Res call({
 String turnId
});




}
/// @nodoc
class __$MuseTurnStartResultCopyWithImpl<$Res>
    implements _$MuseTurnStartResultCopyWith<$Res> {
  __$MuseTurnStartResultCopyWithImpl(this._self, this._then);

  final _MuseTurnStartResult _self;
  final $Res Function(_MuseTurnStartResult) _then;

/// Create a copy of MuseTurnStartResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? turnId = null,}) {
  return _then(_MuseTurnStartResult(
turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseSessionCompactResult {

@JsonKey(unknownEnumValue: MuseCompactStatus.unknown) MuseCompactStatus get status;/// Why a `noop` did nothing (`"no_compactable_history"`).
 String? get reason;
/// Create a copy of MuseSessionCompactResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionCompactResultCopyWith<MuseSessionCompactResult> get copyWith => _$MuseSessionCompactResultCopyWithImpl<MuseSessionCompactResult>(this as MuseSessionCompactResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionCompactResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionCompactResult&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.reason, _this.reason) || other.reason == _this.reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionCompactResult;
  return Object.hash(runtimeType,_this.status,_this.reason);
}

@override
String toString() {
  final _this = this as MuseSessionCompactResult;
  return 'MuseSessionCompactResult(status: ${_this.status}, reason: ${_this.reason})';
}


}

/// @nodoc
abstract mixin class $MuseSessionCompactResultCopyWith<$Res>  {
  factory $MuseSessionCompactResultCopyWith(MuseSessionCompactResult value, $Res Function(MuseSessionCompactResult) _then) = _$MuseSessionCompactResultCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: MuseCompactStatus.unknown) MuseCompactStatus status, String? reason
});




}
/// @nodoc
class _$MuseSessionCompactResultCopyWithImpl<$Res>
    implements $MuseSessionCompactResultCopyWith<$Res> {
  _$MuseSessionCompactResultCopyWithImpl(this._self, this._then);

  final MuseSessionCompactResult _self;
  final $Res Function(MuseSessionCompactResult) _then;

/// Create a copy of MuseSessionCompactResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? reason = freezed,}) {
  return _then(MuseSessionCompactResult(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MuseCompactStatus,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionCompactResult implements MuseSessionCompactResult {
  const _MuseSessionCompactResult({@JsonKey(unknownEnumValue: MuseCompactStatus.unknown) required this.status, required this.reason});
  factory _MuseSessionCompactResult.fromJson(Map<String, dynamic> json) => _$MuseSessionCompactResultFromJson(json);

@override@JsonKey(unknownEnumValue: MuseCompactStatus.unknown) final  MuseCompactStatus status;
/// Why a `noop` did nothing (`"no_compactable_history"`).
@override final  String? reason;

/// Create a copy of MuseSessionCompactResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionCompactResultCopyWith<_MuseSessionCompactResult> get copyWith => __$MuseSessionCompactResultCopyWithImpl<_MuseSessionCompactResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionCompactResult&&(identical(other.status, status) || other.status == status)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,status,reason);
}

@override
String toString() {
    return 'MuseSessionCompactResult(status: $status, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionCompactResultCopyWith<$Res> implements $MuseSessionCompactResultCopyWith<$Res> {
  factory _$MuseSessionCompactResultCopyWith(_MuseSessionCompactResult value, $Res Function(_MuseSessionCompactResult) _then) = __$MuseSessionCompactResultCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: MuseCompactStatus.unknown) MuseCompactStatus status, String? reason
});




}
/// @nodoc
class __$MuseSessionCompactResultCopyWithImpl<$Res>
    implements _$MuseSessionCompactResultCopyWith<$Res> {
  __$MuseSessionCompactResultCopyWithImpl(this._self, this._then);

  final _MuseSessionCompactResult _self;
  final $Res Function(_MuseSessionCompactResult) _then;

/// Create a copy of MuseSessionCompactResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? reason = freezed,}) {
  return _then(_MuseSessionCompactResult(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as MuseCompactStatus,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MuseModelInfo {

 String get modelId; String? get displayLabel; bool get isActive; bool get isDefault;@JsonKey(unknownEnumValue: MuseReasoningEffort.unknown) MuseReasoningEffort? get defaultReasoningEffort;/// The reasoning efforts this model accepts. Muse sends the string
/// `"unknown"` instead of a list when they are unavailable; that reads as
/// none, and the model stays selectable.
@JsonKey(fromJson: _effortVariantsFromJson) List<MuseReasoningEffort> get variants;
/// Create a copy of MuseModelInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseModelInfoCopyWith<MuseModelInfo> get copyWith => _$MuseModelInfoCopyWithImpl<MuseModelInfo>(this as MuseModelInfo, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseModelInfo;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseModelInfo&&(identical(other.modelId, _this.modelId) || other.modelId == _this.modelId)&&(identical(other.displayLabel, _this.displayLabel) || other.displayLabel == _this.displayLabel)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive)&&(identical(other.isDefault, _this.isDefault) || other.isDefault == _this.isDefault)&&(identical(other.defaultReasoningEffort, _this.defaultReasoningEffort) || other.defaultReasoningEffort == _this.defaultReasoningEffort)&&const DeepCollectionEquality().equals(other.variants, _this.variants));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseModelInfo;
  return Object.hash(runtimeType,_this.modelId,_this.displayLabel,_this.isActive,_this.isDefault,_this.defaultReasoningEffort,const DeepCollectionEquality().hash(_this.variants));
}

@override
String toString() {
  final _this = this as MuseModelInfo;
  return 'MuseModelInfo(modelId: ${_this.modelId}, displayLabel: ${_this.displayLabel}, isActive: ${_this.isActive}, isDefault: ${_this.isDefault}, defaultReasoningEffort: ${_this.defaultReasoningEffort}, variants: ${_this.variants})';
}


}

/// @nodoc
abstract mixin class $MuseModelInfoCopyWith<$Res>  {
  factory $MuseModelInfoCopyWith(MuseModelInfo value, $Res Function(MuseModelInfo) _then) = _$MuseModelInfoCopyWithImpl;
@useResult
$Res call({
 String modelId, String? displayLabel, bool isActive, bool isDefault,@JsonKey(unknownEnumValue: MuseReasoningEffort.unknown) MuseReasoningEffort? defaultReasoningEffort,@JsonKey(fromJson: _effortVariantsFromJson) List<MuseReasoningEffort> variants
});




}
/// @nodoc
class _$MuseModelInfoCopyWithImpl<$Res>
    implements $MuseModelInfoCopyWith<$Res> {
  _$MuseModelInfoCopyWithImpl(this._self, this._then);

  final MuseModelInfo _self;
  final $Res Function(MuseModelInfo) _then;

/// Create a copy of MuseModelInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? modelId = null,Object? displayLabel = freezed,Object? isActive = null,Object? isDefault = null,Object? defaultReasoningEffort = freezed,Object? variants = null,}) {
  return _then(MuseModelInfo(
modelId: null == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String,displayLabel: freezed == displayLabel ? _self.displayLabel : displayLabel // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,defaultReasoningEffort: freezed == defaultReasoningEffort ? _self.defaultReasoningEffort : defaultReasoningEffort // ignore: cast_nullable_to_non_nullable
as MuseReasoningEffort?,variants: null == variants ? _self.variants : variants // ignore: cast_nullable_to_non_nullable
as List<MuseReasoningEffort>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseModelInfo implements MuseModelInfo {
  const _MuseModelInfo({required this.modelId, required this.displayLabel, this.isActive = false, this.isDefault = false, @JsonKey(unknownEnumValue: MuseReasoningEffort.unknown) required this.defaultReasoningEffort, @JsonKey(fromJson: _effortVariantsFromJson)  List<MuseReasoningEffort> variants = const <MuseReasoningEffort>[]}): _variants = variants;
  factory _MuseModelInfo.fromJson(Map<String, dynamic> json) => _$MuseModelInfoFromJson(json);

@override final  String modelId;
@override final  String? displayLabel;
@override@JsonKey() final  bool isActive;
@override@JsonKey() final  bool isDefault;
@override@JsonKey(unknownEnumValue: MuseReasoningEffort.unknown) final  MuseReasoningEffort? defaultReasoningEffort;
/// The reasoning efforts this model accepts. Muse sends the string
/// `"unknown"` instead of a list when they are unavailable; that reads as
/// none, and the model stays selectable.
 final  List<MuseReasoningEffort> _variants;
/// The reasoning efforts this model accepts. Muse sends the string
/// `"unknown"` instead of a list when they are unavailable; that reads as
/// none, and the model stays selectable.
@override@JsonKey(fromJson: _effortVariantsFromJson) List<MuseReasoningEffort> get variants {
  if (_variants is EqualUnmodifiableListView) return _variants;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_variants);
}


/// Create a copy of MuseModelInfo
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseModelInfoCopyWith<_MuseModelInfo> get copyWith => __$MuseModelInfoCopyWithImpl<_MuseModelInfo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseModelInfo&&(identical(other.modelId, modelId) || other.modelId == modelId)&&(identical(other.displayLabel, displayLabel) || other.displayLabel == displayLabel)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault)&&(identical(other.defaultReasoningEffort, defaultReasoningEffort) || other.defaultReasoningEffort == defaultReasoningEffort)&&const DeepCollectionEquality().equals(other.variants, _variants));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,modelId,displayLabel,isActive,isDefault,defaultReasoningEffort,const DeepCollectionEquality().hash(_variants));
}

@override
String toString() {
    return 'MuseModelInfo(modelId: $modelId, displayLabel: $displayLabel, isActive: $isActive, isDefault: $isDefault, defaultReasoningEffort: $defaultReasoningEffort, variants: $variants)';
}


}

/// @nodoc
abstract mixin class _$MuseModelInfoCopyWith<$Res> implements $MuseModelInfoCopyWith<$Res> {
  factory _$MuseModelInfoCopyWith(_MuseModelInfo value, $Res Function(_MuseModelInfo) _then) = __$MuseModelInfoCopyWithImpl;
@override @useResult
$Res call({
 String modelId, String? displayLabel, bool isActive, bool isDefault,@JsonKey(unknownEnumValue: MuseReasoningEffort.unknown) MuseReasoningEffort? defaultReasoningEffort,@JsonKey(fromJson: _effortVariantsFromJson) List<MuseReasoningEffort> variants
});




}
/// @nodoc
class __$MuseModelInfoCopyWithImpl<$Res>
    implements _$MuseModelInfoCopyWith<$Res> {
  __$MuseModelInfoCopyWithImpl(this._self, this._then);

  final _MuseModelInfo _self;
  final $Res Function(_MuseModelInfo) _then;

/// Create a copy of MuseModelInfo
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? modelId = null,Object? displayLabel = freezed,Object? isActive = null,Object? isDefault = null,Object? defaultReasoningEffort = freezed,Object? variants = null,}) {
  return _then(_MuseModelInfo(
modelId: null == modelId ? _self.modelId : modelId // ignore: cast_nullable_to_non_nullable
as String,displayLabel: freezed == displayLabel ? _self.displayLabel : displayLabel // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,defaultReasoningEffort: freezed == defaultReasoningEffort ? _self.defaultReasoningEffort : defaultReasoningEffort // ignore: cast_nullable_to_non_nullable
as MuseReasoningEffort?,variants: null == variants ? _self._variants : variants // ignore: cast_nullable_to_non_nullable
as List<MuseReasoningEffort>,
  ));
}


}


/// @nodoc
mixin _$MuseModelListResult {

 List<MuseModelInfo> get models;
/// Create a copy of MuseModelListResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseModelListResultCopyWith<MuseModelListResult> get copyWith => _$MuseModelListResultCopyWithImpl<MuseModelListResult>(this as MuseModelListResult, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseModelListResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseModelListResult&&const DeepCollectionEquality().equals(other.models, _this.models));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseModelListResult;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.models));
}

@override
String toString() {
  final _this = this as MuseModelListResult;
  return 'MuseModelListResult(models: ${_this.models})';
}


}

/// @nodoc
abstract mixin class $MuseModelListResultCopyWith<$Res>  {
  factory $MuseModelListResultCopyWith(MuseModelListResult value, $Res Function(MuseModelListResult) _then) = _$MuseModelListResultCopyWithImpl;
@useResult
$Res call({
 List<MuseModelInfo> models
});




}
/// @nodoc
class _$MuseModelListResultCopyWithImpl<$Res>
    implements $MuseModelListResultCopyWith<$Res> {
  _$MuseModelListResultCopyWithImpl(this._self, this._then);

  final MuseModelListResult _self;
  final $Res Function(MuseModelListResult) _then;

/// Create a copy of MuseModelListResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? models = null,}) {
  return _then(MuseModelListResult(
models: null == models ? _self.models : models // ignore: cast_nullable_to_non_nullable
as List<MuseModelInfo>,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseModelListResult implements MuseModelListResult {
  const _MuseModelListResult({required  List<MuseModelInfo> models}): _models = models;
  factory _MuseModelListResult.fromJson(Map<String, dynamic> json) => _$MuseModelListResultFromJson(json);

 final  List<MuseModelInfo> _models;
@override List<MuseModelInfo> get models {
  if (_models is EqualUnmodifiableListView) return _models;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_models);
}


/// Create a copy of MuseModelListResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseModelListResultCopyWith<_MuseModelListResult> get copyWith => __$MuseModelListResultCopyWithImpl<_MuseModelListResult>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseModelListResult&&const DeepCollectionEquality().equals(other.models, _models));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_models));
}

@override
String toString() {
    return 'MuseModelListResult(models: $models)';
}


}

/// @nodoc
abstract mixin class _$MuseModelListResultCopyWith<$Res> implements $MuseModelListResultCopyWith<$Res> {
  factory _$MuseModelListResultCopyWith(_MuseModelListResult value, $Res Function(_MuseModelListResult) _then) = __$MuseModelListResultCopyWithImpl;
@override @useResult
$Res call({
 List<MuseModelInfo> models
});




}
/// @nodoc
class __$MuseModelListResultCopyWithImpl<$Res>
    implements _$MuseModelListResultCopyWith<$Res> {
  __$MuseModelListResultCopyWithImpl(this._self, this._then);

  final _MuseModelListResult _self;
  final $Res Function(_MuseModelListResult) _then;

/// Create a copy of MuseModelListResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? models = null,}) {
  return _then(_MuseModelListResult(
models: null == models ? _self._models : models // ignore: cast_nullable_to_non_nullable
as List<MuseModelInfo>,
  ));
}


}


/// @nodoc
mixin _$MuseSessionScopedParams {

 String? get sessionId;
/// Create a copy of MuseSessionScopedParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionScopedParamsCopyWith<MuseSessionScopedParams> get copyWith => _$MuseSessionScopedParamsCopyWithImpl<MuseSessionScopedParams>(this as MuseSessionScopedParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionScopedParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionScopedParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionScopedParams;
  return Object.hash(runtimeType,_this.sessionId);
}

@override
String toString() {
  final _this = this as MuseSessionScopedParams;
  return 'MuseSessionScopedParams(sessionId: ${_this.sessionId})';
}


}

/// @nodoc
abstract mixin class $MuseSessionScopedParamsCopyWith<$Res>  {
  factory $MuseSessionScopedParamsCopyWith(MuseSessionScopedParams value, $Res Function(MuseSessionScopedParams) _then) = _$MuseSessionScopedParamsCopyWithImpl;
@useResult
$Res call({
 String? sessionId
});




}
/// @nodoc
class _$MuseSessionScopedParamsCopyWithImpl<$Res>
    implements $MuseSessionScopedParamsCopyWith<$Res> {
  _$MuseSessionScopedParamsCopyWithImpl(this._self, this._then);

  final MuseSessionScopedParams _self;
  final $Res Function(MuseSessionScopedParams) _then;

/// Create a copy of MuseSessionScopedParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = freezed,}) {
  return _then(MuseSessionScopedParams(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionScopedParams implements MuseSessionScopedParams {
  const _MuseSessionScopedParams({required this.sessionId});
  factory _MuseSessionScopedParams.fromJson(Map<String, dynamic> json) => _$MuseSessionScopedParamsFromJson(json);

@override final  String? sessionId;

/// Create a copy of MuseSessionScopedParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionScopedParamsCopyWith<_MuseSessionScopedParams> get copyWith => __$MuseSessionScopedParamsCopyWithImpl<_MuseSessionScopedParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionScopedParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId);
}

@override
String toString() {
    return 'MuseSessionScopedParams(sessionId: $sessionId)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionScopedParamsCopyWith<$Res> implements $MuseSessionScopedParamsCopyWith<$Res> {
  factory _$MuseSessionScopedParamsCopyWith(_MuseSessionScopedParams value, $Res Function(_MuseSessionScopedParams) _then) = __$MuseSessionScopedParamsCopyWithImpl;
@override @useResult
$Res call({
 String? sessionId
});




}
/// @nodoc
class __$MuseSessionScopedParamsCopyWithImpl<$Res>
    implements _$MuseSessionScopedParamsCopyWith<$Res> {
  __$MuseSessionScopedParamsCopyWithImpl(this._self, this._then);

  final _MuseSessionScopedParams _self;
  final $Res Function(_MuseSessionScopedParams) _then;

/// Create a copy of MuseSessionScopedParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = freezed,}) {
  return _then(_MuseSessionScopedParams(
sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MuseItemEventParams {

 String get sessionId; MuseItem get item;
/// Create a copy of MuseItemEventParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseItemEventParamsCopyWith<MuseItemEventParams> get copyWith => _$MuseItemEventParamsCopyWithImpl<MuseItemEventParams>(this as MuseItemEventParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseItemEventParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseItemEventParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.item, _this.item) || other.item == _this.item));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseItemEventParams;
  return Object.hash(runtimeType,_this.sessionId,_this.item);
}

@override
String toString() {
  final _this = this as MuseItemEventParams;
  return 'MuseItemEventParams(sessionId: ${_this.sessionId}, item: ${_this.item})';
}


}

/// @nodoc
abstract mixin class $MuseItemEventParamsCopyWith<$Res>  {
  factory $MuseItemEventParamsCopyWith(MuseItemEventParams value, $Res Function(MuseItemEventParams) _then) = _$MuseItemEventParamsCopyWithImpl;
@useResult
$Res call({
 String sessionId, MuseItem item
});


$MuseItemCopyWith<$Res> get item;

}
/// @nodoc
class _$MuseItemEventParamsCopyWithImpl<$Res>
    implements $MuseItemEventParamsCopyWith<$Res> {
  _$MuseItemEventParamsCopyWithImpl(this._self, this._then);

  final MuseItemEventParams _self;
  final $Res Function(MuseItemEventParams) _then;

/// Create a copy of MuseItemEventParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? item = null,}) {
  return _then(MuseItemEventParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,item: null == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as MuseItem,
  ));
}
/// Create a copy of MuseItemEventParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseItemCopyWith<$Res> get item {
  
  return $MuseItemCopyWith<$Res>(_self.item, (value) {
    return _then(_self.copyWith(item: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseItemEventParams implements MuseItemEventParams {
  const _MuseItemEventParams({required this.sessionId, required this.item});
  factory _MuseItemEventParams.fromJson(Map<String, dynamic> json) => _$MuseItemEventParamsFromJson(json);

@override final  String sessionId;
@override final  MuseItem item;

/// Create a copy of MuseItemEventParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseItemEventParamsCopyWith<_MuseItemEventParams> get copyWith => __$MuseItemEventParamsCopyWithImpl<_MuseItemEventParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseItemEventParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.item, item) || other.item == item));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,item);
}

@override
String toString() {
    return 'MuseItemEventParams(sessionId: $sessionId, item: $item)';
}


}

/// @nodoc
abstract mixin class _$MuseItemEventParamsCopyWith<$Res> implements $MuseItemEventParamsCopyWith<$Res> {
  factory _$MuseItemEventParamsCopyWith(_MuseItemEventParams value, $Res Function(_MuseItemEventParams) _then) = __$MuseItemEventParamsCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, MuseItem item
});


@override $MuseItemCopyWith<$Res> get item;

}
/// @nodoc
class __$MuseItemEventParamsCopyWithImpl<$Res>
    implements _$MuseItemEventParamsCopyWith<$Res> {
  __$MuseItemEventParamsCopyWithImpl(this._self, this._then);

  final _MuseItemEventParams _self;
  final $Res Function(_MuseItemEventParams) _then;

/// Create a copy of MuseItemEventParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? item = null,}) {
  return _then(_MuseItemEventParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,item: null == item ? _self.item : item // ignore: cast_nullable_to_non_nullable
as MuseItem,
  ));
}

/// Create a copy of MuseItemEventParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseItemCopyWith<$Res> get item {
  
  return $MuseItemCopyWith<$Res>(_self.item, (value) {
    return _then(_self.copyWith(item: value));
  });
}
}


/// @nodoc
mixin _$MuseItemDeltaParams {

 String get sessionId; String get itemId; String get delta;/// Dotted field path (`"summary.0"`, `"output"`); absent means `"text"`.
 String? get field;
/// Create a copy of MuseItemDeltaParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseItemDeltaParamsCopyWith<MuseItemDeltaParams> get copyWith => _$MuseItemDeltaParamsCopyWithImpl<MuseItemDeltaParams>(this as MuseItemDeltaParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseItemDeltaParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseItemDeltaParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.itemId, _this.itemId) || other.itemId == _this.itemId)&&(identical(other.delta, _this.delta) || other.delta == _this.delta)&&(identical(other.field, _this.field) || other.field == _this.field));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseItemDeltaParams;
  return Object.hash(runtimeType,_this.sessionId,_this.itemId,_this.delta,_this.field);
}

@override
String toString() {
  final _this = this as MuseItemDeltaParams;
  return 'MuseItemDeltaParams(sessionId: ${_this.sessionId}, itemId: ${_this.itemId}, delta: ${_this.delta}, field: ${_this.field})';
}


}

/// @nodoc
abstract mixin class $MuseItemDeltaParamsCopyWith<$Res>  {
  factory $MuseItemDeltaParamsCopyWith(MuseItemDeltaParams value, $Res Function(MuseItemDeltaParams) _then) = _$MuseItemDeltaParamsCopyWithImpl;
@useResult
$Res call({
 String sessionId, String itemId, String delta, String? field
});




}
/// @nodoc
class _$MuseItemDeltaParamsCopyWithImpl<$Res>
    implements $MuseItemDeltaParamsCopyWith<$Res> {
  _$MuseItemDeltaParamsCopyWithImpl(this._self, this._then);

  final MuseItemDeltaParams _self;
  final $Res Function(MuseItemDeltaParams) _then;

/// Create a copy of MuseItemDeltaParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? itemId = null,Object? delta = null,Object? field = freezed,}) {
  return _then(MuseItemDeltaParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,delta: null == delta ? _self.delta : delta // ignore: cast_nullable_to_non_nullable
as String,field: freezed == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseItemDeltaParams implements MuseItemDeltaParams {
  const _MuseItemDeltaParams({required this.sessionId, required this.itemId, required this.delta, required this.field});
  factory _MuseItemDeltaParams.fromJson(Map<String, dynamic> json) => _$MuseItemDeltaParamsFromJson(json);

@override final  String sessionId;
@override final  String itemId;
@override final  String delta;
/// Dotted field path (`"summary.0"`, `"output"`); absent means `"text"`.
@override final  String? field;

/// Create a copy of MuseItemDeltaParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseItemDeltaParamsCopyWith<_MuseItemDeltaParams> get copyWith => __$MuseItemDeltaParamsCopyWithImpl<_MuseItemDeltaParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseItemDeltaParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.itemId, itemId) || other.itemId == itemId)&&(identical(other.delta, delta) || other.delta == delta)&&(identical(other.field, field) || other.field == field));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,itemId,delta,field);
}

@override
String toString() {
    return 'MuseItemDeltaParams(sessionId: $sessionId, itemId: $itemId, delta: $delta, field: $field)';
}


}

/// @nodoc
abstract mixin class _$MuseItemDeltaParamsCopyWith<$Res> implements $MuseItemDeltaParamsCopyWith<$Res> {
  factory _$MuseItemDeltaParamsCopyWith(_MuseItemDeltaParams value, $Res Function(_MuseItemDeltaParams) _then) = __$MuseItemDeltaParamsCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String itemId, String delta, String? field
});




}
/// @nodoc
class __$MuseItemDeltaParamsCopyWithImpl<$Res>
    implements _$MuseItemDeltaParamsCopyWith<$Res> {
  __$MuseItemDeltaParamsCopyWithImpl(this._self, this._then);

  final _MuseItemDeltaParams _self;
  final $Res Function(_MuseItemDeltaParams) _then;

/// Create a copy of MuseItemDeltaParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? itemId = null,Object? delta = null,Object? field = freezed,}) {
  return _then(_MuseItemDeltaParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,itemId: null == itemId ? _self.itemId : itemId // ignore: cast_nullable_to_non_nullable
as String,delta: null == delta ? _self.delta : delta // ignore: cast_nullable_to_non_nullable
as String,field: freezed == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$MuseTurnError {

@JsonKey(unknownEnumValue: MuseTurnErrorKind.unknown) MuseTurnErrorKind get kind; String get message;
/// Create a copy of MuseTurnError
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseTurnErrorCopyWith<MuseTurnError> get copyWith => _$MuseTurnErrorCopyWithImpl<MuseTurnError>(this as MuseTurnError, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseTurnError;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseTurnError&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.message, _this.message) || other.message == _this.message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseTurnError;
  return Object.hash(runtimeType,_this.kind,_this.message);
}

@override
String toString() {
  final _this = this as MuseTurnError;
  return 'MuseTurnError(kind: ${_this.kind}, message: ${_this.message})';
}


}

/// @nodoc
abstract mixin class $MuseTurnErrorCopyWith<$Res>  {
  factory $MuseTurnErrorCopyWith(MuseTurnError value, $Res Function(MuseTurnError) _then) = _$MuseTurnErrorCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: MuseTurnErrorKind.unknown) MuseTurnErrorKind kind, String message
});




}
/// @nodoc
class _$MuseTurnErrorCopyWithImpl<$Res>
    implements $MuseTurnErrorCopyWith<$Res> {
  _$MuseTurnErrorCopyWithImpl(this._self, this._then);

  final MuseTurnError _self;
  final $Res Function(MuseTurnError) _then;

/// Create a copy of MuseTurnError
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? message = null,}) {
  return _then(MuseTurnError(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as MuseTurnErrorKind,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseTurnError implements MuseTurnError {
  const _MuseTurnError({@JsonKey(unknownEnumValue: MuseTurnErrorKind.unknown) required this.kind, required this.message});
  factory _MuseTurnError.fromJson(Map<String, dynamic> json) => _$MuseTurnErrorFromJson(json);

@override@JsonKey(unknownEnumValue: MuseTurnErrorKind.unknown) final  MuseTurnErrorKind kind;
@override final  String message;

/// Create a copy of MuseTurnError
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseTurnErrorCopyWith<_MuseTurnError> get copyWith => __$MuseTurnErrorCopyWithImpl<_MuseTurnError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseTurnError&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,message);
}

@override
String toString() {
    return 'MuseTurnError(kind: $kind, message: $message)';
}


}

/// @nodoc
abstract mixin class _$MuseTurnErrorCopyWith<$Res> implements $MuseTurnErrorCopyWith<$Res> {
  factory _$MuseTurnErrorCopyWith(_MuseTurnError value, $Res Function(_MuseTurnError) _then) = __$MuseTurnErrorCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: MuseTurnErrorKind.unknown) MuseTurnErrorKind kind, String message
});




}
/// @nodoc
class __$MuseTurnErrorCopyWithImpl<$Res>
    implements _$MuseTurnErrorCopyWith<$Res> {
  __$MuseTurnErrorCopyWithImpl(this._self, this._then);

  final _MuseTurnError _self;
  final $Res Function(_MuseTurnError) _then;

/// Create a copy of MuseTurnError
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? message = null,}) {
  return _then(_MuseTurnError(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as MuseTurnErrorKind,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseTurnCompletedParams {

 String get sessionId; String get turnId;@JsonKey(unknownEnumValue: MuseTurnTerminal.unknown) MuseTurnTerminal get terminal; MuseTurnError? get error;
/// Create a copy of MuseTurnCompletedParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseTurnCompletedParamsCopyWith<MuseTurnCompletedParams> get copyWith => _$MuseTurnCompletedParamsCopyWithImpl<MuseTurnCompletedParams>(this as MuseTurnCompletedParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseTurnCompletedParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseTurnCompletedParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.turnId, _this.turnId) || other.turnId == _this.turnId)&&(identical(other.terminal, _this.terminal) || other.terminal == _this.terminal)&&(identical(other.error, _this.error) || other.error == _this.error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseTurnCompletedParams;
  return Object.hash(runtimeType,_this.sessionId,_this.turnId,_this.terminal,_this.error);
}

@override
String toString() {
  final _this = this as MuseTurnCompletedParams;
  return 'MuseTurnCompletedParams(sessionId: ${_this.sessionId}, turnId: ${_this.turnId}, terminal: ${_this.terminal}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $MuseTurnCompletedParamsCopyWith<$Res>  {
  factory $MuseTurnCompletedParamsCopyWith(MuseTurnCompletedParams value, $Res Function(MuseTurnCompletedParams) _then) = _$MuseTurnCompletedParamsCopyWithImpl;
@useResult
$Res call({
 String sessionId, String turnId,@JsonKey(unknownEnumValue: MuseTurnTerminal.unknown) MuseTurnTerminal terminal, MuseTurnError? error
});


$MuseTurnErrorCopyWith<$Res>? get error;

}
/// @nodoc
class _$MuseTurnCompletedParamsCopyWithImpl<$Res>
    implements $MuseTurnCompletedParamsCopyWith<$Res> {
  _$MuseTurnCompletedParamsCopyWithImpl(this._self, this._then);

  final MuseTurnCompletedParams _self;
  final $Res Function(MuseTurnCompletedParams) _then;

/// Create a copy of MuseTurnCompletedParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? turnId = null,Object? terminal = null,Object? error = freezed,}) {
  return _then(MuseTurnCompletedParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,terminal: null == terminal ? _self.terminal : terminal // ignore: cast_nullable_to_non_nullable
as MuseTurnTerminal,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as MuseTurnError?,
  ));
}
/// Create a copy of MuseTurnCompletedParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseTurnErrorCopyWith<$Res>? get error {
    if (_self.error == null) {
    return null;
  }

  return $MuseTurnErrorCopyWith<$Res>(_self.error!, (value) {
    return _then(_self.copyWith(error: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseTurnCompletedParams implements MuseTurnCompletedParams {
  const _MuseTurnCompletedParams({required this.sessionId, required this.turnId, @JsonKey(unknownEnumValue: MuseTurnTerminal.unknown) required this.terminal, required this.error});
  factory _MuseTurnCompletedParams.fromJson(Map<String, dynamic> json) => _$MuseTurnCompletedParamsFromJson(json);

@override final  String sessionId;
@override final  String turnId;
@override@JsonKey(unknownEnumValue: MuseTurnTerminal.unknown) final  MuseTurnTerminal terminal;
@override final  MuseTurnError? error;

/// Create a copy of MuseTurnCompletedParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseTurnCompletedParamsCopyWith<_MuseTurnCompletedParams> get copyWith => __$MuseTurnCompletedParamsCopyWithImpl<_MuseTurnCompletedParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseTurnCompletedParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.terminal, terminal) || other.terminal == terminal)&&(identical(other.error, error) || other.error == error));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,turnId,terminal,error);
}

@override
String toString() {
    return 'MuseTurnCompletedParams(sessionId: $sessionId, turnId: $turnId, terminal: $terminal, error: $error)';
}


}

/// @nodoc
abstract mixin class _$MuseTurnCompletedParamsCopyWith<$Res> implements $MuseTurnCompletedParamsCopyWith<$Res> {
  factory _$MuseTurnCompletedParamsCopyWith(_MuseTurnCompletedParams value, $Res Function(_MuseTurnCompletedParams) _then) = __$MuseTurnCompletedParamsCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String turnId,@JsonKey(unknownEnumValue: MuseTurnTerminal.unknown) MuseTurnTerminal terminal, MuseTurnError? error
});


@override $MuseTurnErrorCopyWith<$Res>? get error;

}
/// @nodoc
class __$MuseTurnCompletedParamsCopyWithImpl<$Res>
    implements _$MuseTurnCompletedParamsCopyWith<$Res> {
  __$MuseTurnCompletedParamsCopyWithImpl(this._self, this._then);

  final _MuseTurnCompletedParams _self;
  final $Res Function(_MuseTurnCompletedParams) _then;

/// Create a copy of MuseTurnCompletedParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? turnId = null,Object? terminal = null,Object? error = freezed,}) {
  return _then(_MuseTurnCompletedParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,terminal: null == terminal ? _self.terminal : terminal // ignore: cast_nullable_to_non_nullable
as MuseTurnTerminal,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as MuseTurnError?,
  ));
}

/// Create a copy of MuseTurnCompletedParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseTurnErrorCopyWith<$Res>? get error {
    if (_self.error == null) {
    return null;
  }

  return $MuseTurnErrorCopyWith<$Res>(_self.error!, (value) {
    return _then(_self.copyWith(error: value));
  });
}
}


/// @nodoc
mixin _$MuseSessionNameChangedParams {

 String get sessionId; String get name;
/// Create a copy of MuseSessionNameChangedParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseSessionNameChangedParamsCopyWith<MuseSessionNameChangedParams> get copyWith => _$MuseSessionNameChangedParamsCopyWithImpl<MuseSessionNameChangedParams>(this as MuseSessionNameChangedParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseSessionNameChangedParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseSessionNameChangedParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.name, _this.name) || other.name == _this.name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseSessionNameChangedParams;
  return Object.hash(runtimeType,_this.sessionId,_this.name);
}

@override
String toString() {
  final _this = this as MuseSessionNameChangedParams;
  return 'MuseSessionNameChangedParams(sessionId: ${_this.sessionId}, name: ${_this.name})';
}


}

/// @nodoc
abstract mixin class $MuseSessionNameChangedParamsCopyWith<$Res>  {
  factory $MuseSessionNameChangedParamsCopyWith(MuseSessionNameChangedParams value, $Res Function(MuseSessionNameChangedParams) _then) = _$MuseSessionNameChangedParamsCopyWithImpl;
@useResult
$Res call({
 String sessionId, String name
});




}
/// @nodoc
class _$MuseSessionNameChangedParamsCopyWithImpl<$Res>
    implements $MuseSessionNameChangedParamsCopyWith<$Res> {
  _$MuseSessionNameChangedParamsCopyWithImpl(this._self, this._then);

  final MuseSessionNameChangedParams _self;
  final $Res Function(MuseSessionNameChangedParams) _then;

/// Create a copy of MuseSessionNameChangedParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? name = null,}) {
  return _then(MuseSessionNameChangedParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseSessionNameChangedParams implements MuseSessionNameChangedParams {
  const _MuseSessionNameChangedParams({required this.sessionId, required this.name});
  factory _MuseSessionNameChangedParams.fromJson(Map<String, dynamic> json) => _$MuseSessionNameChangedParamsFromJson(json);

@override final  String sessionId;
@override final  String name;

/// Create a copy of MuseSessionNameChangedParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseSessionNameChangedParamsCopyWith<_MuseSessionNameChangedParams> get copyWith => __$MuseSessionNameChangedParamsCopyWithImpl<_MuseSessionNameChangedParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseSessionNameChangedParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.name, name) || other.name == name));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,name);
}

@override
String toString() {
    return 'MuseSessionNameChangedParams(sessionId: $sessionId, name: $name)';
}


}

/// @nodoc
abstract mixin class _$MuseSessionNameChangedParamsCopyWith<$Res> implements $MuseSessionNameChangedParamsCopyWith<$Res> {
  factory _$MuseSessionNameChangedParamsCopyWith(_MuseSessionNameChangedParams value, $Res Function(_MuseSessionNameChangedParams) _then) = __$MuseSessionNameChangedParamsCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String name
});




}
/// @nodoc
class __$MuseSessionNameChangedParamsCopyWithImpl<$Res>
    implements _$MuseSessionNameChangedParamsCopyWith<$Res> {
  __$MuseSessionNameChangedParamsCopyWithImpl(this._self, this._then);

  final _MuseSessionNameChangedParams _self;
  final $Res Function(_MuseSessionNameChangedParams) _then;

/// Create a copy of MuseSessionNameChangedParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? name = null,}) {
  return _then(_MuseSessionNameChangedParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseApprovalChoice {

 String get choiceId;@JsonKey(unknownEnumValue: MuseApprovalDecision.unknown) MuseApprovalDecision get decision; String get label;
/// Create a copy of MuseApprovalChoice
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseApprovalChoiceCopyWith<MuseApprovalChoice> get copyWith => _$MuseApprovalChoiceCopyWithImpl<MuseApprovalChoice>(this as MuseApprovalChoice, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseApprovalChoice;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseApprovalChoice&&(identical(other.choiceId, _this.choiceId) || other.choiceId == _this.choiceId)&&(identical(other.decision, _this.decision) || other.decision == _this.decision)&&(identical(other.label, _this.label) || other.label == _this.label));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseApprovalChoice;
  return Object.hash(runtimeType,_this.choiceId,_this.decision,_this.label);
}

@override
String toString() {
  final _this = this as MuseApprovalChoice;
  return 'MuseApprovalChoice(choiceId: ${_this.choiceId}, decision: ${_this.decision}, label: ${_this.label})';
}


}

/// @nodoc
abstract mixin class $MuseApprovalChoiceCopyWith<$Res>  {
  factory $MuseApprovalChoiceCopyWith(MuseApprovalChoice value, $Res Function(MuseApprovalChoice) _then) = _$MuseApprovalChoiceCopyWithImpl;
@useResult
$Res call({
 String choiceId,@JsonKey(unknownEnumValue: MuseApprovalDecision.unknown) MuseApprovalDecision decision, String label
});




}
/// @nodoc
class _$MuseApprovalChoiceCopyWithImpl<$Res>
    implements $MuseApprovalChoiceCopyWith<$Res> {
  _$MuseApprovalChoiceCopyWithImpl(this._self, this._then);

  final MuseApprovalChoice _self;
  final $Res Function(MuseApprovalChoice) _then;

/// Create a copy of MuseApprovalChoice
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? choiceId = null,Object? decision = null,Object? label = null,}) {
  return _then(MuseApprovalChoice(
choiceId: null == choiceId ? _self.choiceId : choiceId // ignore: cast_nullable_to_non_nullable
as String,decision: null == decision ? _self.decision : decision // ignore: cast_nullable_to_non_nullable
as MuseApprovalDecision,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseApprovalChoice implements MuseApprovalChoice {
  const _MuseApprovalChoice({required this.choiceId, @JsonKey(unknownEnumValue: MuseApprovalDecision.unknown) required this.decision, required this.label});
  factory _MuseApprovalChoice.fromJson(Map<String, dynamic> json) => _$MuseApprovalChoiceFromJson(json);

@override final  String choiceId;
@override@JsonKey(unknownEnumValue: MuseApprovalDecision.unknown) final  MuseApprovalDecision decision;
@override final  String label;

/// Create a copy of MuseApprovalChoice
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseApprovalChoiceCopyWith<_MuseApprovalChoice> get copyWith => __$MuseApprovalChoiceCopyWithImpl<_MuseApprovalChoice>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseApprovalChoice&&(identical(other.choiceId, choiceId) || other.choiceId == choiceId)&&(identical(other.decision, decision) || other.decision == decision)&&(identical(other.label, label) || other.label == label));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,choiceId,decision,label);
}

@override
String toString() {
    return 'MuseApprovalChoice(choiceId: $choiceId, decision: $decision, label: $label)';
}


}

/// @nodoc
abstract mixin class _$MuseApprovalChoiceCopyWith<$Res> implements $MuseApprovalChoiceCopyWith<$Res> {
  factory _$MuseApprovalChoiceCopyWith(_MuseApprovalChoice value, $Res Function(_MuseApprovalChoice) _then) = __$MuseApprovalChoiceCopyWithImpl;
@override @useResult
$Res call({
 String choiceId,@JsonKey(unknownEnumValue: MuseApprovalDecision.unknown) MuseApprovalDecision decision, String label
});




}
/// @nodoc
class __$MuseApprovalChoiceCopyWithImpl<$Res>
    implements _$MuseApprovalChoiceCopyWith<$Res> {
  __$MuseApprovalChoiceCopyWithImpl(this._self, this._then);

  final _MuseApprovalChoice _self;
  final $Res Function(_MuseApprovalChoice) _then;

/// Create a copy of MuseApprovalChoice
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? choiceId = null,Object? decision = null,Object? label = null,}) {
  return _then(_MuseApprovalChoice(
choiceId: null == choiceId ? _self.choiceId : choiceId // ignore: cast_nullable_to_non_nullable
as String,decision: null == decision ? _self.decision : decision // ignore: cast_nullable_to_non_nullable
as MuseApprovalDecision,label: null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$MuseApprovalSubject {

 String get kind; String? get command; String? get path; String? get target; List<MuseApprovalStage>? get stages;
/// Create a copy of MuseApprovalSubject
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseApprovalSubjectCopyWith<MuseApprovalSubject> get copyWith => _$MuseApprovalSubjectCopyWithImpl<MuseApprovalSubject>(this as MuseApprovalSubject, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseApprovalSubject;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseApprovalSubject&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.command, _this.command) || other.command == _this.command)&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.target, _this.target) || other.target == _this.target)&&const DeepCollectionEquality().equals(other.stages, _this.stages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseApprovalSubject;
  return Object.hash(runtimeType,_this.kind,_this.command,_this.path,_this.target,const DeepCollectionEquality().hash(_this.stages));
}

@override
String toString() {
  final _this = this as MuseApprovalSubject;
  return 'MuseApprovalSubject(kind: ${_this.kind}, command: ${_this.command}, path: ${_this.path}, target: ${_this.target}, stages: ${_this.stages})';
}


}

/// @nodoc
abstract mixin class $MuseApprovalSubjectCopyWith<$Res>  {
  factory $MuseApprovalSubjectCopyWith(MuseApprovalSubject value, $Res Function(MuseApprovalSubject) _then) = _$MuseApprovalSubjectCopyWithImpl;
@useResult
$Res call({
 String kind, String? command, String? path, String? target, List<MuseApprovalStage>? stages
});




}
/// @nodoc
class _$MuseApprovalSubjectCopyWithImpl<$Res>
    implements $MuseApprovalSubjectCopyWith<$Res> {
  _$MuseApprovalSubjectCopyWithImpl(this._self, this._then);

  final MuseApprovalSubject _self;
  final $Res Function(MuseApprovalSubject) _then;

/// Create a copy of MuseApprovalSubject
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? command = freezed,Object? path = freezed,Object? target = freezed,Object? stages = freezed,}) {
  return _then(MuseApprovalSubject(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as String?,stages: freezed == stages ? _self.stages : stages // ignore: cast_nullable_to_non_nullable
as List<MuseApprovalStage>?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseApprovalSubject implements MuseApprovalSubject {
  const _MuseApprovalSubject({required this.kind, required this.command, required this.path, required this.target, required  List<MuseApprovalStage>? stages}): _stages = stages;
  factory _MuseApprovalSubject.fromJson(Map<String, dynamic> json) => _$MuseApprovalSubjectFromJson(json);

@override final  String kind;
@override final  String? command;
@override final  String? path;
@override final  String? target;
 final  List<MuseApprovalStage>? _stages;
@override List<MuseApprovalStage>? get stages {
  final value = _stages;
  if (value == null) return null;
  if (_stages is EqualUnmodifiableListView) return _stages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}


/// Create a copy of MuseApprovalSubject
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseApprovalSubjectCopyWith<_MuseApprovalSubject> get copyWith => __$MuseApprovalSubjectCopyWithImpl<_MuseApprovalSubject>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseApprovalSubject&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.command, command) || other.command == command)&&(identical(other.path, path) || other.path == path)&&(identical(other.target, target) || other.target == target)&&const DeepCollectionEquality().equals(other.stages, _stages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,command,path,target,const DeepCollectionEquality().hash(_stages));
}

@override
String toString() {
    return 'MuseApprovalSubject(kind: $kind, command: $command, path: $path, target: $target, stages: $stages)';
}


}

/// @nodoc
abstract mixin class _$MuseApprovalSubjectCopyWith<$Res> implements $MuseApprovalSubjectCopyWith<$Res> {
  factory _$MuseApprovalSubjectCopyWith(_MuseApprovalSubject value, $Res Function(_MuseApprovalSubject) _then) = __$MuseApprovalSubjectCopyWithImpl;
@override @useResult
$Res call({
 String kind, String? command, String? path, String? target, List<MuseApprovalStage>? stages
});




}
/// @nodoc
class __$MuseApprovalSubjectCopyWithImpl<$Res>
    implements _$MuseApprovalSubjectCopyWith<$Res> {
  __$MuseApprovalSubjectCopyWithImpl(this._self, this._then);

  final _MuseApprovalSubject _self;
  final $Res Function(_MuseApprovalSubject) _then;

/// Create a copy of MuseApprovalSubject
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? command = freezed,Object? path = freezed,Object? target = freezed,Object? stages = freezed,}) {
  return _then(_MuseApprovalSubject(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as String,command: freezed == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as String?,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,target: freezed == target ? _self.target : target // ignore: cast_nullable_to_non_nullable
as String?,stages: freezed == stages ? _self._stages : stages // ignore: cast_nullable_to_non_nullable
as List<MuseApprovalStage>?,
  ));
}


}


/// @nodoc
mixin _$MuseApprovalStage {

 MuseApprovalRequirementRef get requirementId; int? get position; int? get totalStages;
/// Create a copy of MuseApprovalStage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseApprovalStageCopyWith<MuseApprovalStage> get copyWith => _$MuseApprovalStageCopyWithImpl<MuseApprovalStage>(this as MuseApprovalStage, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseApprovalStage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseApprovalStage&&(identical(other.requirementId, _this.requirementId) || other.requirementId == _this.requirementId)&&(identical(other.position, _this.position) || other.position == _this.position)&&(identical(other.totalStages, _this.totalStages) || other.totalStages == _this.totalStages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseApprovalStage;
  return Object.hash(runtimeType,_this.requirementId,_this.position,_this.totalStages);
}

@override
String toString() {
  final _this = this as MuseApprovalStage;
  return 'MuseApprovalStage(requirementId: ${_this.requirementId}, position: ${_this.position}, totalStages: ${_this.totalStages})';
}


}

/// @nodoc
abstract mixin class $MuseApprovalStageCopyWith<$Res>  {
  factory $MuseApprovalStageCopyWith(MuseApprovalStage value, $Res Function(MuseApprovalStage) _then) = _$MuseApprovalStageCopyWithImpl;
@useResult
$Res call({
 MuseApprovalRequirementRef requirementId, int? position, int? totalStages
});




}
/// @nodoc
class _$MuseApprovalStageCopyWithImpl<$Res>
    implements $MuseApprovalStageCopyWith<$Res> {
  _$MuseApprovalStageCopyWithImpl(this._self, this._then);

  final MuseApprovalStage _self;
  final $Res Function(MuseApprovalStage) _then;

/// Create a copy of MuseApprovalStage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? requirementId = null,Object? position = freezed,Object? totalStages = freezed,}) {
  return _then(MuseApprovalStage(
requirementId: null == requirementId ? _self.requirementId : requirementId // ignore: cast_nullable_to_non_nullable
as MuseApprovalRequirementRef,position: freezed == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int?,totalStages: freezed == totalStages ? _self.totalStages : totalStages // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseApprovalStage implements MuseApprovalStage {
  const _MuseApprovalStage({required this.requirementId, required this.position, required this.totalStages});
  factory _MuseApprovalStage.fromJson(Map<String, dynamic> json) => _$MuseApprovalStageFromJson(json);

@override final  MuseApprovalRequirementRef requirementId;
@override final  int? position;
@override final  int? totalStages;

/// Create a copy of MuseApprovalStage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseApprovalStageCopyWith<_MuseApprovalStage> get copyWith => __$MuseApprovalStageCopyWithImpl<_MuseApprovalStage>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseApprovalStage&&(identical(other.requirementId, requirementId) || other.requirementId == requirementId)&&(identical(other.position, position) || other.position == position)&&(identical(other.totalStages, totalStages) || other.totalStages == totalStages));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,requirementId,position,totalStages);
}

@override
String toString() {
    return 'MuseApprovalStage(requirementId: $requirementId, position: $position, totalStages: $totalStages)';
}


}

/// @nodoc
abstract mixin class _$MuseApprovalStageCopyWith<$Res> implements $MuseApprovalStageCopyWith<$Res> {
  factory _$MuseApprovalStageCopyWith(_MuseApprovalStage value, $Res Function(_MuseApprovalStage) _then) = __$MuseApprovalStageCopyWithImpl;
@override @useResult
$Res call({
 MuseApprovalRequirementRef requirementId, int? position, int? totalStages
});




}
/// @nodoc
class __$MuseApprovalStageCopyWithImpl<$Res>
    implements _$MuseApprovalStageCopyWith<$Res> {
  __$MuseApprovalStageCopyWithImpl(this._self, this._then);

  final _MuseApprovalStage _self;
  final $Res Function(_MuseApprovalStage) _then;

/// Create a copy of MuseApprovalStage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? requirementId = null,Object? position = freezed,Object? totalStages = freezed,}) {
  return _then(_MuseApprovalStage(
requirementId: null == requirementId ? _self.requirementId : requirementId // ignore: cast_nullable_to_non_nullable
as MuseApprovalRequirementRef,position: freezed == position ? _self.position : position // ignore: cast_nullable_to_non_nullable
as int?,totalStages: freezed == totalStages ? _self.totalStages : totalStages // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$MuseApprovalRequestParams {

 String get approvalId; String get sessionId; String get turnId; String get toolCallId; String get toolName; String get rawArgs; List<MuseApprovalChoice> get availableChoices; MuseApprovalRequirementRef get currentRequirementId; MuseApprovalSubject get subject;
/// Create a copy of MuseApprovalRequestParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseApprovalRequestParamsCopyWith<MuseApprovalRequestParams> get copyWith => _$MuseApprovalRequestParamsCopyWithImpl<MuseApprovalRequestParams>(this as MuseApprovalRequestParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseApprovalRequestParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseApprovalRequestParams&&(identical(other.approvalId, _this.approvalId) || other.approvalId == _this.approvalId)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.turnId, _this.turnId) || other.turnId == _this.turnId)&&(identical(other.toolCallId, _this.toolCallId) || other.toolCallId == _this.toolCallId)&&(identical(other.toolName, _this.toolName) || other.toolName == _this.toolName)&&(identical(other.rawArgs, _this.rawArgs) || other.rawArgs == _this.rawArgs)&&const DeepCollectionEquality().equals(other.availableChoices, _this.availableChoices)&&(identical(other.currentRequirementId, _this.currentRequirementId) || other.currentRequirementId == _this.currentRequirementId)&&(identical(other.subject, _this.subject) || other.subject == _this.subject));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseApprovalRequestParams;
  return Object.hash(runtimeType,_this.approvalId,_this.sessionId,_this.turnId,_this.toolCallId,_this.toolName,_this.rawArgs,const DeepCollectionEquality().hash(_this.availableChoices),_this.currentRequirementId,_this.subject);
}

@override
String toString() {
  final _this = this as MuseApprovalRequestParams;
  return 'MuseApprovalRequestParams(approvalId: ${_this.approvalId}, sessionId: ${_this.sessionId}, turnId: ${_this.turnId}, toolCallId: ${_this.toolCallId}, toolName: ${_this.toolName}, rawArgs: ${_this.rawArgs}, availableChoices: ${_this.availableChoices}, currentRequirementId: ${_this.currentRequirementId}, subject: ${_this.subject})';
}


}

/// @nodoc
abstract mixin class $MuseApprovalRequestParamsCopyWith<$Res>  {
  factory $MuseApprovalRequestParamsCopyWith(MuseApprovalRequestParams value, $Res Function(MuseApprovalRequestParams) _then) = _$MuseApprovalRequestParamsCopyWithImpl;
@useResult
$Res call({
 String approvalId, String sessionId, String turnId, String toolCallId, String toolName, String rawArgs, List<MuseApprovalChoice> availableChoices, MuseApprovalRequirementRef currentRequirementId, MuseApprovalSubject subject
});


$MuseApprovalSubjectCopyWith<$Res> get subject;

}
/// @nodoc
class _$MuseApprovalRequestParamsCopyWithImpl<$Res>
    implements $MuseApprovalRequestParamsCopyWith<$Res> {
  _$MuseApprovalRequestParamsCopyWithImpl(this._self, this._then);

  final MuseApprovalRequestParams _self;
  final $Res Function(MuseApprovalRequestParams) _then;

/// Create a copy of MuseApprovalRequestParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? approvalId = null,Object? sessionId = null,Object? turnId = null,Object? toolCallId = null,Object? toolName = null,Object? rawArgs = null,Object? availableChoices = null,Object? currentRequirementId = null,Object? subject = null,}) {
  return _then(MuseApprovalRequestParams(
approvalId: null == approvalId ? _self.approvalId : approvalId // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,toolCallId: null == toolCallId ? _self.toolCallId : toolCallId // ignore: cast_nullable_to_non_nullable
as String,toolName: null == toolName ? _self.toolName : toolName // ignore: cast_nullable_to_non_nullable
as String,rawArgs: null == rawArgs ? _self.rawArgs : rawArgs // ignore: cast_nullable_to_non_nullable
as String,availableChoices: null == availableChoices ? _self.availableChoices : availableChoices // ignore: cast_nullable_to_non_nullable
as List<MuseApprovalChoice>,currentRequirementId: null == currentRequirementId ? _self.currentRequirementId : currentRequirementId // ignore: cast_nullable_to_non_nullable
as MuseApprovalRequirementRef,subject: null == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as MuseApprovalSubject,
  ));
}
/// Create a copy of MuseApprovalRequestParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseApprovalSubjectCopyWith<$Res> get subject {
  
  return $MuseApprovalSubjectCopyWith<$Res>(_self.subject, (value) {
    return _then(_self.copyWith(subject: value));
  });
}
}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseApprovalRequestParams implements MuseApprovalRequestParams {
  const _MuseApprovalRequestParams({required this.approvalId, required this.sessionId, required this.turnId, required this.toolCallId, required this.toolName, required this.rawArgs, required  List<MuseApprovalChoice> availableChoices, required this.currentRequirementId, required this.subject}): _availableChoices = availableChoices;
  factory _MuseApprovalRequestParams.fromJson(Map<String, dynamic> json) => _$MuseApprovalRequestParamsFromJson(json);

@override final  String approvalId;
@override final  String sessionId;
@override final  String turnId;
@override final  String toolCallId;
@override final  String toolName;
@override final  String rawArgs;
 final  List<MuseApprovalChoice> _availableChoices;
@override List<MuseApprovalChoice> get availableChoices {
  if (_availableChoices is EqualUnmodifiableListView) return _availableChoices;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_availableChoices);
}

@override final  MuseApprovalRequirementRef currentRequirementId;
@override final  MuseApprovalSubject subject;

/// Create a copy of MuseApprovalRequestParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseApprovalRequestParamsCopyWith<_MuseApprovalRequestParams> get copyWith => __$MuseApprovalRequestParamsCopyWithImpl<_MuseApprovalRequestParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseApprovalRequestParams&&(identical(other.approvalId, approvalId) || other.approvalId == approvalId)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.turnId, turnId) || other.turnId == turnId)&&(identical(other.toolCallId, toolCallId) || other.toolCallId == toolCallId)&&(identical(other.toolName, toolName) || other.toolName == toolName)&&(identical(other.rawArgs, rawArgs) || other.rawArgs == rawArgs)&&const DeepCollectionEquality().equals(other.availableChoices, _availableChoices)&&(identical(other.currentRequirementId, currentRequirementId) || other.currentRequirementId == currentRequirementId)&&(identical(other.subject, subject) || other.subject == subject));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,approvalId,sessionId,turnId,toolCallId,toolName,rawArgs,const DeepCollectionEquality().hash(_availableChoices),currentRequirementId,subject);
}

@override
String toString() {
    return 'MuseApprovalRequestParams(approvalId: $approvalId, sessionId: $sessionId, turnId: $turnId, toolCallId: $toolCallId, toolName: $toolName, rawArgs: $rawArgs, availableChoices: $availableChoices, currentRequirementId: $currentRequirementId, subject: $subject)';
}


}

/// @nodoc
abstract mixin class _$MuseApprovalRequestParamsCopyWith<$Res> implements $MuseApprovalRequestParamsCopyWith<$Res> {
  factory _$MuseApprovalRequestParamsCopyWith(_MuseApprovalRequestParams value, $Res Function(_MuseApprovalRequestParams) _then) = __$MuseApprovalRequestParamsCopyWithImpl;
@override @useResult
$Res call({
 String approvalId, String sessionId, String turnId, String toolCallId, String toolName, String rawArgs, List<MuseApprovalChoice> availableChoices, MuseApprovalRequirementRef currentRequirementId, MuseApprovalSubject subject
});


@override $MuseApprovalSubjectCopyWith<$Res> get subject;

}
/// @nodoc
class __$MuseApprovalRequestParamsCopyWithImpl<$Res>
    implements _$MuseApprovalRequestParamsCopyWith<$Res> {
  __$MuseApprovalRequestParamsCopyWithImpl(this._self, this._then);

  final _MuseApprovalRequestParams _self;
  final $Res Function(_MuseApprovalRequestParams) _then;

/// Create a copy of MuseApprovalRequestParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? approvalId = null,Object? sessionId = null,Object? turnId = null,Object? toolCallId = null,Object? toolName = null,Object? rawArgs = null,Object? availableChoices = null,Object? currentRequirementId = null,Object? subject = null,}) {
  return _then(_MuseApprovalRequestParams(
approvalId: null == approvalId ? _self.approvalId : approvalId // ignore: cast_nullable_to_non_nullable
as String,sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,turnId: null == turnId ? _self.turnId : turnId // ignore: cast_nullable_to_non_nullable
as String,toolCallId: null == toolCallId ? _self.toolCallId : toolCallId // ignore: cast_nullable_to_non_nullable
as String,toolName: null == toolName ? _self.toolName : toolName // ignore: cast_nullable_to_non_nullable
as String,rawArgs: null == rawArgs ? _self.rawArgs : rawArgs // ignore: cast_nullable_to_non_nullable
as String,availableChoices: null == availableChoices ? _self._availableChoices : availableChoices // ignore: cast_nullable_to_non_nullable
as List<MuseApprovalChoice>,currentRequirementId: null == currentRequirementId ? _self.currentRequirementId : currentRequirementId // ignore: cast_nullable_to_non_nullable
as MuseApprovalRequirementRef,subject: null == subject ? _self.subject : subject // ignore: cast_nullable_to_non_nullable
as MuseApprovalSubject,
  ));
}

/// Create a copy of MuseApprovalRequestParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MuseApprovalSubjectCopyWith<$Res> get subject {
  
  return $MuseApprovalSubjectCopyWith<$Res>(_self.subject, (value) {
    return _then(_self.copyWith(subject: value));
  });
}
}


/// @nodoc
mixin _$MuseApprovalResolvedParams {

 String get sessionId; String get approvalId;
/// Create a copy of MuseApprovalResolvedParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MuseApprovalResolvedParamsCopyWith<MuseApprovalResolvedParams> get copyWith => _$MuseApprovalResolvedParamsCopyWithImpl<MuseApprovalResolvedParams>(this as MuseApprovalResolvedParams, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MuseApprovalResolvedParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MuseApprovalResolvedParams&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.approvalId, _this.approvalId) || other.approvalId == _this.approvalId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MuseApprovalResolvedParams;
  return Object.hash(runtimeType,_this.sessionId,_this.approvalId);
}

@override
String toString() {
  final _this = this as MuseApprovalResolvedParams;
  return 'MuseApprovalResolvedParams(sessionId: ${_this.sessionId}, approvalId: ${_this.approvalId})';
}


}

/// @nodoc
abstract mixin class $MuseApprovalResolvedParamsCopyWith<$Res>  {
  factory $MuseApprovalResolvedParamsCopyWith(MuseApprovalResolvedParams value, $Res Function(MuseApprovalResolvedParams) _then) = _$MuseApprovalResolvedParamsCopyWithImpl;
@useResult
$Res call({
 String sessionId, String approvalId
});




}
/// @nodoc
class _$MuseApprovalResolvedParamsCopyWithImpl<$Res>
    implements $MuseApprovalResolvedParamsCopyWith<$Res> {
  _$MuseApprovalResolvedParamsCopyWithImpl(this._self, this._then);

  final MuseApprovalResolvedParams _self;
  final $Res Function(MuseApprovalResolvedParams) _then;

/// Create a copy of MuseApprovalResolvedParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessionId = null,Object? approvalId = null,}) {
  return _then(MuseApprovalResolvedParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,approvalId: null == approvalId ? _self.approvalId : approvalId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}



/// @nodoc
@JsonSerializable(createToJson: false)

class _MuseApprovalResolvedParams implements MuseApprovalResolvedParams {
  const _MuseApprovalResolvedParams({required this.sessionId, required this.approvalId});
  factory _MuseApprovalResolvedParams.fromJson(Map<String, dynamic> json) => _$MuseApprovalResolvedParamsFromJson(json);

@override final  String sessionId;
@override final  String approvalId;

/// Create a copy of MuseApprovalResolvedParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MuseApprovalResolvedParamsCopyWith<_MuseApprovalResolvedParams> get copyWith => __$MuseApprovalResolvedParamsCopyWithImpl<_MuseApprovalResolvedParams>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MuseApprovalResolvedParams&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.approvalId, approvalId) || other.approvalId == approvalId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,sessionId,approvalId);
}

@override
String toString() {
    return 'MuseApprovalResolvedParams(sessionId: $sessionId, approvalId: $approvalId)';
}


}

/// @nodoc
abstract mixin class _$MuseApprovalResolvedParamsCopyWith<$Res> implements $MuseApprovalResolvedParamsCopyWith<$Res> {
  factory _$MuseApprovalResolvedParamsCopyWith(_MuseApprovalResolvedParams value, $Res Function(_MuseApprovalResolvedParams) _then) = __$MuseApprovalResolvedParamsCopyWithImpl;
@override @useResult
$Res call({
 String sessionId, String approvalId
});




}
/// @nodoc
class __$MuseApprovalResolvedParamsCopyWithImpl<$Res>
    implements _$MuseApprovalResolvedParamsCopyWith<$Res> {
  __$MuseApprovalResolvedParamsCopyWithImpl(this._self, this._then);

  final _MuseApprovalResolvedParams _self;
  final $Res Function(_MuseApprovalResolvedParams) _then;

/// Create a copy of MuseApprovalResolvedParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? sessionId = null,Object? approvalId = null,}) {
  return _then(_MuseApprovalResolvedParams(
sessionId: null == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String,approvalId: null == approvalId ? _self.approvalId : approvalId // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
