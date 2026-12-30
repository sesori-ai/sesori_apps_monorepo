// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'claude_rate_limit_info_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClaudeRateLimitInfoDto _$ClaudeRateLimitInfoDtoFromJson(Map json) => _ClaudeRateLimitInfoDto(
  status: _status(json['status']),
  rateLimitType: _type(json['rateLimitType']),
  rawRateLimitType: _textOrNull(
    _readRateLimitType(json, 'rawRateLimitType'),
  ),
  utilization: _finiteOrNull(json['utilization']),
  resetsAt: _numOrNull(json['resetsAt']),
);
