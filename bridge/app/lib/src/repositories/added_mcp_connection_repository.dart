import "dart:async";

import "../api/added_mcp_client.dart";
import "../api/added_mcp_http_client.dart";
import "../models/added_mcp_call.dart";
import "models/added_mcp_server.dart";

/// The connections to the added MCP servers: at most one per server, opened
/// by its first use, closed once it was idle for [_idleLimit] and opened
/// again by the next. Every failure is an [AddedMcpException].
class AddedMcpConnectionRepository({
  required final AddedMcpClient Function({
    required Uri address,
    required Map<String, String> signInHeaders,
    required Duration limit,
  })
  _createClient,

  /// How long one use may take, connecting included.
  required final Duration _useLimit,
  required final Duration _idleLimit,
}) {
  /// Below the 60 seconds after which Codex gives up on a tool call.
  static const Duration defaultUseLimit = Duration(seconds: 50);
  static const Duration defaultIdleLimit = Duration(minutes: 5);

  static bool isOnThisComputer({required Uri uri}) => AddedMcpHttpClient.isLoopbackHost(host: uri.host);

  final Map<String, _Connection> _connections = {};
  bool _isDisposed = false;

  /// Connects to [address] once, on a connection of its own, and answers its
  /// tools.
  Future<List<AddedMcpTool>> tryServer({required Uri address, required Map<String, String> signInHeaders}) async {
    final client = _createClient(address: address, signInHeaders: signInHeaders, limit: _useLimit);
    try {
      return await client.listTools();
    } finally {
      await client.close();
    }
  }

  Future<List<AddedMcpTool>> listTools({required AddedMcpServer server, required Map<String, String> signInHeaders}) =>
      _use(server: server, signInHeaders: signInHeaders, work: (client) => client.listTools());

  Future<AddedMcpCallOutcome> callTool({
    required AddedMcpServer server,
    required Map<String, String> signInHeaders,
    required String tool,
    required Map<String, dynamic> arguments,
  }) => _use(
    server: server,
    signInHeaders: signInHeaders,
    work: (client) => client.callTool(tool: tool, arguments: arguments),
  );

  /// Closes the connection to [serverId], if one is open. A use still running
  /// fails.
  Future<void> close({required String serverId}) async {
    final connection = _connections.remove(serverId);
    connection?.idleTimer?.cancel();
    await connection?.client.close();
  }

  /// Closes every connection. Later uses fail.
  Future<void> dispose() async {
    _isDisposed = true;
    await Future.wait([for (final serverId in _connections.keys.toList()) close(serverId: serverId)]);
  }

  Future<T> _use<T>({
    required AddedMcpServer server,
    required Map<String, String> signInHeaders,
    required Future<T> Function(AddedMcpClient client) work,
  }) async {
    if (_isDisposed) {
      throw const AddedMcpException(
        problem: AddedMcpConnectionProblem(kind: AddedMcpProblemKind.closed),
        callMayHaveRun: false,
      );
    }
    final target = _targetOf(server: server);
    // One to an earlier address or with an earlier key is never used again.
    if (_connections[server.id] case final open? when open.target != target) unawaited(close(serverId: server.id));
    final connection = _connections[server.id] ??= _Connection(
      target: target,
      client: _createClient(address: server.address, signInHeaders: signInHeaders, limit: _useLimit),
    );
    connection.idleTimer?.cancel();
    connection.uses++;
    try {
      return await work(connection.client);
    } finally {
      connection.uses--;
      if (connection.uses == 0 && identical(_connections[server.id], connection)) {
        connection.idleTimer = Timer(_idleLimit, () => unawaited(close(serverId: server.id)));
      }
    }
  }

  static _Target _targetOf({required AddedMcpServer server}) => (
    address: server.address,
    keyId: switch (server.signIn) {
      AddedMcpKeySignIn(:final keyId) => keyId,
      AddedMcpNoSignIn() => null,
    },
  );
}

typedef _Target = ({Uri address, String? keyId});

class _Connection({required final _Target target, required final AddedMcpClient client}) {
  int uses = 0;
  Timer? idleTimer;
}
