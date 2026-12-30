// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'grok_protocol_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_GrokSubagentCancelRequestDto _$GrokSubagentCancelRequestDtoFromJson(
  Map json,
) => _GrokSubagentCancelRequestDto(subagentId: json['subagentId'] as String);

Map<String, dynamic> _$GrokSubagentCancelRequestDtoToJson(
  _GrokSubagentCancelRequestDto instance,
) => <String, dynamic>{'subagentId': instance.subagentId};

_GrokSubagentCancelOutcomeDto _$GrokSubagentCancelOutcomeDtoFromJson(
  Map json,
) => _GrokSubagentCancelOutcomeDto(
  kind: $enumDecode(
    _$GrokSubagentCancelOutcomeKindEnumMap,
    json['kind'],
    unknownValue: GrokSubagentCancelOutcomeKind.unknown,
  ),
  status: $enumDecodeNullable(
    _$GrokSubagentStatusEnumMap,
    json['status'],
    unknownValue: GrokSubagentStatus.unknown,
  ),
);

const _$GrokSubagentCancelOutcomeKindEnumMap = {
  GrokSubagentCancelOutcomeKind.cancelled: 'cancelled',
  GrokSubagentCancelOutcomeKind.alreadyFinished: 'already_finished',
  GrokSubagentCancelOutcomeKind.unknown: 'unknown',
};

const _$GrokSubagentStatusEnumMap = {
  GrokSubagentStatus.completed: 'completed',
  GrokSubagentStatus.failed: 'failed',
  GrokSubagentStatus.cancelled: 'cancelled',
  GrokSubagentStatus.unknown: 'unknown',
};

_GrokSubagentCancelResponseEnvelopeDto _$GrokSubagentCancelResponseEnvelopeDtoFromJson(Map json) =>
    _GrokSubagentCancelResponseEnvelopeDto(
      result: GrokSubagentCancelResponseDto.fromJson(
        Map<String, dynamic>.from(json['result'] as Map),
      ),
    );

_GrokSubagentCancelResponseDto _$GrokSubagentCancelResponseDtoFromJson(
  Map json,
) => _GrokSubagentCancelResponseDto(
  subagentId: json['subagentId'] as String,
  cancelled: json['cancelled'] as bool,
  outcome: GrokSubagentCancelOutcomeDto.fromJson(
    Map<String, dynamic>.from(json['outcome'] as Map),
  ),
);

_GrokReasoningEffortOptionDto _$GrokReasoningEffortOptionDtoFromJson(
  Map json,
) => _GrokReasoningEffortOptionDto(
  id: json['id'] as String?,
  value: json['value'] as String?,
  label: json['label'] as String?,
  description: json['description'] as String?,
  isDefault: json['default'] as bool? ?? false,
);

Map<String, dynamic> _$GrokReasoningEffortOptionDtoToJson(
  _GrokReasoningEffortOptionDto instance,
) => <String, dynamic>{
  'id': ?instance.id,
  'value': ?instance.value,
  'label': ?instance.label,
  'description': ?instance.description,
  'default': instance.isDefault,
};

_GrokModelMetadataDto _$GrokModelMetadataDtoFromJson(Map json) => _GrokModelMetadataDto(
  supportsReasoningEffort: json['supportsReasoningEffort'] as bool?,
  reasoningEfforts:
      (json['reasoningEfforts'] as List<dynamic>?)
          ?.map(
            (e) => GrokReasoningEffortOptionDto.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList() ??
      const <GrokReasoningEffortOptionDto>[],
  reasoningEffort: json['reasoningEffort'] as String?,
);

_GrokModelInfoDto _$GrokModelInfoDtoFromJson(Map json) => _GrokModelInfoDto(
  modelId: json['modelId'] as String?,
  name: json['name'] as String?,
  description: json['description'] as String?,
  metadata: json['_meta'] == null
      ? null
      : GrokModelMetadataDto.fromJson(
          Map<String, dynamic>.from(json['_meta'] as Map),
        ),
);

_GrokSessionModelStateDto _$GrokSessionModelStateDtoFromJson(Map json) => _GrokSessionModelStateDto(
  availableModels:
      (json['availableModels'] as List<dynamic>?)
          ?.map(
            (e) => GrokModelInfoDto.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList() ??
      const <GrokModelInfoDto>[],
  currentModelId: json['currentModelId'] as String?,
);

_GrokInitializeMetadataDto _$GrokInitializeMetadataDtoFromJson(Map json) => _GrokInitializeMetadataDto(
  grokShell: json['grokShell'] as bool?,
  agentVersion: json['agentVersion'] as String?,
  modelState: json['modelState'] == null
      ? null
      : GrokSessionModelStateDto.fromJson(
          Map<String, dynamic>.from(json['modelState'] as Map),
        ),
);

_GrokModelStateEnvelopeDto _$GrokModelStateEnvelopeDtoFromJson(Map json) => _GrokModelStateEnvelopeDto(
  metadata: json['_meta'] == null
      ? null
      : GrokInitializeMetadataDto.fromJson(
          Map<String, dynamic>.from(json['_meta'] as Map),
        ),
  models: json['models'] == null
      ? null
      : GrokSessionModelStateDto.fromJson(
          Map<String, dynamic>.from(json['models'] as Map),
        ),
);

_GrokSessionUsageResponseDto _$GrokSessionUsageResponseDtoFromJson(Map json) => _GrokSessionUsageResponseDto(
  usage: GrokSessionUsageDto.fromJson(
    Map<String, dynamic>.from(json['usage'] as Map),
  ),
);

_GrokSessionUsageDto _$GrokSessionUsageDtoFromJson(Map json) => _GrokSessionUsageDto(
  inputTokens: (json['inputTokens'] as num).toInt(),
  outputTokens: (json['outputTokens'] as num).toInt(),
  cachedReadTokens: (json['cachedReadTokens'] as num).toInt(),
  cacheCreationTokens: (json['cacheCreationTokens'] as num).toInt(),
);
