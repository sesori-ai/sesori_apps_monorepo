import "package:freezed_annotation/freezed_annotation.dart";

part "codex_token_usage_dto.freezed.dart";
part "codex_token_usage_dto.g.dart";

/// `thread/tokenUsage/updated` params.
@Freezed(fromJson: true, toJson: false)
sealed class CodexTokenUsageUpdatedDto with _$CodexTokenUsageUpdatedDto {
  const factory({
    required String threadId,
    required String turnId,
    required CodexThreadTokenUsageDto tokenUsage,
  }) = _CodexTokenUsageUpdatedDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexTokenUsageUpdatedDtoFromJson(json);
}

@Freezed(fromJson: true, toJson: false)
sealed class CodexThreadTokenUsageDto with _$CodexThreadTokenUsageDto {
  const factory({
    /// Everything the thread spent, restored history included.
    required CodexTokenUsageDto total,

    /// The latest model call alone.
    required CodexTokenUsageDto last,
  }) = _CodexThreadTokenUsageDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexThreadTokenUsageDtoFromJson(json);
}

/// `totalTokens` is left out: Codex can set it to the context window.
@Freezed(fromJson: true, toJson: false)
sealed class CodexTokenUsageDto with _$CodexTokenUsageDto {
  const factory({
    /// Includes both cache counts.
    required int inputTokens,
    required int cachedInputTokens,

    /// Null on Codex versions that don't report it.
    required int? cacheWriteInputTokens,

    /// Includes reasoning.
    required int outputTokens,
  }) = _CodexTokenUsageDto;

  factory fromJson(Map<String, dynamic> json) => _$CodexTokenUsageDtoFromJson(json);
}
