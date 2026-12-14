import "package:drift/drift.dart" hide JsonKey;
import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../converters/agent_model_converter.dart";
import "../database.dart";
import "harness_accounts_table.dart";
import "projects_table.dart";
import "scheduled_tasks_table.dart";

part "session_table.freezed.dart";

@TableIndex(
  name: "idx_sessions_plugin_backend",
  columns: {#pluginId, #backendSessionId},
  unique: true,
)
@TableIndex(
  name: "idx_sessions_roots",
  columns: {#projectId, #parentSessionId, #updatedAt, #sessionId},
)
@TableIndex(
  name: "idx_sessions_children",
  columns: {#parentSessionId, #updatedAt, #sessionId},
)
@TableIndex(
  name: "idx_sessions_forked_from",
  columns: {#forkedFromSessionId},
)
@UseRowClass(SessionDto)
class SessionTable() extends Table {
  @override
  String get tableName => "sessions_table";

  TextColumn get sessionId => text()();
  TextColumn get backendSessionId => text()();
  TextColumn get projectId => text().references(ProjectsTable, #projectId, onDelete: KeyAction.cascade)();
  TextColumn get parentSessionId =>
      text().nullable().references(SessionTable, #sessionId, onDelete: KeyAction.cascade)();
  TextColumn get directory => text()();
  TextColumn get worktreePath => text().nullable()();
  TextColumn get branchName => text().nullable()();
  BoolColumn get isDedicated => boolean()();
  IntColumn get archivedAt => integer().nullable()();
  TextColumn get baseBranch => text().nullable()();
  TextColumn get baseCommit => text().nullable()();
  TextColumn get lastAgent => text().nullable()();
  TextColumn get lastAgentModel => text().nullable().map(const AgentModelConverter())();

  /// Whether the session's turns run in the backend's fast mode. The bridge
  /// owns this choice: only client create/prompt/command requests write it;
  /// backend-reported prompt defaults never do.
  BoolColumn get fastMode => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get projectionUpdatedAt => integer()();

  // ── Unseen-changes tracking (ms since epoch; null == 0 == "seen") ──────────
  // Last activity of ANY kind (user OR AI message, question.asked,
  // permission.asked).
  IntColumn get lastActivityAt => integer().nullable()();

  // Last time the user "saw" this session: viewing the detail screen (open /
  // while-viewing / close) or an explicit "Mark as Read".
  IntColumn get lastSeenAt => integer().nullable()();

  // Last user-originated interaction (user message, question/permission reply).
  // Kept pure (separate from viewing) for forward-looking features.
  IntColumn get lastUserMessageAt => integer().nullable()();

  /// The id of the plugin that owns this session (e.g. "opencode", "codex").
  /// No default — every insert stamps the active plugin's id explicitly; the
  /// v7→v8 migration backfills pre-existing rows itself.
  TextColumn get pluginId => text()();

  /// The bridge-owned title override from an explicit rename or a
  /// title-bearing `session.updated` event. This wins over the latest observed
  /// catalog title for every plugin. Null means the catalog title is rendered.
  TextColumn get title => text().nullable()();
  TextColumn get catalogTitle => text().nullable()();

  /// How this session answers permission requests when it differs from the
  /// bridge-wide YOLO setting. Null follows that setting.
  TextColumn get approvalOverride => textEnum<SessionApprovalMode>().nullable()();

  /// Where the user placed this pinned root session in the pinned group,
  /// which lists above the time-ordered rest, highest first; null when it is
  /// not pinned. A new pin takes a value above every other. Only an
  /// unarchived root is pinned; archiving drops the pin.
  IntColumn get pinOrder => integer().nullable()();

  /// The session this root session was forked from. Deleting the origin
  /// nulls it, and [forkedFromTitle] keeps naming the origin.
  TextColumn get forkedFromSessionId =>
      text().nullable().references(SessionTable, #sessionId, onDelete: KeyAction.setNull)();

  /// The origin's displayed title when the fork was made, or null for a
  /// session that is not a fork or whose origin was untitled.
  TextColumn get forkedFromTitle => text().nullable()();

  /// The task whose run started this session. Null for every other session,
  /// and once that task is deleted, leaving an ordinary session.
  TextColumn get scheduledTaskId =>
      text().nullable().references(ScheduledTasksTable, #id, onDelete: KeyAction.setNull)();

  /// The added harness account this session runs on. Null for the computer's
  /// own login, which is also where removing the account returns it.
  TextColumn get accountId => text().nullable().references(HarnessAccountsTable, #id, onDelete: KeyAction.setNull)();

  @override
  bool get withoutRowId => true;

  @override
  Set<Column>? get primaryKey => {sessionId};
}

@freezed
sealed class const SessionDto._() with _$SessionDto, $SessionTableTableToColumns {
  const factory({
    required String sessionId,
    required String backendSessionId,
    required String projectId,
    required String? parentSessionId,
    required String directory,
    required String? worktreePath,
    required String? branchName,
    required bool isDedicated,
    required int? archivedAt,
    required String? baseBranch,
    required String? baseCommit,
    required String? lastAgent,
    required AgentModel? lastAgentModel,
    required bool fastMode,
    required int createdAt,
    required int updatedAt,
    required int projectionUpdatedAt,
    required int? lastActivityAt,
    required int? lastSeenAt,
    required int? lastUserMessageAt,
    required String pluginId,
    required String? title,
    required String? catalogTitle,
    required SessionApprovalMode? approvalOverride,
    required int? pinOrder,
    required String? forkedFromSessionId,
    required String? forkedFromTitle,
    required String? scheduledTaskId,
    required String? accountId,
  }) = _SessionDto;
}
