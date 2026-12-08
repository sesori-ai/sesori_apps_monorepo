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
}
