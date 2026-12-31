import "package:freezed_annotation/freezed_annotation.dart";

part "muse_acp_frames.freezed.dart";
part "muse_acp_frames.g.dart";

// The ACP agent side the Muse serve endpoint plays for `AcpPlugin`: the
// requests the plugin sends it (read) and the answers and updates it sends
// back (written). Only the ACP subset the plugin uses.

// ---------------------------------------------------------------------------
// Read: what AcpPlugin sends
// ---------------------------------------------------------------------------

@Freezed(fromJson: true, toJson: true)
sealed class MuseAcpRpcError with _$MuseAcpRpcError {
  const factory({required int code, required String message}) = _MuseAcpRpcError;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpRpcErrorFromJson(json);
}

/// One JSON-RPC frame from the plugin, by its shape: a request (`id` and
/// `method`), a notification (`method` only), or the answer to a request the
/// endpoint sent (`id` with `error`, else with `result`).
@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpInboundFrame with _$MuseAcpInboundFrame {
  const factory request({required Object id, required String method, required Map<String, dynamic>? params}) =
      MuseAcpInboundRequest;
  const factory notification({required String method, required Map<String, dynamic>? params}) =
      MuseAcpInboundNotification;
  const factory error({required int id, required MuseAcpRpcError error}) = MuseAcpInboundError;
  const factory result({required int id, required Object? result}) = MuseAcpInboundResult;

  factory fromJson(Map<String, dynamic> json) => switch (json) {
    {"method": _, "id": _} => MuseAcpInboundRequest.fromJson(json),
    {"method": _} => MuseAcpInboundNotification.fromJson(json),
    {"error": _} => MuseAcpInboundError.fromJson(json),
    _ => MuseAcpInboundResult.fromJson(json),
  };
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpClientInfo with _$MuseAcpClientInfo {
  const factory({required String? version}) = _MuseAcpClientInfo;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpClientInfoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpInitializeParams with _$MuseAcpInitializeParams {
  const factory({required MuseAcpClientInfo? clientInfo}) = _MuseAcpInitializeParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpInitializeParamsFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpHttpHeader with _$MuseAcpHttpHeader {
  const factory({required String name, required String value}) = _MuseAcpHttpHeader;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpHttpHeaderFromJson(json);
}

/// An ACP `http` MCP server. The plugin passes only Sesori's.
@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpMcpServer with _$MuseAcpMcpServer {
  const factory({
    required String name,
    required String url,
    @Default(<MuseAcpHttpHeader>[]) List<MuseAcpHttpHeader> headers,
  }) = _MuseAcpMcpServer;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpMcpServerFromJson(json);
}

/// `session/new` and `session/load` params.
@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpSessionParams with _$MuseAcpSessionParams {
  const factory({
    /// Absent on `session/new`.
    required String? sessionId,
    required String cwd,
    @Default(<MuseAcpMcpServer>[]) List<MuseAcpMcpServer> mcpServers,
  }) = _MuseAcpSessionParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpSessionParamsFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpListParams with _$MuseAcpListParams {
  const factory({required String? cwd, required String? cursor}) = _MuseAcpListParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpListParamsFromJson(json);
}

@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: false)
sealed class MuseAcpPromptBlock with _$MuseAcpPromptBlock {
  const factory text({required String text}) = MuseAcpTextPromptBlock;

  const factory image({required String data, required String mimeType}) = MuseAcpImagePromptBlock;

  @FreezedUnionValue("resource_link")
  const factory resourceLink({required String uri, required String? name}) = MuseAcpResourceLinkPromptBlock;

  const factory unknown() = MuseAcpUnknownPromptBlock;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpPromptBlockFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpPromptParams with _$MuseAcpPromptParams {
  const factory({required String sessionId, required List<MuseAcpPromptBlock> prompt}) = _MuseAcpPromptParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpPromptParamsFromJson(json);
}

/// `session/cancel` params.
@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpSessionRef with _$MuseAcpSessionRef {
  const factory({required String sessionId}) = _MuseAcpSessionRef;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpSessionRefFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpSetConfigOptionParams with _$MuseAcpSetConfigOptionParams {
  const factory({required String sessionId, required String configId, required String value}) =
      _MuseAcpSetConfigOptionParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpSetConfigOptionParamsFromJson(json);
}

enum MuseAcpPermissionOutcomeKind() {
  selected,
  cancelled,
  unknown,
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpPermissionOutcome with _$MuseAcpPermissionOutcome {
  const factory({
    @JsonKey(unknownEnumValue: MuseAcpPermissionOutcomeKind.unknown) required MuseAcpPermissionOutcomeKind outcome,
    required String? optionId,
  }) = _MuseAcpPermissionOutcome;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpPermissionOutcomeFromJson(json);
}

/// The plugin's answer to `session/request_permission`.
@Freezed(fromJson: true, toJson: false)
sealed class MuseAcpPermissionResult with _$MuseAcpPermissionResult {
  const factory({required MuseAcpPermissionOutcome outcome}) = _MuseAcpPermissionResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpPermissionResultFromJson(json);
}

// ---------------------------------------------------------------------------
// Written: what the endpoint answers
// ---------------------------------------------------------------------------

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpPromptCapabilities with _$MuseAcpPromptCapabilities {
  const factory({required bool image, required bool embeddedContext}) = _MuseAcpPromptCapabilities;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpSessionCapabilities with _$MuseAcpSessionCapabilities {
  /// [list] is an empty object: ACP marks support by presence.
  const factory({required Map<String, Object?> list}) = _MuseAcpSessionCapabilities;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpAgentCapabilities with _$MuseAcpAgentCapabilities {
  const factory({
    required bool loadSession,
    required MuseAcpPromptCapabilities promptCapabilities,
    required MuseAcpSessionCapabilities sessionCapabilities,
  }) = _MuseAcpAgentCapabilities;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpInitializeResult with _$MuseAcpInitializeResult {
  const factory({required int protocolVersion, required MuseAcpAgentCapabilities agentCapabilities}) =
      _MuseAcpInitializeResult;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpConfigValue with _$MuseAcpConfigValue {
  const factory({required String value, required String name}) = _MuseAcpConfigValue;
}

enum MuseAcpConfigOptionType() {
  select,
}

/// One ACP config option: Muse's model, or its reasoning effort.
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpConfigOption with _$MuseAcpConfigOption {
  const factory({
    required String id,
    required String name,
    required String category,
    required MuseAcpConfigOptionType type,
    required String? currentValue,
    required List<MuseAcpConfigValue> options,
  }) = _MuseAcpConfigOption;
}

/// `session/new`, `session/load` and `session/set_config_option` result.
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpSessionResult with _$MuseAcpSessionResult {
  const factory({required String? sessionId, required List<MuseAcpConfigOption> configOptions}) = _MuseAcpSessionResult;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum MuseAcpStopReason() {
  endTurn,
  cancelled,
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpPromptResult with _$MuseAcpPromptResult {
  const factory({required MuseAcpStopReason stopReason}) = _MuseAcpPromptResult;
}

/// The ACP `type` of the content blocks Sesori writes. Freezed drops a
/// single-constructor union's key, so each block carries it as a field.
enum MuseAcpContentType() {
  text,
  content,
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpContent with _$MuseAcpContent {
  const factory text({required String text, @Default(MuseAcpContentType.text) MuseAcpContentType type}) =
      MuseAcpTextContent;
}

/// A tool call's output, wrapped as ACP `content`.
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpToolContent with _$MuseAcpToolContent {
  const factory content({
    required MuseAcpContent content,
    @Default(MuseAcpContentType.content) MuseAcpContentType type,
  }) = MuseAcpToolTextContent;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum MuseAcpToolStatus() {
  pending,
  inProgress,
  completed,
  failed,
}

/// The Muse tool a tool update is for, in its `_meta`. `MuseEventMapper`
/// reads it back.
@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpToolMeta with _$MuseAcpToolMeta {
  const factory({required String? museTool}) = _MuseAcpToolMeta;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpToolMetaFromJson(json);
}

/// The arguments of Muse's `bash` tool, read back from a tool update's
/// `rawInput`.
@Freezed(fromJson: true, toJson: false, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpShellInput with _$MuseAcpShellInput {
  const factory({required String? command}) = _MuseAcpShellInput;

  factory fromJson(Map<String, dynamic> json) => _$MuseAcpShellInputFromJson(json);
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpCommand with _$MuseAcpCommand {
  const factory({required String name, required String description}) = _MuseAcpCommand;
}

@Freezed(
  unionKey: "sessionUpdate",
  unionValueCase: FreezedUnionCase.snake,
  fromJson: false,
  toJson: true,
  copyWith: false,
  equal: false,
  toStringOverride: false,
)
sealed class MuseAcpUpdate with _$MuseAcpUpdate {
  const factory agentMessageChunk({required MuseAcpContent content, required String messageId}) =
      MuseAcpAgentMessageChunk;

  const factory agentThoughtChunk({required MuseAcpContent content, required String messageId}) =
      MuseAcpAgentThoughtChunk;

  const factory userMessageChunk({required MuseAcpContent content, required String messageId}) =
      MuseAcpUserMessageChunk;

  const factory toolCall({
    required String toolCallId,
    required String title,
    required MuseAcpToolStatus status,
    required Map<String, dynamic>? rawInput,
    required List<MuseAcpToolContent> content,
    @JsonKey(name: "_meta") required MuseAcpToolMeta meta,
  }) = MuseAcpToolCall;

  const factory toolCallUpdate({
    required String toolCallId,
    required String? title,
    required MuseAcpToolStatus status,
    required Map<String, dynamic>? rawInput,
    required List<MuseAcpToolContent>? content,
    @JsonKey(name: "_meta") required MuseAcpToolMeta meta,
  }) = MuseAcpToolCallUpdate;

  const factory sessionInfoUpdate({required String title}) = MuseAcpSessionInfoUpdate;

  const factory availableCommandsUpdate({required List<MuseAcpCommand> availableCommands}) =
      MuseAcpAvailableCommandsUpdate;
}

/// `session/update` params.
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpSessionNotification with _$MuseAcpSessionNotification {
  const factory({required String sessionId, required MuseAcpUpdate update}) = _MuseAcpSessionNotification;
}

@JsonEnum(fieldRename: FieldRename.snake)
enum MuseAcpPermissionOptionKind() {
  allowOnce,
  allowAlways,
  rejectOnce,
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpPermissionOption with _$MuseAcpPermissionOption {
  const factory({required String optionId, required String name, required MuseAcpPermissionOptionKind kind}) =
      _MuseAcpPermissionOption;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpPermissionToolCall with _$MuseAcpPermissionToolCall {
  const factory({required String toolCallId, required String title, required String kind}) = _MuseAcpPermissionToolCall;
}

/// `session/request_permission` params.
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpPermissionRequest with _$MuseAcpPermissionRequest {
  const factory({
    required String sessionId,
    required MuseAcpPermissionToolCall toolCall,
    required List<MuseAcpPermissionOption> options,
  }) = _MuseAcpPermissionRequest;
}

/// `$/cancel_request` params: withdraws a permission request Muse settled
/// itself.
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseAcpCancelRequest with _$MuseAcpCancelRequest {
  const factory({required Object requestId}) = _MuseAcpCancelRequest;
}
