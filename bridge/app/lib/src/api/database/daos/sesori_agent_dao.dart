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

  Future<SesoriAgentDto?> getBySession({required String sessionId}) {
    return (select(sesoriAgentsTable)..where((row) => row.sessionId.equals(sessionId))).getSingleOrNull();
  }

  /// The session and kind of every orchestrator and agent.
  Future<List<({String sessionId, SesoriAgentKind kind})>> listSessionKinds() async {
    final rows = await select(sesoriAgentsTable).get();
    return [for (final row in rows) (sessionId: row.sessionId, kind: row.kind)];
  }

  /// The profile of every orchestrator.
  Future<List<String>> listOrchestratorProfileIds() async {
    final query = selectOnly(sesoriAgentsTable)
      ..addColumns([sesoriAgentsTable.profileId])
      ..where(sesoriAgentsTable.kind.equalsValue(SesoriAgentKind.orchestrator));
    final rows = await query.get();
    return [for (final row in rows) ?row.read(sesoriAgentsTable.profileId)];
  }
}
