// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'codex_rollout_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CodexSessionIndexEntryDto _$CodexSessionIndexEntryDtoFromJson(Map json) => _CodexSessionIndexEntryDto(
  id: json['id'] as String?,
  threadName: json['thread_name'] as String?,
  updatedAt: json['updated_at'] as String?,
);

CodexRolloutSessionMetadataLineDto _$CodexRolloutSessionMetadataLineDtoFromJson(
  Map json,
) => CodexRolloutSessionMetadataLineDto(
  timestamp: json['timestamp'] as String?,
  payload: CodexRolloutSessionMetadataPayloadDto.fromJson(
    Map<String, dynamic>.from(json['payload'] as Map),
  ),
  $type: json['type'] as String?,
);

CodexRolloutTurnContextLineDto _$CodexRolloutTurnContextLineDtoFromJson(
  Map json,
) => CodexRolloutTurnContextLineDto(
  timestamp: json['timestamp'] as String?,
  payload: CodexRolloutTurnContextPayloadDto.fromJson(
    Map<String, dynamic>.from(json['payload'] as Map),
  ),
  $type: json['type'] as String?,
);

CodexRolloutResponseItemLineDto _$CodexRolloutResponseItemLineDtoFromJson(
  Map json,
) => CodexRolloutResponseItemLineDto(
  timestamp: json['timestamp'] as String?,
  payload: CodexRolloutResponseItemDto.fromJson(
    Map<String, dynamic>.from(json['payload'] as Map),
  ),
  $type: json['type'] as String?,
);

CodexRolloutEventMessageLineDto _$CodexRolloutEventMessageLineDtoFromJson(
  Map json,
) => CodexRolloutEventMessageLineDto(
  timestamp: json['timestamp'] as String?,
  payload: CodexRolloutEventDto.fromJson(
    Map<String, dynamic>.from(json['payload'] as Map),
  ),
  $type: json['type'] as String?,
);

CodexRolloutInterAgentCommunicationMetadataLineDto _$CodexRolloutInterAgentCommunicationMetadataLineDtoFromJson(
  Map json,
) => CodexRolloutInterAgentCommunicationMetadataLineDto(
  timestamp: json['timestamp'] as String?,
  payload: CodexRolloutInterAgentCommunicationMetadataDto.fromJson(
    Map<String, dynamic>.from(json['payload'] as Map),
  ),
  $type: json['type'] as String?,
);

CodexRolloutCompactedLineDto _$CodexRolloutCompactedLineDtoFromJson(Map json) => CodexRolloutCompactedLineDto(
  timestamp: json['timestamp'] as String?,
  summary: _compactedSummaryOrNull(json['payload']),
  $type: json['type'] as String?,
);

CodexRolloutUnknownLineDto _$CodexRolloutUnknownLineDtoFromJson(Map json) => CodexRolloutUnknownLineDto(
  timestamp: json['timestamp'] as String?,
  $type: json['type'] as String?,
);

CodexRolloutUserMessageEventDto _$CodexRolloutUserMessageEventDtoFromJson(
  Map json,
) => CodexRolloutUserMessageEventDto(
  message: json['message'] as String,
  $type: json['type'] as String?,
);

CodexRolloutItemCompletedEventDto _$CodexRolloutItemCompletedEventDtoFromJson(
  Map json,
) => CodexRolloutItemCompletedEventDto(
  threadId: json['thread_id'] as String,
  turnId: json['turn_id'] as String,
  item: CodexRolloutCompletedItemDto.fromJson(
    Map<String, dynamic>.from(json['item'] as Map),
  ),
  startedAtMs: (json['started_at_ms'] as num?)?.toInt(),
  completedAtMs: (json['completed_at_ms'] as num?)?.toInt(),
  $type: json['type'] as String?,
);

CodexRolloutImageGenerationEndEventDto _$CodexRolloutImageGenerationEndEventDtoFromJson(Map json) =>
    CodexRolloutImageGenerationEndEventDto(
      callId: json['call_id'] as String,
      status: $enumDecode(
        _$CodexRolloutImageGenerationStatusEnumMap,
        json['status'],
        unknownValue: CodexRolloutImageGenerationStatus.unknown,
      ),
      result: json['result'] as String,
      savedPath: json['saved_path'] as String?,
      $type: json['type'] as String?,
    );

