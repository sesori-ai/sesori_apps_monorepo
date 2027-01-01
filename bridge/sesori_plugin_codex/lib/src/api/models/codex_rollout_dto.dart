import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "codex_command_execution_dto.dart";
import "codex_image_bearing_item_dto.dart";
import "codex_sub_agent_item_dto.dart";

part "codex_rollout_dto.freezed.dart";
part "codex_rollout_dto.g.dart";

enum CodexRolloutRole() {
  user,
  assistant,
  unknown,
}

/// Why Codex aborted a turn (`TurnAbortReason`, observed on 0.169.0).
enum CodexRolloutTurnAbortReason() {
  /// A client interrupted the turn, as a user Stop does.
  interrupted,

  /// A new turn replaced the running one.
  replaced,
  @JsonValue("review_ended")
  reviewEnded,
  unknown,
}

enum CodexRolloutImageGenerationStatus() {
  @JsonValue("in_progress")
  inProgress,
  completed,
  failed,
  unknown,
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexSessionIndexEntryDto with _$CodexSessionIndexEntryDto {
  const factory({
    required String? id,
    @JsonKey(name: "thread_name") required String? threadName,
    @JsonKey(name: "updated_at") required String? updatedAt,
  }) = _CodexSessionIndexEntryDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexSessionIndexEntryDtoFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: false,
)
sealed class CodexRolloutLineDto with _$CodexRolloutLineDto {
  @FreezedUnionValue("session_meta")
  const factory sessionMetadata({
    required String? timestamp,
    required CodexRolloutSessionMetadataPayloadDto payload,
  }) = CodexRolloutSessionMetadataLineDto;

  @FreezedUnionValue("turn_context")
  const factory turnContext({
    required String? timestamp,
    required CodexRolloutTurnContextPayloadDto payload,
  }) = CodexRolloutTurnContextLineDto;

  @FreezedUnionValue("response_item")
  const factory responseItem({
    required String? timestamp,
    required CodexRolloutResponseItemDto payload,
  }) = CodexRolloutResponseItemLineDto;

  @FreezedUnionValue("event_msg")
  const factory eventMessage({
    required String? timestamp,
    required CodexRolloutEventDto payload,
  }) = CodexRolloutEventMessageLineDto;

  @FreezedUnionValue("inter_agent_communication_metadata")
  const factory interAgentCommunicationMetadata({
    required String? timestamp,
    required CodexRolloutInterAgentCommunicationMetadataDto payload,
  }) = CodexRolloutInterAgentCommunicationMetadataLineDto;

  @FreezedUnionValue("compacted")
  const factory compacted({
    required String? timestamp,

    /// `payload.message`: the continuation summary. Empty when the provider
    /// compacted remotely and kept the summary encrypted.
    @JsonKey(name: "payload", fromJson: _compactedSummaryOrNull) required String? summary,
  }) = CodexRolloutCompactedLineDto;

  const factory unknown({
    required String? timestamp,
  }) = CodexRolloutUnknownLineDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutLineDtoFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: false,
)
sealed class CodexRolloutEventDto with _$CodexRolloutEventDto {
  @FreezedUnionValue("user_message")
  const factory userMessage({
    required String message,
  }) = CodexRolloutUserMessageEventDto;

  @FreezedUnionValue("item_completed")
  const factory itemCompleted({
    @JsonKey(name: "thread_id") required String threadId,
    @JsonKey(name: "turn_id") required String turnId,
    required CodexRolloutCompletedItemDto item,
    @JsonKey(name: "started_at_ms") required int? startedAtMs,
    @JsonKey(name: "completed_at_ms") required int? completedAtMs,
  }) = CodexRolloutItemCompletedEventDto;

  @FreezedUnionValue("image_generation_end")
  const factory imageGenerationEnd({
    @JsonKey(name: "call_id") required String callId,
    @JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown)
    required CodexRolloutImageGenerationStatus status,
    required String result,
    @JsonKey(name: "saved_path") required String? savedPath,
  }) = CodexRolloutImageGenerationEndEventDto;

