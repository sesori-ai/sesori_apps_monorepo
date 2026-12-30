import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Log, sesoriMcpServerName, sesoriToolNameAfter;

import "../../models/grok_subagent_status.dart";

part "grok_session_notification_dto.freezed.dart";
part "grok_session_notification_dto.g.dart";

/// Grok session-extension protocol facts shared by live and replay collectors.
abstract final class GrokSessionProtocol() {
  static const String notificationMethod = "_x.ai/session_notification";
  static const String updateMethod = "_x.ai/session/update";
  static const String queueChangedMethod = "_x.ai/queue/changed";
  static const String _compactCommand = "/compact";

  /// The tokens a compaction freed. One that freed nothing (an empty session
  /// reports equal counts) has no count.
  static int? freedTokens({required int? tokensBefore, required int? tokensAfter}) =>
      tokensBefore != null && tokensAfter != null && tokensBefore > tokensAfter ? tokensBefore - tokensAfter : null;

  /// The message of a compaction row, shared by the live row and its replay
  /// so a history import keeps the row the user saw: an automatic compaction
  /// is keyed by its start event, a manual one by the `/compact` prompt.
  static String compactionMessageId({required String sessionId, required String key}) => "$sessionId-compaction-$key";

  /// Whether a running prompt's [text] is Grok's built-in `/compact`, with or
  /// without its optional instructions. A skill named `compact` is invoked
  /// under another name, so the bare command is always the built-in one.
  static bool isCompactCommand({required String? text}) =>
      text != null && (text == _compactCommand || text.startsWith("$_compactCommand "));
  static const String spawnSubagentToolName = "spawn_subagent";

  /// Grok runs MCP tools through its `use_tool` tool, whose input names the
  /// tool as `<server>__<tool>`.
  static const String useToolName = "use_tool";
  static const String _sesoriToolPrefix = "${sesoriMcpServerName}__";

  /// The bare Sesori tool name a `use_tool` input's [toolName] runs, or null.
  /// Sesori's tool names are snake case without a double underscore, so a
  /// tool of another server whose name only starts with `sesori_bridge` never
  /// matches.
  static String? sesoriToolOfUseTool({required String toolName}) =>
      sesoriToolNameAfter(prefix: _sesoriToolPrefix, qualifiedName: toolName);
  static const String defaultSubagentType = "general-purpose";
  static const String autonomousTurnPromptPrefix = "subagent-completed-";

  /// Exact typed classifier for the generic tool call replaced by Grok's
  /// lifecycle-owned subtask tile.
  static bool isSpawnSubagentUpdate({required Map<String, dynamic> update}) {
    final rawMeta = update["_meta"];
    if (rawMeta is! Map) return false;
    try {
      return GrokToolCallMetaDto.fromJson(rawMeta.cast<String, dynamic>()).tool?.name == spawnSubagentToolName;
    } on Object catch (error, stackTrace) {
      Log.w("[grok] tool call metadata could not be parsed; rendering a tool card", error, stackTrace);
      return false;
    }
  }
}

/// Params shared by Grok Build's live `_x.ai/session_notification` and
/// replay/autonomous `_x.ai/session/update` forms: the owning session and an
/// internally tagged update. Only sub-agent lifecycle, autonomous-settlement
/// and compaction variants are modeled; every other `sessionUpdate` is
/// [GrokSubagentUpdateUnknown].
@Freezed(fromJson: true, toJson: false)
sealed class GrokSessionNotificationDto with _$GrokSessionNotificationDto {
  const factory({
    required String sessionId,
    required GrokSubagentUpdate update,
    @JsonKey(name: "_meta") required GrokEventMetaDto? meta,
  }) = _GrokSessionNotificationDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokSessionNotificationDtoFromJson(json);
}

/// Grok's sub-agent lifecycle and autonomous parent-settlement updates. The
/// envelope's `sessionId` owns the update; for sub-agent variants it is the
/// parent, while `subagentId` equals the child session id on 1.0.5 and is kept
/// because the cancel request names it.
@Freezed(
  unionKey: "sessionUpdate",
  unionValueCase: FreezedUnionCase.snake,
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: false,
)
sealed class GrokSubagentUpdate with _$GrokSubagentUpdate {
  const factory subagentSpawned({
    @JsonKey(name: "subagent_id") required String subagentId,
    @JsonKey(name: "child_session_id") required String childSessionId,
    @JsonKey(name: "subagent_type") required String? subagentType,
    required String? description,

    /// The model the child runs on, which may differ from the root's.
    required String? model,
  }) = GrokSubagentSpawned;

  const factory subagentProgress({
    @JsonKey(name: "subagent_id") required String subagentId,
  }) = GrokSubagentProgress;

  const factory subagentFinished({
    @JsonKey(name: "subagent_id") required String subagentId,
    @JsonKey(name: "child_session_id") required String childSessionId,
    @JsonKey(unknownEnumValue: GrokSubagentStatus.unknown) required GrokSubagentStatus status,
    required String? output,
    required String? error,
    @JsonKey(name: "will_wake") required bool? willWake,
  }) = GrokSubagentFinished;

  const factory turnCompleted({
    @JsonKey(name: "prompt_id") required String? promptId,
  }) = GrokTurnCompleted;

  /// An automatic compaction started (verified 1.0.30). Grok also sends
  /// `tokens_used`, `context_window`, `percentage` and `reason`, which no
  /// Sesori state depends on. A manual `/compact` sends no start.
  const factory autoCompactStarted() = GrokAutoCompactStarted;

  /// A compaction finished, automatic or manual despite the name (verified
  /// 1.0.30). `summary_preview` was null in every probe, so it is not read.
  const factory autoCompactCompleted({
    @JsonKey(name: "tokens_before") required int? tokensBefore,
    @JsonKey(name: "tokens_after") required int? tokensAfter,
  }) = GrokAutoCompactCompleted;

