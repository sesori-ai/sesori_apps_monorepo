import "package:drift/drift.dart";

import "sesori_agents_table.dart";
import "session_table.dart";

/// The sessions Sesori or an agent started for one job with
/// `start_one_off_task`, each with the member that waits for its answer.
@DataClassName("OneOffTaskDto")
class OneOffTasksTable() extends Table {
  @override
  String get tableName => "one_off_tasks";

  TextColumn get sessionId => text().references(SessionTable, #sessionId, onDelete: KeyAction.cascade)();

  /// The member that asked. Its session changes when it moves harness.
  TextColumn get agentId => text().references(SesoriAgentsTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// When the answer was handed over, in UTC milliseconds; null until then.
  IntColumn get reportedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {sessionId};

  @override
  bool get withoutRowId => true;
}
