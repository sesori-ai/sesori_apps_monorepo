import "package:claude_plugin/claude_plugin.dart";
import "package:claude_plugin/src/api/models/claude_usage_dto.dart";
import "package:claude_plugin/src/repositories/mappers/claude_weekly_allowance_mapper.dart";
import "package:test/test.dart";

// Payload shapes follow `SDKControlGetUsageResponse` and `SDKRateLimitInfo`
// in @anthropic-ai/claude-agent-sdk 0.3.346; no live subscription login
// was used.
void main() {
  const mapper = ClaudeWeeklyAllowanceMapper();

  group("fromUsage", () {
    test("reads the seven_day window as a percentage", () {
      final usage = ClaudeUsageDto.fromJson({
        "rate_limits_available": true,
        "subscription_type": "max",
        "rate_limits": {
          "five_hour": {"utilization": 91.0, "resets_at": "2026-12-14T15:00:00Z"},
          "seven_day": {"utilization": 37.6, "resets_at": "2026-12-18T09:00:00Z"},
        },
      });

      final allowance = mapper.fromUsage(usage: usage, readStartedAt: DateTime.utc(2026, 12, 14, 12));

      expect(allowance?.usedPercent, 38);
      expect(allowance?.resetsAt, DateTime.utc(2026, 12, 18, 9));
    });

    test("returns null when the login has no rate limits", () {
      final usage = ClaudeUsageDto.fromJson({"rate_limits_available": false});

      expect(mapper.fromUsage(usage: usage, readStartedAt: DateTime.utc(2026, 12, 14, 12)), isNull);
    });

    test("returns null without a seven_day window instead of guessing", () {
      final usage = ClaudeUsageDto.fromJson({
        "rate_limits_available": true,
        "rate_limits": {
          "five_hour": {"utilization": 12.0, "resets_at": "2026-12-14T15:00:00Z"},
        },
      });

      expect(mapper.fromUsage(usage: usage, readStartedAt: DateTime.utc(2026, 12, 14, 12)), isNull);
    });
  });

  group("fromRateLimitEvent", () {
    ClaudeRateLimitEventMessage event({required ClaudeRateLimitType type, required double? utilization}) =>
        ClaudeRateLimitEventMessage(
          info: ClaudeRateLimitInfoDto(
            status: ClaudeRateLimitStatus.allowed,
            rateLimitType: type,
            rawRateLimitType: null,
            utilization: utilization,
            resetsAt: DateTime.utc(2026, 12, 18, 9).millisecondsSinceEpoch ~/ 1000,
          ),
          sessionId: "s",
          uuid: "u",
        );

    test("reads a weekly event's fraction as a percentage", () {
      final allowance = mapper.fromRateLimitEvent(
        message: event(type: ClaudeRateLimitType.sevenDay, utilization: 0.8),
        receivedAt: DateTime.utc(2026, 12, 14, 12),
      );

      expect(allowance?.usedPercent, 80);
      expect(allowance?.resetsAt, DateTime.utc(2026, 12, 18, 9));
    });

    test("ignores other windows and events without utilization", () {
      expect(
        mapper.fromRateLimitEvent(
          message: event(type: ClaudeRateLimitType.fiveHour, utilization: 0.8),
          receivedAt: DateTime.utc(2026, 12, 14, 12),
        ),
        isNull,
      );
      expect(
        mapper.fromRateLimitEvent(
          message: event(type: ClaudeRateLimitType.sevenDay, utilization: null),
          receivedAt: DateTime.utc(2026, 12, 14, 12),
        ),
        isNull,
      );
    });
  });
}
