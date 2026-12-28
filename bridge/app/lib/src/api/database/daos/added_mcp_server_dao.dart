import "package:drift/drift.dart";

import "../database.dart";
import "../tables/added_mcp_server_agents_table.dart";
import "../tables/added_mcp_servers_table.dart";
import "../tables/added_mcp_tool_settings_table.dart";
import "../tables/sesori_agents_table.dart";

part "added_mcp_server_dao.g.dart";

@DriftAccessor(
  tables: [AddedMcpServersTable, AddedMcpServerAgentsTable, AddedMcpToolSettingsTable, SesoriAgentsTable],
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

  /// Sets the state of the server [id], only while it has the address and key
  /// that [state] was learned with.
  Future<void> updateState({
    required String id,
    required String address,
    required String? keyId,
    required AddedMcpServerState state,
  }) async {
    await (update(addedMcpServersTable)
          ..where((row) => row.id.equals(id) & row.address.equals(address) & row.keyId.equalsNullable(keyId)))
        .write(AddedMcpServersTableCompanion(state: Value(state)));
  }

  Future<void> deleteServer({required String id}) async {
    await (delete(addedMcpServersTable)..where((row) => row.id.equals(id))).go();
  }

  Future<AddedMcpServerDto?> getServer({required String id}) =>
      (select(addedMcpServersTable)..where((row) => row.id.equals(id))).getSingleOrNull();

  Future<List<AddedMcpServerDto>> listServers() => select(addedMcpServersTable).get();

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

  /// Fires after any server row was deleted, also by the cascade of its
  /// profile.
  Stream<void> get deletions =>
      db.tableUpdates(TableUpdateQuery.onTable(addedMcpServersTable, limitUpdateKind: UpdateKind.delete));
}
