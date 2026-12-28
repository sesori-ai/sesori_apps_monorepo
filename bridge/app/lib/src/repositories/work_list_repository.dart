import "dart:async";
import "dart:convert";
import "dart:math";

import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/database/daos/sesori_tool_record_dao.dart";
import "../api/database/database.dart";
import "models/sesori_tool_group_ids.dart";
import "models/work_item.dart";
import "random_hex_id.dart";

/// The work list of each orchestrator and agent, kept as records of its
/// session, so it goes with it, together with the changes the orchestrator
/// made to an agent's list that the agent has not been told about yet. A list
/// keeps every open item and its newest [maxCompletedItems] completed ones.
class WorkListRepository({required final SesoriToolRecordDao _dao}) {
  static const int maxCompletedItems = 50;

  /// The items' group in `sesori_tool_session_records`. Items moved here
  /// from the tools' group when they gained a state; rows of the old format
  /// stay behind unread, as no published build stored any.
  static final String _itemsGroupId = "${SesoriToolGroupIds.work.value}_items";

  /// The waiting changes' group, beside the items.
  static final String _changesGroupId = "${SesoriToolGroupIds.work.value}_item_changes";

  static final Random _secureRandom = Random.secure();

  final StreamController<String> _changedSessions = StreamController.broadcast();

  /// The session whose list gained, lost or changed an item, subtasks
  /// included, once per write. Writes in a [transaction] show up before it
  /// commits; a read outside it waits for the commit.
  Stream<String> get changedSessions => _changedSessions.stream;

  /// Runs [action] in one database transaction: no other list operation
  /// interleaves with its reads and writes, and they are stored together or
  /// not at all.
  Future<T> transaction<T>({required Future<T> Function() action}) => _dao.transaction(action);

