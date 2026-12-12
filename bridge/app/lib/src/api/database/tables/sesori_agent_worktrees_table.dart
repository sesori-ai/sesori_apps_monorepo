import "package:drift/drift.dart";

import "sesori_agents_table.dart";

/// The git worktrees Sesori's orchestrators and agents made with
/// `create_worktree`, each with the member that made it. Worktrees made any
/// other way have no row and are never touched.
@DataClassName("SesoriAgentWorktreeDto")
@TableIndex(name: "idx_sesori_agent_worktrees_path", columns: {#path}, unique: true)
@TableIndex(name: "idx_sesori_agent_worktrees_agent", columns: {#agentId, #createdAt})
class SesoriAgentWorktreesTable() extends Table {
  @override
  String get tableName => "sesori_agent_worktrees";

  TextColumn get id => text()();
  TextColumn get agentId => text().references(SesoriAgentsTable, #id, onDelete: KeyAction.cascade)();

  /// The catalog project of the repository the worktree belongs to.
  TextColumn get projectId => text()();

  /// The worktree's folder, under the bridge's worktrees root.
  TextColumn get path => text()();
  TextColumn get branch => text()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get withoutRowId => true;
}
