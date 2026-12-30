import "package:freezed_annotation/freezed_annotation.dart";

part "codex_rate_limits_dto.freezed.dart";
part "codex_rate_limits_dto.g.dart";

/// `account/rateLimits/read` result; only the fields Sesori reads.
@Freezed(fromJson: true, toJson: false)
sealed class CodexRateLimitsReadResponseDto with _$CodexRateLimitsReadResponseDto {
  const factory({
    /// Backward-compatible single-bucket view.
    required CodexRateLimitSnapshotDto rateLimits,

    /// Every metered bucket, keyed by `limitId` (for example `codex`).
    required Map<String, CodexRateLimitSnapshotDto>? rateLimitsByLimitId,
  }) = _CodexRateLimitsReadResponseDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRateLimitsReadResponseDtoFromJson(json);
}

/// `account/rateLimits/updated` params.
@Freezed(fromJson: true, toJson: false)
sealed class CodexRateLimitsUpdatedDto with _$CodexRateLimitsUpdatedDto {
  const factory({required CodexRateLimitSnapshotDto rateLimits}) = _CodexRateLimitsUpdatedDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRateLimitsUpdatedDtoFromJson(json);
}

/// Which limit a refused turn hit: `RateLimitReachedType`, the same in Codex
/// 0.179.0 and 0.180.0. Only [rateLimitReached] is one of the bucket's windows;
/// the others are used-up credits and spend caps, which don't reset.
@JsonEnum(fieldRename: FieldRename.snake)
enum CodexRateLimitReachedType() {
  rateLimitReached,
  workspaceOwnerCreditsDepleted,
  workspaceMemberCreditsDepleted,
  workspaceOwnerUsageLimitReached,
  workspaceMemberUsageLimitReached,
  unknown,
}

/// One metered bucket with up to two windows; which window is weekly is told
/// only by [CodexRateLimitWindowDto.windowDurationMins].
@Freezed(fromJson: true, toJson: false)
sealed class CodexRateLimitSnapshotDto with _$CodexRateLimitSnapshotDto {
  const factory({
    required String? limitId,
    required CodexRateLimitWindowDto? primary,
    required CodexRateLimitWindowDto? secondary,

    /// Set only on the update a refused turn sends.
    @JsonKey(unknownEnumValue: CodexRateLimitReachedType.unknown)
    required CodexRateLimitReachedType? rateLimitReachedType,
  }) = _CodexRateLimitSnapshotDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRateLimitSnapshotDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexRateLimitWindowDto with _$CodexRateLimitWindowDto {
  const factory({
    /// 0-100.
    required int usedPercent,
    required int? windowDurationMins,

    /// Unix seconds.
    required int? resetsAt,
  }) = _CodexRateLimitWindowDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexRateLimitWindowDtoFromJson(json);
}
