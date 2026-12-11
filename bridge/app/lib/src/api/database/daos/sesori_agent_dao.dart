import "package:drift/drift.dart";

import "../database.dart";
import "../tables/sesori_agents_table.dart";

part "sesori_agent_dao.g.dart";

@DriftAccessor(tables: [SesoriAgentsTable])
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

  /// Whether [sessionId] is the session of a retired agent.
  Future<bool> isRetiredSession({required String sessionId}) async {
    final row = await (select(
      sesoriAgentsTable,
    )..where((row) => row.sessionId.equals(sessionId) & row.retiredAt.isNotNull())).getSingleOrNull();
    return row != null;
  }

  /// Retires the agent [id] at [retiredAt], UTC milliseconds. An opening
  /// notice it still waited for is never sent.
  Future<void> retire({required String id, required int retiredAt}) async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id))).write(
      SesoriAgentsTableCompanion(retiredAt: Value(retiredAt), pendingOpeningNotice: const Value(null)),
    );
  }

  /// Moves the agent [id] to the profile [profileId].
  Future<void> updateProfile({required String id, required String profileId}) async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id))).write(
      SesoriAgentsTableCompanion(profileId: Value(profileId)),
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
  Future<List<({String sessionId, SesoriAgentKind kind})>> listSessionKinds() async {
    final rows = await select(sesoriAgentsTable).get();
    return [for (final row in rows) (sessionId: row.sessionId, kind: row.kind)];
  }

  /// Marks the opening notice of the agent [id] sent.
  Future<void> clearPendingOpeningNotice({required String id}) async {
    await (update(sesoriAgentsTable)..where((row) => row.id.equals(id))).write(
      const SesoriAgentsTableCompanion(pendingOpeningNotice: Value(null)),
    );
  }

  /// Every agent whose opening notice has not been sent yet.
  Future<List<SesoriAgentDto>> listWithPendingOpeningNotice() {
    return (select(sesoriAgentsTable)..where((row) => row.pendingOpeningNotice.isNotNull())).get();
  }

  /// Fires after any roster row was deleted, also by the cascade of its
  /// session or profile.
  Stream<void> get deletions =>
      db.tableUpdates(TableUpdateQuery.onTable(sesoriAgentsTable, limitUpdateKind: UpdateKind.delete));

  /// Every orchestrator, at most one per profile.
  Future<List<SesoriAgentDto>> listOrchestrators() {
    return (select(sesoriAgentsTable)..where((row) => row.kind.equalsValue(SesoriAgentKind.orchestrator))).get();
  }
}