  @FreezedUnionValue("task_started")
  const factory taskStarted({
    @JsonKey(name: "turn_id") required String turnId,
  }) = CodexRolloutTaskStartedEventDto;

  @FreezedUnionValue("task_complete")
  const factory taskComplete({
    @JsonKey(name: "turn_id") required String turnId,
    required CodexRolloutErrorDto? error,
  }) = CodexRolloutTaskCompleteEventDto;

  @FreezedUnionValue("turn_aborted")
  const factory turnAborted({
    @JsonKey(name: "turn_id") required String? turnId,
    @JsonKey(unknownEnumValue: CodexRolloutTurnAbortReason.unknown) required CodexRolloutTurnAbortReason? reason,

    /// Why Codex itself interrupted the turn; null when it was asked to.
    required CodexRolloutErrorDto? error,
  }) = CodexRolloutTurnAbortedEventDto;

  @FreezedUnionValue("thread_rolled_back")
  const factory threadRolledBack({
    @JsonKey(name: "num_turns") required int numTurns,
  }) = CodexRolloutThreadRolledBackEventDto;

  const factory unknown() = CodexRolloutUnknownEventDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutEventDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexRolloutInterAgentCommunicationMetadataDto with _$CodexRolloutInterAgentCommunicationMetadataDto {
  const factory({
    @JsonKey(name: "trigger_turn") required bool triggerTurn,
  }) = _CodexRolloutInterAgentCommunicationMetadataDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutInterAgentCommunicationMetadataDtoFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: false,
)
sealed class CodexRolloutCompletedItemDto with _$CodexRolloutCompletedItemDto {
  @FreezedUnionValue("SubAgentActivity")
  const factory subAgentActivity({
    required String id,
    @JsonKey(unknownEnumValue: CodexSubAgentActivityKind.unknown) required CodexSubAgentActivityKind kind,
    @JsonKey(name: "agent_thread_id") required String agentThreadId,
  }) = CodexRolloutCompletedSubAgentActivityDto;

  /// A `multi_agent_v1` collaboration call (Codex's default while
  /// `multi_agent_v2` is off). [id] is the parent's tool call id; a completed
  /// `spawn_agent` names the spawned child in [receiverThreadIds].
  @FreezedUnionValue("CollabAgentToolCall")
  const factory collabAgentToolCall({
    required String id,
    required String tool,
    @JsonKey(name: "receiver_thread_ids") @Default(<String>[]) List<String> receiverThreadIds,
  }) = CodexRolloutCompletedCollabAgentToolCallDto;

  /// Written after the `compacted` line. [id] is the live
  /// `contextCompaction` item id.
  @FreezedUnionValue("ContextCompaction")
  const factory contextCompaction({
    required String id,
  }) = CodexRolloutCompletedContextCompactionDto;

  /// Written after the user's `response_item` message. [id] is the live
  /// `userMessage` item id.
  @FreezedUnionValue("UserMessage")
  const factory userMessage({
    required String id,
    @Default(<CodexUserInputDto>[]) List<CodexUserInputDto> content,
  }) = CodexRolloutCompletedUserMessageDto;

  /// [id] is the live `mcpToolCall` item id: `exec-…` when a script made the
  /// call, otherwise the model's own call id.
  @FreezedUnionValue("McpToolCall")
  const factory mcpToolCall({
    required String id,
    required String? server,
    required String? tool,
    @JsonKey(unknownEnumValue: CodexToolCallStatus.unknown, defaultValue: CodexToolCallStatus.unknown)
    required CodexToolCallStatus status,
    @JsonKey(name: "result") @CodexRolloutMcpResultConverter() required List<CodexImageBearingContentDto> content,
    @CodexToolErrorConverter() required String? error,
  }) = CodexRolloutCompletedMcpToolCallDto;

