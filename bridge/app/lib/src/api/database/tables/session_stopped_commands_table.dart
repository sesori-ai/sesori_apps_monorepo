import "package:drift/drift.dart";

import "session_table.dart";

/// The commands a stopping bridge ended while they ran in a session's
/// background, until the next start tells the session's agent.
@DataClassName("SessionStoppedCommandDto")
class SessionStoppedCommandsTable() extends Table {
  @override
  String get tableName => "session_stopped_commands";

  IntColumn get id => integer().autoIncrement()();

  TextColumn get sessionId => text().references(SessionTable, #sessionId, onDelete: KeyAction.cascade)();

  /// The command in the few words that may be shown outside its chat, never
  /// its own text, which can hold a key. Null when it has none.
  TextColumn get shortName => text().nullable()();
}
