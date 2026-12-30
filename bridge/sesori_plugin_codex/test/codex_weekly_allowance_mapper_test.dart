import "package:codex_plugin/src/api/models/codex_rate_limits_dto.dart";
import "package:codex_plugin/src/repositories/mappers/codex_weekly_allowance_mapper.dart";
import "package:test/test.dart";

// Payload shapes follow GetAccountRateLimitsResponse and RateLimitSnapshot in
// Codex rust-v0.177.3; no live ChatGPT login was used.
void main() {
  const mapper = CodexWeeklyAllowanceMapper();

  Map<String, Object?> window({required int minutes, required int used}) => {
    "usedPercent": used,
    "windowDurationMins": minutes,
    "resetsAt": 1766048400,
  };

  test("prefers the codex bucket from rateLimitsByLimitId", () {
    final response = CodexRateLimitsReadResponseDto.fromJson({
      "rateLimits": {"limitId": "codex_other", "primary": window(minutes: 10080, used: 90)},
      "rateLimitsByLimitId": {
        "codex": {
          "limitId": "codex",
          "primary": window(minutes: 300, used: 10),
          "secondary": window(minutes: 10080, used: 35),
        },
      },
      "ordinaryUsageAllowed": true,
    });

    final allowance = mapper.fromReadResponse(response: response, readStartedAt: DateTime.utc(2026, 12, 14, 12));

    expect(allowance?.usedPercent, 35);
    expect(allowance?.resetsAt, DateTime.fromMillisecondsSinceEpoch(1766048400 * 1000, isUtc: true));
  });

  test("reads a bucket without limitId as codex and finds the weekly window in either slot", () {
    final response = CodexRateLimitsReadResponseDto.fromJson({
      "rateLimits": {"primary": window(minutes: 10100, used: 61), "secondary": null},
    });

    expect(mapper.fromReadResponse(response: response, readStartedAt: DateTime.utc(2026, 12, 14, 12))?.usedPercent, 61);
  });

  test("an out-of-range or millisecond reset keeps the reading without a reset", () {
    for (final odd in [99999999999999, 1766048400 * 1000, -1]) {
      final snapshot = CodexRateLimitSnapshotDto.fromJson({
        "primary": {...window(minutes: 10080, used: 35), "resetsAt": odd},
      });
      final allowance = mapper.fromSnapshot(snapshot: snapshot, readStartedAt: DateTime.utc(2026, 12, 14, 12));
      expect((allowance?.usedPercent, allowance?.resetsAt), (35, null), reason: "$odd");
    }
  });

  test("returns null when no window lasts about a week", () {
    final snapshot = CodexRateLimitSnapshotDto.fromJson({
      "limitId": "codex",
      "primary": window(minutes: 300, used: 40),
      "secondary": {"usedPercent": 22, "windowDurationMins": null, "resetsAt": null},
    });

    expect(mapper.fromSnapshot(snapshot: snapshot, readStartedAt: DateTime.utc(2026, 12, 14, 12)), isNull);
  });
}
