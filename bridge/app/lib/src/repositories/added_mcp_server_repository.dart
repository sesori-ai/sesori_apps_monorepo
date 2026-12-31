import "dart:convert";
import "dart:math";
import "dart:typed_data";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/database/daos/added_mcp_server_dao.dart";
import "../api/database/daos/sesori_todo_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/added_mcp_servers_table.dart";
import "../api/database/tables/sesori_todos_table.dart";
import "../api/os_secret_storage_api.dart";
import "models/added_mcp_server.dart";
import "random_hex_id.dart";

/// The MCP servers added in Sesori: each key in an area of its own in the
/// operating system's secret store, the rest in the database.
///
/// A key is stored under a new id before the row names it, and deleted after
/// the row no longer does, so an interrupted change leaves at most a value no
/// row names; [load] deletes those.
class AddedMcpServerRepository._({
  required final OsSecretStorageApi _storage,
  required final AddedMcpServerDao _dao,
  required final SesoriTodoDao _todos,
  required final Clock _clock,

  /// Whether the secret store opened on this start.
  required final bool _keysAvailable,
}) {
  static final Random _secureRandom = Random.secure();

  static Future<AddedMcpServerRepository> load({
    required OsSecretStorageApi storage,
    required AddedMcpServerDao dao,
    required SesoriTodoDao todos,
    required Clock clock,
  }) async {
    final bool available;
    switch (await storage.check()) {
      case OsSecretStorageAvailable():
        available = true;
        await _dropUnnamedKeys(storage: storage, named: await dao.keyIds());
      case OsSecretStorageUnavailable(:final reason):
        available = false;
        Log.i("The keys of added MCP servers are unavailable on this start: $reason");
    }
    return AddedMcpServerRepository._(storage: storage, dao: dao, todos: todos, clock: clock, keysAvailable: available);
  }

  Future<AddedMcpServer?> serverById({required String id}) async {
    final row = await _dao.getServer(id: id);
    return row == null ? null : await _fromRow(row: row);
  }

  /// Whether this computer can keep a server's key.
  bool get canKeepKeys => _keysAvailable;

  /// The servers of [profileId], oldest first.
  Future<List<AddedMcpServer>> serversOf({required String profileId}) async => [
    for (final row in await _dao.listByProfile(profileId: profileId)) await _fromRow(row: row),
  ];

  /// Throws [AddedMcpRefusedException] when a server like this could not be
  /// stored: its name is taken by another than [id], a chosen agent is not on
  /// the roster, or this computer can't keep its key.
  Future<void> checkStorable({
    required String? id,
    required String profileId,
    required String name,
    required AddedMcpNewSignIn? signIn,
    required AddedMcpAccess? access,
  }) async {
    final named = await _dao.getByName(profileId: profileId, name: name);
    if (named != null && named.id != id) throw _refused(refusal: AddedMcpRefusal.nameTaken);
    if (access case AddedMcpChosenAgents(:final agentIds)) {
      final onRoster = await _dao.rosterAgentIds(profileId: profileId, agentIds: agentIds);
      if (!onRoster.containsAll(agentIds)) throw _refused(refusal: AddedMcpRefusal.unknownAgent);
    }
    if (signIn case AddedMcpNewKeySignIn(:final key)) {
      if (!_keysAvailable) throw _refused(refusal: AddedMcpRefusal.noSecretStore);
      if (_storage.maxValueBytes case final maxBytes? when utf8.encode(key).length > maxBytes) {
        throw _refused(refusal: AddedMcpRefusal.keyTooLong);
      }
    }
  }

  /// Stores a new server that is ready and offered [toolCount] tools.
  /// With [allowed] it settles that setup request in the same transaction, and
  /// throws [AddedMcpSetupClosedException] when the request is no longer open.
  /// Throws [AddedMcpRefusedException]. Either way nothing is stored then.
  Future<AddedMcpServer> add({
    required String profileId,
    required String name,
    required Uri address,
    required AddedMcpNewSignIn signIn,
    required AddedMcpAccess access,
    required int toolCount,
    required String? purpose,
    required AddedMcpSetupAllowed? allowed,
  }) => _store(
    id: generateRandomHexId(secureRandom: _secureRandom, prefix: "mcp-", byteLength: 8),
    signIn: signIn,
    write: ({required id, required stored}) async {
      await checkStorable(id: null, profileId: profileId, name: name, signIn: signIn, access: access);
      final columns = _signInColumns(signIn: stored ?? const AddedMcpNoSignIn());
      final row = AddedMcpServerDto(
        id: id,
        profileId: profileId,
        name: name,
        kind: AddedMcpServerKind.web,
        address: address.toString(),
        signInKind: columns.kind,
        keyHeader: columns.keyHeader,
        keyId: columns.keyId,
        allAgents: _isForAll(access: access),
        state: AddedMcpServerState.ready,
        toolCount: toolCount,
        purpose: purpose,
        createdAt: _clock.now().millisecondsSinceEpoch,
      );
      await _dao.insertServer(row: row);
      return row;
    },
    access: access,
    allowed: allowed,
  );

  /// Replaces what is stored of the server [id]. A null [name] or [access]
  /// keeps the present one, and [allowed] is as for [add]. Without a new [signIn] it
  /// keeps the present one, which it can't when that is a key and [address]
  /// changed. With a new address or sign-in it is ready again. A null
  /// [toolCount], for a server that wasn't asked anew, keeps the present one.
  /// Throws [AddedMcpRefusedException].
  Future<AddedMcpServer> change({
    required String id,
    required String? name,
    required Uri address,
    required AddedMcpNewSignIn? signIn,
    required AddedMcpAccess? access,
    required int? toolCount,
    required AddedMcpSetupAllowed? allowed,
  }) => _store(
    id: id,
    signIn: signIn,
    write: ({required id, required stored}) async {
      final current = await _dao.getServer(id: id);
      if (current == null) throw _refused(refusal: AddedMcpRefusal.unknownServer);
      await checkStorable(
        id: id,
        profileId: current.profileId,
        name: name ?? current.name,
        signIn: signIn,
        access: access,
      );
      final addressChanged = current.address != address.toString();
      if (addressChanged && stored == null && current.keyId != null) {
        throw _refused(refusal: AddedMcpRefusal.keyNeeded);
      }
      final columns = stored == null
          ? (kind: current.signInKind, keyHeader: current.keyHeader, keyId: current.keyId)
          : _signInColumns(signIn: stored);
      final row = AddedMcpServerDto(
        id: id,
        profileId: current.profileId,
        name: name ?? current.name,
        kind: current.kind,
        address: address.toString(),
        signInKind: columns.kind,
        keyHeader: columns.keyHeader,
        keyId: columns.keyId,
        allAgents: access == null ? current.allAgents : _isForAll(access: access),
        state: addressChanged || stored != null ? AddedMcpServerState.ready : current.state,
        toolCount: toolCount ?? current.toolCount,
        purpose: current.purpose,
        createdAt: current.createdAt,
      );
      await _dao.updateServer(row: row);
      return row;
    },
    access: access,
    allowed: allowed,
  );

  /// Sets which agents may use [server] and what it is for. Throws
  /// [AddedMcpRefusedException].
  Future<AddedMcpServer> setUse({
    required AddedMcpServer server,
    required AddedMcpAccess access,
    required String? purpose,
  }) => _dao.transaction(() async {
    await checkStorable(
      id: server.id,
      profileId: server.profileId,
      name: server.name,
      signIn: null,
      access: access,
    );
    await _dao.updateUse(
      id: server.id,
      allAgents: _isForAll(access: access),
      purpose: purpose,
    );
    await _dao.replaceChosenAgents(
      serverId: server.id,
      agentIds: _chosenAgentIds(access: access),
    );
    return await serverById(id: server.id) ?? (throw _refused(refusal: AddedMcpRefusal.unknownServer));
  });

  /// Removes the server [id] and its key.
  Future<void> remove({required String id}) async {
    final keyId = await _dao.transaction(() async {
      final keyId = (await _dao.getServer(id: id))?.keyId;
      await _dao.deleteServer(id: id);
      return keyId;
    });
    if (keyId != null) await _deleteKey(keyId: keyId);
  }

  /// Records what a use of [server] showed. Does nothing when its address or
  /// key changed since.
  Future<void> setState({required AddedMcpServer server, required AddedMcpServerState state}) => _dao.updateState(
    id: server.id,
    address: server.address.toString(),
    keyId: _keyIdOf(server: server),
    state: state,
  );

  /// Records how many tools [server] offered. Does nothing when its address or
  /// key changed since.
  Future<void> setToolCount({required AddedMcpServer server, required int toolCount}) => _dao.updateToolCount(
    id: server.id,
    address: server.address.toString(),
    keyId: _keyIdOf(server: server),
    toolCount: toolCount,
  );

  Future<void> setToolSetting({
    required String serverId,
    required String tool,
    required AddedMcpToolSetting setting,
  }) => switch (setting) {
    AddedMcpToolSetting.alwaysAllow => _dao.deleteToolSetting(serverId: serverId, tool: tool),
    AddedMcpToolSetting.askEachTime || AddedMcpToolSetting.off => _dao.upsertToolSetting(
      row: AddedMcpToolSettingDto(serverId: serverId, tool: tool, setting: setting),
    ),
  };

  /// The headers that sign in to [server]. Throws [AddedMcpRefusedException]
  /// with [AddedMcpRefusal.noSecretStore] or [AddedMcpRefusal.keyMissing].
  Future<Map<String, String>> signInHeaders({required AddedMcpServer server}) async {
    switch (server.signIn) {
      case AddedMcpNoSignIn():
        return const {};
      case AddedMcpKeySignIn(:final header, :final keyId):
        if (!_keysAvailable) throw _refused(refusal: AddedMcpRefusal.noSecretStore);
        final Uint8List? key;
        try {
          key = await _storage.read(id: keyId);
        } on OsSecretStorageException catch (error, stackTrace) {
          Log.w("The key of added MCP server ${server.id} could not be read", error, stackTrace);
          throw _refused(refusal: AddedMcpRefusal.noSecretStore);
        }
        if (key == null) throw _refused(refusal: AddedMcpRefusal.keyMissing);
        return {header: utf8.decode(key)};
    }
  }

  /// Keeps the key of [signIn], then settles the request [allowed], runs
  /// [write] and stores a non-null [access] in one transaction, then deletes the key the server had
  /// before. When one of them throws, the new key goes and the old one stays.
  Future<AddedMcpServer> _store({
    required String id,
    required AddedMcpNewSignIn? signIn,
    required Future<AddedMcpServerDto> Function({required String id, required AddedMcpSignIn? stored}) write,
    required AddedMcpAccess? access,
    required AddedMcpSetupAllowed? allowed,
  }) async {
    final stored = switch (signIn) {
      AddedMcpNewKeySignIn(:final header, :final key) => AddedMcpKeySignIn(
        header: header,
        keyId: await _writeKey(key: key),
      ),
      AddedMcpNewNoSignIn() => const AddedMcpNoSignIn(),
      null => null,
    };
    final ({AddedMcpServerDto row, String? replacedKeyId}) written;
    try {
      written = await _dao.transaction(() async {
        if (allowed != null) await _settleAllowed(allowed: allowed);
        final before = (await _dao.getServer(id: id))?.keyId;
        final row = await write(id: id, stored: stored);
        if (access != null) {
          await _dao.replaceChosenAgents(
            serverId: id,
            agentIds: _chosenAgentIds(access: access),
          );
        }
        return (row: row, replacedKeyId: before == row.keyId ? null : before);
      });
    } on Object {
      if (stored case AddedMcpKeySignIn(:final keyId)) await _deleteKey(keyId: keyId);
      rethrow;
    }
    if (written.replacedKeyId case final keyId?) await _deleteKey(keyId: keyId);
    return await _fromRow(row: written.row);
  }

  Future<void> _settleAllowed({required AddedMcpSetupAllowed allowed}) async {
    final settled = await _todos.settleOpen(
      id: allowed.todoId,
      status: SesoriTodoStatus.done,
      note: allowed.note,
      withdrawReason: null,
      settledAt: _clock.now().millisecondsSinceEpoch,
      notifiedAt: null,
    );
    if (settled == null) throw const AddedMcpSetupClosedException();
  }

  Future<String> _writeKey({required String key}) async {
    if (!_keysAvailable) throw _refused(refusal: AddedMcpRefusal.noSecretStore);
    final keyId = generateRandomHexId(secureRandom: _secureRandom, prefix: "key-", byteLength: 16);
    try {
      await _storage.write(id: keyId, value: Uint8List.fromList(utf8.encode(key)));
    } on OsSecretStorageException catch (error, stackTrace) {
      Log.w("The secret store refused the key of an added MCP server", error, stackTrace);
      throw _refused(refusal: AddedMcpRefusal.noSecretStore);
    }
    return keyId;
  }

  /// A failure is not reported: no row names the key, so [load] deletes it.
  Future<void> _deleteKey({required String keyId}) async {
    if (!_keysAvailable) return;
    try {
      await _storage.delete(id: keyId);
    } on OsSecretStorageException catch (error, stackTrace) {
      Log.w("The key $keyId of an added MCP server stays until the next start's cleanup", error, stackTrace);
    }
  }

  static Future<void> _dropUnnamedKeys({required OsSecretStorageApi storage, required Set<String> named}) async {
    try {
      for (final keyId in (await storage.ids()).difference(named)) {
        Log.w("Deleting the key $keyId, which no added MCP server names");
        await storage.delete(id: keyId);
      }
    } on OsSecretStorageException catch (error, stackTrace) {
      Log.w("Cleaning up the keys of added MCP servers failed", error, stackTrace);
    }
  }

  Future<AddedMcpServer> _fromRow({required AddedMcpServerDto row}) async => AddedMcpServer(
    id: row.id,
    profileId: row.profileId,
    name: row.name,
    address: Uri.parse(row.address),
    // The table holds the header and the key's id exactly for a key.
    signIn: switch ((row.keyHeader, row.keyId)) {
      (final header?, final keyId?) => AddedMcpKeySignIn(header: header, keyId: keyId),
      _ => const AddedMcpNoSignIn(),
    },
    access: row.allAgents
        ? const AddedMcpAllAgents()
        : AddedMcpChosenAgents(agentIds: (await _dao.chosenAgentIds(serverId: row.id)).toSet()),
    state: row.state,
    toolCount: row.toolCount,
    purpose: row.purpose,
    toolSettings: {for (final setting in await _dao.toolSettings(serverId: row.id)) setting.tool: setting.setting},
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );

  static String? _keyIdOf({required AddedMcpServer server}) => switch (server.signIn) {
    AddedMcpKeySignIn(:final keyId) => keyId,
    AddedMcpNoSignIn() => null,
  };

  static ({AddedMcpSignInKind kind, String? keyHeader, String? keyId}) _signInColumns({
    required AddedMcpSignIn signIn,
  }) => switch (signIn) {
    AddedMcpNoSignIn() => (kind: AddedMcpSignInKind.none, keyHeader: null, keyId: null),
    AddedMcpKeySignIn(:final header, :final keyId) => (
      kind: AddedMcpSignInKind.keyHeader,
      keyHeader: header,
      keyId: keyId,
    ),
  };

  static bool _isForAll({required AddedMcpAccess access}) => switch (access) {
    AddedMcpAllAgents() => true,
    AddedMcpChosenAgents() => false,
  };

  static Set<String> _chosenAgentIds({required AddedMcpAccess access}) => switch (access) {
    AddedMcpAllAgents() => const {},
    AddedMcpChosenAgents(:final agentIds) => agentIds,
  };

  static AddedMcpRefusedException _refused({required AddedMcpRefusal refusal}) =>
      AddedMcpRefusedException(refusal: refusal);
}
