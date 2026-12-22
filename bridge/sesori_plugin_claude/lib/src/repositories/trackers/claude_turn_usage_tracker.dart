import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../../api/models/claude_stream_message.dart";

/// Turns one CLI process's running session total into the usage of each turn.
class ClaudeTurnUsageTracker({required bool resumed}) {
  /// The session total already counted. Null until a resumed process, whose
  /// first total includes the restored history, reports it.
  ClaudeTokenUsage? _counted = resumed ? null : ClaudeTokenUsage.zero;

  /// What the turn [result] ends used, or null when there is nothing to count.
  PluginTurnUsage? settle({required ClaudeResultMessage result}) {
    final total = result.sessionUsage;
    if (total == null) return null;
    final counted = _counted;
    _counted = total;
    if (counted == null) {
      final usage = result.turnUsage;
      return usage == null ? null : _toPlugin(usage: usage);
    }
    final growth = ClaudeTokenUsage(
      inputTokens: total.inputTokens - counted.inputTokens,
      cacheReadTokens: total.cacheReadTokens - counted.cacheReadTokens,
      cacheCreationTokens: total.cacheCreationTokens - counted.cacheCreationTokens,
      outputTokens: total.outputTokens - counted.outputTokens,
    );
    // `/clear` restarts the total, so a lower one is all new.
    final restarted =
        growth.inputTokens < 0 ||
        growth.cacheReadTokens < 0 ||
        growth.cacheCreationTokens < 0 ||
        growth.outputTokens < 0;
    return _toPlugin(usage: restarted ? total : growth);
  }

  static PluginTurnUsage? _toPlugin({required ClaudeTokenUsage usage}) {
    if (usage.inputTokens + usage.cacheReadTokens + usage.cacheCreationTokens + usage.outputTokens == 0) return null;
    return PluginTurnUsage(
      inputTokens: usage.inputTokens,
      cacheReadTokens: usage.cacheReadTokens,
      cacheWriteTokens: usage.cacheCreationTokens,
      outputTokens: usage.outputTokens,
    );
  }
}
