import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/session_running_turn_record.dart";
import "../repositories/session_interruption_repository.dart";
import "../repositories/session_repository.dart";
import "chat_history_service.dart";
import "session_mutation_dispatcher.dart";

/// Decides, once a plugin is ready, what each turn an earlier bridge run left
/// running became: a turn still running is adopted by this run, one its harness
/// says it finished meanwhile is over, and any other its plugin reports idle
/// was cut off by the bridge stop and becomes the session's interruption.
class InterruptedTurnService({
  required final SessionInterruptionRepository _interruptions,
  required final SessionRepository _sessions,
  required final ChatHistoryService _chatHistory,
  required final SessionMutationDispatcher _mutations,
  required final Clock _clock,
}) {
  /// The start of this bridge run. A running row written before it was left
  /// by an earlier run.
  final DateTime _runStartedAt = _clock.now();

  /// Returns the sessions whose turn the bridge stop cut off, or null when
  /// the plugin's statuses could not be read and the rows wait for a later
  /// readiness.
  Future<Set<String>?> resolve({required String pluginId}) async {
    final leftovers = await _interruptions.readLeftovers(pluginId: pluginId, startedBefore: _runStartedAt);
    if (leftovers.isEmpty) return const {};
    final Map<String, SessionStatus> statuses;
    try {
      statuses = await _sessions.getPluginSessionStatuses(pluginId: pluginId);
    } on Object catch (error, stackTrace) {
      // No evidence the turns ended: keep the rows for the next readiness or
      // bridge run.
      Log.w("Could not read session statuses of plugin $pluginId to resolve left running turns", error, stackTrace);
      return null;
    }
    final cutOff = <String>{};
    for (final leftover in leftovers) {
      try {
        if (await _resolveLeftover(leftover: leftover, status: statuses[leftover.sessionId])) {
          cutOff.add(leftover.sessionId);
        }
      } on Object catch (error, stackTrace) {
        Log.w("Could not resolve the left running turn of session ${leftover.sessionId}", error, stackTrace);
      }
    }
    return cutOff;
  }

  /// Returns whether the turn was cut off. A session the plugin reports no
  /// status for is idle.
  Future<bool> _resolveLeftover({required SessionRunningTurnRecord leftover, required SessionStatus? status}) async {
    switch (status) {
      case SessionStatusBusy() || SessionStatusRetry():
        await _interruptions.adoptLeftover(leftover: leftover, now: _clock.now());
        // What the turn did while no bridge ran is missing from the stored history.
        _chatHistory.expectReimportAfterTurn(sessionId: leftover.sessionId);
        return false;
      case SessionStatusIdle() || null:
        if (await _finishedMeanwhile(leftover: leftover)) {
          await _interruptions.dropLeftover(leftover: leftover);
          // Its answer is missing from the stored history too.
          _chatHistory
            ..expectReimportAfterTurn(sessionId: leftover.sessionId)
            ..reimportAfterTurn(sessionId: leftover.sessionId);
          return false;
        }
        if (await _chatHistory.convertInterruptedTurn(leftover: leftover)) {
          await _mutations.interruptionUpdated(sessionId: leftover.sessionId);
        }
        return true;
    }
  }

  /// Whether the harness says that the [leftover] turn finished. One that
  /// finished before the bridge last saw it running is an earlier turn.
  Future<bool> _finishedMeanwhile({required SessionRunningTurnRecord leftover}) async {
    try {
      final finishedAt = await _sessions.newestTurnFinishedAt(sessionId: leftover.sessionId);
      return finishedAt != null && !finishedAt.isBefore(leftover.startedAt);
    } on Object catch (error, stackTrace) {
      Log.w("Could not read how the newest turn of session ${leftover.sessionId} ended", error, stackTrace);
      return false;
    }
  }
}
