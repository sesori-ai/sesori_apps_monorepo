import "package:drift/drift.dart";

import "../../models/added_mcp_sign_in.dart";
import "added_mcp_servers_table.dart";
import "sesori_todos_table.dart";

/// The sign-in of each added MCP server the user signed in to in the browser:
/// what the bridge needs to use and renew it. Never holds a secret or token:
/// only the operating system's secret store does, under the ids here.
@DataClassName("AddedMcpSignInDto")
class AddedMcpSignInsTable() extends Table {
  @override
  String get tableName => "added_mcp_sign_ins";

  TextColumn get serverId => text().references(AddedMcpServersTable, #id, onDelete: KeyAction.cascade)();

  /// A new one for each sign-in the user makes; renewing keeps it.
  TextColumn get id => text()();

  /// Where the sign-in server gives out tokens.
  TextColumn get tokenAddress => text()();

  /// The bridge's id at the sign-in server.
  TextColumn get clientId => text()();
  TextColumn get authMethod => textEnum<McpClientAuthMethod>()();

  /// How the sign-in server knows the MCP server.
  TextColumn get resource => text()();

  /// Null when the bridge has no secret there.
  TextColumn get clientSecretId => text().nullable()();
  TextColumn get accessTokenId => text()();

  /// Null when the server gave none, so the sign-in can't be renewed.
  TextColumn get renewalTokenId => text().nullable()();

  /// When the access token ends, in UTC milliseconds; null when the server
  /// didn't say.
  IntColumn get expiresAt => integer().nullable()();

  /// The To-do that asks the user to sign in again, once this sign-in ended.
  TextColumn get todoId => text().nullable().references(SesoriTodosTable, #id, onDelete: KeyAction.setNull)();

  @override
  Set<Column> get primaryKey => {serverId};

  @override
  bool get withoutRowId => true;
}