const _$CodexRolloutImageGenerationStatusEnumMap = {
  CodexRolloutImageGenerationStatus.inProgress: 'in_progress',
  CodexRolloutImageGenerationStatus.completed: 'completed',
  CodexRolloutImageGenerationStatus.failed: 'failed',
  CodexRolloutImageGenerationStatus.unknown: 'unknown',
};

CodexRolloutTaskStartedEventDto _$CodexRolloutTaskStartedEventDtoFromJson(
  Map json,
) => CodexRolloutTaskStartedEventDto(
  turnId: json['turn_id'] as String,
  $type: json['type'] as String?,
);

CodexRolloutTaskCompleteEventDto _$CodexRolloutTaskCompleteEventDtoFromJson(
  Map json,
) => CodexRolloutTaskCompleteEventDto(
  turnId: json['turn_id'] as String,
  error: json['error'] == null
      ? null
      : CodexRolloutErrorDto.fromJson(
          Map<String, dynamic>.from(json['error'] as Map),
        ),
  $type: json['type'] as String?,
);

CodexRolloutTurnAbortedEventDto _$CodexRolloutTurnAbortedEventDtoFromJson(
  Map json,
) => CodexRolloutTurnAbortedEventDto(
  turnId: json['turn_id'] as String?,
  reason: $enumDecodeNullable(
    _$CodexRolloutTurnAbortReasonEnumMap,
    json['reason'],
    unknownValue: CodexRolloutTurnAbortReason.unknown,
  ),
  error: json['error'] == null
      ? null
      : CodexRolloutErrorDto.fromJson(
          Map<String, dynamic>.from(json['error'] as Map),
        ),
  $type: json['type'] as String?,
);

const _$CodexRolloutTurnAbortReasonEnumMap = {
  CodexRolloutTurnAbortReason.interrupted: 'interrupted',
  CodexRolloutTurnAbortReason.replaced: 'replaced',
  CodexRolloutTurnAbortReason.reviewEnded: 'review_ended',
  CodexRolloutTurnAbortReason.unknown: 'unknown',
};

CodexRolloutThreadRolledBackEventDto _$CodexRolloutThreadRolledBackEventDtoFromJson(Map json) =>
    CodexRolloutThreadRolledBackEventDto(
      numTurns: (json['num_turns'] as num).toInt(),
      $type: json['type'] as String?,
    );

CodexRolloutUnknownEventDto _$CodexRolloutUnknownEventDtoFromJson(Map json) =>
    CodexRolloutUnknownEventDto($type: json['type'] as String?);

_CodexRolloutInterAgentCommunicationMetadataDto _$CodexRolloutInterAgentCommunicationMetadataDtoFromJson(Map json) =>
    _CodexRolloutInterAgentCommunicationMetadataDto(
      triggerTurn: json['trigger_turn'] as bool,
    );

CodexRolloutCompletedSubAgentActivityDto _$CodexRolloutCompletedSubAgentActivityDtoFromJson(Map json) =>
    CodexRolloutCompletedSubAgentActivityDto(
      id: json['id'] as String,
      kind: $enumDecode(
        _$CodexSubAgentActivityKindEnumMap,
        json['kind'],
        unknownValue: CodexSubAgentActivityKind.unknown,
      ),
      agentThreadId: json['agent_thread_id'] as String,
      $type: json['type'] as String?,
    );

const _$CodexSubAgentActivityKindEnumMap = {
  CodexSubAgentActivityKind.started: 'started',
  CodexSubAgentActivityKind.interacted: 'interacted',
  CodexSubAgentActivityKind.interrupted: 'interrupted',
  CodexSubAgentActivityKind.completed: 'completed',
  CodexSubAgentActivityKind.unknown: 'unknown',
};

CodexRolloutCompletedCollabAgentToolCallDto _$CodexRolloutCompletedCollabAgentToolCallDtoFromJson(Map json) =>
    CodexRolloutCompletedCollabAgentToolCallDto(
      id: json['id'] as String,
      tool: json['tool'] as String,
      receiverThreadIds:
          (json['receiver_thread_ids'] as List<dynamic>?)?.map((e) => e as String).toList() ?? const <String>[],
      $type: json['type'] as String?,
    );

CodexRolloutCompletedContextCompactionDto _$CodexRolloutCompletedContextCompactionDtoFromJson(Map json) =>
    CodexRolloutCompletedContextCompactionDto(
      id: json['id'] as String,
      $type: json['type'] as String?,
    );

