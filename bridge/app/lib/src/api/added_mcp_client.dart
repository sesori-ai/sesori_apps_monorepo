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
  bool _isClosed = false;

  /// What ends each use still running when the client closes. A use that isn't
  /// in here has ended, so it sends nothing more.
  final Set<Completer<Never>> _uses = {};

  /// Every tool the server offers.
  Future<List<AddedMcpTool>> listTools() =>
      _use(work: ({required client, required beforeCall}) => _toolsOf(client: client));

  /// Calls [tool] when the server offers it and takes [arguments], which it is
  /// asked first. A call that may have run is never sent again: after a
  /// failure, [AddedMcpException.callMayHaveRun] says whether it may have.
  Future<AddedMcpCallOutcome> callTool({required String tool, required Map<String, dynamic> arguments}) => _use(
    work: ({required client, required beforeCall}) async {
      final tools = await _toolsOf(client: client);
      final offered = tools.where((candidate) => candidate.name == tool).firstOrNull;
      if (offered == null) return AddedMcpUnknownTool(toolNames: [for (final tool in tools) tool.name]);
      if (_inputProblemOf(tool: offered, arguments: arguments) case final problem?) {
        return AddedMcpWrongInputs(tool: offered, problem: problem);
      }
      beforeCall();
      return _resultOf(
        result: await client.callTool(
          CallToolRequest(name: tool, arguments: arguments),
          options: _requestOptions,
        ),
      );
    },
  );

  /// Ends the session and the connection. Uses still running end now, and
  /// later ones fail.
  Future<void> close() async {
    _isClosed = true;
    for (final use in _uses) {
      use.completeError(_exceptionOf(kind: AddedMcpProblemKind.closed));
    }
    _uses.clear();
    await _drop();
  }

  /// Runs [work], which must call `beforeCall` right before it sends a tool
  /// call. That throws when the use has ended, so nothing is sent then.
  Future<T> _use<T>({
    required Future<T> Function({required McpClient client, required void Function() beforeCall}) work,
  }) async {
    if (_isClosed) throw _exceptionOf(kind: AddedMcpProblemKind.closed);
    final use = Completer<Never>()..future.ignore();
    _uses.add(use);
    _Connection? used;
    var connected = false;
    var callSent = false;
    // The caller of an ended use already heard that nothing was sent.
    void checkRunning() {
      if (!_uses.contains(use)) throw _exceptionOf(kind: AddedMcpProblemKind.closed);
    }

    Future<T> attempt() async {
      final connection = used = _connection ??= _connect();
      await connection.ready;
      checkRunning();
      connected = true;
      return await work(
        client: connection.client,
        beforeCall: () {
          checkRunning();
          callSent = true;
        },
      );
    }

    Future<T> run() async {
      try {
        return await attempt();
      } on AddedMcpException catch (error) {
        final status = switch (error.problem) {
          AddedMcpHttpStatusProblem(:final status) => status,
          AddedMcpConnectionProblem() => null,
        };
        if (!connected || (status != HttpStatus.notFound && status != HttpStatus.badRequest)) rethrow;
        // The server forgot the session, so the next use connects anew. Other
        // uses may still wait on this connection, so it stays open for them.
        if (_isCurrent(connection: used)) _connection = null;
        // Only a 404 surely means that, and that this very request was refused.
        if (status != HttpStatus.notFound || !_uses.contains(use)) rethrow;
        connected = false;
        callSent = false;
        return await attempt();
      }
    }

    try {
      return await Future.any([run(), use.future]).timeout(_limit);
    } on Object catch (error) {
      // Only the type: the error's text can quote the address, the key or an answer.
      Log.d("Using an added MCP server failed: ${error.runtimeType}");
      final problem = used?.httpClient.takeCutOff()?.problem ?? _problemOf(error: error);
      // Still connecting: the next use starts over instead of joining it.
      if (error is TimeoutException && !connected && _isCurrent(connection: used)) unawaited(_drop());
      throw AddedMcpException(problem: problem, callSent: callSent, cause: null);
    } finally {
      _uses.remove(use);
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
    final transport = http.runWithClient(() => _LenientTransport(_address), () => httpClient);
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
    } on Object catch (error) {
      Log.d("Ending the session of an added MCP server failed: ${error.runtimeType}");
    }
    try {
      await client.close();
    } on Object catch (error) {
      Log.d("Closing the connection of an added MCP server failed: ${error.runtimeType}");
    } finally {
      httpClient.close();
    }
  }

  static Future<List<AddedMcpTool>> _toolsOf({required McpClient client}) async {
    final tools = <AddedMcpTool>[];
    String? cursor;
    for (var page = 0; page < _maxToolPages; page++) {
      final result = await client.listTools(
        params: cursor == null ? null : ListToolsRequest(cursor: cursor),
        options: _requestOptions,
      );
      tools.addAll([
        for (final tool in result.tools)
          AddedMcpTool(
            name: tool.name,
            description: tool.description,
            inputSchema: _LenientTransport.inputSchemaOf(tool: tool),
          ),
      ]);
      if (tools.length > _maxTools) break;
      cursor = result.nextCursor;
      if (cursor == null) return tools;
    }
    throw _exceptionOf(kind: AddedMcpProblemKind.tooLarge);
  }

  /// What [tool]'s own schema says is wrong with [arguments]; null when
  /// nothing is, or when the schema can't be used here: then the server
  /// decides.
  static AddedMcpInputProblem? _inputProblemOf({required AddedMcpTool tool, required Map<String, dynamic> arguments}) {
    try {
      if (_withoutPatterns(schema: tool.inputSchema) case final schema?) {
        JsonSchema.fromJsonValue(schema).validate(arguments);
      }
      return null;
    } on JsonSchemaValidationException catch (error) {
      // An unusable schema is a subtype, which mcp_dart doesn't export.
      if (error.runtimeType != JsonSchemaValidationException) return null;
      return (field: error.path.join("."), message: error.message);
    } on Object catch (error) {
      Log.d("Checking the inputs for an added MCP server failed: ${error.runtimeType}");
      return null;
    }
  }

  /// [schema] without its text patterns, which the server checks itself. Null
  /// when the rest could then refuse inputs that the server takes.
  static Object? _withoutPatterns({required Map<String, dynamic> schema}) {
    var hasPatterns = false;
    var needsPatterns = false;
    Object? copyOf({required Object? value, required bool isLiteral}) {
      if (value is List) return [for (final item in value) copyOf(value: item, isLiteral: isLiteral)];
      if (value is! Map) return value;
      final copy = <String, Object?>{};
      for (final MapEntry(:key, value: child) in value.entries) {
        if (key == "pattern" && child is String) {
          hasPatterns = true;
          needsPatterns |= isLiteral;
          continue;
        }
        if (key == "patternProperties") hasPatterns = true;
        needsPatterns |= const {"patternProperties", "not", "oneOf", "if", "maxContains"}.contains(key);
        copy["$key"] = copyOf(value: child, isLiteral: isLiteral || key == "const" || key == "enum");
      }
      return copy;
    }

    final copy = copyOf(value: schema, isLiteral: false);
    return hasPatterns && needsPatterns ? null : copy;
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
    callSent: false,
    cause: null,
  );

  static AddedMcpProblem _problemOf({required Object error}) => switch (error) {
    AddedMcpException(:final problem) => problem,
    TimeoutException() => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.timeout),
    // mcp_dart's own words for an HTTP answer it did not expect, which only a
    // 400 outside a session still reaches: the HTTP client refuses the others.
    // A server's own error can have code 0 too, after the tool ran.
    McpError(code: 0, :final message) when message.startsWith("Error POSTing to endpoint (HTTP 400)") =>
      const AddedMcpHttpStatusProblem(status: HttpStatus.badRequest),
    McpError(:final code) when code == ErrorCode.connectionClosed.value => const AddedMcpConnectionProblem(
      kind: AddedMcpProblemKind.unreachable,
    ),
    // mcp_dart's own words for an answer of the wrong shape.
    McpError(:final code, :final message)
        when code == ErrorCode.internalError.value && message.startsWith("Failed to parse result for ") =>
      const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.invalidAnswer),
    McpError() => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.serverError),
    http.ClientException() || IOException() => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.unreachable),
    // A malformed or mistyped answer: mcp_dart throws many kinds for one.
    _ => const AddedMcpConnectionProblem(kind: AddedMcpProblemKind.invalidAnswer),
  };
}

