import "package:drift/drift.dart";

import "../database.dart";
import "../tables/waiting_prompts_table.dart";

part "waiting_prompts_dao.g.dart";

@DriftAccessor(tables: [WaitingPromptsTable])
class WaitingPromptsDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$WaitingPromptsDaoMixin {
  this : super(database);

  /// Every row, in insert order.
  Future<List<WaitingPromptDto>> getAll() =>
      (select(waitingPromptsTable)..orderBy([(table) => OrderingTerm(expression: table.rowId)])).get();

  Future<WaitingPromptDto?> getRow({required String sessionId, required String promptId}) => (select(
    waitingPromptsTable,
  )..where((table) => table.sessionId.equals(sessionId) & table.promptId.equals(promptId))).getSingleOrNull();

  Future<void> insertRow({required WaitingPromptDto row}) => into(waitingPromptsTable).insert(row);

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