  /// A finished shell command. [id] is the live `commandExecution` item id,
  /// not the tool call's.
  @FreezedUnionValue("CommandExecution")
  const factory commandExecution({
    required String id,
    @CodexRolloutCommandConverter() required String? command,
    @JsonKey(unknownEnumValue: CodexCommandExecutionStatus.unknown, defaultValue: CodexCommandExecutionStatus.unknown)
    required CodexCommandExecutionStatus status,
  }) = CodexRolloutCompletedCommandExecutionDto;

  const factory unknown() = CodexRolloutUnknownCompletedItemDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutCompletedItemDtoFromJson(json);
}

/// One input of a user message: an entry of the rollout's completed
/// `UserMessage` item, or of the live `userMessage` item's `content`. Only a
/// picked skill matters here; the text is read elsewhere.
@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: false,
)
sealed class CodexUserInputDto with _$CodexUserInputDto {
  @FreezedUnionValue("skill")
  const factory skill({
    required String name,
  }) = CodexSkillUserInputDto;

  const factory unknown() = CodexUnknownUserInputDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexUserInputDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexRolloutErrorDto with _$CodexRolloutErrorDto {
  const factory({
    required String message,
  }) = _CodexRolloutErrorDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutErrorDtoFromJson(json);
}

/// Persisted `session_meta.thread_source`; absent for root rollouts.
enum CodexRolloutThreadSource() {
  subagent,
  unknown,
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexRolloutSessionMetadataPayloadDto with _$CodexRolloutSessionMetadataPayloadDto {
  const factory({
    required String? id,
    required String? cwd,
    required String? timestamp,
    @JsonKey(name: "model_provider") required String? modelProvider,
    @JsonKey(name: "parent_thread_id") required String? parentThreadId,
    @JsonKey(name: "thread_source", unknownEnumValue: CodexRolloutThreadSource.unknown)
    required CodexRolloutThreadSource? threadSource,
    @JsonKey(name: "agent_nickname") required String? agentNickname,
    @JsonKey(name: "agent_path") required String? agentPath,

    /// Set on a rollout written by `thread/revert` or a paginated
    /// `thread/fork`: its history starts with another rollout's prefix.
    @JsonKey(name: "history_base") required CodexRolloutHistoryBaseDto? historyBase,

    /// A fork Codex keeps attached to `forked_from_id`, such as a side chat
    /// from its terminal workspace. Codex writes the key only when true.
    @JsonKey(name: "attached_thread") @Default(false) bool attachedThread,
  }) = _CodexRolloutSessionMetadataPayloadDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutSessionMetadataPayloadDtoFromJson(json);
}

/// The kept prefix of another rollout that a paginated rollout builds on.
@Freezed(fromJson: true, toJson: false)
sealed class CodexRolloutHistoryBaseDto with _$CodexRolloutHistoryBaseDto {
  const factory({
    /// Codex names this field `thread_id`, but it holds a rollout id: a
    /// reverted thread's base can be its own earlier rollout.
    @JsonKey(name: "thread_id") required String rolloutId,

    /// The byte offset just past the prefix's last JSONL record.
    @JsonKey(name: "end_byte_offset") required int endByteOffset,
  }) = _CodexRolloutHistoryBaseDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutHistoryBaseDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexRolloutTurnContextPayloadDto with _$CodexRolloutTurnContextPayloadDto {
  const factory({
    required String? model,
    @JsonKey(fromJson: _stringOrNull) required String? effort,
  }) = _CodexRolloutTurnContextPayloadDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutTurnContextPayloadDtoFromJson(json);
}

String? _stringOrNull(Object? value) => value is String ? value : null;

String? _compactedSummaryOrNull(Object? payload) => switch (payload) {
  {"message": final String message} when message.isNotEmpty => message,
  _ => null,
};

@Freezed(fromJson: true, toJson: false)
sealed class CodexRolloutItemMetadataDto with _$CodexRolloutItemMetadataDto {
  const factory({
    @JsonKey(name: "turn_id") required String? turnId,
  }) = _CodexRolloutItemMetadataDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutItemMetadataDtoFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: false,
)
sealed class CodexRolloutResponseItemDto with _$CodexRolloutResponseItemDto {
  const factory message({
    required String? id,
    @JsonKey(unknownEnumValue: CodexRolloutRole.unknown) required CodexRolloutRole role,
    @CodexRolloutContentListConverter() required List<CodexRolloutContentDto> content,
  }) = CodexRolloutMessageDto;

