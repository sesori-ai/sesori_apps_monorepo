import "package:drift/drift.dart";

import "sesori_profiles_table.dart";

/// How an added MCP server runs.
enum AddedMcpServerKind() {
  /// Reached at a web address.
  web,
}

/// How the bridge signs in to an added MCP server.
enum AddedMcpSignInKind() {
  none,

  /// A key in a header of every request.
  keyHeader,

  /// The user signed in on a page; `added_mcp_sign_ins` holds the rest.
  browser,
}

/// Whether an added MCP server can be used.
enum AddedMcpServerState() {
  ready,

  /// It refused its sign-in, or the sign-in is gone from the secret store.
  signInNeeded,
}

/// The MCP servers the user added in Sesori, for the agents of one profile.
/// Never holds a key or token: only the operating system's secret store does.
@DataClassName("AddedMcpServerDto")
@TableIndex.sql(
  "CREATE UNIQUE INDEX idx_added_mcp_servers_name ON added_mcp_servers (profile_id, name COLLATE NOCASE)",
)
class AddedMcpServersTable() extends Table {
  @override
  String get tableName => "added_mcp_servers";

  TextColumn get id => text()();
  TextColumn get profileId => text().references(SesoriProfilesTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get kind => textEnum<AddedMcpServerKind>()();

  /// The web address.
  TextColumn get address => text()();
  TextColumn get signInKind => textEnum<AddedMcpSignInKind>()();

  /// The header the key goes in; set exactly for [AddedMcpSignInKind.keyHeader].
  TextColumn get keyHeader => text().nullable()();

  /// The key's id in the secret store, a new one for each key; set exactly
  /// for [AddedMcpSignInKind.keyHeader].
  TextColumn get keyId => text().nullable()();

  /// Whether every agent of the profile may use it; otherwise only those in
  /// `added_mcp_server_agents`.
  BoolColumn get allAgents => boolean()();
  TextColumn get state => textEnum<AddedMcpServerState>()();

  /// How many tools it offered when it was last asked; null when it never was.
  IntColumn get toolCount => integer().nullable()();

  /// One line on what it is for, which agents read after its name; null when
  /// Sesori wrote none.
  TextColumn get purpose => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK ((sign_in_kind = 'keyHeader') = (key_header IS NOT NULL))",
    "CHECK ((sign_in_kind = 'keyHeader') = (key_id IS NOT NULL))",
  ];

  @override
  bool get withoutRowId => true;
}
