// Typed `muse serve` protocol (MSP) messages: only the requests, results and
// notifications the Muse Code plugin sends or reads. Field names follow
// `muse schema generate-ts` for Muse 1.4.28; 1.5.1 and 1.5.5 only added fields and the `steered`
// compact status. MSP enums are open, so every enum read from Muse falls back to `unknown`.
import "package:acp_plugin/acp_plugin.dart" show logUnknownOptionKind;
import "package:freezed_annotation/freezed_annotation.dart";

import "../../muse_identity.dart";

part "muse_serve_protocol.freezed.dart";
part "muse_serve_protocol.g.dart";

/// MSP method and notification names.
abstract final class MuseServeMethods() {
  static const String initialize = "initialize";
  static const String initialized = "initialized";
  static const String sessionStart = "session/start";
  static const String sessionResume = "session/resume";
  static const String sessionRead = "session/read";
  static const String sessionList = "session/list";
  static const String sessionCompact = "session/compact";
  static const String sessionSetModel = "session/setModel";
  static const String sessionSetReasoningEffort = "session/setReasoningEffort";
  static const String turnStart = "turn/start";
  static const String turnInterrupt = "turn/interrupt";
  static const String modelList = "model/list";
  static const String approvalDecide = "approval/decide";

  static const String itemStarted = "item/started";
  static const String itemUpdated = "item/updated";
  static const String itemCompleted = "item/completed";
  static const String itemDelta = "item/delta";
  static const String turnCompleted = "turn/completed";
  static const String sessionNameChanged = "session/nameChanged";
  static const String approvalResolved = "approval/resolved";

  /// Server request asking the client to approve a tool action.
  static const String approvalRequest = "approval/request";
}

// ---------------------------------------------------------------------------
// Enums
// ---------------------------------------------------------------------------

/// The capability that lets a client pass its own MCP servers on
/// `session/start` and `session/resume`.
enum MuseCapability() {
  sessionMcp,
  unknown,
}

enum MuseMcpTransport() {
  streamableHttp,
}

/// How `session/resume` should return history. Only `inline` (the items
/// themselves) is used.
enum MuseHistoryPreference() {
  inline,
}

enum MuseHistoryMode() {
  anchoredSnapshot,
  inline,
  snapshot,
  none,
  unknown,
}

/// The item kinds the plugin maps. Every other kind (subagents, workflows,
/// notices, ...) parses as [unknown] and is skipped.
enum MuseItemKind() {
  userMessage,
  agentMessage,
  reasoning,
  toolCall,
  compaction,
  unknown,
}

enum MuseItemStatus() {
  inProgress,
  completed,
  failed,
  cancelled,
  rejected,
  timedOut,
  unknown,
}

enum MuseTurnTerminal() {
  completed,
  failed,
  cancelled,
  unknown,
}

enum MuseTurnErrorKind() {
  stepLimit,
  configError,
  projectionError,
  logError,
  workflowLaunchError,
  environmentError,
  modelError,
  launchError,
  authRequired,
  mcpLinkError,
  reasoningReplayRefused,
  contextOverflow,
  unknown,
}

enum MuseReasoningEffort() {
  none,
  minimal,
  low,
  medium,
  high,
  xhigh,
  max,
  ultra,
  unknown,
}

/// `session/compact` ack: compaction runs after the ack, except a `noop`.
enum MuseCompactStatus() {
  accepted,
  queued,
  noop,

  /// 1.5.1: a run is active, and the compaction runs at its next model-call
  /// boundary.
  steered,
  unknown,
}

/// How a `compaction` item ended.
enum MuseCompactionOutcome() {
  compacted,
  noop,
  failed,
  cancelled,
  unknown,
}

enum MuseApprovalDecision() {
  approved,
  approvedForSession,
  approvedPolicyAmendment,
  denied,
  deniedPolicyAmendment,
  timedOut,
  abort,
  unknown,
}

