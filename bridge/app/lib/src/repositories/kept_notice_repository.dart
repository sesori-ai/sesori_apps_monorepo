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
///
/// A held one says what its session is to hear should the bridge end before
/// its work does: it waits from the next bridge's [releaseHeld] on.
class KeptNoticeRepository({
  required final SesoriToolRecordDao _dao,
  required final Clock _clock,
  required final FailureReporter _failureReporter,
}) {
  static const String _waitingGroupId = "kept_notices";
  static const String _givenGroupId = "kept_notices_given";
  static const String _heldGroupId = "kept_notices_held";
  static const List<String> _groupIds = [_waitingGroupId, _givenGroupId, _heldGroupId];

  int _lastOrder = 0;

  /// All a log says of [error]: its text could hold what a notice carried.
  static String describe({required Object error}) =>
      error is SqliteException ? "SqliteException ${error.extendedResultCode}" : "${error.runtimeType}";

  /// Stores [notice] behind every other one. [afterTurn] says whether it
  /// starts a turn of its own instead of joining a running one. It takes the
  /// place of the held one [replaces], if any: no crash leaves both or neither.
  Future<void> add({
    required String sessionId,
    required bool afterTurn,
    required KeptNoticeKind kind,
    required SessionNotice notice,
    required String? secretId,
    required String? replaces,
  }) => _store(
    groupId: _waitingGroupId,
    sessionId: sessionId,
    afterTurn: afterTurn,
    kind: kind,
    notice: notice,
    secretId: secretId,
    replaces: replaces,
  );

  /// Stores [notice] for [releaseHeld] alone. Returns its key.
  Future<String> hold({
    required String sessionId,
    required KeptNoticeKind kind,
    required SessionNotice notice,
  }) => _store(
    groupId: _heldGroupId,
    sessionId: sessionId,
    afterTurn: false,
    kind: kind,
    notice: notice,
    secretId: null,
    replaces: null,
  );

  /// Makes the held notice [key] say [notice]. One removed meanwhile stays gone.
  Future<void> changeHeld({required String key, required SessionNotice notice}) => _dao.transaction(() async {
    final row = await _dao.findSessionRecordByKey(groupId: _heldGroupId, recordKey: key);
    if (row == null) return;
    await _dao.upsertSessionRecord(
      row: SesoriToolSessionRecordDto(
        groupId: row.groupId,
        sessionId: row.sessionId,
        recordKey: row.recordKey,
        valueJson: _encode(afterTurn: false, notice: notice, secretId: null),
        updatedAt: _clock.now().millisecondsSinceEpoch,
      ),
    );
  });

  /// Deletes the held notice [key]: its work ended with nothing to tell.
  Future<void> dropHeld({required String key}) => _dao.deleteSessionRecordByKey(groupId: _heldGroupId, recordKey: key);

  /// Lets every held notice wait for its send.
  Future<void> releaseHeld() async {
    for (final row in await _dao.listSessionRecords(groupId: _heldGroupId)) {
      await _dao.regroupSessionRecord(
        groupId: _heldGroupId,
        sessionId: null,
        recordKey: row.recordKey,
        to: _waitingGroupId,
      );
    }
  }

  Future<String> _store({
    required String groupId,
    required String sessionId,
    required bool afterTurn,
    required KeptNoticeKind kind,
    required SessionNotice notice,
    required String? secretId,
    required String? replaces,
  }) async {
    final stored = [
      for (final groupId in _groupIds)
        for (final row in await _dao.listSessionRecords(groupId: groupId)) int.parse(row.recordKey.split(":").first),
    ];
    // One started meanwhile may not be stored yet.
    _lastOrder = stored.fold(_lastOrder, max) + 1;
    final row = SesoriToolSessionRecordDto(
      groupId: groupId,
      sessionId: sessionId,
      recordKey: "${"$_lastOrder".padLeft(20, "0")}:${kind.name}",
      valueJson: _encode(afterTurn: afterTurn, notice: notice, secretId: secretId),
      updatedAt: _clock.now().millisecondsSinceEpoch,
    );
    try {
      if (replaces == null) {
        await _dao.upsertSessionRecord(row: row);
      } else {
        await _dao.transaction(() async {
          await _dao.upsertSessionRecord(row: row);
          await dropHeld(key: replaces);
        });
      }
      return row.recordKey;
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

  /// Takes the oldest waiting notice of [sessionId] with that [afterTurn] for
  /// its send. Null when there is none.
  Future<({String key, NamedSessionNotice notice})?> give({required String sessionId, required bool afterTurn}) async {
    for (final (:key, :notice) in await _ofSession(groupId: _waitingGroupId, sessionId: sessionId)) {
      if (notice.afterTurn != afterTurn) continue;
      final given = await _dao.regroupSessionRecord(
        groupId: _waitingGroupId,
        sessionId: sessionId,
        recordKey: key,
        to: _givenGroupId,
      );
      if (given != null) return (key: key, notice: _toNotice(key: key, kept: notice));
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

  /// Deletes the given notice [key]: its agent read it, or Sesori was told
  /// that nobody knows.
  Future<void> confirm({required String key}) => _dao.deleteSessionRecordByKey(groupId: _givenGroupId, recordKey: key);

  /// The given notice [key], or every one when null, with the sessions they
  /// are for now. A key names its notice's kind.
  Future<List<({String key, String sessionId, NamedSessionNotice notice})>> given({required String? key}) async => [
    for (final row in await _dao.listSessionRecords(groupId: _givenGroupId))
      if (key == null || row.recordKey == key)
        if (await _read(row: row) case final kept?)
          (key: row.recordKey, sessionId: row.sessionId, notice: _toNotice(key: row.recordKey, kept: kept)),
  ];

  // Each in a transaction, so none slips from one group into the other
  // between the two.
  Future<void> removeOfSession({required String sessionId}) => _dao.transaction(() async {
    for (final groupId in _groupIds) {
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

  static String _encode({required bool afterTurn, required SessionNotice notice, required String? secretId}) =>
      jsonEncode(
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
      );

  static NamedSessionNotice _toNotice({required String key, required KeptNotice kept}) => NamedSessionNotice(
    summary: kept.summary,
    guidance: kept.guidance,
    reference: switch (kept.reference) {
      KeptNoticePage(:final requestId) => SessionNoticePage(requestId: requestId),
      KeptNoticeSideChatMerge(:final exchangeCount) => SessionNoticeSideChatMerge(exchangeCount: exchangeCount),
      null => null,
    },
    detail: kept.detail,
    waitingAs: "notice ${int.parse(key.split(":").first)} from Sesori",
  );
}
