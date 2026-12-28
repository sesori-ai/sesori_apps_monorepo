import "dart:async";
import "dart:io" show HttpStatus;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../models/added_mcp_call.dart";
import "../repositories/added_mcp_connection_repository.dart";
import "../repositories/added_mcp_server_repository.dart";
import "../repositories/models/added_mcp_server.dart";

/// Adds, changes, removes and uses the MCP servers the user added in Sesori.
///
/// What can't be stored or found throws [AddedMcpRefusedException]; a server
/// that didn't answer as it should throws [AddedMcpException]. Neither, nor
/// the log, holds an address, a key or a server's text.
class AddedMcpServerService({
  required final AddedMcpServerRepository _servers,
  required final AddedMcpConnectionRepository _connections,
}) {
  static const int _maxNameLength = 60;
  static final RegExp _controlCharacter = RegExp(r"[\x00-\x1f\x7f]");
  static final RegExp _headerName = RegExp(r"^[!#$%&'*+.^_`|~0-9A-Za-z-]+$");
  static final RegExp _headerValue = RegExp(r"^[\x21-\x7e]([\x20-\x7e]*[\x21-\x7e])?$");

  static final RegExp _bearer = RegExp(r"^bearer(\s+|$)", caseSensitive: false);

  /// The headers the connection itself sets.
  static final RegExp _protocolHeader = RegExp(
    r"^(accept|connection|content-.*|expect|host|last-event-id|mcp-.*|transfer-encoding)$",
    caseSensitive: false,
  );

  /// What stops each try that has not stored its server yet, by attempt.
  final Map<String, Completer<Never>> _adds = {};

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires after a server was added, changed or removed, or its state or
  /// number of tools changed.
  Stream<void> get changes => _changes.stream;

  /// The servers of [profileId], oldest first.
  Future<List<AddedMcpServer>> serversOf({required String profileId}) => _servers.serversOf(profileId: profileId);

  /// Tries the server and stores it only when that worked. [cancelAdd] with
  /// the same [attemptId] stops it, which throws [AddedMcpProblemKind.closed].
  Future<AddedMcpServer> add({
    required String attemptId,
    required String profileId,
    required String name,
    required String address,
    required AddedMcpNewSignIn signIn,
    required AddedMcpAccess access,
  }) async {
    final cancelled = _adds[attemptId] = Completer<Never>()..future.ignore();
    final String validName;
    final Uri uri;
    final List<AddedMcpTool> tools;
    try {
      validName = _validName(name: name);
      uri = _validAddress(address: address);
      _checkSignIn(signIn: signIn);
      await _servers.checkStorable(id: null, profileId: profileId, name: validName, signIn: signIn, access: access);
      tools = await Future.any([
        _connections.tryServer(
          address: uri,
          signInHeaders: _headersOf(signIn: signIn),
        ),
        cancelled.future,
      ]);
    } finally {
      _adds.remove(attemptId);
    }
    final added = await _servers.add(
      profileId: profileId,
      name: validName,
      address: uri,
      signIn: signIn,
      access: access,
      toolCount: tools.length,
    );
    _notifyChanged();
    return added;
  }

  /// Stops the try [attemptId], so it stores nothing. Does nothing when it has
  /// ended.
  void cancelAdd({required String attemptId}) => _adds
      .remove(attemptId)
      ?.completeError(
        const AddedMcpException(
          problem: AddedMcpConnectionProblem(kind: AddedMcpProblemKind.closed),
          callMayHaveRun: false,
        ),
      );

  /// Changes the server [id]. A null [signIn] keeps the present one. A key is
  /// never sent to a changed address, so a new one is needed then. A new
  /// address or sign-in is tried first and stored only when that worked.
  Future<AddedMcpServer> change({
    required String id,
    required String name,
    required String address,
    required AddedMcpNewSignIn? signIn,
    required AddedMcpAccess access,
  }) async {
    final validName = _validName(name: name);
    final uri = _validAddress(address: address);
    if (signIn != null) _checkSignIn(signIn: signIn);
    final current = await _serverById(id: id);
    await _servers.checkStorable(
      id: id,
      profileId: current.profileId,
      name: validName,
      signIn: signIn,
      access: access,
    );
    int? toolCount;
    if (signIn != null || uri != current.address) {
      final headers = switch ((signIn, current.signIn)) {
        (final signIn?, _) => _headersOf(signIn: signIn),
        (null, AddedMcpNoSignIn()) => const <String, String>{},
        (null, AddedMcpKeySignIn()) => throw const AddedMcpRefusedException(refusal: AddedMcpRefusal.keyNeeded),
      };
      toolCount = (await _connections.tryServer(address: uri, signInHeaders: headers)).length;
    }
    final changed = await _servers.change(
      id: id,
      name: validName,
      address: uri,
      signIn: signIn,
      access: access,
      toolCount: toolCount,
    );
    if (signIn != null || uri != current.address) await _connections.close(serverId: id);
    _notifyChanged();
    return changed;
  }

  /// Removes the server [id] with its key and connection. Does nothing when
  /// it is gone already.
  Future<void> remove({required String id}) async {
    await _servers.remove(id: id);
    _notifyChanged();
    await _connections.close(serverId: id);
  }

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
  Future<AddedMcpCallResult> callTool({
    required String id,
    required String tool,
    required Map<String, dynamic> arguments,
  }) => _use(
    id: id,
    work: ({required server, required headers}) =>
        _connections.callTool(server: server, signInHeaders: headers, tool: tool, arguments: arguments),
  );

  /// Closes every connection. Later uses fail.
  Future<void> dispose() async {
    for (final attemptId in _adds.keys.toList()) {
      cancelAdd(attemptId: attemptId);
    }
    await _connections.dispose();
    await _changes.close();
  }

  Future<T> _use<T>({
    required String id,
    required Future<T> Function({required AddedMcpServer server, required Map<String, String> headers}) work,
  }) async {
    final server = await _serverById(id: id);
    try {
      final result = await work(
        server: server,
        headers: await _servers.signInHeaders(server: server),
      );
      await _setState(server: server, state: AddedMcpServerState.ready);
      return result;
    } on AddedMcpRefusedException catch (error) {
      if (error.refusal == AddedMcpRefusal.keyMissing) {
        await _setState(server: server, state: AddedMcpServerState.signInNeeded);
      }
      rethrow;
    } on AddedMcpException catch (error) {
      Log.w("Using the added MCP server $id failed: ${error.problem}");
      if (_isSignInRefused(problem: error.problem, hasKey: server.signIn is AddedMcpKeySignIn)) {
        await _setState(server: server, state: AddedMcpServerState.signInNeeded);
      }
      rethrow;
    }
  }

  /// Whether [problem] says that the server needs another sign-in. A 403 says
  /// so only to a key.
  static bool _isSignInRefused({required AddedMcpProblem problem, required bool hasKey}) => switch (problem) {
    AddedMcpHttpStatusProblem(status: HttpStatus.unauthorized) => true,
    AddedMcpHttpStatusProblem(status: HttpStatus.forbidden) => hasKey,
    AddedMcpHttpStatusProblem() || AddedMcpConnectionProblem() => false,
  };

  Future<void> _setState({required AddedMcpServer server, required AddedMcpServerState state}) async {
    if (server.state == state) return;
    await _servers.setState(server: server, state: state);
    _notifyChanged();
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
    if (trimmed.isEmpty || trimmed.length > _maxNameLength || trimmed.contains(_controlCharacter)) {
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
      case AddedMcpNewNoSignIn():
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
  };
}
