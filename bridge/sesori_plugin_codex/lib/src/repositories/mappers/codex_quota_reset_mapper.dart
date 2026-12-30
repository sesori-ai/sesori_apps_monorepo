import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../../api/models/codex_rate_limits_dto.dart";

/// Reads when a refused turn's allowance is back from the rate-limit update
/// Codex sends right before that turn fails.
final class const CodexQuotaResetMapper() {
  /// The windows Codex 0.179.0 and 0.180.0 name, in minutes, and the 5% either
  /// way they allow: 5 hours, a day, a week, 30 days and a year.
  static const _knownMinutes = [5 * 60, 24 * 60, 7 * 24 * 60, 30 * 24 * 60, 365 * 24 * 60];
  static bool _isKnownWindow({required int? minutes}) =>
      minutes != null && _knownMinutes.any((known) => (minutes - known).abs() * 20 <= known);

  /// Unknown unless [lastSnapshot] says that a window is used up and its reset
  /// is still ahead. With both used up, the later one holds the agent back.
  PluginQuotaReset map({required CodexRateLimitSnapshotDto? lastSnapshot, required DateTime observedAt}) {
    switch (lastSnapshot?.rateLimitReachedType) {
      case CodexRateLimitReachedType.rateLimitReached:
        break;
      case null ||
          CodexRateLimitReachedType.unknown ||
          CodexRateLimitReachedType.workspaceOwnerCreditsDepleted ||
          CodexRateLimitReachedType.workspaceMemberCreditsDepleted ||
          CodexRateLimitReachedType.workspaceOwnerUsageLimitReached ||
          CodexRateLimitReachedType.workspaceMemberUsageLimitReached:
        return const PluginQuotaResetUnknown();
    }
    DateTime? latest;
    for (final window in [lastSnapshot?.primary, lastSnapshot?.secondary]) {
      if (window == null || window.usedPercent < 100) continue;
      final minutes = window.windowDurationMins;
      if (!_isKnownWindow(minutes: minutes)) {
        Log.w("[codex] a used-up window of $minutes minutes is not one this bridge knows; its reset is not used");
        return const PluginQuotaResetUnknown();
      }
      final resetAt = resetTimeFromUnixSeconds(seconds: window.resetsAt, now: observedAt);
      // A used-up window without a usable reset may be the one that holds longest.
      if (resetAt == null) return const PluginQuotaResetUnknown();
      if (latest == null || resetAt.isAfter(latest)) latest = resetAt;
    }
    return latest != null && latest.isAfter(observedAt)
        ? PluginQuotaResetKnown(resetAt: latest)
        : const PluginQuotaResetUnknown();
  }
}