  /// An automatic compaction failed (verified 1.0.30). A request retry
  /// starts a new one; a failed manual `/compact` fails its prompt instead.
  const factory autoCompactFailed({required String? error}) = GrokAutoCompactFailed;

  const factory unknown() = GrokSubagentUpdateUnknown;

  factory fromJson(Map<String, dynamic> json) => _$GrokSubagentUpdateFromJson(json);
}

/// The usage side of a `turn_completed`, read apart from [GrokTurnCompleted] so
/// a damaged count can never keep the turn from ending.
@Freezed(fromJson: true, toJson: false)
sealed class GrokEndedTurnUsageDto with _$GrokEndedTurnUsageDto {
  const factory({
    required GrokEndedTurnUsageUpdateDto update,
    @JsonKey(name: "_meta") required GrokReplayMetaDto? meta,
  }) = _GrokEndedTurnUsageDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokEndedTurnUsageDtoFromJson(json);
}

/// Grok leaves [usage] out when no model call of the turn finished (verified
/// 2.0.25).
@Freezed(fromJson: true, toJson: false)
sealed class GrokEndedTurnUsageUpdateDto with _$GrokEndedTurnUsageUpdateDto {
  const factory({required GrokTurnUsageDto? usage}) = _GrokEndedTurnUsageUpdateDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokEndedTurnUsageUpdateDtoFromJson(json);
}

/// What a turn's own model calls used. Only its presence is read, because the
/// session's total holds the counts.
@Freezed(fromJson: true, toJson: false)
sealed class GrokTurnUsageDto with _$GrokTurnUsageDto {
  const factory({required int? totalTokens}) = _GrokTurnUsageDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokTurnUsageDtoFromJson(json);
}

/// [isReplay] marks an event a `session/load` repeats.
@Freezed(fromJson: true, toJson: false)
sealed class GrokReplayMetaDto with _$GrokReplayMetaDto {
  const factory({required bool? isReplay}) = _GrokReplayMetaDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokReplayMetaDtoFromJson(json);
}

/// `_x.ai/queue/changed` params: Grok's prompt queue for one session, with
/// the prompt now running. A manual `/compact` reports no start of its own,
/// so its running entry is where it starts (verified 1.0.30).
@Freezed(fromJson: true, toJson: false)
sealed class GrokQueueChangedDto with _$GrokQueueChangedDto {
  const factory({
    required String sessionId,
    required String? runningPromptId,
    required String? runningText,
  }) = _GrokQueueChangedDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokQueueChangedDtoFromJson(json);
}

/// A session notification's `_meta`: Grok's id for the event and when the
/// agent recorded it. Both are the same live and in `session/load` replay
/// (verified 1.0.30).
@Freezed(fromJson: true, toJson: false)
sealed class GrokEventMetaDto with _$GrokEventMetaDto {
  const factory({
    required String? eventId,
    required int? agentTimestampMs,
  }) = _GrokEventMetaDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokEventMetaDtoFromJson(json);
}

/// Grok's `_meta` on a replayed `user_message_chunk`: which of the session's
/// prompts the chunk belongs to. Grok sends no `messageId`.
@Freezed(fromJson: true, toJson: false)
sealed class GrokUserChunkMetaDto with _$GrokUserChunkMetaDto {
  const factory({required int? promptIndex}) = _GrokUserChunkMetaDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokUserChunkMetaDtoFromJson(json);
}

/// Grok's `_meta` on a standard `tool_call`: the tool identity behind the
/// generic title.
@Freezed(fromJson: true, toJson: false)
sealed class GrokToolCallMetaDto with _$GrokToolCallMetaDto {
  const factory({
    @JsonKey(name: "x.ai/tool") required GrokToolIdentityDto? tool,
  }) = _GrokToolCallMetaDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokToolCallMetaDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GrokToolIdentityDto with _$GrokToolIdentityDto {
  const factory({
    required String? name,
    required String? kind,
  }) = _GrokToolIdentityDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokToolIdentityDtoFromJson(json);
}

/// The command payload corroborated by Grok's run_terminal_command fixture.
@Freezed(fromJson: true, toJson: false)
sealed class GrokTerminalInputDto with _$GrokTerminalInputDto {
  const factory({required String? command}) = _GrokTerminalInputDto;
  factory fromJson(Map<String, dynamic> json) => _$GrokTerminalInputDtoFromJson(json);
}

/// The part of Grok's `session/request_permission` params that names the tool.
@Freezed(fromJson: true, toJson: false)
sealed class GrokPermissionRequestDto with _$GrokPermissionRequestDto {
  const factory({required GrokPermissionToolCallDto? toolCall}) = _GrokPermissionRequestDto;
  factory fromJson(Map<String, dynamic> json) => _$GrokPermissionRequestDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class GrokPermissionToolCallDto with _$GrokPermissionToolCallDto {
  const factory({
    @JsonKey(name: "_meta") required GrokToolCallMetaDto? meta,
    required GrokUseToolInputDto? rawInput,
  }) = _GrokPermissionToolCallDto;

  factory fromJson(Map<String, dynamic> json) => _$GrokPermissionToolCallDtoFromJson(json);
}

/// The input of Grok's `use_tool`, which runs an MCP tool named
/// `<server>__<tool>`.
@Freezed(fromJson: true, toJson: false)
sealed class GrokUseToolInputDto with _$GrokUseToolInputDto {
  const factory({@JsonKey(name: "tool_name") required String? toolName}) = _GrokUseToolInputDto;
  factory fromJson(Map<String, dynamic> json) => _$GrokUseToolInputDtoFromJson(json);
}
