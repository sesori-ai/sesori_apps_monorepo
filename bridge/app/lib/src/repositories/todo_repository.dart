import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPriority;

import "../api/database/daos/sesori_todo_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/sesori_todos_table.dart";
import "models/todo.dart";
import "random_hex_id.dart";

/// The To-dos Sesori files for the user, per profile.
class TodoRepository({required final SesoriTodoDao _dao, required final Clock _clock}) {
  static final Random _secureRandom = Random.secure();

  Future<Todo> add({
    required String profileId,
    required String title,
    required String details,
    required SesoriInboxPriority priority,
    required String? forAgentId,
  }) async {
    final row = SesoriTodoDto(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "todo-", byteLength: 16),
      profileId: profileId,
      title: title,
      details: details,
      priority: priority,
      forAgentId: forAgentId,
      status: SesoriTodoStatus.open,
      note: null,
      createdAt: _clock.now().millisecondsSinceEpoch,
      settledAt: null,
      notifiedAt: null,
    );
    await _dao.insertTodo(row: row);
    return _fromRow(row: row);
  }

  Future<Todo?> find({required String id}) async {
    final row = await _dao.getTodo(id: id);
    return row == null ? null : _fromRow(row: row);
  }

  /// [profileId]'s open To-dos, oldest first.
  Future<List<Todo>> open({required String profileId}) async {
    return [for (final row in await _dao.listOpen(profileId: profileId)) _fromRow(row: row)];
  }

  /// [profileId]'s [limit] most recently settled To-dos, newest first.
  Future<List<Todo>> settled({required String profileId, required int limit}) async {
    return [for (final row in await _dao.listSettled(profileId: profileId, limit: limit)) _fromRow(row: row)];
  }

  Future<int> countOpen({required String profileId}) => _dao.countOpen(profileId: profileId);

  /// [profileId]'s settled To-dos its orchestrator has not been told about,
  /// in the order they were settled.
  Future<List<Todo>> unnotified({required String profileId}) async {
    return [for (final row in await _dao.listUnnotified(profileId: profileId)) _fromRow(row: row)];
  }

  /// The profiles whose orchestrator has a settled To-do to hear about.
  Future<Set<String>> profileIdsWithUnnotified() async => {...await _dao.listUnnotifiedProfileIds()};

  /// Records that the orchestrator was told about the settled To-dos [ids].
  Future<void> markNotified({required List<String> ids}) async {
    if (ids.isEmpty) return;
    await _dao.markNotified(ids: ids, notifiedAt: _clock.now().millisecondsSinceEpoch);
  }

  /// Settles the open To-do [id] and returns it. Null when it is missing or
  /// already settled, so of concurrent settles only one wins.
  Future<Todo?> settle({required String id, required TodoOutcome outcome}) async {
    final (status, note) = switch (outcome) {
      TodoOutcomeDone(:final note) => (SesoriTodoStatus.done, note),
      TodoOutcomeCantDo(:final note) => (SesoriTodoStatus.cantDo, note),
    };
    final row = await _dao.settleOpen(
      id: id,
      status: status,
      note: note,
      settledAt: _clock.now().millisecondsSinceEpoch,
    );
    return row == null ? null : _fromRow(row: row);
  }

  static Todo _fromRow({required SesoriTodoDto row}) {
    return Todo(
      id: row.id,
      profileId: row.profileId,
      title: row.title,
      details: row.details,
      priority: row.priority,
      forAgentId: row.forAgentId,
      createdAt: _time(row.createdAt),
      state: switch ((row.status, row.note, row.settledAt)) {
        (SesoriTodoStatus.done, final note, final settledAt?) => TodoDone(note: note, settledAt: _time(settledAt)),
        (SesoriTodoStatus.cantDo, final note?, final settledAt?) => TodoCantDo(
          note: note,
          settledAt: _time(settledAt),
        ),
        // The table's checks keep settled rows stamped and Can't do noted.
        _ => const TodoOpen(),
      },
    );
  }

  static DateTime _time(int milliseconds) => DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
}
