import "package:drift/drift.dart";

import "sesori_profiles_table.dart";
import "session_table.dart";

/// Whether a roster row is its profile's orchestrator or one of its agents.
enum SesoriAgentKind() {
  orchestrator,
  agent,
}

/// The orchestrator and agents of each profile. Each has exactly one session,
/// and the row goes with its profile or its session.
@DataClassName("SesoriAgentDto")
@TableIndex(name: "idx_sesori_agents_session", columns: {#sessionId}, unique: true)
@TableIndex.sql(
  "CREATE UNIQUE INDEX idx_sesori_agents_one_orchestrator ON sesori_agents (profile_id) WHERE kind = 'orchestrator'",
)
class SesoriAgentsTable() extends Table {
  @override
  String get tableName => "sesori_agents";

  TextColumn get id => text()();
  TextColumn get profileId => text().references(SesoriProfilesTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => textEnum<SesoriAgentKind>()();
  TextColumn get name => text()();

  /// A short tag the orchestrator gives the agent, if any.
  TextColumn get label => text().nullable()();
  TextColumn get sessionId => text().references(SessionTable, #sessionId, onDelete: KeyAction.cascade)();

  /// The harness the session runs on.
  TextColumn get pluginId => text()();

  /// UTC milliseconds; set exactly when [pauseReason] is.
  IntColumn get pausedAt => integer().nullable()();
  TextColumn get pauseReason => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ["CHECK ((paused_at IS NULL) = (pause_reason IS NULL))"];

  @override
  bool get withoutRowId => true;
}
