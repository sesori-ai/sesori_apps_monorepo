import "package:drift/drift.dart";

import "added_mcp_servers_table.dart";

/// Whether agents may call a tool of an added MCP server.
enum AddedMcpToolSetting() {
  alwaysAllow,
  askEachTime,
  off,
}

/// The tools the user set to something else than
/// [AddedMcpToolSetting.alwaysAllow], which a tool without a row has.
@DataClassName("AddedMcpToolSettingDto")
class AddedMcpToolSettingsTable() extends Table {
  @override
  String get tableName => "added_mcp_tool_settings";

  TextColumn get serverId => text().references(AddedMcpServersTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get tool => text()();
  TextColumn get setting => textEnum<AddedMcpToolSetting>()();

  @override
  Set<Column> get primaryKey => {serverId, tool};

  @override
  bool get withoutRowId => true;
}
