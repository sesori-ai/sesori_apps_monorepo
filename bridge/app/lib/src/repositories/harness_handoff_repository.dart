import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/harness_handoff.dart";
import "models/sesori_tool_group_ids.dart";

/// The hand-off an agent's harness-changed opening notice carries, kept with
/// the agent's new session until the notice is sent, so a paused agent gets
/// it on its resume, after a bridge restart too.
class HarnessHandoffRepository({required final SesoriToolRecordDao _dao, required final Clock _clock}) {
  static final String _groupId = SesoriToolGroupIds.agents.value;
  static const String _recordKey = "harness_handoff";

  Future<void> save({required String sessionId, required HarnessHandoff handoff}) => _dao.upsertSessionRecord(
    row: SesoriToolSessionRecordDto(
      groupId: _groupId,
      sessionId: sessionId,
      recordKey: _recordKey,
      valueJson: jsonEncode(handoff.toJson()),
      updatedAt: _clock.now().millisecondsSinceEpoch,
    ),
  );

  Future<HarnessHandoff?> forSession({required String sessionId}) async {
    final row = await _dao.getSessionRecord(groupId: _groupId, sessionId: sessionId, recordKey: _recordKey);
    return row == null ? null : HarnessHandoff.fromJson(jsonDecodeMap(row.valueJson));
  }

  Future<void> clear({required String sessionId}) =>
      _dao.deleteSessionRecord(groupId: _groupId, sessionId: sessionId, recordKey: _recordKey);
}