  const factory reasoning({
    required String? id,
    @CodexRolloutContentListConverter() required List<CodexRolloutContentDto> summary,
  }) = CodexRolloutReasoningDto;

  @FreezedUnionValue("agent_message")
  const factory agentMessage({
    required String? id,
    required String author,
    required String recipient,
    @CodexRolloutAgentMessageContentListConverter() required List<CodexRolloutAgentMessageContentDto> content,
    @JsonKey(name: "internal_chat_message_metadata_passthrough") required CodexRolloutItemMetadataDto? metadata,
  }) = CodexRolloutAgentMessageDto;

  @FreezedUnionValue("function_call")
  const factory functionCall({
    required String? id,
    @JsonKey(name: "call_id") required String callId,
    required String name,

    /// The namespace [name] lives in, such as `mcp__<server>` for an MCP
    /// tool. Older Codex versions wrote the flat `mcp__<server>__<tool>` as
    /// [name] and no namespace.
    required String? namespace,
    required String arguments,
    @JsonKey(name: "internal_chat_message_metadata_passthrough") required CodexRolloutItemMetadataDto? metadata,
  }) = CodexRolloutFunctionCallDto;

  @FreezedUnionValue("function_call_output")
  const factory functionCallOutput({
    @JsonKey(name: "call_id") required String callId,
    @CodexRolloutOutputConverter() required List<CodexRolloutContentDto> output,
  }) = CodexRolloutFunctionCallOutputDto;

  @FreezedUnionValue("custom_tool_call")
  const factory customToolCall({
    required String? id,
    @JsonKey(name: "call_id") required String callId,
    required String name,
    required String input,
    @JsonKey(name: "internal_chat_message_metadata_passthrough") required CodexRolloutItemMetadataDto? metadata,
  }) = CodexRolloutCustomToolCallDto;

  @FreezedUnionValue("custom_tool_call_output")
  const factory customToolCallOutput({
    @JsonKey(name: "call_id") required String callId,
    @CodexRolloutOutputConverter() required List<CodexRolloutContentDto> output,
  }) = CodexRolloutCustomToolCallOutputDto;

  @FreezedUnionValue("web_search_call")
  const factory webSearchCall({
    required String? id,
    required CodexRolloutActionDto? action,
  }) = CodexRolloutWebSearchCallDto;

  @FreezedUnionValue("image_generation_call")
  const factory imageGeneration({
    required String? id,
    @JsonKey(unknownEnumValue: CodexRolloutImageGenerationStatus.unknown)
    required CodexRolloutImageGenerationStatus status,
    required String result,
  }) = CodexRolloutImageGenerationDto;

  const factory unknown() = CodexRolloutUnknownResponseItemDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutResponseItemDtoFromJson(json);
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: false,
)
sealed class CodexRolloutAgentMessageContentDto with _$CodexRolloutAgentMessageContentDto {
  @FreezedUnionValue("input_text")
  const factory inputText({
    required String text,
  }) = CodexRolloutAgentMessageInputTextDto;

  @FreezedUnionValue("encrypted_content")
  const factory encrypted() = CodexRolloutAgentMessageEncryptedContentDto;

