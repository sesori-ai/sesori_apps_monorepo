import "package:drift/drift.dart";

import "../database.dart";
import "../tables/sesori_agent_worktrees_table.dart";

part "sesori_agent_worktree_dao.g.dart";

@DriftAccessor(tables: [SesoriAgentWorktreesTable])
class SesoriAgentWorktreeDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$SesoriAgentWorktreeDaoMixin {
  this : super(database);

  /// Inserts [row] in place of any row at its path: a row whose folder is
  /// gone must not keep a new worktree there from being recorded.
  Future<void> insertReplacingPath({required SesoriAgentWorktreeDto row}) async {
    await into(sesoriAgentWorktreesTable).insert(row, mode: InsertMode.insertOrReplace);
  }

  /// Every tracked worktree, oldest first.
  Future<List<SesoriAgentWorktreeDto>> listAll() {
    return (select(
      sesoriAgentWorktreesTable,
    )..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)])).get();
  }

  Future<void> deleteById({required String id}) async {
    await (delete(sesoriAgentWorktreesTable)..where((row) => row.id.equals(id))).go();
  }

  /// The worktrees of [agentIds], oldest first.
  Future<List<SesoriAgentWorktreeDto>> listOfAgents({required List<String> agentIds}) {
    return (select(sesoriAgentWorktreesTable)
          ..where((row) => row.agentId.isIn(agentIds))
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }
}
