// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'claude_token_usage_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClaudeTokenUsageDto _$ClaudeTokenUsageDtoFromJson(Map json) =>
    _ClaudeTokenUsageDto(
      inputTokens: _intOrNull(_readInput(json, 'inputTokens')),
      cacheReadTokens: _intOrNull(_readCacheRead(json, 'cacheReadTokens')),
      cacheCreationTokens: _intOrNull(
        _readCacheCreation(json, 'cacheCreationTokens'),
      ),
      outputTokens: _intOrNull(_readOutput(json, 'outputTokens')),
    );
