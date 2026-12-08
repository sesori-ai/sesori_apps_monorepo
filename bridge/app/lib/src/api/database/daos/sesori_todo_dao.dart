import "package:drift/drift.dart";

import "../database.dart";
import "../tables/sesori_todos_table.dart";

part "sesori_todo_dao.g.dart";

@DriftAccessor(tables: [SesoriTodosTable])
class SesoriTodoDao({required AppDatabase database}) extends DatabaseAccessor<AppDatabase> with _$SesoriTodoDaoMixin {
  this : super(database);

  Future<void> insertTodo({required SesoriTodoDto row}) async {
    await into(sesoriTodosTable).insert(row);
  }

  Future<SesoriTodoDto?> getTodo({required String id}) {
    return (select(sesoriTodosTable)..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  /// [profileId]'s open To-dos, oldest first.
  Future<List<SesoriTodoDto>> listOpen({required String profileId}) {
    return (select(sesoriTodosTable)
          ..where((row) => row.profileId.equals(profileId) & row.status.equalsValue(SesoriTodoStatus.open))
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// [profileId]'s newest [limit] settled To-dos, most recently settled first.
  Future<List<SesoriTodoDto>> listSettled({required String profileId, required int limit}) {
    return (select(sesoriTodosTable)
          ..where((row) => row.profileId.equals(profileId) & row.status.equalsValue(SesoriTodoStatus.open).not())
          ..orderBy([(row) => OrderingTerm.desc(row.settledAt), (row) => OrderingTerm.desc(row.id)])
          ..limit(limit))
        .get();
  }

  /// [profileId]'s settled To-dos whose orchestrator has not been told,
  /// oldest settlement first.
  Future<List<SesoriTodoDto>> listUnnotified({required String profileId}) {
    return (select(sesoriTodosTable)
          ..where((row) => row.profileId.equals(profileId) & _unnotified(row: row))
          ..orderBy([(row) => OrderingTerm.asc(row.settledAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// The profiles with a settled To-do whose orchestrator has not been told.
  Future<List<String>> listUnnotifiedProfileIds() async {
    final query = selectOnly(sesoriTodosTable, distinct: true)
      ..addColumns([sesoriTodosTable.profileId])
      ..where(_unnotified(row: sesoriTodosTable));
    return [for (final row in await query.get()) ?row.read(sesoriTodosTable.profileId)];
  }

  /// Stamps the To-dos [ids] as told to their orchestrator; a To-do told
  /// before keeps its first stamp.
  Future<void> markNotified({required List<String> ids, required int notifiedAt}) async {
    final statement = update(sesoriTodosTable)..where((row) => row.id.isIn(ids) & row.notifiedAt.isNull());
    await statement.write(SesoriTodosTableCompanion(notifiedAt: Value(notifiedAt)));
  }

  Future<int> countOpen({required String profileId}) async {
    final count = sesoriTodosTable.id.count();
    final query = selectOnly(sesoriTodosTable)
      ..addColumns([count])
      ..where(
        sesoriTodosTable.profileId.equals(profileId) & sesoriTodosTable.status.equalsValue(SesoriTodoStatus.open),
      );
    final row = await query.getSingle();
    final value = row.read(count);
    return value ?? 0;
  }

  /// Moves To-do [id] from open to [status] in one statement. Returns the
  /// updated row, or null when no open To-do has that id.
  Future<SesoriTodoDto?> settleOpen({
    required String id,
    required SesoriTodoStatus status,
    required String? note,
    required int settledAt,
  }) async {
    final statement = update(sesoriTodosTable)
      ..where((row) => row.id.equals(id) & row.status.equalsValue(SesoriTodoStatus.open));
    final rows = await statement.writeReturning(
      SesoriTodosTableCompanion(status: Value(status), note: Value(note), settledAt: Value(settledAt)),
    );
    return rows.firstOrNull;
  }

  static Expression<bool> _unnotified({required $SesoriTodosTableTable row}) =>
      row.status.equalsValue(SesoriTodoStatus.open).not() & row.notifiedAt.isNull();
}
