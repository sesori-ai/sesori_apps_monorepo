// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'codex_token_usage_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CodexTokenUsageUpdatedDto _$CodexTokenUsageUpdatedDtoFromJson(Map json) =>
    _CodexTokenUsageUpdatedDto(
      threadId: json['threadId'] as String,
      turnId: json['turnId'] as String,
      tokenUsage: CodexThreadTokenUsageDto.fromJson(
        Map<String, dynamic>.from(json['tokenUsage'] as Map),
      ),
    );

_CodexThreadTokenUsageDto _$CodexThreadTokenUsageDtoFromJson(Map json) =>
    _CodexThreadTokenUsageDto(
      total: CodexTokenUsageDto.fromJson(
        Map<String, dynamic>.from(json['total'] as Map),
      ),
      last: CodexTokenUsageDto.fromJson(
        Map<String, dynamic>.from(json['last'] as Map),
      ),
    );

_CodexTokenUsageDto _$CodexTokenUsageDtoFromJson(Map json) =>
    _CodexTokenUsageDto(
      inputTokens: (json['inputTokens'] as num).toInt(),
      cachedInputTokens: (json['cachedInputTokens'] as num).toInt(),
      cacheWriteInputTokens: (json['cacheWriteInputTokens'] as num?)?.toInt(),
      outputTokens: (json['outputTokens'] as num).toInt(),
    );
