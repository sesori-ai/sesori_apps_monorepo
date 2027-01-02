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
import "models/added_mcp_browser_sign_in.dart";
import "models/added_mcp_server.dart";
import "random_hex_id.dart";

/// The MCP servers added in Sesori: their keys and tokens in an area of their
/// own in the operating system's secret store, the rest in the database.
///
/// Each key and token is a value of its own there, stored under a new id before
/// a row names it, and deleted after no row does, so an interrupted change
/// leaves at most a value no row names; [load] deletes those.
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
        await _dropUnnamedSecrets(storage: storage, named: await dao.secretIds());
      case OsSecretStorageUnavailable(:final reason):
        available = false;
        Log.i("The keys of added MCP servers are unavailable on this start: $reason");
    }
    return AddedMcpServerRepository._(storage: storage, dao: dao, todos: todos, clock: clock, keysAvailable: available);
  }

  /// Whether this computer can keep a server's key or sign-in.
  bool get canKeepKeys => _keysAvailable;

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
    required AddedMcpAccess? access,
  }) async {
    final named = await _dao.getByName(profileId: profileId, name: name);
    if (named != null && named.id != id) throw _refused(refusal: AddedMcpRefusal.nameTaken);
    if (access case AddedMcpChosenAgents(:final agentIds)) {
      final onRoster = await _dao.rosterAgentIds(profileId: profileId, agentIds: agentIds);
      if (!onRoster.containsAll(agentIds)) throw _refused(refusal: AddedMcpRefusal.unknownAgent);
    }
    switch (signIn) {
      case AddedMcpNewKeySignIn(:final key):
        _checkKeepable(values: [key], tooLong: AddedMcpRefusal.keyTooLong);
      case AddedMcpNewBrowserSignIn(:final clientSecret, :final tokens):
        _checkKeepable(
          values: [?clientSecret, tokens.access, ?tokens.renewal],
          tooLong: AddedMcpRefusal.signInTooLong,
        );
      case AddedMcpNewNoSignIn() || null:
        break;
    }
  }

  void _checkKeepable({required List<String> values, required AddedMcpRefusal tooLong}) {
    if (!_keysAvailable) throw _refused(refusal: AddedMcpRefusal.noSecretStore);
    if (_storage.maxValueBytes case final maxBytes? when values.any((value) => utf8.encode(value).length > maxBytes)) {
      throw _refused(refusal: tooLong);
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
  }) async => (await _store(
    id: generateRandomHexId(secureRandom: _secureRandom, prefix: "mcp-", byteLength: 8),
    signIn: signIn,
    check: null,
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
  )).after;

  /// Replaces what is stored of the server [id]. A null [name] or [access]
  /// keeps the present one, and [allowed] is as for [add]. Without a new
  /// [signIn] it keeps that too, which it can't when the server has one and
  /// [address] changed. Returns the server as it was and as it is. With a new
  /// address or sign-in it is ready again. A null
  /// [toolCount], for a server that wasn't asked anew, keeps the present one.
  /// Throws [AddedMcpRefusedException]. [check] sees the server as it was, last
  /// of all, and changes nothing when it throws.
  Future<({AddedMcpServer? before, AddedMcpServer after})> change({
    required String id,
    required String? name,
    required Uri address,
    required AddedMcpNewSignIn? signIn,
    required AddedMcpAccess? access,
    required int? toolCount,
    required AddedMcpSetupAllowed? allowed,
    required void Function({required AddedMcpServer before})? check,
  }) => _store(
    id: id,
    signIn: signIn,
    check: check,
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
      if (addressChanged && stored == null && current.signInKind != AddedMcpSignInKind.none) {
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

  /// Removes the server [id] with its key or tokens. Returns what it was, or
  /// null when it was gone already.
  Future<AddedMcpServer?> remove({required String id}) async {
    final removed = await _dao.transaction(() async {
      final server = await serverById(id: id);
      await _dao.deleteServer(id: id);
      return server;
    });
    if (removed != null) await _deleteSecrets(ids: removed.signIn.secretIds);
    return removed;
  }

  /// Records what a use of [server] showed, unless its address or sign-in
  /// changed since. Returns the server as it was before, or null when this
  /// changed nothing. One that is ready no longer names a To-do.
  Future<AddedMcpServer?> setState({required AddedMcpServer server, required AddedMcpServerState state}) =>
      _whileUnchanged<AddedMcpServer?>(
        server: server,
        write: (current) async {
          if (current.state == state) return null;
          // The use had tokens that were renewed since, so it says nothing
          // about those.
          final isRenewed = !current.signIn.secretIds.containsAll(server.signIn.secretIds);
          if (state == AddedMcpServerState.signInNeeded && isRenewed) return null;
          await _dao.updateState(id: server.id, state: state);
          if (state == AddedMcpServerState.ready) await _dao.updateSignInTodo(serverId: server.id, todoId: null);
          return current;
        },
      );

  /// Records the To-do [todoId] that asks for a new sign-in to [server].
  /// Returns whether that is still needed.
  Future<bool> setSignInTodo({required AddedMcpServer server, required String todoId}) async {
    final isNeeded = await _whileUnchanged(
      server: server,
      write: (current) async {
        final hasTodo = switch (current.signIn) {
          AddedMcpBrowserSignIn(:final todoId) => todoId != null,
          AddedMcpNoSignIn() || AddedMcpKeySignIn() => false,
        };
        if (hasTodo || current.state != AddedMcpServerState.signInNeeded) return false;
        await _dao.updateSignInTodo(serverId: server.id, todoId: todoId);
        return true;
      },
    );
    return isNeeded ?? false;
  }

  /// Records how many tools [server] offered. Does nothing when its address or
  /// sign-in changed since.
  Future<void> setToolCount({required AddedMcpServer server, required int toolCount}) => _whileUnchanged(
    server: server,
    write: (_) => _dao.updateToolCount(id: server.id, toolCount: toolCount),
  );

  /// Null, without running [write], when its address or sign-in changed.
  Future<T?> _whileUnchanged<T>({
    required AddedMcpServer server,
    required Future<T> Function(AddedMcpServer current) write,
  }) => _dao.transaction(() async {
    final current = await serverById(id: server.id);
    if (current == null || current.address != server.address || current.signIn.id != server.signIn.id) return null;
    return await write(current);
  });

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
  Future<Map<String, String>> signInHeaders({required AddedMcpServer server}) async => switch (server.signIn) {
    AddedMcpNoSignIn() => const {},
    AddedMcpKeySignIn(:final header, :final keyId) => {header: await _readSecret(server: server, id: keyId)},
    AddedMcpBrowserSignIn(:final accessTokenId) => bearerHeaders(
      token: await _readSecret(server: server, id: accessTokenId),
    ),
  };

  /// What renewing the sign-in [signIn] to [server] needs. Throws like
  /// [signInHeaders].
  Future<({String renewalToken, String? clientSecret})> renewalSecrets({
    required AddedMcpServer server,
    required AddedMcpBrowserSignIn signIn,
  }) async {
    final AddedMcpBrowserSignIn(:renewalTokenId, :clientSecretId) = signIn;
    if (renewalTokenId == null) throw _refused(refusal: AddedMcpRefusal.keyMissing);
    return (
      renewalToken: await _readSecret(server: server, id: renewalTokenId),
      clientSecret: clientSecretId == null ? null : await _readSecret(server: server, id: clientSecretId),
    );
  }

  /// Keeps the renewed [tokens] of [signIn] to [server], then deletes those
  /// they replace. Without a new renewal token the old one stays. Returns the
  /// server as it is then, which keeps another sign-in the user made since.
  Future<AddedMcpServer> storeRenewed({
    required AddedMcpServer server,
    required AddedMcpBrowserSignIn signIn,
    required AddedMcpTokens tokens,
  }) async {
    final AddedMcpTokens(:access, :renewal, :expiresAt) = tokens;
    final ids = await _writeSecrets(values: [access, ?renewal]);
    var unused = ids.toSet();
    try {
      await _whileUnchanged(
        server: server,
        write: (_) => _dao.updateTokens(
          serverId: server.id,
          accessTokenId: ids.first,
          renewalTokenId: renewal == null ? signIn.renewalTokenId : ids.last,
          expiresAt: expiresAt?.millisecondsSinceEpoch,
        ),
      );
      final stored = await serverById(id: server.id);
      if (stored == null) throw _refused(refusal: AddedMcpRefusal.unknownServer);
      unused = {...ids, ...signIn.secretIds}.difference(stored.signIn.secretIds);
      return stored;
    } finally {
      await _deleteSecrets(ids: unused);
    }
  }

  static Map<String, String> bearerHeaders({required String token}) => {"Authorization": "Bearer $token"};

  Future<String> _readSecret({required AddedMcpServer server, required String id}) async {
    if (!_keysAvailable) throw _refused(refusal: AddedMcpRefusal.noSecretStore);
    final Uint8List? value;
    try {
      value = await _storage.read(id: id);
    } on SecretFileDamagedException catch (error, stackTrace) {
      Log.e("The sign-in of added MCP server ${server.id} is damaged", error, stackTrace);
      throw _refused(refusal: AddedMcpRefusal.keyMissing);
    } on OsSecretStorageException catch (error, stackTrace) {
      Log.w("The sign-in of added MCP server ${server.id} could not be read", error, stackTrace);
      throw _refused(refusal: AddedMcpRefusal.noSecretStore);
    }
    return value == null ? throw _refused(refusal: AddedMcpRefusal.keyMissing) : utf8.decode(value);
  }

  /// Keeps the key or tokens of [signIn], then settles the request [allowed],
  /// runs [write] and stores a non-null [access] in one transaction, then
  /// deletes what the server's sign-in kept before. When one of them throws, the
  /// new ones go and the old ones stay.
  Future<({AddedMcpServer? before, AddedMcpServer after})> _store({
    required String id,
    required AddedMcpNewSignIn? signIn,
    required void Function({required AddedMcpServer before})? check,
    required Future<AddedMcpServerDto> Function({required String id, required AddedMcpSignIn? stored}) write,
    required AddedMcpAccess? access,
    required AddedMcpSetupAllowed? allowed,
  }) async {
    final stored = signIn == null ? null : await _keepSignIn(signIn: signIn);
    final ({AddedMcpServer? before, AddedMcpServer after}) written;
    try {
      written = await _dao.transaction(() async {
        if (allowed != null) await _settleAllowed(allowed: allowed);
        final before = await serverById(id: id);
        final row = await write(id: id, stored: stored);
        if (stored != null) {
          await _dao.replaceSignIn(
            serverId: id,
            row: _signInRow(serverId: id, signIn: stored),
          );
        }
        if (access != null) {
          await _dao.replaceChosenAgents(
            serverId: id,
            agentIds: _chosenAgentIds(access: access),
          );
        }
        final after = await _fromRow(row: row);
        if (before != null) check?.call(before: before);
        return (before: before, after: after);
      });
    } on Object {
      if (stored != null) await _deleteSecrets(ids: stored.secretIds);
      rethrow;
    }
    final (:before, :after) = written;
    if (before != null) await _deleteSecrets(ids: before.signIn.secretIds.difference(after.signIn.secretIds));
    return written;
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

  Future<AddedMcpSignIn> _keepSignIn({required AddedMcpNewSignIn signIn}) async {
    switch (signIn) {
      case AddedMcpNewNoSignIn():
        return const AddedMcpNoSignIn();
      case AddedMcpNewKeySignIn(:final header, :final key):
        final [keyId] = await _writeSecrets(values: [key]);
        return AddedMcpKeySignIn(header: header, keyId: keyId);
      case AddedMcpNewBrowserSignIn(:final registration, :final clientSecret, :final tokens):
        final AddedMcpTokens(:access, :renewal, :expiresAt) = tokens;
        final ids = await _writeSecrets(values: [access, ?renewal, ?clientSecret]);
        return AddedMcpBrowserSignIn(
          id: generateRandomHexId(secureRandom: _secureRandom, prefix: "sign-in-", byteLength: 8),
          registration: registration,
          accessTokenId: ids.first,
          renewalTokenId: renewal == null ? null : ids[1],
          clientSecretId: clientSecret == null ? null : ids.last,
          expiresAt: expiresAt,
          todoId: null,
        );
    }
  }

  /// Keeps each of [values] under a new id, in their order, or none of them.
  Future<List<String>> _writeSecrets({required List<String> values}) async {
    if (!_keysAvailable) throw _refused(refusal: AddedMcpRefusal.noSecretStore);
    final ids = <String>[];
    try {
      for (final value in values) {
        final id = generateRandomHexId(secureRandom: _secureRandom, prefix: "key-", byteLength: 16);
        await _storage.write(id: id, value: Uint8List.fromList(utf8.encode(value)));
        ids.add(id);
      }
    } on OsSecretStorageException catch (error, stackTrace) {
      Log.w("The secret store refused the sign-in of an added MCP server", error, stackTrace);
      await _deleteSecrets(ids: ids.toSet());
      throw _refused(refusal: AddedMcpRefusal.noSecretStore);
    }
    return ids;
  }

  /// A failure is not reported: no row names them, so [load] deletes them.
  Future<void> _deleteSecrets({required Set<String> ids}) async {
    if (!_keysAvailable) return;
    for (final id in ids) {
      try {
        await _storage.delete(id: id);
      } on OsSecretStorageException catch (error, stackTrace) {
        Log.w("The key $id of an added MCP server stays until the next start's cleanup", error, stackTrace);
      }
    }
  }

  static Future<void> _dropUnnamedSecrets({required OsSecretStorageApi storage, required Set<String> named}) async {
    try {
      for (final id in (await storage.ids()).difference(named)) {
        Log.w("Deleting the key $id, which no added MCP server names");
        await storage.delete(id: id);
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
    signIn: await _signInOf(row: row),
    access: row.allAgents
        ? const AddedMcpAllAgents()
        : AddedMcpChosenAgents(agentIds: (await _dao.chosenAgentIds(serverId: row.id)).toSet()),
    state: row.state,
    toolCount: row.toolCount,
    purpose: row.purpose,
    toolSettings: {for (final setting in await _dao.toolSettings(serverId: row.id)) setting.tool: setting.setting},
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );

  Future<AddedMcpSignIn> _signInOf({required AddedMcpServerDto row}) async {
    switch (row.signInKind) {
      case AddedMcpSignInKind.none:
        return const AddedMcpNoSignIn();
      case AddedMcpSignInKind.keyHeader:
        // The table holds both exactly for a key.
        return switch ((row.keyHeader, row.keyId)) {
          (final header?, final keyId?) => AddedMcpKeySignIn(header: header, keyId: keyId),
          _ => throw StateError("The added MCP server ${row.id} has no key"),
        };
      case AddedMcpSignInKind.browser:
        final signIn =
            await _dao.getSignIn(serverId: row.id) ??
            (throw StateError("The added MCP server ${row.id} has no sign-in"));
        return AddedMcpBrowserSignIn(
          id: signIn.id,
          registration: AddedMcpRegistration(
            tokenAddress: Uri.parse(signIn.tokenAddress),
            clientId: signIn.clientId,
            authMethod: signIn.authMethod,
            resource: signIn.resource,
          ),
          clientSecretId: signIn.clientSecretId,
          accessTokenId: signIn.accessTokenId,
          renewalTokenId: signIn.renewalTokenId,
          expiresAt: switch (signIn.expiresAt) {
            final expiresAt? => DateTime.fromMillisecondsSinceEpoch(expiresAt, isUtc: true),
            null => null,
          },
          todoId: signIn.todoId,
        );
    }
  }

  /// Null for a sign-in that the server's own row holds.
  static AddedMcpSignInDto? _signInRow({required String serverId, required AddedMcpSignIn signIn}) => switch (signIn) {
    AddedMcpNoSignIn() || AddedMcpKeySignIn() => null,
    AddedMcpBrowserSignIn(:final registration) => AddedMcpSignInDto(
      serverId: serverId,
      id: signIn.id,
      tokenAddress: "${registration.tokenAddress}",
      clientId: registration.clientId,
      authMethod: registration.authMethod,
      resource: registration.resource,
      clientSecretId: signIn.clientSecretId,
      accessTokenId: signIn.accessTokenId,
      renewalTokenId: signIn.renewalTokenId,
      expiresAt: signIn.expiresAt?.millisecondsSinceEpoch,
      todoId: signIn.todoId,
    ),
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
    AddedMcpBrowserSignIn() => (kind: AddedMcpSignInKind.browser, keyHeader: null, keyId: null),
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
