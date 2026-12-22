import "package:drift/drift.dart";

import "sesori_profiles_table.dart";
import "session_table.dart";

/// Whether a roster row is its profile's orchestrator or one of its agents.
enum SesoriAgentKind() {
  orchestrator,
  agent,
}

/// The opening notice that tells a new agent who it is.
enum SesoriOpeningNoticeKind() {
  /// For an agent Sesori started in a new session.
  started,

  /// For an agent Sesori made of a session started outside it.
  takenOver,

  /// For an agent moved to a new session on another harness.
  harnessChanged,
}

/// Who paused an agent.
enum SesoriAgentPauserKind() {
  /// The user, from the app.
  user,

  /// Its orchestrator, through `pause_agent`.
  sesori,

  /// The agent itself, through `pause_self`.
  self,
}

/// The orchestrator and agents of each profile. Each has exactly one session,
/// and the row goes with its profile or its session. A retired agent keeps
/// its row and session, off the roster, so its history stays readable.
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

  /// Which of the agent's sessions [sessionId] is: 1 for its first, one more
  /// on each move, so a newer session always has the higher number.
  IntColumn get sessionNumber => integer().withDefault(const Constant(1))();

  /// UTC milliseconds; set exactly when [pauseReason] is.
  IntColumn get pausedAt => integer().nullable()();
  TextColumn get pauseReason => text().nullable()();

  /// Who paused the agent; set with every pause. A column check, since a
  /// migration can add one with the column: it can only keep the column empty
  /// while the agent runs, because rows paused before it existed get theirs
  /// right after it is added.
  TextColumn get pausedBy => textEnum<SesoriAgentPauserKind>().nullable().customConstraint(
    "NULL CHECK (paused_by IS NULL OR paused_at IS NOT NULL)",
  )();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// The opening notice the agent has not been sent yet; null once it was
  /// sent, and always for an orchestrator. A column check, since a migration
  /// can add one with the column.
  TextColumn get pendingOpeningNotice => textEnum<SesoriOpeningNoticeKind>().nullable().customConstraint(
    "NULL CHECK (pending_opening_notice IS NULL OR kind = 'agent')",
  )();

  /// UTC milliseconds when Sesori was told that the agent can't be reached;
  /// null until then, and again once a notice reached the agent or it moved to
  /// another session.
  IntColumn get unreachableToldAt => integer().nullable()();

  /// UTC milliseconds of the agent's retirement; null while it is on the
  /// roster, and always for an orchestrator. A column check, as above.
  IntColumn get retiredAt =>
      integer().nullable().customConstraint("NULL CHECK (retired_at IS NULL OR kind = 'agent')")();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ["CHECK ((paused_at IS NULL) = (pause_reason IS NULL))"];

  @override
  bool get withoutRowId => true;
}
