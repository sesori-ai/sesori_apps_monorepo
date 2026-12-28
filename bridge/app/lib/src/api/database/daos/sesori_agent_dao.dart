import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart" show PendingPage;

import "../database.dart";
import "../tables/added_mcp_server_agents_table.dart";
import "../tables/agent_pages_table.dart";
import "../tables/sesori_agents_table.dart";
import "../tables/sesori_tool_session_records_table.dart";
import "../tables/session_wake_ups_table.dart";

part "sesori_agent_dao.g.dart";

@DriftAccessor(
  tables: [
    SesoriAgentsTable,
    SessionWakeUpsTable,
    SesoriToolSessionRecordsTable,
    AgentPagesTable,
    AddedMcpServerAgentsTable,
  ],
)
class SesoriAgentDao({required AppDatabase database}) extends DatabaseAccessor<AppDatabase> with _$SesoriAgentDaoMixin {
  this : super(database);

  Future<void> insertAgent({required SesoriAgentDto row}) async {
    await into(sesoriAgentsTable).insert(row);
  }

  /// The roster member on [sessionId]; null for a retired agent's session.
  Future<SesoriAgentDto?> getBySession({required String sessionId}) {
    return (select(
      sesoriAgentsTable,
    )..where((row) => row.sessionId.equals(sessionId) & row.retiredAt.isNull())).getSingleOrNull();
  }

  Future<SesoriAgentDto?> getById({required String id, required bool includeRetired}) {
    return (select(sesoriAgentsTable)
          ..where((row) => row.id.equals(id) & (includeRetired ? const Constant(true) : row.retiredAt.isNull())))
        .getSingleOrNull();
  }