/// Drops what Sesori doesn't use but `mcp_dart` checks, before it parses an
/// answer, plain or from an event stream. It rejects the whole answer for an
/// `icons` with a relative address, as the official TypeScript example server
/// sends, and a call's for not matching the tool's `outputSchema`.
///
/// It also rejects all tools for one `inputSchema` it can't parse, such as an
/// older draft's `exclusiveMinimum: true`. So that one travels in the tool's
/// `_meta`, which Sesori doesn't use, with a plain one in its place. The others
/// stay: `mcp_dart` reads there which inputs a call repeats as headers.
class _LenientTransport(super.url) extends StreamableHttpClientTransport {
  static const String _inputSchema = "sesoriInputSchema";

  /// The tool's inputs as its server describes them.
  static Map<String, dynamic> inputSchemaOf({required Tool tool}) => switch (tool.meta?[_inputSchema]) {
    final Map<String, dynamic> schema => schema,
    _ => tool.inputSchema.toJson(),
  };

  @override
  set onmessage(void Function(JsonRpcMessage message)? handler) =>
      super.onmessage = handler == null ? null : (message) => handler(_withoutUnused(message: message));

  static JsonRpcMessage _withoutUnused({required JsonRpcMessage message}) {
    if (message is! JsonRpcResponse) return message;
    final result = {...message.result};
    if (result["serverInfo"] case final Map<String, dynamic> info) result["serverInfo"] = _usedFields(item: info);
    // The tools of a list, and the parts of a call's answer: a link in one can
    // have icons too.
    for (final field in const ["tools", "content"]) {
      if (result[field] case final List<Object?> items) {
        result[field] = [
          for (final item in items) item is Map<String, dynamic> ? _usedFields(item: item) : item,
        ];
      }
    }
    return JsonRpcResponse(id: message.id, result: result, meta: message.meta);
  }

  /// `icon` is the older protocol's single one, which `mcp_dart` parses too.
  static Map<String, dynamic> _usedFields({required Map<String, dynamic> item}) => {
    ...item,
    if (item["inputSchema"] case final Map<String, dynamic> schema when !_canParse(inputSchema: schema)) ...{
      "inputSchema": const {"type": "object"},
      "_meta": {_inputSchema: schema},
    },
  }..removeWhere((key, _) => const {"icons", "icon", "outputSchema"}.contains(key));

  static bool _canParse({required Map<String, dynamic> inputSchema}) {
    try {
      Tool.fromJson({"name": "", "inputSchema": inputSchema});
      return true;
    } on Object catch (error) {
      Log.d("The inputs of an added MCP server's tool can't be checked: ${error.runtimeType}");
      return false;
    }
  }
}

typedef _Connection = ({
  McpClient client,
  StreamableHttpClientTransport transport,
  AddedMcpHttpClient httpClient,
  Future<void> ready,
});
