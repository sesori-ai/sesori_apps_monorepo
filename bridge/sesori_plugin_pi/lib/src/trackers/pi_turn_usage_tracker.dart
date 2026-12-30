import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/pi_session_history_dto.dart";

/// Adds up the model calls of each session's running agent run.
///
/// A call outside a run the bridge saw start is never counted, so nothing Pi
/// did unseen can slip into a later count.
final class PiTurnUsageTracker() {
  final Map<String, _PiRunUsage> _runs = {};

  /// Pi starts a run again after a retry or a compaction: it stays the same run.
  void start({required String sessionId, required DateTime now}) =>
      _runs.putIfAbsent(sessionId, () => _PiRunUsage(collectedFrom: now));

  void add({required String sessionId, required PiUsageDto usage}) {
    final run = _runs[sessionId];
    if (run == null) return;
    run
      ..input += usage.input
      ..output += usage.output
      ..cacheRead += usage.cacheRead
      ..cacheWrite += usage.cacheWrite;
  }

  /// What the ended run used, all of it after `collectedFrom`, or null when Pi
  /// reported no tokens. The next run starts at 0.
  ({DateTime collectedFrom, PluginTurnUsage usage})? take({required String sessionId}) {
    final run = _runs.remove(sessionId);
    if (run == null || run.input + run.output + run.cacheRead + run.cacheWrite == 0) return null;
    return (
      collectedFrom: run.collectedFrom,
      usage: PluginTurnUsage(
        inputTokens: run.input,
        // Pi's 0 may mean "not reported", which must not pass for a real 0.
        cacheReadTokens: run.cacheRead == 0 ? null : run.cacheRead,
        cacheWriteTokens: run.cacheWrite == 0 ? null : run.cacheWrite,
        outputTokens: run.output,
      ),
    );
  }
}

final class _PiRunUsage({required final DateTime collectedFrom}) {
  int input = 0;
  int output = 0;
  int cacheRead = 0;
  int cacheWrite = 0;
}