// ---------------------------------------------------------------------------
// Requests (sent)
// ---------------------------------------------------------------------------

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseClientInfo with _$MuseClientInfo {
  /// [name] must match `^[a-z0-9_]+$`.
  const factory({required String name, required String version}) = _MuseClientInfo;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseClientCapabilities with _$MuseClientCapabilities {
  const factory({
    required bool experimentalApi,

    /// Absent means capable, so it is always sent: the plugin has no dialog
    /// for Muse's ask-the-user requests.
    required bool userInputDialogs,
    required List<MuseCapability> requestedCapabilities,
  }) = _MuseClientCapabilities;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseInitializeParams with _$MuseInitializeParams {
  const factory({
    required MuseClientInfo clientInfo,
    required MuseClientCapabilities capabilities,
  }) = _MuseInitializeParams;
}

/// One session MCP server. Only streamable HTTP is used: Sesori's own server.
@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionMcpServer with _$MuseSessionMcpServer {
  const factory({
    required MuseMcpTransport transport,
    required String url,
    required Map<String, String> headers,
  }) = _MuseSessionMcpServer;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionConfig with _$MuseSessionConfig {
  const factory({
    /// Experimental in 1.4.28: admits exactly [mcpServers] without trusting
    /// the workspace. Needs the `sessionMcp` capability and
    /// `MUSE_EXPERIMENTAL_SESSION_MCP_ADMISSION=on` on the process.
    required bool admitSessionMcpServers,
    required Map<String, MuseSessionMcpServer> mcpServers,
  }) = _MuseSessionConfig;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionStartParams with _$MuseSessionStartParams {
  const factory({
    required String commandId,
    required String workspaceRoot,
    required MuseSessionConfig? config,
  }) = _MuseSessionStartParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionResumeParams with _$MuseSessionResumeParams {
  const factory({
    required String commandId,
    required String sessionId,
    required MuseHistoryPreference history,
    required MuseSessionConfig? config,
  }) = _MuseSessionResumeParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionReadParams with _$MuseSessionReadParams {
  const factory({
    required String sessionId,

    /// Muse 1.4.28 leaves the items out unless this is `false`.
    required bool excludeItems,
  }) = _MuseSessionReadParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionListParams with _$MuseSessionListParams {
  const factory({required String? workspaceRoot, required String? cursor}) = _MuseSessionListParams;
}

@Freezed(unionKey: "type", fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseTurnInputPart with _$MuseTurnInputPart {
  const factory text({required String text}) = MuseTextInputPart;

  const factory image({required String base64Data, required String mediaType}) = MuseImageInputPart;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseTurnStartParams with _$MuseTurnStartParams {
  const factory({
    required String commandId,
    required String sessionId,
    required List<MuseTurnInputPart> input,
  }) = _MuseTurnStartParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseTurnInterruptParams with _$MuseTurnInterruptParams {
  const factory({required String commandId, required String sessionId, required String turnId}) =
      _MuseTurnInterruptParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionCompactParams with _$MuseSessionCompactParams {
  const factory({required String commandId, required String sessionId}) = _MuseSessionCompactParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseModelListParams with _$MuseModelListParams {
  const factory({required String? sessionId}) = _MuseModelListParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseModelSelection with _$MuseModelSelection {
  const factory({required String modelId}) = _MuseModelSelection;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionSetModelParams with _$MuseSessionSetModelParams {
  const factory({required String commandId, required String sessionId, required MuseModelSelection model}) =
      _MuseSessionSetModelParams;
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseSessionSetReasoningEffortParams with _$MuseSessionSetReasoningEffortParams {
  const factory({
    required String commandId,
    required String sessionId,
    required MuseReasoningEffort reasoningEffort,
  }) = _MuseSessionSetReasoningEffortParams;
}

/// Names the approval stage a decision answers; a stale one is refused.
@Freezed(fromJson: true, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseApprovalRequirementRef with _$MuseApprovalRequirementRef {
  const factory({required String approvalId, required int sourceIndex}) = _MuseApprovalRequirementRef;

  factory fromJson(Map<String, dynamic> json) => _$MuseApprovalRequirementRefFromJson(json);
}

@Freezed(fromJson: false, toJson: true, copyWith: false, equal: false, toStringOverride: false)
sealed class MuseApprovalDecideParams with _$MuseApprovalDecideParams {
  const factory({
    required String commandId,
    required String sessionId,
    required String approvalId,
    required String choiceId,
    required MuseApprovalRequirementRef requirementId,
  }) = _MuseApprovalDecideParams;
}

// ---------------------------------------------------------------------------
// Results and notifications (read)
// ---------------------------------------------------------------------------

@Freezed(fromJson: true, toJson: false)
sealed class MuseInitializeResult with _$MuseInitializeResult {
  const factory({
    @JsonKey(unknownEnumValue: MuseCapability.unknown)
    @Default(<MuseCapability>[])
    List<MuseCapability> grantedCapabilities,
  }) = _MuseInitializeResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseInitializeResultFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseSession with _$MuseSession {
  const factory({
    required String sessionId,
    required String? workspaceRoot,
    required String? modelId,

    /// Muse's session name: a generated two-word name (`"vivid-umbra"`) until
    /// renamed. Muse's ACP facade used it as the title, so it stays the title.
    required String? name,
    required String? updatedAt,
  }) = _MuseSession;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionStartResult with _$MuseSessionStartResult {
  const factory({
    required MuseSession session,

    /// Experimental echo of the servers admitted from `config.mcpServers`.
    @Default(<String>[]) List<String> admittedSessionMcpServers,
  }) = _MuseSessionStartResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionStartResultFromJson(json);
}

/// A finished `bash` step's `visibleOutput` is this result as JSON; while the
/// command runs it is the plain output.
@Freezed(fromJson: true, toJson: false)
sealed class MuseShellResult with _$MuseShellResult {
  const factory({required String output}) = _MuseShellResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseShellResultFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseToolDisplayLabel with _$MuseToolDisplayLabel {
  const factory({required String active, required String done, required String neutral}) = _MuseToolDisplayLabel;

  factory fromJson(Map<String, dynamic> json) => _$MuseToolDisplayLabelFromJson(json);
}

/// One transcript item. MSP sends a single flat shape for every kind; the
/// fields that apply depend on [kind].
@Freezed(fromJson: true, toJson: false)
sealed class MuseItem with _$MuseItem {
  const factory({
    required String itemId,
    @JsonKey(unknownEnumValue: MuseItemKind.unknown) required MuseItemKind kind,
    @JsonKey(unknownEnumValue: MuseItemStatus.unknown) required MuseItemStatus status,
    required String? turnId,

    /// `userMessage` prompt or `agentMessage` reply.
    required String? text,

    /// `reasoning` summary parts.
    required List<String>? summary,

    /// `toolCall` fields.
    required String? tool,
    required String? args,
    required String? callId,
    required String? visibleOutput,
    required String? failureReason,
    required MuseToolDisplayLabel? displayLabel,

    /// `compaction` fields, set on the terminal item: [reason] says why it
    /// was a no-op or failed (`"no_compactable_history"`).
    @JsonKey(unknownEnumValue: MuseCompactionOutcome.unknown) required MuseCompactionOutcome? outcome,
    required String? reason,
  }) = _MuseItem;

  factory fromJson(Map<String, dynamic> json) => _$MuseItemFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionHistory with _$MuseSessionHistory {
  const factory({
    @JsonKey(unknownEnumValue: MuseHistoryMode.unknown) required MuseHistoryMode mode,
    required List<MuseItem>? items,
  }) = _MuseSessionHistory;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionHistoryFromJson(json);
}

/// `session/resume` result.
@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionResumeResult with _$MuseSessionResumeResult {
  const factory({
    required MuseSession session,
    required MuseSessionHistory history,
    @Default(<String>[]) List<String> admittedSessionMcpServers,
  }) = _MuseSessionResumeResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionResumeResultFromJson(json);
}

/// `session/read` result.
@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionReadResult with _$MuseSessionReadResult {
  const factory({required MuseSession session, required MuseSessionHistory history}) = _MuseSessionReadResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionReadResultFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionListResult with _$MuseSessionListResult {
  const factory({required List<MuseSession> sessions, required String? nextCursor}) = _MuseSessionListResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionListResultFromJson(json);
}

/// `turn/start` ack. [turnId] is authoritative: a queued prompt runs under it
/// later, so the turn's completion is matched on it.
@Freezed(fromJson: true, toJson: false)
sealed class MuseTurnStartResult with _$MuseTurnStartResult {
  const factory({required String turnId}) = _MuseTurnStartResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseTurnStartResultFromJson(json);
}

/// `session/compact` ack.
@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionCompactResult with _$MuseSessionCompactResult {
  const factory({
    @JsonKey(unknownEnumValue: MuseCompactStatus.unknown) required MuseCompactStatus status,

    /// Why a `noop` did nothing (`"no_compactable_history"`).
    required String? reason,
  }) = _MuseSessionCompactResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionCompactResultFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseModelInfo with _$MuseModelInfo {
  const factory({
    required String modelId,
    required String? displayLabel,
    @Default(false) bool isActive,
    @Default(false) bool isDefault,
    @JsonKey(unknownEnumValue: MuseReasoningEffort.unknown) required MuseReasoningEffort? defaultReasoningEffort,

    /// The reasoning efforts this model accepts. Muse sends the string
    /// `"unknown"` instead of a list when they are unavailable; that reads as
    /// none, and the model stays selectable.
    @JsonKey(fromJson: _effortVariantsFromJson) @Default(<MuseReasoningEffort>[]) List<MuseReasoningEffort> variants,
  }) = _MuseModelInfo;

  factory fromJson(Map<String, dynamic> json) => _$MuseModelInfoFromJson(json);
}

List<MuseReasoningEffort> _effortVariantsFromJson(Object? raw) => switch (raw) {
  final List<Object?> efforts => [
    for (final effort in efforts)
      $enumDecode(_$MuseReasoningEffortEnumMap, effort, unknownValue: MuseReasoningEffort.unknown),
  ],
  _ => const <MuseReasoningEffort>[],
};

@Freezed(fromJson: true, toJson: false)
sealed class MuseModelListResult with _$MuseModelListResult {
  const factory({required List<MuseModelInfo> models}) = _MuseModelListResult;

  factory fromJson(Map<String, dynamic> json) => _$MuseModelListResultFromJson(json);
}

/// The session a notification belongs to, read before its method decides the
/// rest of its shape.
@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionScopedParams with _$MuseSessionScopedParams {
  const factory({required String? sessionId}) = _MuseSessionScopedParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionScopedParamsFromJson(json);
}

/// `item/started`, `item/updated` and `item/completed` params.
@Freezed(fromJson: true, toJson: false)
sealed class MuseItemEventParams with _$MuseItemEventParams {
  const factory({required String sessionId, required MuseItem item}) = _MuseItemEventParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseItemEventParamsFromJson(json);
}

/// A streaming append to an open item's field.
@Freezed(fromJson: true, toJson: false)
sealed class MuseItemDeltaParams with _$MuseItemDeltaParams {
  const factory({
    required String sessionId,
    required String itemId,
    required String delta,

    /// Dotted field path (`"summary.0"`, `"output"`); absent means `"text"`.
    required String? field,
  }) = _MuseItemDeltaParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseItemDeltaParamsFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseTurnError with _$MuseTurnError {
  const factory({
    @JsonKey(unknownEnumValue: MuseTurnErrorKind.unknown) required MuseTurnErrorKind kind,
    required String message,
  }) = _MuseTurnError;

  factory fromJson(Map<String, dynamic> json) => _$MuseTurnErrorFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseTurnCompletedParams with _$MuseTurnCompletedParams {
  const factory({
    required String sessionId,
    required String turnId,
    @JsonKey(unknownEnumValue: MuseTurnTerminal.unknown) required MuseTurnTerminal terminal,
    required MuseTurnError? error,
  }) = _MuseTurnCompletedParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseTurnCompletedParamsFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseSessionNameChangedParams with _$MuseSessionNameChangedParams {
  const factory({required String sessionId, required String name}) = _MuseSessionNameChangedParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseSessionNameChangedParamsFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseApprovalChoice with _$MuseApprovalChoice {
  const factory({
    required String choiceId,
    @JsonKey(fromJson: _approvalDecisionFromJson) required MuseApprovalDecision decision,
    required String label,
  }) = _MuseApprovalChoice;

  factory fromJson(Map<String, dynamic> json) => _$MuseApprovalChoiceFromJson(json);
}

MuseApprovalDecision _approvalDecisionFromJson(String name) {
  final decision = MuseApprovalDecision.values.asNameMap()[name] ?? MuseApprovalDecision.unknown;
  if (decision == MuseApprovalDecision.unknown) logUnknownOptionKind(harness: MusePluginIdentity.id, kind: name);
  return decision;
}

/// What an approval is about. `kind` is open-ended text in MSP.
@Freezed(fromJson: true, toJson: false)
sealed class MuseApprovalSubject with _$MuseApprovalSubject {
  const factory({
    required String kind,
    required String? command,
    required String? path,
    required String? target,
    required List<MuseApprovalStage>? stages,
  }) = _MuseApprovalSubject;

  factory fromJson(Map<String, dynamic> json) => _$MuseApprovalSubjectFromJson(json);
}

/// One part of a chained shell command. Muse asks about each part that needs
/// an answer on its own. The numbers are only shown, so a missing one must not
/// cost the question.
@Freezed(fromJson: true, toJson: false)
sealed class MuseApprovalStage with _$MuseApprovalStage {
  const factory({
    required MuseApprovalRequirementRef requirementId,
    required int? position,
    required int? totalStages,
  }) = _MuseApprovalStage;

  factory fromJson(Map<String, dynamic> json) => _$MuseApprovalStageFromJson(json);
}

/// `approval/request` server-request params. Muse sends it again for each
/// stage of a multi-stage approval, with a new [currentRequirementId].
@Freezed(fromJson: true, toJson: false)
sealed class MuseApprovalRequestParams with _$MuseApprovalRequestParams {
  const factory({
    required String approvalId,
    required String sessionId,
    required String turnId,
    required String toolCallId,
    required String toolName,
    required String rawArgs,
    required List<MuseApprovalChoice> availableChoices,
    required MuseApprovalRequirementRef currentRequirementId,
    required MuseApprovalSubject subject,
  }) = _MuseApprovalRequestParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseApprovalRequestParamsFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class MuseApprovalResolvedParams with _$MuseApprovalResolvedParams {
  const factory({required String sessionId, required String approvalId}) = _MuseApprovalResolvedParams;

  factory fromJson(Map<String, dynamic> json) => _$MuseApprovalResolvedParamsFromJson(json);
}
