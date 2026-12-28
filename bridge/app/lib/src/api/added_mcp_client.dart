import "dart:async";
import "dart:io";

import "package:http/http.dart" as http;
import "package:mcp_dart/mcp_dart.dart";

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

  /// Calls [tool]. Sesori never repeats a call: after a failure,
  /// [AddedMcpException.callMayHaveRun] says whether it may have run.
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
    var sent = false;
    AddedMcpHttpClient? httpClient;
    Future<T> run() async {
      if (_closed.isCompleted) await _closed.future;
      final connection = _connection ??= _connect();
      httpClient = connection.httpClient;
      await connection.ready;
      sent = isCall;
      return await work(client: connection.client);
    }

    try {
      return await Future.any([run(), _closed.future]).timeout(_limit);
    } on Object catch (error) {
      final problem = httpClient?.takeCutOff()?.problem ?? _problemOf(error: error);
      // Still connecting: the next use starts over instead of joining it.
      if (error is TimeoutException && !sent) unawaited(_drop());
      throw AddedMcpException(problem: problem, callMayHaveRun: sent && problem.callMayHaveRun);
    }
  }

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
      // Without a session, as while still connecting, it sends nothing.
      await transport.terminateSession().timeout(_goodbyeLimit);
      await client.close();
    } on Object {
      // Nothing to report: the server is gone, slow or keeps its session.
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
    // The server forgot the session twice in a row.
    StaleSessionError() => const AddedMcpHttpStatusProblem(status: HttpStatus.notFound),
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