  /// Stores [draft] as a new open item on the list of [sessionId].
  Future<WorkItem> add({required String sessionId, required WorkItemDraft draft, required DateTime now}) async {
    final item = WorkItem(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "work-", byteLength: 8),
      name: draft.name,
      summary: draft.summary,
      details: draft.details,
      subtasks: [for (final text in draft.subtasks) newSubtask(text: text)],
      createdAt: now,
      updatedAt: now,
      state: const WorkItemState.open(),
      dutyId: draft.dutyId,
      inboxItemId: draft.inboxItemId,
      outputAddedAt: null,
      lastReadAt: null,
    );
    await _putItem(sessionId: sessionId, item: item);
    return item;
  }

  /// Whether any list of [sessionIds] has a completed item.
  Future<bool> anyCompleted({required List<String> sessionIds}) => _dao.anySessionRecordHasValueAt(
    groupId: _itemsGroupId,
    sessionIds: sessionIds,
    jsonPath: r"$.state.completion",
  );

  /// A new open subtask for an item to take.
  WorkSubtask newSubtask({required String text}) => WorkSubtask(
    id: generateRandomHexId(secureRandom: _secureRandom, prefix: "sub-", byteLength: 4),
    text: text,
    completedAt: null,
  );

  /// Every item on the list of [sessionId], oldest first.
  Future<List<WorkItem>> itemsOf({required String sessionId}) async {
    final rows = await _dao.listRecordsOfSession(groupId: _itemsGroupId, sessionId: sessionId);
    return [for (final row in rows) WorkItem.fromJson(jsonDecodeMap(row.valueJson))]..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  }

  /// The item [itemId] on the list of [sessionId], or null when it has none.
  Future<WorkItem?> item({required String sessionId, required String itemId}) async {
    final row = await _dao.getSessionRecord(groupId: _itemsGroupId, sessionId: sessionId, recordKey: itemId);
    return row == null ? null : WorkItem.fromJson(jsonDecodeMap(row.valueJson));
  }

  /// Stores [item] on the list of [sessionId] in place of its older self.
  /// A completed item drops the oldest completed items beyond
  /// [maxCompletedItems].
  Future<void> put({required String sessionId, required WorkItem item}) async {
    await _putItem(sessionId: sessionId, item: item);
    if (item.isCompleted) await _dropOldCompleted(sessionId: sessionId);
  }

  /// Every blocked item, with the session whose list it is on, in one query
  /// that skips the rest.
  Future<List<({String sessionId, WorkItem item})>> blockedItems() async {
    return await _itemsWithValueAt(jsonPath: r"$.state.block");
  }

  /// Every unfinished item about a question page or To-do the user acted on,
  /// with the session whose list it is on.
  Future<List<({String sessionId, WorkItem item})>> openInboxItems() async => [
    for (final entry in await _itemsWithValueAt(jsonPath: r"$.inboxItemId"))
      if (!entry.item.isCompleted) entry,
  ];

  Future<List<({String sessionId, WorkItem item})>> _itemsWithValueAt({required String jsonPath}) async {
    final rows = await _dao.listSessionRecordsWithValueAt(groupId: _itemsGroupId, jsonPath: jsonPath);
    return [for (final row in rows) (sessionId: row.sessionId, item: WorkItem.fromJson(jsonDecodeMap(row.valueJson)))];
  }

  /// [blockedItems] whose block links [target], resolved or not.
  Future<List<({String sessionId, WorkItem item})>> blockedItemsLinking({required WorkLinkTarget target}) async => [
    for (final blocked in await blockedItems())
      if (blocked.item.links.any((link) => link.target == target)) blocked,
  ];

  /// True when the item existed.
  Future<bool> delete({required String sessionId, required String itemId}) async {
    final deleted = await _dao.deleteSessionRecord(groupId: _itemsGroupId, sessionId: sessionId, recordKey: itemId);
    if (deleted) _changedSessions.add(sessionId);
    return deleted;
  }

  /// Records a change to the item [itemId], named [itemName], on the list of
  /// the agent whose session is [sessionId], for its next notice. [waitEnded]
  /// marks a wait on the item that ended on its own, not an edit.
  Future<void> addChange({
    required String sessionId,
    required String itemId,
    required String itemName,
    required String text,
    required bool waitEnded,
    required DateTime now,
  }) async {
    final change = WorkChange(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "change-", byteLength: 8),
      itemId: itemId,
      itemName: itemName,
      text: text,
      createdAt: now,
      waitEnded: waitEnded,
    );
    await _dao.upsertSessionRecord(
      row: SesoriToolSessionRecordDto(
        groupId: _changesGroupId,
        sessionId: sessionId,
        recordKey: change.id,
        valueJson: jsonEncode(change.toJson()),
        updatedAt: now.millisecondsSinceEpoch,
      ),
    );
  }

  /// The changes to the list of [sessionId] its agent has not been told
  /// about, oldest first.
  Future<List<WorkChange>> changesOf({required String sessionId}) async {
    final rows = await _dao.listRecordsOfSession(groupId: _changesGroupId, sessionId: sessionId);
    return [for (final row in rows) WorkChange.fromJson(jsonDecodeMap(row.valueJson))]..sort((a, b) {
      final byTime = a.createdAt.compareTo(b.createdAt);
      return byTime != 0 ? byTime : a.id.compareTo(b.id);
    });
  }

  /// The sessions whose agent has changes it has not been told about.
  Future<Set<String>> sessionsWithChanges() async => {
    for (final row in await _dao.listSessionRecords(groupId: _changesGroupId)) row.sessionId,
  };

  /// Forgets [changes] to the list of [sessionId], once the agent was told.
  Future<void> removeChanges({required String sessionId, required List<WorkChange> changes}) async {
    for (final change in changes) {
      await _dao.deleteSessionRecord(groupId: _changesGroupId, sessionId: sessionId, recordKey: change.id);
    }
  }

  Future<void> _dropOldCompleted({required String sessionId}) async {
    final completed = [
      for (final item in await itemsOf(sessionId: sessionId))
        if (item.state case WorkItemCompleted(:final completion)) (item: item, completedAt: completion.completedAt),
    ]..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    for (final old in completed.skip(maxCompletedItems)) {
      await delete(sessionId: sessionId, itemId: old.item.id);
    }
  }

  Future<void> _putItem({required String sessionId, required WorkItem item}) async {
    await _dao.upsertSessionRecord(
      row: SesoriToolSessionRecordDto(
        groupId: _itemsGroupId,
        sessionId: sessionId,
        recordKey: item.id,
        valueJson: jsonEncode(item.toJson()),
        updatedAt: item.updatedAt.millisecondsSinceEpoch,
      ),
    );
    _changedSessions.add(sessionId);
  }
}