  const factory unknown() = CodexRolloutUnknownAgentMessageContentDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutAgentMessageContentDtoFromJson(json);
}

class const CodexRolloutAgentMessageContentListConverter()
    implements JsonConverter<List<CodexRolloutAgentMessageContentDto>, Object?> {
  @override
  List<CodexRolloutAgentMessageContentDto> fromJson(Object? json) {
    if (json == null) return const [];
    if (json is! List) {
      Log.w("[codex] skipping malformed agent-message content list");
      return const [];
    }
    final content = <CodexRolloutAgentMessageContentDto>[];
    for (final item in json) {
      if (item is! Map) {
        Log.w("[codex] skipping malformed agent-message content item");
        continue;
      }
      try {
        content.add(CodexRolloutAgentMessageContentDto.fromJson(item.cast<String, dynamic>()));
      } on Object catch (error, stackTrace) {
        Log.w("[codex] skipping malformed agent-message content item", error, stackTrace);
      }
    }
    return content;
  }

  @override
  Object toJson(List<CodexRolloutAgentMessageContentDto> object) => throw UnsupportedError("serialization disabled");
}

@Freezed(
  unionKey: "type",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: true,
)
sealed class CodexRolloutContentDto with _$CodexRolloutContentDto {
  @FreezedUnionValue("input_text")
  const factory inputText({
    required String text,
  }) = CodexRolloutInputTextDto;

  @FreezedUnionValue("output_text")
  const factory outputText({
    required String text,
  }) = CodexRolloutOutputTextDto;

  @FreezedUnionValue("summary_text")
  const factory summaryText({
    required String text,
  }) = CodexRolloutSummaryTextDto;

  @FreezedUnionValue("input_image")
  const factory inputImage({
    @JsonKey(name: "image_url") required String imageUrl,
  }) = CodexRolloutInputImageDto;

  const factory unknown() = CodexRolloutUnknownContentDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutContentDtoFromJson(json);
}

/// Decodes typed rollout content without dropping an otherwise valid record
/// when one nested item has drifted.
class const CodexRolloutContentListConverter() implements JsonConverter<List<CodexRolloutContentDto>, Object?> {
  @override
  List<CodexRolloutContentDto> fromJson(Object? json) {
    if (json == null) return const [];
    if (json is! List) {
      Log.w("[codex] skipping malformed rollout content list");
      return const [];
    }
    final content = <CodexRolloutContentDto>[];
    for (final item in json) {
      if (item is! Map) {
        Log.w("[codex] skipping malformed rollout content item");
        continue;
      }
      try {
        content.add(CodexRolloutContentDto.fromJson(item.cast<String, dynamic>()));
      } on Object catch (error, stackTrace) {
        Log.w("[codex] skipping malformed rollout content item", error, stackTrace);
      }
    }
    return content;
  }

  @override
  Object toJson(List<CodexRolloutContentDto> object) {
    return [
      for (final content in object) content.toJson(),
    ];
  }
}

/// Normalizes Codex tool output across persisted rollout versions.
///
/// Legacy function-call records store output as a string, while current custom
/// tool-call records store a typed content array. The DTO exposes one typed
/// representation to the rest of the plugin.
class const CodexRolloutOutputConverter() extends CodexRolloutContentListConverter {
  @override
  List<CodexRolloutContentDto> fromJson(Object? json) {
    if (json is String) {
      return [
        CodexRolloutContentDto.outputText(
          text: json,
        ),
      ];
    }
    return super.fromJson(json);
  }
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexRolloutActionDto with _$CodexRolloutActionDto {
  const factory({required String? query}) = _CodexRolloutActionDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRolloutActionDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexToolArgumentsDto with _$CodexToolArgumentsDto {
  const factory({
    required Object? cmd,
    required Object? command,
    required Object? path,
    @JsonKey(name: "file_path") required Object? filePath,
    required Object? query,
    @JsonKey(name: "cell_id") required Object? cellId,
    @JsonKey(fromJson: _stringOrNull) required String? message,
    @JsonKey(name: "agent_type", fromJson: _stringOrNull) required String? agentType,
    required Object? targets,
  }) = _CodexToolArgumentsDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexToolArgumentsDtoFromJson(json);
}

/// A command as called: the text itself, or the last entry of a list, which
/// comes after the shell that runs it.
class const CodexRolloutCommandConverter() implements JsonConverter<String?, Object?> {
  @override
  String? fromJson(Object? json) => switch (json) {
    final String command || [..., final String command] => command,
    _ => null,
  };

  @override
  Object? toJson(String? object) => object;
}
