import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/agent_outage.dart";

/// The outage each agent's session is in, one record per session, so a bridge
/// restart neither forgets nor tells it again. It goes with the session. An
/// allowance that a failed turn just showed as used up counts from then on
/// ([noteUsedUp]), before the outage is judged and stored.
class AgentOutageRepository({required final SesoriToolRecordDao _dao, required final Clock _clock}) {
  static const String _groupId = "agent_outages";
  static const String _recordKey = "outage";

  final Map<String, AgentOutageUsedUp> _noted = {};

  void noteUsedUp({required String sessionId, required AgentOutageUsedUp outage}) => _noted[sessionId] = outage;

  /// Takes back what [noteUsedUp] noted; the stored outage stays.
  void dropNoted({required String sessionId}) => _noted.remove(sessionId);

  /// The used-up allowance [sessionId] is known to have run into last. Its
  /// reset may have passed, and it may be another model's.
  Future<AgentOutageUsedUp?> usedUp({required String sessionId}) async =>
      _noted[sessionId] ??
      switch (await read(sessionId: sessionId)) {
        final AgentOutageUsedUp outage => outage,
        AgentOutageFailed() || null => null,
      };

  Future<AgentOutage?> read({required String sessionId}) async {
    final row = await _dao.getSessionRecord(groupId: _groupId, sessionId: sessionId, recordKey: _recordKey);
    return row == null ? null : AgentOutage.fromJson(jsonDecodeMap(row.valueJson));
  }

  /// The first reset still to come of all stored outages.
  Future<DateTime?> nextReset() async {
    final now = _clock.now();
    DateTime? next;
    for (final row in await _dao.listSessionRecords(groupId: _groupId)) {
      final resetAt = switch (AgentOutage.fromJson(jsonDecodeMap(row.valueJson))) {
        AgentOutageUsedUp(:final resetAt) => resetAt,
        AgentOutageFailed() => null,
      };
      if (resetAt == null || !resetAt.isAfter(now)) continue;
      if (next == null || resetAt.isBefore(next)) next = resetAt;
    }
    return next;
  }

  Future<void> write({required String sessionId, required AgentOutage outage}) async {
    await _dao.upsertSessionRecord(
      row: SesoriToolSessionRecordDto(
        groupId: _groupId,
        sessionId: sessionId,
        recordKey: _recordKey,
        valueJson: jsonEncode(outage.toJson()),
        updatedAt: _clock.now().millisecondsSinceEpoch,
      ),
    );
    _noted.remove(sessionId);
  }

  Future<void> remove({required String sessionId}) async {
    _noted.remove(sessionId);
    await _dao.deleteSessionRecord(groupId: _groupId, sessionId: sessionId, recordKey: _recordKey);
  }
}
