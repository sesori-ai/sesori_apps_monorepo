import "../api/database/daos/one_off_task_dao.dart";
import "../api/database/database.dart";
import "models/one_off_task.dart";

/// The one-off tasks of Sesori and its agents.
class OneOffTaskRepository({required final OneOffTaskDao _dao}) {
  Future<void> add({required OneOffTask task}) => _dao.insertTask(
    row: OneOffTaskDto(
      sessionId: task.sessionId,
      agentId: task.agentId,
      name: task.name,
      createdAt: task.createdAt.millisecondsSinceEpoch,
      reportedAt: null,
    ),
  );

  /// The tasks whose answer was not handed over yet, oldest first.
  Future<List<OneOffTask>> unreported() async => [
    for (final row in await _dao.listUnreported())
      OneOffTask(
        sessionId: row.sessionId,
        agentId: row.agentId,
        name: row.name,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
      ),
  ];

  /// The [unreported] tasks the member [agentId] waits for.
  Future<List<OneOffTask>> unreportedOf({required String agentId}) async => [
    for (final task in await unreported())
      if (task.agentId == agentId) task,
  ];

  Future<void> markReported({required String sessionId, required DateTime at}) =>
      _dao.markReported(sessionId: sessionId, reportedAt: at.millisecondsSinceEpoch);

  /// Which of [sessionIds] are tasks' sessions, reported or not.
  Future<Set<String>> taskSessionsAmong({required Set<String> sessionIds}) async =>
      (await _dao.listSessionIds(sessionIds: sessionIds)).toSet();
}
