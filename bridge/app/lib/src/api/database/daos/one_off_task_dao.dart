import "package:drift/drift.dart";

import "../database.dart";
import "../tables/one_off_tasks_table.dart";

part "one_off_task_dao.g.dart";

@DriftAccessor(tables: [OneOffTasksTable])
class OneOffTaskDao({required AppDatabase database}) extends DatabaseAccessor<AppDatabase> with _$OneOffTaskDaoMixin {
  this : super(database);

  Future<void> insertTask({required OneOffTaskDto row}) async {
    await into(oneOffTasksTable).insert(row);
  }

  /// The tasks whose answer was not handed over yet, oldest first.
  Future<List<OneOffTaskDto>> listUnreported() {
    return (select(oneOffTasksTable)
          ..where((row) => row.reportedAt.isNull())
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.sessionId)]))
        .get();
  }

  Future<void> markReported({required String sessionId, required int reportedAt}) async {
    await (update(oneOffTasksTable)..where((row) => row.sessionId.equals(sessionId))).write(
      OneOffTasksTableCompanion(reportedAt: Value(reportedAt)),
    );
  }

  /// Which of [sessionIds] belong to a task, reported or not.
  Future<List<String>> listSessionIds({required Set<String> sessionIds}) {
    final id = oneOffTasksTable.sessionId;
    return (selectOnly(oneOffTasksTable)
          ..addColumns([id])
          ..where(id.isIn(sessionIds)))
        .map((row) => row.read(id))
        .get()
        .then((ids) => ids.nonNulls.toList());
  }
}
