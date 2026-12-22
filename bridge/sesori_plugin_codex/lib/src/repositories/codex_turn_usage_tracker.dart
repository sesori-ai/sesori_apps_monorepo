import "dart:math";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/codex_token_usage_dto.dart";

/// Turns each thread's running token total into the usage of its turns.
///
/// It keeps its totals across reconnects. A plugin restart drops them, and every
/// resumed thread then starts from its restored total again.
class CodexTurnUsageTracker() {
  static const _zero = CodexTokenUsageDto(
    inputTokens: 0,
    cachedInputTokens: 0,
    cacheWriteInputTokens: 0,
    outputTokens: 0,
  );

  final Map<String, _ThreadUsage> _threads = {};

  /// A thread this bridge run started, which has spent nothing yet.
  void recordNewThread({required String threadId}) =>
      _threads[threadId] = _ThreadUsage(counted: _zero, mayHaveHistory: false);

  /// A resumed or forked thread, which may bring usage from its history.
  void recordRestoredThread({required String threadId}) =>
      _threads.putIfAbsent(threadId, () => _ThreadUsage(counted: null, mayHaveHistory: true));

  void observeTurnStarted({required String threadId, required String turnId}) =>
      _threads.putIfAbsent(threadId, () => _ThreadUsage(counted: null, mayHaveHistory: false)).runningTurnId = turnId;

  void observeUsage({required CodexTokenUsageUpdatedDto update}) {
    final CodexTokenUsageUpdatedDto(:threadId, :turnId, tokenUsage: CodexThreadTokenUsageDto(:total, :last)) = update;
    final thread = _threads.putIfAbsent(threadId, () => _ThreadUsage(counted: null, mayHaveHistory: true));
    if (thread.runningTurnId != turnId || total.inputTokens + total.outputTokens == 0) {
      // A restored total, sent on resume. A revert restores a lower one, and a
      // call that exceeds the context length restarts it at zero.
      thread.settle(total: total);
      return;
    }
    var highest = thread.latest ?? thread.counted;
    if (highest == null) {
      if (thread.mayHaveHistory || total != last) {
        // The total may include history, so this turn can't be counted.
        thread.settle(total: total);
        thread.runningTurnId = null;
        return;
      }
      // A sub-agent's first call: Codex starts its thread without announcing it.
      highest = thread.counted = _zero;
    }
    if (total.inputTokens + total.outputTokens > highest.inputTokens + highest.outputTokens) thread.latest = total;
  }

  /// What the ended turn used, whatever its status, or null when it has
  /// nothing to count.
  PluginTurnUsage? takeTurn({required String threadId, required String turnId}) {
    final thread = _threads[threadId];
    if (thread == null || thread.runningTurnId != turnId) return null;
    thread.runningTurnId = null;
    final _ThreadUsage(:counted, :latest) = thread;
    if (counted == null || latest == null) return null;
    thread.settle(total: latest);
    final cacheRead = max(0, latest.cachedInputTokens - counted.cachedInputTokens);
    final latestCacheWrite = latest.cacheWriteInputTokens;
    final cacheWrite = latestCacheWrite == null
        ? null
        : max(0, latestCacheWrite - (counted.cacheWriteInputTokens ?? 0));
    final input = max(0, latest.inputTokens - counted.inputTokens - cacheRead - (cacheWrite ?? 0));
    final output = max(0, latest.outputTokens - counted.outputTokens);
    if (input + cacheRead + (cacheWrite ?? 0) + output == 0) return null;
    return PluginTurnUsage(
      inputTokens: input,
      cacheReadTokens: cacheRead,
      cacheWriteTokens: cacheWrite,
      outputTokens: output,
    );
  }
}

class _ThreadUsage({
  /// The total already counted, or null while it is unknown.
  required var CodexTokenUsageDto? counted,
  required final bool mayHaveHistory,
}) {
  /// The highest total reported since [counted].
  CodexTokenUsageDto? latest;

  /// The running turn, when this bridge run saw it start and can count it.
  String? runningTurnId;

  void settle({required CodexTokenUsageDto total}) {
    counted = total;
    latest = null;
  }
}
