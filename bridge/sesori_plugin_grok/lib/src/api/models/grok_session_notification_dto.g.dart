// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grok_session_notification_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GrokSessionNotificationDto _$GrokSessionNotificationDtoFromJson(Map json) => _GrokSessionNotificationDto(
  sessionId: json['sessionId'] as String,
  update: GrokSubagentUpdate.fromJson(
    Map<String, dynamic>.from(json['update'] as Map),
  ),
  meta: json['_meta'] == null
      ? null
      : GrokEventMetaDto.fromJson(
          Map<String, dynamic>.from(json['_meta'] as Map),
        ),
);

GrokSubagentSpawned _$GrokSubagentSpawnedFromJson(Map json) => GrokSubagentSpawned(
  subagentId: json['subagent_id'] as String,
  childSessionId: json['child_session_id'] as String,
  subagentType: json['subagent_type'] as String?,
  description: json['description'] as String?,
  model: json['model'] as String?,
  $type: json['sessionUpdate'] as String?,
);

GrokSubagentProgress _$GrokSubagentProgressFromJson(Map json) => GrokSubagentProgress(
  subagentId: json['subagent_id'] as String,
  $type: json['sessionUpdate'] as String?,
);

GrokSubagentFinished _$GrokSubagentFinishedFromJson(Map json) => GrokSubagentFinished(
  subagentId: json['subagent_id'] as String,
  childSessionId: json['child_session_id'] as String,
  status: $enumDecode(
    _$GrokSubagentStatusEnumMap,
    json['status'],
    unknownValue: GrokSubagentStatus.unknown,
  ),
  output: json['output'] as String?,
  error: json['error'] as String?,
  willWake: json['will_wake'] as bool?,
  $type: json['sessionUpdate'] as String?,
);

const _$GrokSubagentStatusEnumMap = {
  GrokSubagentStatus.completed: 'completed',
  GrokSubagentStatus.failed: 'failed',
  GrokSubagentStatus.cancelled: 'cancelled',
  GrokSubagentStatus.unknown: 'unknown',
};

GrokTurnCompleted _$GrokTurnCompletedFromJson(Map json) => GrokTurnCompleted(
  promptId: json['prompt_id'] as String?,
  $type: json['sessionUpdate'] as String?,
);

GrokAutoCompactStarted _$GrokAutoCompactStartedFromJson(Map json) =>
    GrokAutoCompactStarted($type: json['sessionUpdate'] as String?);

GrokAutoCompactCompleted _$GrokAutoCompactCompletedFromJson(Map json) => GrokAutoCompactCompleted(
  tokensBefore: (json['tokens_before'] as num?)?.toInt(),
  tokensAfter: (json['tokens_after'] as num?)?.toInt(),
  $type: json['sessionUpdate'] as String?,
);

GrokAutoCompactFailed _$GrokAutoCompactFailedFromJson(Map json) => GrokAutoCompactFailed(
  error: json['error'] as String?,
  $type: json['sessionUpdate'] as String?,
);

GrokSubagentUpdateUnknown _$GrokSubagentUpdateUnknownFromJson(Map json) =>
    GrokSubagentUpdateUnknown($type: json['sessionUpdate'] as String?);

_GrokEndedTurnUsageDto _$GrokEndedTurnUsageDtoFromJson(Map json) => _GrokEndedTurnUsageDto(
  update: GrokEndedTurnUsageUpdateDto.fromJson(
    Map<String, dynamic>.from(json['update'] as Map),
  ),
  meta: json['_meta'] == null
      ? null
      : GrokReplayMetaDto.fromJson(
          Map<String, dynamic>.from(json['_meta'] as Map),
        ),
);

_GrokEndedTurnUsageUpdateDto _$GrokEndedTurnUsageUpdateDtoFromJson(Map json) => _GrokEndedTurnUsageUpdateDto(
  usage: json['usage'] == null
      ? null
      : GrokTurnUsageDto.fromJson(
          Map<String, dynamic>.from(json['usage'] as Map),
        ),
);

_GrokTurnUsageDto _$GrokTurnUsageDtoFromJson(Map json) =>
    _GrokTurnUsageDto(totalTokens: (json['totalTokens'] as num?)?.toInt());

_GrokReplayMetaDto _$GrokReplayMetaDtoFromJson(Map json) => _GrokReplayMetaDto(isReplay: json['isReplay'] as bool?);

_GrokQueueChangedDto _$GrokQueueChangedDtoFromJson(Map json) => _GrokQueueChangedDto(
  sessionId: json['sessionId'] as String,
  runningPromptId: json['runningPromptId'] as String?,
  runningText: json['runningText'] as String?,
);

_GrokEventMetaDto _$GrokEventMetaDtoFromJson(Map json) => _GrokEventMetaDto(
  eventId: json['eventId'] as String?,
  agentTimestampMs: (json['agentTimestampMs'] as num?)?.toInt(),
);

_GrokUserChunkMetaDto _$GrokUserChunkMetaDtoFromJson(Map json) =>
    _GrokUserChunkMetaDto(promptIndex: (json['promptIndex'] as num?)?.toInt());

_GrokToolCallMetaDto _$GrokToolCallMetaDtoFromJson(Map json) => _GrokToolCallMetaDto(
  tool: json['x.ai/tool'] == null
      ? null
      : GrokToolIdentityDto.fromJson(
          Map<String, dynamic>.from(json['x.ai/tool'] as Map),
        ),
);

_GrokToolIdentityDto _$GrokToolIdentityDtoFromJson(Map json) => _GrokToolIdentityDto(
  name: json['name'] as String?,
  kind: json['kind'] as String?,
);

_GrokTerminalInputDto _$GrokTerminalInputDtoFromJson(Map json) =>
    _GrokTerminalInputDto(command: json['command'] as String?);

_GrokPermissionRequestDto _$GrokPermissionRequestDtoFromJson(Map json) => _GrokPermissionRequestDto(
  toolCall: json['toolCall'] == null
      ? null
      : GrokPermissionToolCallDto.fromJson(
          Map<String, dynamic>.from(json['toolCall'] as Map),
        ),
);

_GrokPermissionToolCallDto _$GrokPermissionToolCallDtoFromJson(Map json) => _GrokPermissionToolCallDto(
  meta: json['_meta'] == null
      ? null
      : GrokToolCallMetaDto.fromJson(
          Map<String, dynamic>.from(json['_meta'] as Map),
        ),
  rawInput: json['rawInput'] == null
      ? null
      : GrokUseToolInputDto.fromJson(
          Map<String, dynamic>.from(json['rawInput'] as Map),
        ),
);

_GrokUseToolInputDto _$GrokUseToolInputDtoFromJson(Map json) =>
    _GrokUseToolInputDto(toolName: json['tool_name'] as String?);
