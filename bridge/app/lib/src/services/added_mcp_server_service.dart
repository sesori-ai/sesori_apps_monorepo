import "dart:async";
import "dart:io" show HttpStatus;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../models/added_mcp_call.dart";
import "../repositories/added_mcp_connection_repository.dart";
import "../repositories/added_mcp_server_repository.dart";
import "../repositories/models/added_mcp_server.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "added_mcp_token_service.dart";
import "session_notice_service.dart";

/// What became of a sign-in in the browser to an added MCP server.
sealed class const AddedMcpSignInChange();

/// [server] no longer takes the user's sign-in.
final class const AddedMcpSignInEnded({required final AddedMcpServer server}) extends AddedMcpSignInChange;

/// The server that the To-do [todoId] is about works again.
final class const AddedMcpSignInWorksAgain({required final String todoId}) extends AddedMcpSignInChange;

/// The server that the To-do [todoId] is about was removed.
final class const AddedMcpSignInRemoved({required final String todoId}) extends AddedMcpSignInChange;

/// Adds, changes, removes and uses the MCP servers the user added in Sesori.
///
/// What can't be stored or found throws [AddedMcpRefusedException]; a server
/// that didn't answer as it should throws [AddedMcpException]. Neither, nor
/// the log, holds an address, a key or a server's text.
class AddedMcpServerService({
  required final AddedMcpServerRepository _servers,
  required final AddedMcpConnectionRepository _connections,
  required final AddedMcpTokenService _tokens,
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
}) {
  static const int maxNameLength = 60;
  static final RegExp _controlCharacter = RegExp(r"[\x00-\x1f\x7f]");
  static final RegExp _headerName = RegExp(r"^[!#$%&'*+.^_`|~0-9A-Za-z-]+$");
  static final RegExp _headerValue = RegExp(r"^[\x21-\x7e]([\x20-\x7e]*[\x21-\x7e])?$");

  static final RegExp _bearer = RegExp(r"^bearer(\s+|$)", caseSensitive: false);

  /// The headers the connection itself sets.
  static final RegExp _protocolHeader = RegExp(
    r"^(accept|connection|content-.*|expect|host|last-event-id|mcp-.*|transfer-encoding)$",
    caseSensitive: false,
  );

  /// What stops each running [add] or [change], with its attempt id and the
  /// To-do of the setup request it answers.
  final Map<Completer<Never>, ({String? attemptId, String? todoId})> _tries = {};

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires after a server was added, changed or removed, or its state or
  /// number of tools changed.
  Stream<void> get changes => _changes.stream;

  final StreamController<AddedMcpSignInChange> _signInChanges = StreamController<AddedMcpSignInChange>.broadcast();

  /// Fires when a sign-in in the browser ended, and when the To-do that asks
  /// for a new one is no longer needed.
  Stream<AddedMcpSignInChange> get signInChanges => _signInChanges.stream;

  /// The valid form of [name] and [address] for a new server in [profileId],
  /// without trying it. Throws [AddedMcpRefusedException] when a server like
  /// this could not be added whatever its key.
  Future<({String name, Uri address})> checkNew({
    required String profileId,
    required String name,
    required String address,
    required bool needsKey,
    required AddedMcpAccess access,
  }) async {
    final validName = _validName(name: name);
    final uri = checkAddress(address: address, needsKey: needsKey);
    await _servers.checkStorable(id: null, profileId: profileId, name: validName, signIn: null, access: access);
    return (name: validName, address: uri);
  }

  /// The valid form of [address], without trying it. Throws
  /// [AddedMcpRefusedException].
  Uri checkAddress({required String address, required bool needsKey}) {
    if (needsKey && !_servers.canKeepKeys) {
      throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.noSecretStore);
    }
    return _validAddress(address: address);
  }

  /// Tries the server and stores it only when that worked. [cancelAdd] with
  /// the same [attemptId], or [cancelSetup] of the [allowed] request, stops it,
  /// which throws [AddedMcpProblemKind.closed].
  /// Then tells the profile's orchestrator and each agent chosen by name.
  ///
  /// [allowed] is the setup request the user allowed, settled in one step with
  /// storing the server. Throws [AddedMcpSetupClosedException] when it is no
  /// longer open. The orchestrator then hears the request's outcome instead.
  Future<AddedMcpServer> add({
    required String? attemptId,
    required String profileId,
    required String name,
    required String address,
    required AddedMcpNewSignIn signIn,
    required AddedMcpAccess access,
    required String? purpose,
    required AddedMcpSetupAllowed? allowed,
  }) async {
    final cancelled = Completer<Never>()..future.ignore();
    _tries[cancelled] = (attemptId: attemptId, todoId: allowed?.todoId);
    final AddedMcpServer added;
    try {
      final validName = _validName(name: name);
      final uri = _validAddress(address: address);
      _checkSignIn(signIn: signIn);
      await _servers.checkStorable(id: null, profileId: profileId, name: validName, signIn: signIn, access: access);
      final tools = await Future.any([
        _connections.tryServer(
          address: uri,
          signInHeaders: _headersOf(signIn: signIn),
        ),
        cancelled.future,
      ]);
      added = await _servers.add(
        profileId: profileId,
        name: validName,
        address: uri,
        signIn: signIn,
        access: access,
        toolCount: tools.length,
        purpose: purpose,
        allowed: allowed,
      );
      // An allowed request is answered, so a stop comes too late for it.
      if (cancelled.isCompleted && allowed == null) {
        await _servers.remove(id: added.id);
        await cancelled.future;
      }
    } finally {
      _tries.remove(cancelled);
    }
    _notifyChanged();
    unawaited(_tellAdded(server: added, tellOrchestrator: allowed == null));
    return added;
  }

  /// Replaces the sign-in of the server [id], which the user signed in to at
  /// [address], once it worked. Fails when the server has another address by
  /// then. [cancelAdd] with the same [attemptId] stops it like an [add].
  Future<AddedMcpServer> replaceSignIn({
    required String attemptId,
    required String id,
    required Uri address,
    required AddedMcpNewBrowserSignIn signIn,
  }) async {
    final cancelled = Completer<Never>()..future.ignore();
    _tries[cancelled] = (attemptId: attemptId, todoId: null);
    final AddedMcpServer current;
    final AddedMcpServer changed;
    try {
      final AddedMcpServer(:profileId, :name) = await _serverById(id: id);
      await _servers.checkStorable(id: id, profileId: profileId, name: name, signIn: signIn, access: null);
      final tools = await Future.any([
        _connections.tryServer(
          address: address,
          signInHeaders: _headersOf(signIn: signIn),
        ),
        cancelled.future,
      ]);
      current = await _serverById(id: id);
      changed = await _servers.change(
        id: id,
        name: null,
        address: address,
        signIn: signIn,
        access: null,
        toolCount: tools.length,
        allowed: null,
        check: ({required before}) {
          if (cancelled.isCompleted) throw _stopped;
          if (before.address != address) {
            throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.unknownServer);
          }
        },
      );
    } finally {
      _tries.remove(cancelled);
    }
    await _connections.close(serverId: id);
    _todoNotNeeded(
      server: current,
      change: (todoId) => AddedMcpSignInWorksAgain(todoId: todoId),
    );
    _notifyChanged();
    return changed;
  }

  /// Stops the add or change [attemptId], so nothing of it stays stored. Does
  /// nothing when it has ended.
  void cancelAdd({required String attemptId}) => _cancel(
    tries: [
      for (final MapEntry(:key, :value) in _tries.entries)
        if (value.attemptId == attemptId) key,
    ],
  );

  /// Stops every try of the setup request [todoId], from whichever device.
  void cancelSetup({required String todoId}) => _cancel(
    tries: [
      for (final MapEntry(:key, :value) in _tries.entries)
        if (value.todoId == todoId) key,
    ],
  );

  void _cancel({required List<Completer<Never>> tries}) {
    for (final stop in tries) {
      _tries.remove(stop);
      stop.completeError(_stopped);
    }
  }

  static const AddedMcpException _stopped = AddedMcpException(
    problem: AddedMcpConnectionProblem(kind: AddedMcpProblemKind.closed),
    callSent: false,
    cause: null,
  );

  /// Changes the server [id]. A null [name], [signIn] or [access] keeps the
  /// present one, and [allowed] is as for [add]. A key or token is never sent to
  /// a changed address, so a new one is needed then. A new address or sign-in is
  /// tried first and stored only when that worked; [cancelAdd] with a non-null
  /// [attemptId] stops that try as for [add].
  Future<AddedMcpServer> change({
    required String? attemptId,
    required String id,
    required String? name,
    required String address,
    required AddedMcpNewSignIn? signIn,
    required AddedMcpAccess? access,
    required AddedMcpSetupAllowed? allowed,
  }) async {
    final cancelled = Completer<Never>()..future.ignore();
    _tries[cancelled] = (attemptId: attemptId, todoId: allowed?.todoId);
    final AddedMcpServer current;
    final String? validName;
    final Uri uri;
    int? toolCount;
    try {
      validName = name == null ? null : _validName(name: name);
      uri = _validAddress(address: address);
      if (signIn != null) _checkSignIn(signIn: signIn);
      current = await _serverById(id: id);
      await _servers.checkStorable(
        id: id,
        profileId: current.profileId,
        name: validName ?? current.name,
        signIn: signIn,
        access: access,
      );
      if (signIn != null || uri != current.address) {
        final headers = switch ((signIn, current.signIn)) {
          (final signIn?, _) => _headersOf(signIn: signIn),
          (null, AddedMcpNoSignIn()) => const <String, String>{},
          (null, AddedMcpKeySignIn() || AddedMcpBrowserSignIn()) => throw const AddedMcpRefusedException(
            refusal: AddedMcpRefusal.keyNeeded,
          ),
        };
        final tools = await Future.any([
          _connections.tryServer(address: uri, signInHeaders: headers),
          cancelled.future,
        ]);
        toolCount = tools.length;
      }
    } finally {
      _tries.remove(cancelled);
    }
    final changed = await _servers.change(
      id: id,
      name: validName,
      address: uri,
      signIn: signIn,
      access: access,
      toolCount: toolCount,
      allowed: allowed,
      check: null,
    );
    if (signIn != null || uri != current.address) {
      await _connections.close(serverId: id);
      _todoNotNeeded(
        server: current,
        change: (todoId) => AddedMcpSignInWorksAgain(todoId: todoId),
      );
    }
    _notifyChanged();
    return changed;
  }

  /// Gives the server [id] to the agents [giveTo] and takes it from
  /// [takeFrom], or gives it to all with [toAll]. A non-null [purpose] replaces
  /// what it is for. Tells each agent of [giveTo] that couldn't use it before.
  Future<AddedMcpServer> setUse({
    required String id,
    required bool toAll,
    required Set<String> giveTo,
    required Set<String> takeFrom,
    required String? purpose,
  }) async {
    // One transaction, so that calls at once don't undo each other.
    final (before, after) = await _agents.transaction(
      action: () async {
        final before = await _serverById(id: id);
        final present = switch (before.access) {
          AddedMcpAllAgents() when toAll || takeFrom.isEmpty => null,
          AddedMcpAllAgents() => {
            for (final member in await _agents.membersOfProfile(profileId: before.profileId)) member.id,
          },
          AddedMcpChosenAgents(:final agentIds) => toAll ? null : agentIds,
        };
        final after = await _servers.setUse(
          server: before,
          access: present == null
              ? const AddedMcpAllAgents()
              : AddedMcpChosenAgents(agentIds: present.union(giveTo).difference(takeFrom)),
          purpose: purpose ?? before.purpose,
        );
        return (before, after);
      },
    );
    _notifyChanged();
    unawaited(
      _tellUsable(
        server: after,
        isTold: (member) => switch (member.role) {
          // It is the one that gives.
          SesoriAgentRole.orchestrator => false,
          SesoriAgentRole.agent => giveTo.contains(member.id) && !before.access.allows(agentId: member.id),
        },
      ),
    );
    return after;
  }

  /// Removes the server [id] with its sign-in and connection. Does nothing when
  /// it is gone already.
  Future<void> remove({required String id}) async {
    final removed = await _servers.remove(id: id);
    if (removed != null) {
      _todoNotNeeded(
        server: removed,
        change: (todoId) => AddedMcpSignInRemoved(todoId: todoId),
      );
    }
    _notifyChanged();
    await _connections.close(serverId: id);
  }

  /// Throws [AddedMcpRefusedException] when a server like this could not be
  /// added once the user signed in to it. Otherwise returns the valid form of
  /// its address.
  Future<Uri> checkBrowserSignIn({required String profileId, required String name, required String address}) async {
    final uri = _validAddress(address: address);
    _checkKeepsSignIns();
    await _servers.checkStorable(
      id: null,
      profileId: profileId,
      name: _validName(name: name),
      signIn: null,
      access: const AddedMcpAllAgents(),
    );
    return uri;
  }

  /// The address the user can sign in to the server [id] at. Throws
  /// [AddedMcpRefusedException].
  Future<Uri> addressToSignIn({required String id}) async {
    _checkKeepsSignIns();
    return (await _serverById(id: id)).address;
  }

  void _checkKeepsSignIns() {
    if (!_servers.canKeepKeys) throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.noSecretStore);
  }

  /// The servers of the profile [profileId], for whichever of its agents.
  Future<List<AddedMcpServer>> serversOf({required String profileId}) => _servers.serversOf(profileId: profileId);

  /// Every tool the server [id] offers, whatever its setting.
  Future<List<AddedMcpTool>> listTools({required String id}) => _use(
    id: id,
    work: ({required server, required headers}) async {
      final tools = await _connections.listTools(server: server, signInHeaders: headers);
      if (server.toolCount != tools.length) {
        await _servers.setToolCount(server: server, toolCount: tools.length);
        _notifyChanged();
      }
      return tools;
    },
  );

  /// Calls [tool] on the server [id], once. The caller checks first whether
  /// the agent may use the server and what the tool's setting is.
  Future<AddedMcpCallOutcome> callTool({
    required String id,
    required String tool,
    required Map<String, dynamic> arguments,
  }) => _use(
    id: id,
    work: ({required server, required headers}) =>
        _connections.callTool(server: server, signInHeaders: headers, tool: tool, arguments: arguments),
  );

  /// Records the To-do [todoId] that asks for a new sign-in to [server].
  /// Returns whether that is still needed.
  Future<bool> setSignInTodo({required AddedMcpServer server, required String todoId}) =>
      _servers.setSignInTodo(server: server, todoId: todoId);

  /// Closes every connection. Later uses fail.
  Future<void> dispose() async {
    _cancel(tries: _tries.keys.toList());
    await _connections.dispose();
    await _changes.close();
    await _signInChanges.close();
  }

  Future<T> _use<T>({
    required String id,
    required Future<T> Function({required AddedMcpServer server, required Map<String, String> headers}) work,
  }) async {
    var server = await _serverById(id: id);
    Future<T> attempt() async => await work(
      server: server,
      headers: await _servers.signInHeaders(server: server),
    );
    try {
      server = await _tokens.current(server: server);
      T result;
      try {
        result = await attempt();
      } on AddedMcpException catch (error) {
        // Refused before anything ran, so the use may start over.
        if (error.problem case AddedMcpHttpStatusProblem(status: HttpStatus.unauthorized)) {
          server = await _tokens.renewed(server: server) ?? (throw error);
          result = await attempt();
        } else {
          rethrow;
        }
      }
      await _setState(server: server, state: AddedMcpServerState.ready);
      return result;
    } on AddedMcpRefusedException catch (error) {
      if (error.refusal == AddedMcpRefusal.keyMissing) {
        await _setState(server: server, state: AddedMcpServerState.signInNeeded);
      }
      rethrow;
    } on AddedMcpException catch (error) {
      Log.w("Using the added MCP server $id failed: ${error.problem}");
      if (isSignInRefused(error: error, hasSignIn: server.hasSignIn)) {
        await _setState(server: server, state: AddedMcpServerState.signInNeeded);
      }
      rethrow;
    }
  }

  /// Agents of a server for all aren't woken: they read it in their brief.
  Future<void> _tellAdded({required AddedMcpServer server, required bool tellOrchestrator}) => _tellUsable(
    server: server,
    isTold: (member) => switch ((member.role, server.access)) {
      (SesoriAgentRole.orchestrator, _) => tellOrchestrator,
      (SesoriAgentRole.agent, AddedMcpAllAgents()) => false,
      (SesoriAgentRole.agent, AddedMcpChosenAgents(:final agentIds)) => agentIds.contains(member.id),
    },
  );

  Future<void> _tellUsable({
    required AddedMcpServer server,
    required bool Function(SesoriAgent member) isTold,
  }) async {
    try {
      final members = await _agents.membersOfProfile(profileId: server.profileId);
      await Future.wait([
        for (final member in members)
          if (isTold(member))
            _notices.deliver(
              sessionId: member.sessionId,
              timing: SessionNoticeTiming.derived,
              build: () => _addedNotice(serverId: server.id, member: member, members: members),
              onSent: null,
            ),
      ]);
    } on Object catch (error, stackTrace) {
      Log.w("Telling the agents about the added MCP server ${server.id} failed", error, stackTrace);
    }
  }

  /// Null when the server was removed, or taken from the agent [member],
  /// before the notice went out.
  Future<SessionNotice?> _addedNotice({
    required String serverId,
    required SesoriAgent member,
    required List<SesoriAgent> members,
  }) async {
    final server = await _servers.serverById(id: serverId);
    if (server == null) return null;
    final AddedMcpServer(:name, :access) = server;
    final mayUse = access.allows(agentId: member.id);
    final isOrchestrator = member.role == SesoriAgentRole.orchestrator;
    if (!mayUse && !isOrchestrator) return null;
    final others = [
      for (final other in members)
        if (other.id != member.id && access.allows(agentId: other.id)) other.name,
    ];
    return SessionNotice(
      summary: "The user added the service “$name”.",
      guidance: [
        "The user added the service “$name” (an MCP server) in Sesori.",
        if (mayUse)
          "You may use it: list_added_tools shows its tools, call_added_tool uses one."
        else
          "You can't use it yourself.",
        if (isOrchestrator)
          switch (access) {
            AddedMcpAllAgents() =>
              "So may all your agents. They read it in their brief, so tell only one whose open work needs it.",
            AddedMcpChosenAgents() when others.isEmpty => "No agent of yours was chosen for it.",
            AddedMcpChosenAgents() => "The agents chosen for it, who were told too: ${others.join(", ")}.",
          },
        "Nothing to do now, unless it helps with work that is open.",
      ].join(" "),
      reference: null,
      detail: null,
    );
  }

  /// Whether [error] says that the server needs another sign-in. A 403 says so
  /// only to a sign-in, and not to a tool call: the sign-in may just have no
  /// right for that one.
  static bool isSignInRefused({required AddedMcpException error, required bool hasSignIn}) => switch (error.problem) {
    AddedMcpHttpStatusProblem(status: HttpStatus.unauthorized) => true,
    AddedMcpHttpStatusProblem(status: HttpStatus.forbidden) => hasSignIn && !error.callSent,
    AddedMcpHttpStatusProblem() || AddedMcpConnectionProblem() => false,
  };

  Future<void> _setState({required AddedMcpServer server, required AddedMcpServerState state}) async {
    if (server.state == state) return;
    final before = await _servers.setState(server: server, state: state);
    if (before == null) return;
    switch (state) {
      case AddedMcpServerState.signInNeeded:
        if (server.signIn is AddedMcpBrowserSignIn) _addSignInChange(change: AddedMcpSignInEnded(server: server));
      case AddedMcpServerState.ready:
        _todoNotNeeded(
          server: before,
          change: (todoId) => AddedMcpSignInWorksAgain(todoId: todoId),
        );
    }
    _notifyChanged();
  }

  void _todoNotNeeded({
    required AddedMcpServer server,
    required AddedMcpSignInChange Function(String todoId) change,
  }) {
    if (server.signIn case AddedMcpBrowserSignIn(:final todoId?)) _addSignInChange(change: change(todoId));
  }

  void _addSignInChange({required AddedMcpSignInChange change}) {
    if (!_signInChanges.isClosed) _signInChanges.add(change);
  }

  /// A use may still end after [dispose].
  void _notifyChanged() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<AddedMcpServer> _serverById({required String id}) async =>
      await _servers.serverById(id: id) ??
      (throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.unknownServer));

  static String _validName({required String name}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > maxNameLength || trimmed.contains(_controlCharacter)) {
      throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.invalidName);
    }
    return trimmed;
  }

  static Uri _validAddress({required String address}) {
    final uri = Uri.tryParse(address.trim());
    final isAllowed =
        uri != null &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasFragment &&
        (uri.isScheme("https") || (uri.isScheme("http") && AddedMcpConnectionRepository.isOnThisComputer(uri: uri)));
    if (!isAllowed) throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.invalidAddress);
    return uri;
  }

  /// The sign-in that sends the key the user [typed] as a bearer token, also
  /// when it was pasted with `Bearer` in front.
  static AddedMcpNewSignIn bearerSignIn({required String typed}) =>
      AddedMcpNewKeySignIn(header: "Authorization", key: "Bearer ${typed.trim().replaceFirst(_bearer, "")}");

  static void _checkSignIn({required AddedMcpNewSignIn signIn}) {
    switch (signIn) {
      // Checked as they came from the sign-in server.
      case AddedMcpNewNoSignIn() || AddedMcpNewBrowserSignIn():
        return;
      case AddedMcpNewKeySignIn(:final header, :final key):
        if (!_headerName.hasMatch(header) || _protocolHeader.hasMatch(header) || !_headerValue.hasMatch(key)) {
          throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.invalidKey);
        }
    }
  }

  static Map<String, String> _headersOf({required AddedMcpNewSignIn signIn}) => switch (signIn) {
    AddedMcpNewNoSignIn() => const {},
    AddedMcpNewKeySignIn(:final header, :final key) => {header: key},
    AddedMcpNewBrowserSignIn(:final tokens) => AddedMcpServerRepository.bearerHeaders(token: tokens.access),
  };
}