  /// The orchestrator and agents of [profileId], oldest first.
  Future<List<SesoriAgentDto>> listByProfile({required String profileId, required bool includeRetired}) {
    return (select(sesoriAgentsTable)
          ..where(
            (row) => row.profileId.equals(profileId) & (includeRetired ? const Constant(true) : row.retiredAt.isNull()),
          )
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// Every member on any profile's roster.
  Future<List<SesoriAgentDto>> listActive() {
    return (select(sesoriAgentsTable)..where((row) => row.retiredAt.isNull())).get();
  }

  /// Whether [sessionId] is the session of a retired agent.
  Future<bool> isRetiredSession({required String sessionId}) async {
    final row = await (select(
      sesoriAgentsTable,
    )..where((row) => row.sessionId.equals(sessionId) & row.retiredAt.isNotNull())).getSingleOrNull();
    return row != null;
  }

  /// Retires the agent [id] at [retiredAt], UTC milliseconds. An opening
  /// notice it still waited for is never sent, and no added MCP server lists
  /// it any more.
  Future<void> retire({required String id, required int retiredAt}) => transaction(() async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id))).write(
      SesoriAgentsTableCompanion(retiredAt: Value(retiredAt), pendingOpeningNotice: const Value(null)),
    );
    await _leaveAddedMcpServers(id: id);
  });

  Future<void> _leaveAddedMcpServers({required String id}) async {
    await (delete(addedMcpServerAgentsTable)..where((row) => row.agentId.equals(id))).go();
  }

  /// Moves the agent [id] from session [from] to session [to] on [pluginId],
  /// with what is kept per session for it: its wake-ups, its tool groups'
  /// records (work list, pull request watches) and its family's pages, each
  /// page's JSON rewritten by [movePage]. One transaction, and it sets the
  /// opening notice it waits for to [notice].
  Future<void> moveSession({
    required String id,
    required String from,
    required String to,
    required String pluginId,
    required SesoriOpeningNoticeKind? notice,
    required PendingPage Function({required PendingPage page}) movePage,
  }) => transaction(() async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id))).write(
      SesoriAgentsTableCompanion.custom(
        sessionId: Variable(to),
        pluginId: Variable(pluginId),
        pendingOpeningNotice: Variable(notice?.name),
        unreachableToldAt: const Constant(null),
        sessionNumber: sesoriAgentsTable.sessionNumber + const Constant(1),
      ),
    );
    await (update(
      sessionWakeUpsTable,
    )..where((row) => row.sessionId.equals(from))).write(SessionWakeUpsTableCompanion(sessionId: Value(to)));
    await (update(sesoriToolSessionRecordsTable)..where((row) => row.sessionId.equals(from))).write(
      SesoriToolSessionRecordsTableCompanion(sessionId: Value(to)),
    );
    // Its sub-agents' pages too: deleting the old family would delete them.
    for (final page in await _familyPages(rootSessionId: from)) {
      await (update(agentPagesTable)..where((row) => row.id.equals(page.id))).write(
        AgentPagesTableCompanion(
          sessionId: Value(to),
          rootSessionId: Value(to),
          pageJson: Value(movePage(page: page.pageJson)),
        ),
      );
    }
  });

  /// The pages the agent in session [rootSessionId] and its sub-agents wrote.
  Future<List<PendingPage>> familyPages({required String rootSessionId}) async => [
    for (final page in await _familyPages(rootSessionId: rootSessionId)) page.pageJson,
  ];

  Future<List<AgentPageDto>> _familyPages({required String rootSessionId}) => (select(
    agentPagesTable,
  )..where((row) => row.sessionId.equals(rootSessionId) | row.rootSessionId.equals(rootSessionId))).get();

  /// Moves the agent [id] to the profile [profileId], off the lists of the
  /// old one's added MCP servers.
  Future<void> updateProfile({required String id, required String profileId}) => transaction(() async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id))).write(
      SesoriAgentsTableCompanion(profileId: Value(profileId)),
    );
    await _leaveAddedMcpServers(id: id);
  });

  /// Sets the name and label of the agent [id]; a null one keeps its value.
  Future<void> updateNameAndLabel({required String id, required String? name, required String? label}) async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id))).write(
      SesoriAgentsTableCompanion(name: Value.absentIfNull(name), label: Value.absentIfNull(label)),
    );
  }

  /// Sets or, with both null, clears the pause of the agent [id]. A pause
  /// never replaces another, so of two callers racing to pause, the first
  /// one's pause holds.
  Future<void> updatePause({
    required String id,
    required int? pausedAt,
    required String? pauseReason,
    required SesoriAgentPauserKind? pausedBy,
  }) async {
    final query = update(sesoriAgentsTable)..where((row) => row.id.equals(id));
    if (pausedAt != null) query.where((row) => row.pausedAt.isNull());
    await query.write(
      SesoriAgentsTableCompanion(
        pausedAt: Value(pausedAt),
        pauseReason: Value(pauseReason),
        pausedBy: Value(pausedBy),
      ),
    );
  }

  /// The session and kind of every orchestrator and agent.
  Future<List<({String sessionId, SesoriAgentKind kind, bool retired})>> listSessionKinds() async {
    final rows = await select(sesoriAgentsTable).get();
    return [for (final row in rows) (sessionId: row.sessionId, kind: row.kind, retired: row.retiredAt != null)];
  }

  /// Marks the opening notice of the agent [id] sent, while it is still on
  /// [sessionId].
  Future<void> clearPendingOpeningNotice({required String id, required String sessionId}) async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id) & row.sessionId.equals(sessionId))).write(
      const SesoriAgentsTableCompanion(pendingOpeningNotice: Value(null)),
    );
  }

  /// Records when Sesori was told that the agent in [sessionId] can't be
  /// reached; null once it was reached again. Clearing an unset time writes
  /// nothing, so it does not announce a changed roster.
  Future<void> updateUnreachableToldAt({required String sessionId, required int? toldAt}) async {
    final row = update(sesoriAgentsTable)..where((row) => row.sessionId.equals(sessionId));
    if (toldAt == null) row.where((row) => row.unreachableToldAt.isNotNull());
    await row.write(SesoriAgentsTableCompanion(unreachableToldAt: Value(toldAt)));
  }

  /// Every agent whose opening notice has not been sent yet.
  Future<List<SesoriAgentDto>> listWithPendingOpeningNotice() {
    return (select(sesoriAgentsTable)..where((row) => row.pendingOpeningNotice.isNotNull())).get();
  }

  /// Fires after any roster row was deleted, also by the cascade of its
  /// session or profile.
  Stream<void> get deletions =>
      db.tableUpdates(TableUpdateQuery.onTable(sesoriAgentsTable, limitUpdateKind: UpdateKind.delete));

  /// Fires after any roster row was added, changed or deleted, once its
  /// transaction committed.
  Stream<void> get changes => db.tableUpdates(TableUpdateQuery.onTable(sesoriAgentsTable));

  /// Every orchestrator, at most one per profile.
  Future<List<SesoriAgentDto>> listOrchestrators() {
    return (select(sesoriAgentsTable)..where((row) => row.kind.equalsValue(SesoriAgentKind.orchestrator))).get();
  }
}