CodexRolloutCompletedUserMessageDto _$CodexRolloutCompletedUserMessageDtoFromJson(Map json) =>
    CodexRolloutCompletedUserMessageDto(
      id: json['id'] as String,
      content:
          (json['content'] as List<dynamic>?)
              ?.map(
                (e) => CodexUserInputDto.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList() ??
          const <CodexUserInputDto>[],
      $type: json['type'] as String?,
    );

CodexRolloutCompletedMcpToolCallDto _$CodexRolloutCompletedMcpToolCallDtoFromJson(Map json) =>
    CodexRolloutCompletedMcpToolCallDto(
      id: json['id'] as String,
      server: json['server'] as String?,
      tool: json['tool'] as String?,
      status:
          $enumDecodeNullable(
            _$CodexToolCallStatusEnumMap,
            json['status'],
            unknownValue: CodexToolCallStatus.unknown,
          ) ??
          CodexToolCallStatus.unknown,
      content: const CodexRolloutMcpResultConverter().fromJson(json['result']),
      error: const CodexToolErrorConverter().fromJson(json['error']),
      $type: json['type'] as String?,
    );

const _$CodexToolCallStatusEnumMap = {
  CodexToolCallStatus.inProgress: 'inProgress',
  CodexToolCallStatus.completed: 'completed',
  CodexToolCallStatus.failed: 'failed',
  CodexToolCallStatus.declined: 'declined',
  CodexToolCallStatus.unknown: 'unknown',
};

CodexRolloutCompletedCommandExecutionDto _$CodexRolloutCompletedCommandExecutionDtoFromJson(Map json) =>
    CodexRolloutCompletedCommandExecutionDto(
      id: json['id'] as String,
      command: const CodexRolloutCommandConverter().fromJson(json['command']),
      status:
          $enumDecodeNullable(
            _$CodexCommandExecutionStatusEnumMap,
            json['status'],
            unknownValue: CodexCommandExecutionStatus.unknown,
          ) ??
          CodexCommandExecutionStatus.unknown,
      $type: json['type'] as String?,
    );

const _$CodexCommandExecutionStatusEnumMap = {
  CodexCommandExecutionStatus.inProgress: 'inProgress',
  CodexCommandExecutionStatus.completed: 'completed',
  CodexCommandExecutionStatus.failed: 'failed',
  CodexCommandExecutionStatus.declined: 'declined',
  CodexCommandExecutionStatus.unknown: 'unknown',
};

CodexRolloutUnknownCompletedItemDto _$CodexRolloutUnknownCompletedItemDtoFromJson(Map json) =>
    CodexRolloutUnknownCompletedItemDto($type: json['type'] as String?);

CodexSkillUserInputDto _$CodexSkillUserInputDtoFromJson(Map json) => CodexSkillUserInputDto(
  name: json['name'] as String,
  $type: json['type'] as String?,
);

CodexUnknownUserInputDto _$CodexUnknownUserInputDtoFromJson(Map json) =>
    CodexUnknownUserInputDto($type: json['type'] as String?);

_CodexRolloutErrorDto _$CodexRolloutErrorDtoFromJson(Map json) =>
    _CodexRolloutErrorDto(message: json['message'] as String);

_CodexRolloutSessionMetadataPayloadDto _$CodexRolloutSessionMetadataPayloadDtoFromJson(Map json) =>
    _CodexRolloutSessionMetadataPayloadDto(
      id: json['id'] as String?,
      cwd: json['cwd'] as String?,
      timestamp: json['timestamp'] as String?,
      modelProvider: json['model_provider'] as String?,
      parentThreadId: json['parent_thread_id'] as String?,
      threadSource: $enumDecodeNullable(
        _$CodexRolloutThreadSourceEnumMap,
        json['thread_source'],
        unknownValue: CodexRolloutThreadSource.unknown,
      ),
      agentNickname: json['agent_nickname'] as String?,
      agentPath: json['agent_path'] as String?,
      historyBase: json['history_base'] == null
          ? null
          : CodexRolloutHistoryBaseDto.fromJson(
              Map<String, dynamic>.from(json['history_base'] as Map),
            ),
      attachedThread: json['attached_thread'] as bool? ?? false,
    );

const _$CodexRolloutThreadSourceEnumMap = {
  CodexRolloutThreadSource.subagent: 'subagent',
  CodexRolloutThreadSource.unknown: 'unknown',
};

_CodexRolloutHistoryBaseDto _$CodexRolloutHistoryBaseDtoFromJson(Map json) => _CodexRolloutHistoryBaseDto(
  rolloutId: json['thread_id'] as String,
  endByteOffset: (json['end_byte_offset'] as num).toInt(),
);

_CodexRolloutTurnContextPayloadDto _$CodexRolloutTurnContextPayloadDtoFromJson(
  Map json,
) => _CodexRolloutTurnContextPayloadDto(
  model: json['model'] as String?,
  effort: _stringOrNull(json['effort']),
);

_CodexRolloutItemMetadataDto _$CodexRolloutItemMetadataDtoFromJson(Map json) =>
    _CodexRolloutItemMetadataDto(turnId: json['turn_id'] as String?);

CodexRolloutMessageDto _$CodexRolloutMessageDtoFromJson(Map json) => CodexRolloutMessageDto(
  id: json['id'] as String?,
  role: $enumDecode(
    _$CodexRolloutRoleEnumMap,
    json['role'],
    unknownValue: CodexRolloutRole.unknown,
  ),
  content: const CodexRolloutContentListConverter().fromJson(
    json['content'],
  ),
  $type: json['type'] as String?,
);

const _$CodexRolloutRoleEnumMap = {
  CodexRolloutRole.user: 'user',
  CodexRolloutRole.assistant: 'assistant',
  CodexRolloutRole.unknown: 'unknown',
};

CodexRolloutReasoningDto _$CodexRolloutReasoningDtoFromJson(Map json) => CodexRolloutReasoningDto(
  id: json['id'] as String?,
  summary: const CodexRolloutContentListConverter().fromJson(
    json['summary'],
  ),
  $type: json['type'] as String?,
);

CodexRolloutAgentMessageDto _$CodexRolloutAgentMessageDtoFromJson(Map json) => CodexRolloutAgentMessageDto(
  id: json['id'] as String?,
  author: json['author'] as String,
  recipient: json['recipient'] as String,
  content: const CodexRolloutAgentMessageContentListConverter().fromJson(
    json['content'],
  ),
  metadata: json['internal_chat_message_metadata_passthrough'] == null
      ? null
      : CodexRolloutItemMetadataDto.fromJson(
          Map<String, dynamic>.from(
            json['internal_chat_message_metadata_passthrough'] as Map,
          ),
        ),
  $type: json['type'] as String?,
);

CodexRolloutFunctionCallDto _$CodexRolloutFunctionCallDtoFromJson(Map json) => CodexRolloutFunctionCallDto(
  id: json['id'] as String?,
  callId: json['call_id'] as String,
  name: json['name'] as String,
  namespace: json['namespace'] as String?,
  arguments: json['arguments'] as String,
  metadata: json['internal_chat_message_metadata_passthrough'] == null
      ? null
      : CodexRolloutItemMetadataDto.fromJson(
          Map<String, dynamic>.from(
            json['internal_chat_message_metadata_passthrough'] as Map,
          ),
        ),
  $type: json['type'] as String?,
);

CodexRolloutFunctionCallOutputDto _$CodexRolloutFunctionCallOutputDtoFromJson(
  Map json,
) => CodexRolloutFunctionCallOutputDto(
  callId: json['call_id'] as String,
  output: const CodexRolloutOutputConverter().fromJson(json['output']),
  $type: json['type'] as String?,
);

CodexRolloutCustomToolCallDto _$CodexRolloutCustomToolCallDtoFromJson(
  Map json,
) => CodexRolloutCustomToolCallDto(
  id: json['id'] as String?,
  callId: json['call_id'] as String,
  name: json['name'] as String,
  input: json['input'] as String,
  metadata: json['internal_chat_message_metadata_passthrough'] == null
      ? null
      : CodexRolloutItemMetadataDto.fromJson(
          Map<String, dynamic>.from(
            json['internal_chat_message_metadata_passthrough'] as Map,
          ),
        ),
  $type: json['type'] as String?,
);

CodexRolloutCustomToolCallOutputDto _$CodexRolloutCustomToolCallOutputDtoFromJson(Map json) =>
    CodexRolloutCustomToolCallOutputDto(
      callId: json['call_id'] as String,
      output: const CodexRolloutOutputConverter().fromJson(json['output']),
      $type: json['type'] as String?,
    );

CodexRolloutWebSearchCallDto _$CodexRolloutWebSearchCallDtoFromJson(Map json) => CodexRolloutWebSearchCallDto(
  id: json['id'] as String?,
  action: json['action'] == null
      ? null
      : CodexRolloutActionDto.fromJson(
          Map<String, dynamic>.from(json['action'] as Map),
        ),
  $type: json['type'] as String?,
);

CodexRolloutImageGenerationDto _$CodexRolloutImageGenerationDtoFromJson(
  Map json,
) => CodexRolloutImageGenerationDto(
  id: json['id'] as String?,
  status: $enumDecode(
    _$CodexRolloutImageGenerationStatusEnumMap,
    json['status'],
    unknownValue: CodexRolloutImageGenerationStatus.unknown,
  ),
  result: json['result'] as String,
  $type: json['type'] as String?,
);

CodexRolloutUnknownResponseItemDto _$CodexRolloutUnknownResponseItemDtoFromJson(
  Map json,
) => CodexRolloutUnknownResponseItemDto($type: json['type'] as String?);

CodexRolloutAgentMessageInputTextDto _$CodexRolloutAgentMessageInputTextDtoFromJson(Map json) =>
    CodexRolloutAgentMessageInputTextDto(
      text: json['text'] as String,
      $type: json['type'] as String?,
    );

CodexRolloutAgentMessageEncryptedContentDto _$CodexRolloutAgentMessageEncryptedContentDtoFromJson(Map json) =>
    CodexRolloutAgentMessageEncryptedContentDto($type: json['type'] as String?);

CodexRolloutUnknownAgentMessageContentDto _$CodexRolloutUnknownAgentMessageContentDtoFromJson(Map json) =>
    CodexRolloutUnknownAgentMessageContentDto($type: json['type'] as String?);

CodexRolloutInputTextDto _$CodexRolloutInputTextDtoFromJson(Map json) => CodexRolloutInputTextDto(
  text: json['text'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$CodexRolloutInputTextDtoToJson(
  CodexRolloutInputTextDto instance,
) => <String, dynamic>{'text': instance.text, 'type': instance.$type};

CodexRolloutOutputTextDto _$CodexRolloutOutputTextDtoFromJson(Map json) => CodexRolloutOutputTextDto(
  text: json['text'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$CodexRolloutOutputTextDtoToJson(
  CodexRolloutOutputTextDto instance,
) => <String, dynamic>{'text': instance.text, 'type': instance.$type};

CodexRolloutSummaryTextDto _$CodexRolloutSummaryTextDtoFromJson(Map json) => CodexRolloutSummaryTextDto(
  text: json['text'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$CodexRolloutSummaryTextDtoToJson(
  CodexRolloutSummaryTextDto instance,
) => <String, dynamic>{'text': instance.text, 'type': instance.$type};

CodexRolloutInputImageDto _$CodexRolloutInputImageDtoFromJson(Map json) => CodexRolloutInputImageDto(
  imageUrl: json['image_url'] as String,
  $type: json['type'] as String?,
);

Map<String, dynamic> _$CodexRolloutInputImageDtoToJson(
  CodexRolloutInputImageDto instance,
) => <String, dynamic>{'image_url': instance.imageUrl, 'type': instance.$type};

CodexRolloutUnknownContentDto _$CodexRolloutUnknownContentDtoFromJson(
  Map json,
) => CodexRolloutUnknownContentDto($type: json['type'] as String?);

Map<String, dynamic> _$CodexRolloutUnknownContentDtoToJson(
  CodexRolloutUnknownContentDto instance,
) => <String, dynamic>{'type': instance.$type};

_CodexRolloutActionDto _$CodexRolloutActionDtoFromJson(Map json) =>
    _CodexRolloutActionDto(query: json['query'] as String?);

_CodexToolArgumentsDto _$CodexToolArgumentsDtoFromJson(Map json) => _CodexToolArgumentsDto(
  cmd: json['cmd'],
  command: json['command'],
  path: json['path'],
  filePath: json['file_path'],
  query: json['query'],
  cellId: json['cell_id'],
  message: _stringOrNull(json['message']),
  agentType: _stringOrNull(json['agent_type']),
  targets: json['targets'],
);
