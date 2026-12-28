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

  /// The headers the connection itself sets.
  static final RegExp _protocolHeader = RegExp(
    r"^(accept|connection|content-.*|expect|host|last-event-id|mcp-.*|transfer-encoding)$",
    caseSensitive: false,
  );

  /// Tries the server and stores it only when that worked.
  Future<AddedMcpServer> add({
    required String profileId,
    required String name,
    required String address,
    required AddedMcpNewSignIn signIn,
    required AddedMcpAccess access,
  }) async {
    final validName = _validName(name: name);
    final uri = _validAddress(address: address);
    _checkSignIn(signIn: signIn);
    await _servers.checkStorable(id: null, profileId: profileId, name: validName, signIn: signIn, access: access);
    final tools = await _connections.tryServer(
      address: uri,
      signInHeaders: _headersOf(signIn: signIn),
    );
    return await _servers.add(
      profileId: profileId,
      name: validName,
      address: uri,
      signIn: signIn,
      access: access,
      toolCount: tools.length,
    );
  }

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
    return changed;
  }

  /// Removes the server [id] with its key and connection. Does nothing when
  /// it is gone already.
  Future<void> remove({required String id}) async {
    await _servers.remove(id: id);
    await _connections.close(serverId: id);
  }

  /// Every tool the server [id] offers, whatever its setting.
  Future<List<AddedMcpTool>> listTools({required String id}) => _use(
    id: id,
    work: ({required server, required headers}) async {
      final tools = await _connections.listTools(server: server, signInHeaders: headers);
      if (server.toolCount != tools.length) await _servers.setToolCount(server: server, toolCount: tools.length);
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
  Future<void> dispose() => _connections.dispose();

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
      if (error.problem case AddedMcpHttpStatusProblem(status: 401)) {
        await _setState(server: server, state: AddedMcpServerState.signInNeeded);
      }
      rethrow;
    }
  }

  Future<void> _setState({required AddedMcpServer server, required AddedMcpServerState state}) async {
    if (server.state != state) await _servers.setState(server: server, state: state);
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
