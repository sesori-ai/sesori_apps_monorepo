import "package:freezed_annotation/freezed_annotation.dart";

part "claude_usage_dto.freezed.dart";
part "claude_usage_dto.g.dart";

/// The plan part of the `get_usage` control response (experimental in the
/// SDK, `SDKControlGetUsageResponse`). The session totals are not read.
@Freezed(fromJson: true, toJson: false)
sealed class ClaudeUsageDto with _$ClaudeUsageDto {
  const factory({
    /// False for API-key, Bedrock and Vertex logins, whose plans have no
    /// rate limits; [rateLimits] is then null.
    @JsonKey(name: "rate_limits_available") required bool? rateLimitsAvailable,
    @JsonKey(name: "rate_limits") required ClaudeUsageRateLimitsDto? rateLimits,
  }) = _ClaudeUsageDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeUsageDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class ClaudeUsageRateLimitsDto with _$ClaudeUsageRateLimitsDto {
  const factory({
    /// The weekly window across all models.
    @JsonKey(name: "seven_day") required ClaudeUsageWindowDto? sevenDay,
  }) = _ClaudeUsageRateLimitsDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeUsageRateLimitsDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class ClaudeUsageWindowDto with _$ClaudeUsageWindowDto {
  const factory({
    /// Percentage of the window used, 0-100.
    required double? utilization,

    /// ISO 8601 time the window resets.
    @JsonKey(name: "resets_at") required String? resetsAt,
  }) = _ClaudeUsageWindowDto;

  factory fromJson(Map<String, dynamic> json) => _$ClaudeUsageWindowDtoFromJson(json);
}
