import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../../api/models/claude_stream_message.dart";
import "../../api/models/claude_usage_dto.dart";
import "../../models/claude_rate_limit_type.dart";

/// Reads the weekly window across all models from what the CLI reports, and
/// nothing else: a reading without it maps to null rather than a guess.
final class const ClaudeWeeklyAllowanceMapper() {
  /// From `get_usage`, whose `utilization` is a percentage (0-100).
  PluginWeeklyAllowance? fromUsage({required ClaudeUsageDto usage, required DateTime readStartedAt}) {
    if (usage.rateLimitsAvailable != true) return null;
    final window = usage.rateLimits?.sevenDay;
    final utilization = window?.utilization;
    if (window == null || utilization == null) return null;
    final resetsAt = window.resetsAt;
    return PluginWeeklyAllowance(
      usedPercent: _percent(utilization),
      resetsAt: resetsAt == null ? null : DateTime.tryParse(resetsAt)?.toUtc(),
      readStartedAt: readStartedAt,
    );
  }

  /// From a `rate_limit_event` about the weekly window, whose `utilization` is
  /// a fraction (0-1): shipped CLIs render it as `Math.floor(utilization*100)`
  /// in "You've used N% of your weekly limit" (verified in 2.1.80's cli.js).
  /// [receivedAt] stands in for the start: the CLI sends it as the turn runs.
  PluginWeeklyAllowance? fromRateLimitEvent({
    required ClaudeRateLimitEventMessage message,
    required DateTime receivedAt,
  }) {
    final info = message.info;
    final utilization = info.utilization;
    if (info.rateLimitType != ClaudeRateLimitType.sevenDay || utilization == null) return null;
    return PluginWeeklyAllowance(
      usedPercent: _percent(utilization * 100),
      resetsAt: resetTimeFromUnixSeconds(seconds: info.resetsAt, now: receivedAt),
      readStartedAt: receivedAt,
    );
  }

  int _percent(double value) => value.round().clamp(0, 100);
}
