import "package:drift/drift.dart";

import "added_mcp_servers_table.dart";
import "sesori_agents_table.dart";

/// The agents chosen for an added MCP server. An agent that is retired or
/// moved to another profile leaves in the same transaction.
@DataClassName("AddedMcpServerAgentDto")
@TableIndex(name: "idx_added_mcp_server_agents_agent", columns: {#agentId})
class AddedMcpServerAgentsTable() extends Table {
  @override
  String get tableName => "added_mcp_server_agents";

  TextColumn get serverId => text().references(AddedMcpServersTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get agentId => text().references(SesoriAgentsTable, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {serverId, agentId};

  @override
  bool get withoutRowId => true;
}
