import "dart:convert";

import "package:clock/clock.dart";

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/sesori_tool_group_ids.dart";

/// Which question pages and To-dos had the user's answer sent to the agent
/// they were filed for, so Sesori's notice says so only once a relay was
/// stored. One record per page or To-do id, holding the id of the message.
class InboxRelayRepository({required final SesoriToolRecordDao _dao, required final Clock _clock}) {
  static final String _groupId = "${SesoriToolGroupIds.inbox.value}_relays";

  Future<void> markRelayed({required String id, required String messageId}) => _dao.upsertRecord(
    row: SesoriToolRecordDto(
      groupId: _groupId,
      recordKey: id,
      valueJson: jsonEncode(messageId),
      updatedAt: _clock.now().millisecondsSinceEpoch,
    ),
  );

  /// Forgets that the answer on [id] was relayed, as the user is asked again.
  Future<void> forget({required String id}) => _dao.deleteRecord(groupId: _groupId, recordKey: id);

  /// The message that took the answer on [id] to its agent, or null when none
  /// did.
  Future<String?> messageIdOf({required String id}) async {
    final row = await _dao.getRecord(groupId: _groupId, recordKey: id);
    return switch (row == null ? null : jsonDecode(row.valueJson)) {
      final String messageId => messageId,
      _ => null,
    };
  }

  /// The ids of [ids] whose answer was relayed.
  // ponytail: one lookup per id; a notice holds few items.
  Future<Set<String>> relayed({required Iterable<String> ids}) async => {
    for (final id in ids)
      if (await _dao.getRecord(groupId: _groupId, recordKey: id) != null) id,
  };
}
