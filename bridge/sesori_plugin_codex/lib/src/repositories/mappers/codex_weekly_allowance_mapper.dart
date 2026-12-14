import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../../api/models/codex_rate_limits_dto.dart";

/// Finds the weekly window of the general `codex` bucket, the same way the
/// Codex TUI labels a window "weekly": a duration within 5% of 7 days. A
/// snapshot without such a window maps to null rather than a guess.
final class const CodexWeeklyAllowanceMapper() {
  static const _weekMinutes = 7 * 24 * 60;
  static const _codexLimitId = "codex";

  PluginWeeklyAllowance? fromReadResponse({
    required CodexRateLimitsReadResponseDto response,
    required DateTime readStartedAt,
  }) => fromSnapshot(
    snapshot: response.rateLimitsByLimitId?[_codexLimitId] ?? response.rateLimits,
    readStartedAt: readStartedAt,
  );

  /// For a pushed snapshot, [readStartedAt] is when it arrived.
  PluginWeeklyAllowance? fromSnapshot({required CodexRateLimitSnapshotDto snapshot, required DateTime readStartedAt}) {
    // Codex reads a missing limitId as the general bucket; others are
    // model-specific limits.
    final limitId = snapshot.limitId;
    if (limitId != null && limitId != _codexLimitId) return null;
    for (final window in [snapshot.primary, snapshot.secondary]) {
      if (window == null || !_isWeekly(window)) continue;
      final resetsAt = window.resetsAt;
      return PluginWeeklyAllowance(
        usedPercent: window.usedPercent.clamp(0, 100),
        resetsAt: resetsAt == null ? null : DateTime.fromMillisecondsSinceEpoch(resetsAt * 1000, isUtc: true),
        readStartedAt: readStartedAt,
      );
    }
    return null;
  }

  bool _isWeekly(CodexRateLimitWindowDto window) {
    final minutes = window.windowDurationMins;
    return minutes != null && (minutes - _weekMinutes).abs() * 20 <= _weekMinutes;
  }
}
