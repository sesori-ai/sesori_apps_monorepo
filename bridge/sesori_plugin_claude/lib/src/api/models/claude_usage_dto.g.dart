// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'claude_usage_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ClaudeUsageDto _$ClaudeUsageDtoFromJson(Map json) => _ClaudeUsageDto(
  rateLimitsAvailable: json['rate_limits_available'] as bool?,
  rateLimits: json['rate_limits'] == null
      ? null
      : ClaudeUsageRateLimitsDto.fromJson(
          Map<String, dynamic>.from(json['rate_limits'] as Map),
        ),
);

_ClaudeUsageRateLimitsDto _$ClaudeUsageRateLimitsDtoFromJson(Map json) =>
    _ClaudeUsageRateLimitsDto(
      sevenDay: json['seven_day'] == null
          ? null
          : ClaudeUsageWindowDto.fromJson(
              Map<String, dynamic>.from(json['seven_day'] as Map),
            ),
    );

_ClaudeUsageWindowDto _$ClaudeUsageWindowDtoFromJson(Map json) =>
    _ClaudeUsageWindowDto(
      utilization: (json['utilization'] as num?)?.toDouble(),
      resetsAt: json['resets_at'] as String?,
    );
