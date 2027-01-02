import "package:drift/drift.dart" show Value;

import "../api/database/daos/session_interruption_dao.dart";
import "../api/database/database.dart";
import "models/session_running_turn_record.dart";

/// Sole owner of the records of what a bridge stop cut off. A running row
/// says a turn is in flight; one left from an earlier bridge run says that
/// run stopped during the turn, and becomes the session's interruption.
class const SessionInterruptionRepository({required final SessionInterruptionDao _dao}) {
  /// Records that the session has a turn running as of [at]. A row an earlier
  /// bridge run left takes the new time, so it is no longer left over.
  Future<void> markRunning({required String sessionId, required DateTime at}) =>
      _dao.upsertRunning(sessionId: sessionId, startedAt: at.millisecondsSinceEpoch);

  Future<void> clearRunning({required String sessionId}) => _dao.deleteRunning(sessionId: sessionId);

  /// Whether the session has a running row: a turn in flight, or one an
  /// earlier bridge run left that its plugin hasn't resolved yet.
  Future<bool> hasRunningTurn({required String sessionId}) async =>
      await _dao.readRunning(sessionId: sessionId) != null;

  /// The sessions with a running row, as [hasRunningTurn] tells for one.
  Future<Set<String>> runningSessionIds() async => {for (final row in await _dao.readAllRunning()) row.sessionId};

  /// The running rows of [pluginId]'s sessions written before
  /// [startedBefore], the start of this bridge run.
  Future<List<SessionRunningTurnRecord>> readLeftovers({
    required String pluginId,
    required DateTime startedBefore,
  }) async => [
    for (final row in await _dao.readRunningOfPluginBefore(
      pluginId: pluginId,
      startedBefore: startedBefore.millisecondsSinceEpoch,
    ))
      SessionRunningTurnRecord(
        sessionId: row.sessionId,
        startedAt: DateTime.fromMillisecondsSinceEpoch(row.startedAt, isUtc: true),
      ),
  ];

  /// Takes over a [leftover] turn that is still running: its row now dates
  /// from [now], so this run's idle clears it. Like [convertLeftover], it
  /// acts only while the row is unchanged. Returns whether it did.
  Future<bool> adoptLeftover({required SessionRunningTurnRecord leftover, required DateTime now}) =>
      _dao.transaction(() async {
        if (!await _isUnchanged(leftover: leftover)) return false;
        await _dao.updateRunningStartedAt(sessionId: leftover.sessionId, startedAt: now.millisecondsSinceEpoch);
        return true;
      });

  /// Drops the row of a [leftover] turn that finished. Like
  /// [convertLeftover], it acts only while the row is unchanged.
  Future<void> dropLeftover({required SessionRunningTurnRecord leftover}) => _dao.transaction(() async {
    if (await _isUnchanged(leftover: leftover)) await _dao.deleteRunning(sessionId: leftover.sessionId);
  });

  /// Turns a [leftover] turn that is no longer running into the session's
  /// unacknowledged interruption after [afterMessageId], replacing an older
  /// one, and drops its running row, in one transaction. A session with no
  /// stored message ([afterMessageId] null) only loses the row. Returns
  /// whether an interruption was written.
  ///
  /// It acts only while the row still holds the time [leftover] was read
  /// with: a newer time means a turn of this run started after the status
  /// read, and that row is not this one's to resolve.
  Future<bool> convertLeftover({
    required SessionRunningTurnRecord leftover,
    required String? afterMessageId,
  }) => _dao.transaction(() async {
    final sessionId = leftover.sessionId;
    if (!await _isUnchanged(leftover: leftover)) return false;
    await _dao.deleteRunning(sessionId: sessionId);
    if (afterMessageId == null) return false;
    await _dao.upsertInterruption(
      row: SessionInterruptionDto(sessionId: sessionId, afterMessageId: afterMessageId, acknowledged: false),
    );
    return true;
  });

  /// Returns whether an unacknowledged interruption became acknowledged.
  Future<bool> acknowledge({required String sessionId}) async =>
      await _dao.acknowledgeInterruption(sessionId: sessionId) > 0;

  /// Drops the session's interruption, once something continued its turn.
  /// Returns whether it had one.
  Future<bool> clear({required String sessionId}) async => await _dao.deleteInterruption(sessionId: sessionId) > 0;

  /// Moves the session's interruption onto the message that replaced its
  /// anchor in a re-import. Returns whether the anchor moved.
  Future<bool> reanchor({required String sessionId, required Map<String, String> replacementIds}) async {
    final row = (await _dao.readInterruptions(sessionIds: {sessionId})).firstOrNull;
    if (row == null) return false;
    final replacement = replacementIds[row.afterMessageId];
    if (replacement == null || replacement == row.afterMessageId) return false;
    return await _dao.updateInterruptionAnchor(
          sessionId: sessionId,
          fromMessageId: row.afterMessageId,
          toMessageId: replacement,
        ) >
        0;
  }

  Future<Map<String, SessionInterruptionDto>> readMany({required Set<String> sessionIds}) async => {
    for (final row in await _dao.readInterruptions(sessionIds: sessionIds)) row.sessionId: row,
  };

  Future<bool> _isUnchanged({required SessionRunningTurnRecord leftover}) async {
    final running = await _dao.readRunning(sessionId: leftover.sessionId);
    return running != null && running.startedAt == leftover.startedAt.millisecondsSinceEpoch;
  }

  /// Keeps the background commands a stop is about to end: per session, each
  /// command's short name, null where it has none.
  Future<void> saveStoppedCommands({required Map<String, List<String?>> shortNames}) => _dao.insertStoppedCommands(
    rows: [
      for (final MapEntry(key: sessionId, value: names) in shortNames.entries)
        for (final name in names)
          SessionStoppedCommandsTableCompanion.insert(sessionId: sessionId, shortName: Value(name)),
    ],
  );

  /// The background commands of [pluginId]'s sessions earlier bridge stops
  /// ended, as [saveStoppedCommands] takes them. They are handed out once.
  Future<Map<String, List<String?>>> takeStoppedCommands({required String pluginId}) => _dao.transaction(() async {
    final rows = await _dao.readStoppedCommands(pluginId: pluginId);
    await _dao.deleteStoppedCommands(ids: {for (final row in rows) row.id});
    final bySession = <String, List<String?>>{};
    for (final row in rows) {
      (bySession[row.sessionId] ??= []).add(row.shortName);
    }
    return bySession;
  });
}
