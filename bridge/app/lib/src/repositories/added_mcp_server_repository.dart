import "dart:async";
import "dart:convert";
import "dart:math";
import "dart:typed_data";

import "package:clock/clock.dart";
import "package:drift/drift.dart" show Value;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/database/daos/added_mcp_server_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/added_mcp_servers_table.dart";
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
  required final Clock _clock,

  /// Whether the secret store opened on this start.
  required final bool _keysAvailable,

  /// The key id of every stored server; null for one without a key.
  required final Map<String, String?> _keyIds,
}) {
  static final Random _secureRandom = Random.secure();

  final StreamController<String> _removals = StreamController.broadcast();

  /// Completes once the latest deletion seen was followed up.
  Future<void> _pruning = Future<void>.value();

  static Future<AddedMcpServerRepository> load({
    required OsSecretStorageApi storage,
    required AddedMcpServerDao dao,
    required Clock clock,
  }) async {
    final keyIds = {for (final row in await dao.listServers()) row.id: row.keyId};
    final bool available;
    switch (await storage.check()) {
      case OsSecretStorageAvailable():
        available = true;
        await _dropUnnamedKeys(storage: storage, named: keyIds.values.nonNulls.toSet());
      case OsSecretStorageUnavailable(:final reason):
        available = false;
        Log.i("The keys of added MCP servers are unavailable on this start: $reason");
    }
    final repository = AddedMcpServerRepository._(
      storage: storage,
      dao: dao,
      clock: clock,
      keysAvailable: available,
      keyIds: keyIds,
    );
    // The stream ends when the database closes.
    dao.deletions.listen((_) => repository._followDeletions());
    return repository;
  }

  /// The id of each server that is gone, also one that went with its profile.
  Stream<String> get removals => _removals.stream;

  Future<AddedMcpServer?> serverById({required String id}) async {
    final row = await _dao.getServer(id: id);
    return row == null ? null : await _fromRow(row: row);
  }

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
    required AddedMcpAccess access,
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

  /// Stores a new server that is ready. Throws [AddedMcpRefusedException].
  Future<AddedMcpServer> add({
    required String profileId,
    required String name,
    required Uri address,
    required AddedMcpNewSignIn signIn,
    required AddedMcpAccess access,
  }) => _store(
    id: generateRandomHexId(secureRandom: _secureRandom, prefix: "mcp-", byteLength: 8),
    signIn: signIn,
    write: ({required id, required stored}) async {
      await checkStorable(id: null, profileId: profileId, name: name, signIn: signIn, access: access);
      final row = _withSignIn(
        row: AddedMcpServerDto(
          id: id,
          profileId: profileId,
          name: name,
          kind: AddedMcpServerKind.web,
          address: address.toString(),
          signInKind: AddedMcpSignInKind.none,
          keyHeader: null,
          keyId: null,
          allAgents: _isForAll(access: access),
          state: AddedMcpServerState.ready,
          createdAt: _clock.now().millisecondsSinceEpoch,
        ),
        signIn: stored ?? const AddedMcpNoSignIn(),
      );
      await _dao.insertServer(row: row);
      return row;
    },
    access: access,
  );

  /// Replaces what is stored of the server [id]. Without a new [signIn] it
  /// keeps the present one, which it can't when that is a key and [address]
  /// changed. With a new address or sign-in it is ready again. Throws
  /// [AddedMcpRefusedException].
  Future<AddedMcpServer> change({
    required String id,
    required String name,
    required Uri address,
    required AddedMcpNewSignIn? signIn,
    required AddedMcpAccess access,
  }) => _store(
    id: id,
    signIn: signIn,
    write: ({required id, required stored}) async {
      final current = await _dao.getServer(id: id);
      if (current == null) throw _refused(refusal: AddedMcpRefusal.unknownServer);
      await checkStorable(id: id, profileId: current.profileId, name: name, signIn: signIn, access: access);
      final addressChanged = current.address != address.toString();
      if (addressChanged && stored == null && current.keyId != null) {
        throw _refused(refusal: AddedMcpRefusal.keyNeeded);
      }
      final changed = current.copyWith(
        name: name,
        address: address.toString(),
        allAgents: _isForAll(access: access),
        state: addressChanged || stored != null ? AddedMcpServerState.ready : current.state,
      );
      final row = stored == null ? changed : _withSignIn(row: changed, signIn: stored);
      await _dao.updateServer(row: row);
      return row;
    },
    access: access,
  );

  /// Removes the server [id] and its key.
  Future<void> remove({required String id}) async {
    await _dao.deleteServer(id: id);
    await _followDeletions();
  }

  /// Records what a use of [server] showed. Does nothing when its address or
  /// key changed since.
  Future<void> setState({required AddedMcpServer server, required AddedMcpServerState state}) => _dao.updateState(
    id: server.id,
    address: server.address.toString(),
    keyId: switch (server.signIn) {
      AddedMcpKeySignIn(:final keyId) => keyId,
      AddedMcpNoSignIn() => null,
    },
    state: state,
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

  /// Keeps the key of [signIn], then runs [write] and stores [access] in one
  /// transaction, then deletes the key the server had before. When [write]
  /// throws, the new key goes and the old one stays.
  Future<AddedMcpServer> _store({
    required String id,
    required AddedMcpNewSignIn? signIn,
    required Future<AddedMcpServerDto> Function({required String id, required AddedMcpSignIn? stored}) write,
    required AddedMcpAccess access,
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
        final before = (await _dao.getServer(id: id))?.keyId;
        final row = await write(id: id, stored: stored);
        await _dao.replaceChosenAgents(
          serverId: id,
          agentIds: switch (access) {
            AddedMcpAllAgents() => const {},
            AddedMcpChosenAgents(:final agentIds) => agentIds,
          },
        );
        return (row: row, replacedKeyId: before == row.keyId ? null : before);
      });
    } on Object {
      if (stored case AddedMcpKeySignIn(:final keyId)) await _deleteKey(keyId: keyId);
      rethrow;
    }
    _keyIds[id] = written.row.keyId;
    if (written.replacedKeyId case final keyId?) await _deleteKey(keyId: keyId);
    return await _fromRow(row: written.row);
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

  Future<void> _followDeletions() => _pruning = _pruning.then((_) => _dropRemoved());

  /// Deletes the key of every server whose row is gone and announces it. Only
  /// servers known before the read can go, so one added meanwhile stays.
  Future<void> _dropRemoved() async {
    final known = _keyIds.keys.toSet();
    try {
      final stored = {for (final row in await _dao.listServers()) row.id};
      for (final id in known.difference(stored)) {
        final keyId = _keyIds.remove(id);
        _removals.add(id);
        if (keyId != null) await _deleteKey(keyId: keyId);
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not clean up after removed MCP servers", error, stackTrace);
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
    toolSettings: {for (final setting in await _dao.toolSettings(serverId: row.id)) setting.tool: setting.setting},
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );

  static AddedMcpServerDto _withSignIn({required AddedMcpServerDto row, required AddedMcpSignIn signIn}) =>
      switch (signIn) {
        AddedMcpNoSignIn() => row.copyWith(
          signInKind: AddedMcpSignInKind.none,
          keyHeader: const Value(null),
          keyId: const Value(null),
        ),
        AddedMcpKeySignIn(:final header, :final keyId) => row.copyWith(
          signInKind: AddedMcpSignInKind.keyHeader,
          keyHeader: Value(header),
          keyId: Value(keyId),
        ),
      };

  static bool _isForAll({required AddedMcpAccess access}) => switch (access) {
    AddedMcpAllAgents() => true,
    AddedMcpChosenAgents() => false,
  };

  static AddedMcpRefusedException _refused({required AddedMcpRefusal refusal}) =>
      AddedMcpRefusedException(refusal: refusal);
}
