import "package:drift/drift.dart";
import "package:drift/isolate.dart" show DriftRemoteException;
import "package:drift/native.dart" show SqliteException;

import "../database.dart";
import "../tables/waiting_prompts_table.dart";

part "waiting_prompts_dao.g.dart";

/// A prompt could not be stored. It leaves the original error out on purpose:
/// a database error quotes the row, and so what the user wrote.
class PromptNotStoredException({
  required final String promptId,
  required final Type errorType,
  required final int? sqliteCode,
}) implements Exception {
  @override
  String toString() => "Could not store prompt $promptId ($errorType, SQLite code ${sqliteCode ?? "unknown"})";
}

@DriftAccessor(tables: [WaitingPromptsTable])
class WaitingPromptsDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$WaitingPromptsDaoMixin {
  this : super(database);

  /// Every row, in insert order.
  Future<List<WaitingPromptDto>> getAll() =>
      (select(waitingPromptsTable)..orderBy([(table) => OrderingTerm(expression: table.rowId)])).get();

  Future<void> insertRow({required WaitingPromptDto row}) async {
    try {
      await into(waitingPromptsTable).insert(row);
    } on Object catch (error, stackTrace) {
      final cause = error is DriftRemoteException ? error.remoteCause : error;
      Error.throwWithStackTrace(
        PromptNotStoredException(
          promptId: row.promptId,
          errorType: cause.runtimeType,
          sqliteCode: cause is SqliteException ? cause.extendedResultCode : null,
        ),
        stackTrace,
      );
    }
  }

  Future<void> setState({
    required String sessionId,
    required String promptId,
    required WaitingPromptState state,
  }) async {
    await (update(waitingPromptsTable)
          ..where((table) => table.sessionId.equals(sessionId) & table.promptId.equals(promptId)))
        .write(WaitingPromptsTableCompanion(state: Value(state)));
  }

  Future<void> deleteRow({required String sessionId, required String promptId}) async {
    await (delete(
      waitingPromptsTable,
    )..where((table) => table.sessionId.equals(sessionId) & table.promptId.equals(promptId))).go();
  }

  Future<void> deleteSessionRows({required String sessionId}) async {
    await (delete(waitingPromptsTable)..where((table) => table.sessionId.equals(sessionId))).go();
  }
}
