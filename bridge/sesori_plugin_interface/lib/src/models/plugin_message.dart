import "package:freezed_annotation/freezed_annotation.dart";

import "plugin_command_invocation.dart";

part "plugin_message.freezed.dart";

part "plugin_message.g.dart";

/// Maximum length for tool output sent to mobile.
/// Mobile truncates to this length anyway, so we truncate at the source.
const maxToolOutputLength = 500;

/// Normalizes untrusted attachment metadata to a display-safe basename.
String? normalizePluginMessageAttachmentFilename({required String? filename}) {
  const maxCharacters = 255;
  final normalized = filename?.trim().replaceAll(r"\", "/");
  if (normalized == null || normalized.isEmpty) return null;
  final segments = normalized.split("/").where((segment) => segment.isNotEmpty);
  return segments.isEmpty ? null : String.fromCharCodes(segments.last.runes.take(maxCharacters));
}

@JsonEnum()
enum PluginMessagePartType() {
  @JsonValue("text")
  text,
  @JsonValue("reasoning")
  reasoning,
  @JsonValue("tool")
  tool,
  @JsonValue("subtask")
  subtask,
  @JsonValue("step-start")
  stepStart,
  @JsonValue("step-finish")
  stepFinish,
  @JsonValue("file")
  file,
  @JsonValue("snapshot")
  snapshot,
  @JsonValue("patch")
  patch,
  @JsonValue("agent")
  agent,
  @JsonValue("retry")
  retry,
  @JsonValue("compaction")
  compaction,
  @JsonValue("unknown")
  unknown;

  /// Whether this part type is visible to mobile (rendered in the UI).
  bool get isVisible => this != snapshot && this != patch && this != unknown;
}

@freezed
sealed class PluginMessageWithParts with _$PluginMessageWithParts {
  const factory({
    required PluginMessage info,
    required List<PluginMessagePart> parts,
  }) = _PluginMessageWithParts;
}

@Freezed(unionKey: "type")
sealed class const PluginMessagePart._() with _$PluginMessagePart {
  @FreezedUnionValue("text")
  const factory text({
    required String id,
    required String sessionID,
    required String messageID,
    required String text,
  }) = PluginMessagePartText;

  @FreezedUnionValue("reasoning")
  const factory reasoning({
    required String id,
    required String sessionID,
    required String messageID,
    required String text,
  }) = PluginMessagePartReasoning;

  @FreezedUnionValue("tool")
  const factory tool({
    required String id,
    required String sessionID,
    required String messageID,
    required String? tool,
    required PluginToolState state,

    /// The Sesori MCP tool this part calls, by its bare name such as
    /// `send_page`, whatever name the harness gives it. Null for every other
    /// tool, and wherever the harness hides which server a tool belongs to.
    required String? sesoriTool,
  }) = PluginMessagePartTool;

  @FreezedUnionValue("subtask")
  const factory subtask({
    required String id,
    required String sessionID,
    required String messageID,
    required String prompt,
    required String description,
    required String agent,

    /// The subtask's own lifecycle, when the backend reports one.
    required PluginToolState? taskState,

    /// The backend session hosting this subtask's work, when the backend
    /// exposes one. The bridge translates it to a bridge session id.
    required String? childSessionID,
  }) = PluginMessagePartSubtask;

  @FreezedUnionValue("step-start")
  const factory stepStart({required String id, required String sessionID, required String messageID}) =
      PluginMessagePartStepStart;

  @FreezedUnionValue("step-finish")
  const factory stepFinish({required String id, required String sessionID, required String messageID}) =
      PluginMessagePartStepFinish;

  @FreezedUnionValue("file")
  const factory file({
    required String id,
    required String sessionID,
    required String messageID,
    required PluginMessageAttachment attachment,
  }) = PluginMessagePartFile;

  @FreezedUnionValue("snapshot")
  const factory snapshot({required String id, required String sessionID, required String messageID}) =
      PluginMessagePartSnapshot;

  @FreezedUnionValue("patch")
  const factory patch({required String id, required String sessionID, required String messageID}) =
      PluginMessagePartPatch;

  @FreezedUnionValue("agent")
  const factory agent({
    required String id,
    required String sessionID,
    required String messageID,
    required String agentName,
  }) = PluginMessagePartAgent;

  @FreezedUnionValue("retry")
  const factory retry({
    required String id,
    required String sessionID,
    required String messageID,
    required int attempt,
    required String retryError,
  }) = PluginMessagePartRetry;

  /// The harness compacts its context here: running, completed or failed.
  @FreezedUnionValue("compaction")
  const factory compaction({
    required String id,
    required String sessionID,
    required String messageID,

    /// How far the compaction got.
    required PluginCompactionState compactionState,
  }) = PluginMessagePartCompaction;

  @FreezedUnionValue("unknown")
  const factory unknown({required String id, required String sessionID, required String messageID}) =
      PluginMessagePartUnknown;

  @JsonKey(includeFromJson: false, includeToJson: false)
  PluginMessagePartType get type => switch (this) {
    PluginMessagePartText() => PluginMessagePartType.text,
    PluginMessagePartReasoning() => PluginMessagePartType.reasoning,
    PluginMessagePartTool() => PluginMessagePartType.tool,
    PluginMessagePartSubtask() => PluginMessagePartType.subtask,
    PluginMessagePartStepStart() => PluginMessagePartType.stepStart,
    PluginMessagePartStepFinish() => PluginMessagePartType.stepFinish,
    PluginMessagePartFile() => PluginMessagePartType.file,
    PluginMessagePartSnapshot() => PluginMessagePartType.snapshot,
    PluginMessagePartPatch() => PluginMessagePartType.patch,
    PluginMessagePartAgent() => PluginMessagePartType.agent,
    PluginMessagePartRetry() => PluginMessagePartType.retry,
    PluginMessagePartCompaction() => PluginMessagePartType.compaction,
    PluginMessagePartUnknown() => PluginMessagePartType.unknown,
  };

  static PluginMessagePart fromText({
    required String id,
    required String sessionID,
    required String messageID,
    required String text,
  }) => .text(id: id, sessionID: sessionID, messageID: messageID, text: text);

  static PluginMessagePart fromThinking({
    required String id,
    required String sessionID,
    required String messageID,
    required String text,
  }) => .reasoning(id: id, sessionID: sessionID, messageID: messageID, text: text);

  static PluginMessagePart fromTool({
    required String id,
    required String sessionID,
    required String messageID,
    required String tool,
    required PluginToolState state,
    required String? sesoriTool,
  }) => .tool(id: id, sessionID: sessionID, messageID: messageID, tool: tool, state: state, sesoriTool: sesoriTool);
}

/// A backend-normalized attachment that is safe to expose outside the plugin.
@Freezed(unionKey: "source", toStringOverride: false)
sealed class PluginMessageAttachment with _$PluginMessageAttachment {
  @FreezedUnionValue("inline_image")
  const factory inlineImage({
    required String mime,
    required String base64,
    required String? filename,
  }) = PluginMessageAttachmentInlineImage;

  @FreezedUnionValue("remote_url")
  const factory remoteUrl({
    required String mime,
    required Uri url,
    required String? filename,
  }) = PluginMessageAttachmentRemoteUrl;

  const factory metadata({
    required String mime,
    required String? filename,
  }) = PluginMessageAttachmentMetadata;
}

/// Lifecycle status of a tool invocation, and of a subtask that reports one.
/// Mirrors the OpenCode `ToolState`
/// union discriminator so consumers switch on enum members instead of
/// matching magic strings. The `@JsonValue`s keep the wire form
/// (`"pending"`, `"running"`, …) unchanged.
@JsonEnum()
enum PluginToolStatus() {
  @JsonValue("pending")
  pending,
  @JsonValue("running")
  running,
  @JsonValue("completed")
  completed,
  @JsonValue("error")
  error,
  @JsonValue("cancelled")
  cancelled,
  @JsonValue("unknown")
  unknown;

  /// Whether this is an end state.
  ///
  /// Exhaustive so a status added later must be classified deliberately: an
  /// end state misread as live leaves the call reported as running forever.
  bool get isTerminal => switch (this) {
    pending || running => false,
    completed || error || cancelled || unknown => true,
  };
}

@freezed
sealed class PluginToolState with _$PluginToolState {
  const factory({
    required PluginToolStatus status,
    required String? title,
    required String? shellCommand,
    required String? output,
    required String? error,
    required List<PluginMessageAttachment> attachments,
  }) = _PluginToolState;
}

/// What started a context compaction. Plugins map their own vocabulary to
/// these values and report null when the harness does not say.
@JsonEnum()
enum PluginCompactionTrigger() {
  manual,
  auto,
}

/// How far one context compaction got.
@Freezed(unionKey: "status")
sealed class PluginCompactionState with _$PluginCompactionState {
  /// Compacting now. [summary] is the text written so far, when the harness
  /// streams it.
  @FreezedUnionValue("running")
  const factory running({required String? summary}) = PluginCompactionStateRunning;

  /// Compacted. [summary] is the continuation summary and [freedTokens] the
  /// context released, each null when the harness does not report it.
  @FreezedUnionValue("completed")
  const factory completed({
    required String? summary,
    required int? freedTokens,
    required PluginCompactionTrigger? trigger,
  }) = PluginCompactionStateCompleted;

  /// The compaction ended without compacting. Plugins parse the harness's
  /// error into [reason], null for any cause they do not recognize, and log
  /// the raw error themselves.
  @FreezedUnionValue("failed")
  const factory failed({required PluginCompactionFailureReason? reason}) = PluginCompactionStateFailed;
}

/// Why a context compaction failed, for the causes a plugin recognizes in its
/// harness's error.
@JsonEnum()
enum PluginCompactionFailureReason() {
  /// The conversation is too short to summarize.
  nothingToCompact,

  /// Nothing new has happened since the last compaction.
  alreadyCompacted,

  /// The user or the harness stopped it.
  cancelled,
}

/// Identifies who authored a plugin's non-user message envelope.
///
/// [unknown] lets a plugin preserve uncertain attribution without presenting
/// the message as agent-authored.
@JsonEnum()
enum PluginMessageSender() {
  agent,
  system,
  unknown,
}

/// Why a [PluginMessageError] ended its turn.
@JsonEnum()
enum PluginErrorKind() {
  /// The turn failed.
  failure,

  /// The user stopped the turn. A plugin marks only the stops its harness
  /// reports as user aborts.
  stopped,

  /// The user did not allow a step, and that ended the turn. Never used where
  /// the agent went on after the refusal.
  permissionRefused,
}

/// Sealed class representing a plugin-level message.
///
/// Three variants:
/// - [PluginMessageUser]: a message sent by the user
/// - [PluginMessageAssistant]: a non-user message with explicit sender attribution
/// - [PluginMessageError]: a turn that failed with an error or that the user
///   stopped
///
/// The JSON serialization uses `"role"` as the union key.
@Freezed(unionKey: "role")
sealed class PluginMessage with _$PluginMessage {
  const factory user({
    required String id,
    required String sessionID,
    required String? agent,
    required PluginMessageTime? time,

    /// The `sendPrompt`/`sendCommand` prompt id this message fulfilled, when
    /// known. Attached on the live event that consumes a queued prompt so
    /// clients can swap the queued bubble for this message atomically.
    /// History reads that cannot reconstruct it carry null.
    required String? promptId,

    /// The command, skill or MCP prompt this message ran, when the backend's
    /// own record names it. Bridge core names the commands it sent itself, so
    /// a plugin sets this only from what its backend recorded; its value wins
    /// over the bridge's.
    required PluginCommandInvocation? invocation,
  }) = PluginMessageUser;

  const factory assistant({
    required String id,
    required String sessionID,
    required String? agent,
    required String? modelID,
    required String? providerID,
    required String? variant,
    required PluginMessageSender sender,
    required PluginMessageTime? time,
  }) = PluginMessageAssistant;

  const factory error({
    required String id,
    required String sessionID,
    required String? agent,
    required String? modelID,
    required String? providerID,
    required String? variant,
    required String errorName,

    /// Backend-provided error text must be preserved verbatim when present.
    /// A plugin may synthesize a fallback only when its backend supplied no text.
    required String errorMessage,

    /// Why the turn ended.
    required PluginErrorKind kind,
    required PluginMessageTime? time,
  }) = PluginMessageError;
}

/// Lifecycle timestamps for a [PluginMessage], in milliseconds since the
/// Unix epoch. Mirrors [PluginSessionTime].
@freezed
sealed class PluginMessageTime with _$PluginMessageTime {
  const factory({
    required int created,
    required int? completed,
  }) = _PluginMessageTime;
}
