import "package:drift/drift.dart";

import "../database.dart";
import "../tables/added_mcp_server_agents_table.dart";
import "../tables/added_mcp_servers_table.dart";
import "../tables/added_mcp_sign_ins_table.dart";
import "../tables/added_mcp_tool_settings_table.dart";
import "../tables/sesori_agents_table.dart";

part "added_mcp_server_dao.g.dart";

@DriftAccessor(
  tables: [
    AddedMcpServersTable,
    AddedMcpServerAgentsTable,
    AddedMcpToolSettingsTable,
    AddedMcpSignInsTable,
    SesoriAgentsTable,
  ],
)
class AddedMcpServerDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$AddedMcpServerDaoMixin {
  this : super(database);

  Future<void> insertServer({required AddedMcpServerDto row}) async {
    await into(addedMcpServersTable).insert(row);
  }

  /// Replaces every column of the server [row] names, its agents and tool
  /// settings untouched.
  Future<bool> updateServer({required AddedMcpServerDto row}) => update(addedMcpServersTable).replace(row);

  Future<void> updateState({required String id, required AddedMcpServerState state}) => _updateColumns(
    id: id,
    columns: AddedMcpServersTableCompanion(state: Value(state)),
  );

  Future<void> updateToolCount({required String id, required int toolCount}) => _updateColumns(
    id: id,
    columns: AddedMcpServersTableCompanion(toolCount: Value(toolCount)),
  );

  Future<void> updateUse({required String id, required bool allAgents, required String? purpose}) => _updateColumns(
    id: id,
    columns: AddedMcpServersTableCompanion(allAgents: Value(allAgents), purpose: Value(purpose)),
  );

  Future<void> _updateColumns({required String id, required AddedMcpServersTableCompanion columns}) async {
    await (update(addedMcpServersTable)..where((row) => row.id.equals(id))).write(columns);
  }

  Future<AddedMcpSignInDto?> getSignIn({required String serverId}) =>
      (select(addedMcpSignInsTable)..where((row) => row.serverId.equals(serverId))).getSingleOrNull();

  /// Replaces the sign-in of the server [serverId]; null deletes it.
  Future<void> replaceSignIn({required String serverId, required AddedMcpSignInDto? row}) async {
    await (delete(addedMcpSignInsTable)..where((row) => row.serverId.equals(serverId))).go();
    if (row != null) await into(addedMcpSignInsTable).insert(row);
  }

  /// Replaces the tokens of the sign-in to the server [serverId].
  Future<void> updateTokens({
    required String serverId,
    required String accessTokenId,
    required String? renewalTokenId,
    required int? expiresAt,
  }) => _updateSignIn(
    serverId: serverId,
    columns: AddedMcpSignInsTableCompanion(
      accessTokenId: Value(accessTokenId),
      renewalTokenId: Value(renewalTokenId),
      expiresAt: Value(expiresAt),
    ),
  );

  Future<void> updateSignInTodo({required String serverId, required String? todoId}) => _updateSignIn(
    serverId: serverId,
    columns: AddedMcpSignInsTableCompanion(todoId: Value(todoId)),
  );

  Future<void> _updateSignIn({required String serverId, required AddedMcpSignInsTableCompanion columns}) async {
    await (update(addedMcpSignInsTable)..where((row) => row.serverId.equals(serverId))).write(columns);
  }

  Future<void> deleteServer({required String id}) async {
    await (delete(addedMcpServersTable)..where((row) => row.id.equals(id))).go();
  }

  Future<AddedMcpServerDto?> getServer({required String id}) =>
      (select(addedMcpServersTable)..where((row) => row.id.equals(id))).getSingleOrNull();

  /// The secret store ids of every server's key, and of every sign-in's secret
  /// and tokens.
  Future<Set<String>> secretIds() async => {
    for (final row in await select(addedMcpServersTable).get()) ?row.keyId,
    for (final row in await select(addedMcpSignInsTable).get()) ...{
      ?row.clientSecretId,
      row.accessTokenId,
      ?row.renewalTokenId,
    },
  };

  /// The servers of [profileId], oldest first.
  Future<List<AddedMcpServerDto>> listByProfile({required String profileId}) =>
      (select(addedMcpServersTable)
            ..where((row) => row.profileId.equals(profileId))
            ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
          .get();

  /// The server of [profileId] named [name], whatever its upper and lower case.
  Future<AddedMcpServerDto?> getByName({required String profileId, required String name}) => (select(
    addedMcpServersTable,
  )..where((row) => row.profileId.equals(profileId) & row.name.collate(Collate.noCase).equals(name))).getSingleOrNull();

  Future<List<String>> chosenAgentIds({required String serverId}) async => [
    for (final row in await (select(addedMcpServerAgentsTable)..where((row) => row.serverId.equals(serverId))).get())
      row.agentId,
  ];

  Future<void> replaceChosenAgents({required String serverId, required Set<String> agentIds}) => transaction(() async {
    await (delete(addedMcpServerAgentsTable)..where((row) => row.serverId.equals(serverId))).go();
    await batch(
      (batch) => batch.insertAll(addedMcpServerAgentsTable, [
        for (final agentId in agentIds) AddedMcpServerAgentDto(serverId: serverId, agentId: agentId),
      ]),
    );
  });

  /// Which of [agentIds] are on the roster of [profileId] now.
  Future<Set<String>> rosterAgentIds({required String profileId, required Set<String> agentIds}) async {
    final rows = await (select(
      sesoriAgentsTable,
    )..where((row) => row.id.isIn(agentIds) & row.profileId.equals(profileId) & row.retiredAt.isNull())).get();
    return {for (final row in rows) row.id};
  }

  Future<List<AddedMcpToolSettingDto>> toolSettings({required String serverId}) =>
      (select(addedMcpToolSettingsTable)..where((row) => row.serverId.equals(serverId))).get();

  Future<void> upsertToolSetting({required AddedMcpToolSettingDto row}) async {
    await into(addedMcpToolSettingsTable).insertOnConflictUpdate(row);
  }

  Future<void> deleteToolSetting({required String serverId, required String tool}) async {
    await (delete(
      addedMcpToolSettingsTable,
    )..where((row) => row.serverId.equals(serverId) & row.tool.equals(tool))).go();
  }
}
