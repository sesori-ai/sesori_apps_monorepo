import "package:freezed_annotation/freezed_annotation.dart";

part "record_harness_turn_usage_request.freezed.dart";
part "record_harness_turn_usage_request.g.dart";

/// The auth server's `ProductAnalyticsEventPlatform` values a bridge runs on.
enum ProductAnalyticsPlatform() {
  @JsonValue("MACOS")
  macos,
  @JsonValue("LINUX")
  linux,
  @JsonValue("WINDOWS")
  windows,
}

/// The auth server's `ProductAnalyticsHarness` values the bridge sends. Its
/// `other` is left out: the bridge never guesses.
enum ProductAnalyticsHarness() {
  @JsonValue("opencode")
  opencode,
  @JsonValue("codex")
  codex,
  @JsonValue("github_copilot")
  githubCopilot,
  @JsonValue("cursor")
  cursor,
  @JsonValue("claude_code")
  claudeCode,
  @JsonValue("hermes_agent")
  hermesAgent,
  @JsonValue("pi")
  pi,
  @JsonValue("oh_my_pi")
  ohMyPi,
  @JsonValue("deepseek")
  deepseek,
  @JsonValue("grok_build")
  grokBuild,
  @JsonValue("antigravity")
  antigravity,
  @JsonValue("muse_code")
  museCode,
}

/// The body of the auth server's `POST /product-analytics/events` for one ended
/// turn. The server's event schema is strict.
@Freezed(fromJson: false, toJson: true)
sealed class RecordHarnessTurnUsageRequest with _$RecordHarnessTurnUsageRequest {
  const factory({
    @Default(1) int schemaVersion,
    required ProductAnalyticsPlatform platform,
    required String appVersion,
    @Default("harness_turn_usage") String name,
    required int occurredAtMicros,
    required HarnessTurnUsageParams params,
  }) = _RecordHarnessTurnUsageRequest;
}

/// Token counts are decimal strings, because the server stores every param as a
/// string. A cache count the harness doesn't report is left out.
@Freezed(fromJson: false, toJson: true)
sealed class HarnessTurnUsageParams with _$HarnessTurnUsageParams {
  const factory({
    required ProductAnalyticsHarness harness,
    @JsonKey(name: "input_tokens") required String inputTokens,
    @JsonKey(name: "cache_read_tokens", includeIfNull: false) required String? cacheReadTokens,
    @JsonKey(name: "cache_write_tokens", includeIfNull: false) required String? cacheWriteTokens,
    @JsonKey(name: "output_tokens") required String outputTokens,
  }) = _HarnessTurnUsageParams;
}
