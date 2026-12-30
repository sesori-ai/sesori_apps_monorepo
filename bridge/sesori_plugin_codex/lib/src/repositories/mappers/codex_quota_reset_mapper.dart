import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../../api/models/codex_rate_limits_dto.dart";

/// Reads when a refused turn's allowance is back from the rate-limit update
/// Codex sends right before that turn fails.
final class const CodexQuotaResetMapper() {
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
      final seconds = window.resetsAt;
      // A used-up window without a reset may be the one that holds longest.
      if (seconds == null) return const PluginQuotaResetUnknown();
      final resetAt = DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
      if (latest == null || resetAt.isAfter(latest)) latest = resetAt;
    }
    return latest != null && latest.isAfter(observedAt)
        ? PluginQuotaResetKnown(resetAt: latest)
        : const PluginQuotaResetUnknown();
  }
}
