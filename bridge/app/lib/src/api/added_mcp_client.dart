import "dart:async";
import "dart:io";

import "package:http/http.dart" as http;
import "package:mcp_dart/mcp_dart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../models/added_mcp_call.dart";
import "added_mcp_http_client.dart";

/// One added MCP server's connection, through `mcp_dart` on an
/// [AddedMcpHttpClient]. It connects on first use, and again after the
/// connection was lost. Uses may run at the same time and share it.
///
/// Every failure is an [AddedMcpException]: `mcp_dart`'s own errors can quote
/// addresses, answers and keys, so none leaves this class.
class AddedMcpClient._({
  required final Uri _address,
  required final Map<String, String> _signInHeaders,

  /// How long one use may take, connecting included.
  required final Duration _limit,
}) {
  /// How much one HTTP answer may hold.
  static const int _maxAnswerBytes = 4 * 1024 * 1024;
  static const int _maxTools = 1000;
  static const int _maxToolPages = 50;

  /// How much text of a tool's answer is kept, in UTF-16 units.
  static const int _maxTextLength = 40000;
  static const Duration _goodbyeLimit = Duration(seconds: 2);

  /// The limit of the use is the only one.
  static const RequestOptions _requestOptions = RequestOptions(timeoutEnabled: false);

  factory({required Uri address, required Map<String, String> signInHeaders, required Duration limit}) {
    // For every connection at once: its log quotes the same things.
    silenceMcpLogs();
    return AddedMcpClient._(address: address, signInHeaders: signInHeaders, limit: limit);
  }

  _Connection? _connection;
  final Completer<Never> _closed = Completer<Never>()..future.ignore();

  /// Every tool the server offers.
  Future<List<AddedMcpTool>> listTools() => _use(
    isCall: false,
    work: ({required client}) async {
      final tools = <AddedMcpTool>[];
      String? cursor;
      for (var page = 0; page < _maxToolPages; page++) {
        final result = await client.listTools(
          params: cursor == null ? null : ListToolsRequest(cursor: cursor),
          options: _requestOptions,
        );
        tools.addAll([
          for (final tool in result.tools)
            AddedMcpTool(name: tool.name, description: tool.description, inputSchema: tool.inputSchema.toJson()),
        ]);
        if (tools.length > _maxTools) break;
        cursor = result.nextCursor;
        if (cursor == null) return tools;
      }
      throw _exceptionOf(kind: AddedMcpProblemKind.tooLarge);
    },
  );

  /// Calls [tool]. A call that may have run is never sent again: after a
  /// failure, [AddedMcpException.callMayHaveRun] says whether it may have.
  Future<AddedMcpCallResult> callTool({required String tool, required Map<String, dynamic> arguments}) => _use(
    isCall: true,
    work: ({required client}) async => _resultOf(
      result: await client.callTool(
        CallToolRequest(name: tool, arguments: arguments),
        options: _requestOptions,
      ),
    ),
  );

  /// Ends the session and the connection. Uses still running end now, and
  /// later ones fail.
  Future<void> close() async {
    if (!_closed.isCompleted) _closed.completeError(_exceptionOf(kind: AddedMcpProblemKind.closed));
    await _drop();
  }

  Future<T> _use<T>({required bool isCall, required Future<T> Function({required McpClient client}) work}) async {
    _Connection? used;
    var connected = false;
    var ended = false;
    Future<T> attempt() async {
      if (_closed.isCompleted) await _closed.future;
      final connection = used = _connection ??= _connect();
      await connection.ready;
      // The caller already heard that nothing was sent.
      if (ended) throw _exceptionOf(kind: AddedMcpProblemKind.closed);
      connected = true;
      return await work(client: connection.client);
    }

    Future<T> run() async {
      try {
        return await attempt();
      } on AddedMcpException catch (error) {
        final isForgotten = switch (error.problem) {
          AddedMcpHttpStatusProblem(:final status) => status == HttpStatus.notFound,
          AddedMcpConnectionProblem() => false,
        };
        if (!isForgotten || !connected || ended) rethrow;
        // The server forgot the session and refused this very request, so it
        // is safe to send again. Other uses may still wait on the connection.
        if (_isCurrent(connection: used)) _connection = null;
        connected = false;
        return await attempt();
      }
    }

    try {
      return await Future.any([run(), _closed.future]).timeout(_limit);
    } on Object catch (error) {
      ended = true;
      final problem = used?.httpClient.takeCutOff()?.problem ?? _problemOf(error: error);
      // Still connecting: the next use starts over instead of joining it.
      if (error is TimeoutException && !connected && _isCurrent(connection: used)) unawaited(_drop());
      throw AddedMcpException(problem: problem, callMayHaveRun: isCall && connected && problem.callMayHaveRun);
    }
  }

  bool _isCurrent({required _Connection? connection}) => identical(_connection?.client, connection?.client);

  _Connection _connect() {
    final httpClient = AddedMcpHttpClient(
      address: _address,
      signInHeaders: _signInHeaders,
      maxBytes: _maxAnswerBytes,
      limit: _limit,
    );
    final transport = http.runWithClient(() => StreamableHttpClientTransport(_address), () => httpClient);
    final client = McpClient(const Implementation(name: "sesori", version: "1"));
    final ready = client.connect(transport);
    final connection = (client: client, transport: transport, httpClient: httpClient, ready: ready);
    void forget() {
      if (identical(_connection?.client, client)) _connection = null;
    }

    client.onclose = forget;
    ready.onError((_, _) {
      forget();
      httpClient.close();
    }).ignore();
    return connection;
  }

  Future<void> _drop() async {
    final connection = _connection;
    _connection = null;
    if (connection == null) return;
    final (:client, :transport, :httpClient, ready: _) = connection;
    try {
      if (transport.sessionId case final sessionId?) {
        // Not transport.terminateSession(): that has mcp_dart send the calls
        // still running again, in a new session.
        final goodbye = http.Request("DELETE", _address)..headers["mcp-session-id"] = sessionId;
        if (transport.protocolVersion case final version?) goodbye.headers["mcp-protocol-version"] = version;
        await httpClient.send(goodbye).timeout(_goodbyeLimit);
      }
    } on Object {
      // The server is gone, slow or keeps its session. The error can quote it.
      Log.d("Ending the session of an added MCP server failed");
    }
    try {
      await client.close();
    } on Object {
      Log.d("Closing the connection of an added MCP server failed");
    } finally {
      httpClient.close();
    }
  }

  static AddedMcpCallResult _resultOf({required CallToolResult result}) {
    final text = result.content.whereType<TextContent>().map((part) => part.text).join("\n");
    final isCut = text.length > _maxTextLength;
    return AddedMcpCallResult(
      text: isCut ? text.substring(0, _maxTextLength) : text,
      isError: result.isError,
      isCut: isCut,
      omittedParts: result.content.where((part) => part is! TextContent).length,
    );
  }

  static AddedMcpException _exceptionOf({required AddedMcpProblemKind kind}) => AddedMcpException(
    problem: AddedMcpConnectionProblem(kind: kind),
    callMayHaveRun: false,
  );

  static AddedMcpProblem _problemOf({required Object error}) => switch (error) {
    AddedMcpException(:final problem) => problem,
    TimeoutException() => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.timeout),
    // Code 0 is an HTTP answer mcp_dart did not expect, which only a 400 still
    // reaches: the HTTP client refuses the others.
    McpError(code: 0) => const AddedMcpHttpStatusProblem(status: HttpStatus.badRequest),
    McpError(:final code) when code == ErrorCode.connectionClosed.value => const AddedMcpConnectionProblem(
      kind: AddedMcpProblemKind.unreachable,
    ),
    McpError() => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.serverError),
    http.ClientException() || IOException() => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.unreachable),
    // A malformed or mistyped answer: mcp_dart throws many kinds for one.
    _ => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.invalidAnswer),
  };
}

typedef _Connection = ({
  McpClient client,
  StreamableHttpClientTransport transport,
  AddedMcpHttpClient httpClient,
  Future<void> ready,
});
