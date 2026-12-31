// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'codex_rate_limits_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CodexRateLimitsReadResponseDto _$CodexRateLimitsReadResponseDtoFromJson(
  Map json,
) => _CodexRateLimitsReadResponseDto(
  rateLimits: CodexRateLimitSnapshotDto.fromJson(
    Map<String, dynamic>.from(json['rateLimits'] as Map),
  ),
  rateLimitsByLimitId: (json['rateLimitsByLimitId'] as Map?)?.map(
    (k, e) => MapEntry(
      k as String,
      CodexRateLimitSnapshotDto.fromJson(Map<String, dynamic>.from(e as Map)),
    ),
  ),
);

_CodexRateLimitsUpdatedDto _$CodexRateLimitsUpdatedDtoFromJson(Map json) =>
    _CodexRateLimitsUpdatedDto(
      rateLimits: CodexRateLimitSnapshotDto.fromJson(
        Map<String, dynamic>.from(json['rateLimits'] as Map),
      ),
    );

_CodexRateLimitSnapshotDto _$CodexRateLimitSnapshotDtoFromJson(Map json) =>
    _CodexRateLimitSnapshotDto(
      limitId: json['limitId'] as String?,
      primary: json['primary'] == null
          ? null
          : CodexRateLimitWindowDto.fromJson(
              Map<String, dynamic>.from(json['primary'] as Map),
            ),
      secondary: json['secondary'] == null
          ? null
          : CodexRateLimitWindowDto.fromJson(
              Map<String, dynamic>.from(json['secondary'] as Map),
            ),
      rateLimitReachedType: $enumDecodeNullable(
        _$CodexRateLimitReachedTypeEnumMap,
        json['rateLimitReachedType'],
        unknownValue: CodexRateLimitReachedType.unknown,
      ),
    );

const _$CodexRateLimitReachedTypeEnumMap = {
  CodexRateLimitReachedType.rateLimitReached: 'rate_limit_reached',
  CodexRateLimitReachedType.workspaceOwnerCreditsDepleted:
      'workspace_owner_credits_depleted',
  CodexRateLimitReachedType.workspaceMemberCreditsDepleted:
      'workspace_member_credits_depleted',
  CodexRateLimitReachedType.workspaceOwnerUsageLimitReached:
      'workspace_owner_usage_limit_reached',
  CodexRateLimitReachedType.workspaceMemberUsageLimitReached:
      'workspace_member_usage_limit_reached',
  CodexRateLimitReachedType.unknown: 'unknown',
};

_CodexRateLimitWindowDto _$CodexRateLimitWindowDtoFromJson(Map json) =>
    _CodexRateLimitWindowDto(
      usedPercent: (json['usedPercent'] as num).toInt(),
      windowDurationMins: (json['windowDurationMins'] as num?)?.toInt(),
      resetsAt: (json['resetsAt'] as num?)?.toInt(),
    );
