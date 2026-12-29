import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/kept_notice.dart";

/// The notices still to be sent, per session, in the bridge's own database,
/// which only the user can read. A session's go with the session.
///
/// No error here is passed on or logged as it is: a database error quotes the
/// values it was given, and so what a notice holds.
class KeptNoticeRepository({
  required final SesoriToolRecordDao _dao,
  required final Clock _clock,
  required final FailureReporter _failureReporter,
}) {
  static const String _groupId = "kept_notices";

  int _lastOrder = 0;

  /// Stores [notice] behind every other one of [sessionId]. False when that
  /// failed.
  Future<bool> add({required String sessionId, required KeptNoticeKind kind, required KeptNotice notice}) async {
    final now = _clock.now();
    // Later than every other one, also after the clock was set back.
    _lastOrder = now.microsecondsSinceEpoch > _lastOrder ? now.microsecondsSinceEpoch : _lastOrder + 1;
    final key = "${"$_lastOrder".padLeft(20, "0")}:${kind.name}";
    try {
      await _dao.upsertSessionRecord(
        row: SesoriToolSessionRecordDto(
          groupId: _groupId,
          sessionId: sessionId,
          recordKey: key,
          valueJson: jsonEncode(notice.toJson()),
          updatedAt: now.millisecondsSinceEpoch,
        ),
      );
      return true;
    } on Object catch (error) {
      Log.w("Could not store a ${kind.name} notice for session $sessionId: ${error.runtimeType}");
      return false;
    }
  }

  /// The sessions with a notice to send.
  Future<Set<String>> sessionIds() async => {
    for (final row in await _dao.listSessionRecords(groupId: _groupId)) row.sessionId,
  };

  /// The notices of [sessionId], oldest first. One that can't be read never
  /// will be: it is reported and deleted, and the others go on.
  Future<List<({String key, KeptNotice notice})>> ofSession({required String sessionId}) async {
    final kept = <({String key, KeptNotice notice})>[];
    for (final row in await _dao.listRecordsOfSession(groupId: _groupId, sessionId: sessionId)) {
      if (await _read(row: row) case final notice?) kept.add((key: row.recordKey, notice: notice));
    }
    return kept;
  }

  Future<KeptNotice?> _read({required SesoriToolSessionRecordDto row}) async {
    try {
      return KeptNotice.fromJson(jsonDecodeMap(row.valueJson));
    } on Object catch (error, stackTrace) {
      final kind = row.recordKey.split(":").last;
      Log.w("Skipped a $kind notice for session ${row.sessionId} that can't be read: ${error.runtimeType}");
      await remove(sessionId: row.sessionId, key: row.recordKey);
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

  Future<void> remove({required String sessionId, required String key}) =>
      _dao.deleteSessionRecord(groupId: _groupId, sessionId: sessionId, recordKey: key);

  Future<void> removeOfSession({required String sessionId}) =>
      _dao.deleteSessionRecords(groupId: _groupId, sessionId: sessionId);

  Future<void> removeOfSecret({required String secretId}) async {
    for (final sessionId in await sessionIds()) {
      for (final (:key, :notice) in await ofSession(sessionId: sessionId)) {
        if (notice.secretId == secretId) await remove(sessionId: sessionId, key: key);
      }
    }
  }
}
