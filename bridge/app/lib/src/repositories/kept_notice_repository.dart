import "dart:convert";
import "dart:math";

import "package:clock/clock.dart";
import "package:drift/native.dart" show SqliteException;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show SessionNoticePage, SessionNoticeSideChatMerge;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/kept_notice.dart";
import "models/session_notice.dart";

/// The notices still to be sent, per session, in the bridge's own database,
/// which only the user can read. A session's go with the session, and move
/// with its agent.
///
/// Each waits until [give] takes it for its send. From then on nobody knows
/// whether its agent read it, until [confirm] or [giveBack].
class KeptNoticeRepository({
  required final SesoriToolRecordDao _dao,
  required final Clock _clock,
  required final FailureReporter _failureReporter,
}) {
  static const String _waitingGroupId = "kept_notices";
  static const String _givenGroupId = "kept_notices_given";

  int _lastOrder = 0;

  /// All a log says of [error]: its text could hold what a notice carried.
  static String describe({required Object error}) =>
      error is SqliteException ? "SqliteException ${error.extendedResultCode}" : "${error.runtimeType}";

  /// Stores [notice] behind every other one. [afterTurn] says whether it
  /// starts a turn of its own instead of joining a running one.
  Future<void> add({
    required String sessionId,
    required bool afterTurn,
    required KeptNoticeKind kind,
    required SessionNotice notice,
    required String? secretId,
  }) async {
    final stored = [
      for (final groupId in [_waitingGroupId, _givenGroupId])
        for (final row in await _dao.listSessionRecords(groupId: groupId)) int.parse(row.recordKey.split(":").first),
    ];
    // One started meanwhile may not be stored yet.
    _lastOrder = stored.fold(_lastOrder, max) + 1;
    final row = SesoriToolSessionRecordDto(
      groupId: _waitingGroupId,
      sessionId: sessionId,
      recordKey: "${"$_lastOrder".padLeft(20, "0")}:${kind.name}",
      valueJson: jsonEncode(
        KeptNotice(
          afterTurn: afterTurn,
          summary: notice.summary,
          guidance: notice.guidance,
          detail: notice.detail,
          reference: switch (notice.reference) {
            SessionNoticePage(:final requestId) => KeptNoticeReference.page(requestId: requestId),
            SessionNoticeSideChatMerge(:final exchangeCount) => KeptNoticeReference.sideChatMerge(
              exchangeCount: exchangeCount,
            ),
            null => null,
          },
          secretId: secretId,
        ).toJson(),
      ),
      updatedAt: _clock.now().millisecondsSinceEpoch,
    );
    try {
      await _dao.upsertSessionRecord(row: row);
    } on Object catch (error, stackTrace) {
      // Its text can quote what is stored, and whoever settles the page logs it.
      Error.throwWithStackTrace(
        error is SqliteException
            ? SqliteException(extendedResultCode: error.extendedResultCode, message: "could not store a notice")
            : StateError("could not store a notice: ${describe(error: error)}"),
        stackTrace,
      );
    }
  }

  /// The sessions with a waiting notice.
  Future<Set<String>> sessionIds() async => {
    for (final row in await _dao.listSessionRecords(groupId: _waitingGroupId)) row.sessionId,
  };

  /// Whether each waiting notice of [sessionId] goes out after the turn,
  /// oldest first.
  Future<List<bool>> waitingAfterTurn({required String sessionId}) async => [
    for (final (key: _, :notice) in await _ofSession(groupId: _waitingGroupId, sessionId: sessionId)) notice.afterTurn,
  ];

  /// Whether [sessionId] has a notice that waits, or that its harness has or
  /// may have without having confirmed it.
  Future<bool> hasAny({required String sessionId}) => _dao.transaction(() async {
    for (final groupId in [_waitingGroupId, _givenGroupId]) {
      if ((await _dao.listRecordsOfSession(groupId: groupId, sessionId: sessionId)).isNotEmpty) return true;
    }
    return false;
  });

  /// Takes the oldest waiting notice of [sessionId] with that [afterTurn] for
  /// its send. Null when there is none.
  Future<({String key, SessionNotice notice})?> give({required String sessionId, required bool afterTurn}) async {
    for (final (:key, :notice) in await _ofSession(groupId: _waitingGroupId, sessionId: sessionId)) {
      if (notice.afterTurn != afterTurn) continue;
      final given = await _dao.regroupSessionRecord(
        groupId: _waitingGroupId,
        sessionId: sessionId,
        recordKey: key,
        to: _givenGroupId,
      );
      if (given != null) return (key: key, notice: _toNotice(kept: notice));
    }
    return null;
  }

  /// Lets the notice [key], which its harness surely has nothing of, wait
  /// again. Returns the session it is for now; null when it was removed.
  Future<String?> giveBack({required String key}) async => (await _dao.regroupSessionRecord(
    groupId: _givenGroupId,
    sessionId: null,
    recordKey: key,
    to: _waitingGroupId,
  ))?.sessionId;

  /// Deletes the notice [key], which its agent read.
  Future<void> confirm({required String key}) => _dao.deleteSessionRecordByKey(groupId: _givenGroupId, recordKey: key);

  /// Deletes every given notice, and returns their keys, which name their
  /// kinds, and sessions.
  Future<List<({String key, String sessionId})>> removeGiven() async => [
    for (final row in await _dao.listSessionRecords(groupId: _givenGroupId))
      if (await _dao.deleteSessionRecord(groupId: row.groupId, sessionId: row.sessionId, recordKey: row.recordKey))
        (key: row.recordKey, sessionId: row.sessionId),
  ];

  // Both in a transaction, so none slips from one group into the other
  // between the two.
  Future<void> removeOfSession({required String sessionId}) => _dao.transaction(() async {
    for (final groupId in [_waitingGroupId, _givenGroupId]) {
      await _dao.deleteSessionRecords(groupId: groupId, sessionId: sessionId);
    }
  });

  Future<void> removeOfSecret({required String secretId}) => _dao.transaction(() async {
    for (final groupId in [_waitingGroupId, _givenGroupId]) {
      for (final row in await _dao.listSessionRecords(groupId: groupId)) {
        if ((await _read(row: row))?.secretId == secretId) await _remove(row: row);
      }
    }
  });

  Future<List<({String key, KeptNotice notice})>> _ofSession({
    required String groupId,
    required String sessionId,
  }) async => [
    for (final row in await _dao.listRecordsOfSession(groupId: groupId, sessionId: sessionId))
      if (await _read(row: row) case final notice?) (key: row.recordKey, notice: notice),
  ];

  /// One that can't be read never will be: it is reported and deleted, and the
  /// others go on.
  Future<KeptNotice?> _read({required SesoriToolSessionRecordDto row}) async {
    try {
      return KeptNotice.fromJson(jsonDecodeMap(row.valueJson));
    } on Object catch (error, stackTrace) {
      final kind = row.recordKey.split(":").last;
      Log.w(
        "Skipped a $kind notice for session ${row.sessionId} that can't be read: ${describe(error: error)}",
        null,
        stackTrace,
      );
      await _remove(row: row);
      await _failureReporter.recordFailure(
        error: StateError("A kept notice can't be read"),
        stackTrace: stackTrace,
        uniqueIdentifier: "bridge.kept_notice.unreadable",
        fatal: false,
        reason: "skipped a kept notice that can't be read",
        information: [kind, error.runtimeType],
      );
      return null;
    }
  }

  Future<void> _remove({required SesoriToolSessionRecordDto row}) =>
      _dao.deleteSessionRecord(groupId: row.groupId, sessionId: row.sessionId, recordKey: row.recordKey);

  static SessionNotice _toNotice({required KeptNotice kept}) => SessionNotice(
    summary: kept.summary,
    guidance: kept.guidance,
    reference: switch (kept.reference) {
      KeptNoticePage(:final requestId) => SessionNoticePage(requestId: requestId),
      KeptNoticeSideChatMerge(:final exchangeCount) => SessionNoticeSideChatMerge(exchangeCount: exchangeCount),
      null => null,
    },
    detail: kept.detail,
  );
}
