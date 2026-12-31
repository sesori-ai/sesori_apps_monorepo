import "dart:async";
import "dart:convert";
import "dart:io";

/// One request a [StubMcpServer] got.
typedef StubMcpRequest = ({String method, String? rpcMethod, HttpHeaders headers, String body});

/// How a [StubMcpServer] answers a tool call.
typedef StubMcpAnswer = Future<void> Function({required HttpRequest request, required Object? id});

/// An MCP server of the test's own on a free port of 127.0.0.1. It keeps
/// sessions as the 2025-06-18 protocol does and offers [tools].
class StubMcpServer._({required final HttpServer _server}) {
  static Future<StubMcpServer> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..autoCompress = false;
    final stub = StubMcpServer._(server: server);
    server.listen((HttpRequest request) => unawaited(stub._handle(request: request).onError((_, _) {})));
    return stub;
  }

  final List<StubMcpRequest> requests = [];
  final Set<String> sessions = {};
  var _lastSession = 0;
  List<String> tools = ["echo"];

  /// Of each tool that [inputSchemas] doesn't name.
  Map<String, Object?> inputSchema = {"type": "object"};
  Map<String, Map<String, Object?>> inputSchemas = {};
  Map<String, Object?>? outputSchema;

  /// Of the server and each tool.
  List<Object?> icons = [];

  /// Answers as an event stream instead of plain JSON.
  bool answersAsStream = false;

  /// Answers every request with this status when set.
  int? status;

  /// The answer to a session this server doesn't know.
  int unknownSessionStatus = 404;

  /// Never answers `initialize`.
  bool hangsOnInitialize = false;

  /// `notifications/initialized`, `tools/list` and the goodbye wait for these.
  Future<void>? holdsInitialized;
  Future<void>? holdsList;
  Future<void>? holdsGoodbye;

  /// Requests with another `x-key` or `authorization` than this get
  /// [keyRefusal] when set.
  String? key;
  int keyRefusal = 401;

  /// The `www-authenticate` header of that refusal.
  String? challenge;

  /// What a GET of a path answers besides the MCP protocol, as JSON.
  Map<String, Map<String, Object?>> pages = {};
  late StubMcpAnswer onCall = ({required request, required id}) => answer(request: request, id: id, text: "hello");

  Uri get address => Uri.parse("http://127.0.0.1:${_server.port}/mcp");

  /// What was asked for, in order. The client's listening GET isn't in here:
  /// it can arrive at any time after `initialize`.
  List<String> get rpcMethods => [for (final request in requests) ?request.rpcMethod];

  int count({required String rpcMethod}) => requests.where((request) => request.rpcMethod == rpcMethod).length;

  Future<void> stop() async {
    await _server.close(force: true);
  }

  Future<void> answer({required HttpRequest request, required Object? id, required String text}) => json(
    request: request,
    body: {
      "jsonrpc": "2.0",
      "id": id,
      "result": {
        "content": [
          {"type": "text", "text": text},
        ],
      },
    },
  );

  Future<void> json({required HttpRequest request, required Object? body}) async {
    if (answersAsStream) {
      request.response.headers.set("content-type", "text/event-stream");
      request.response.write("data: ${jsonEncode(body)}\n\n");
    } else {
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(body));
    }
    await request.response.close();
  }

  Future<void> refuse({required HttpRequest request, required int status}) async {
    request.response.statusCode = status;
    request.response.write("refused ${request.headers.value("x-key")} at ${request.uri}");
    await request.response.close();
  }

  Future<void> _handle({required HttpRequest request}) async {
    final body = await utf8.decodeStream(request);
    final message = body.isEmpty ? null : jsonDecode(body) as Map<String, dynamic>;
    final rpcMethod = message?["method"] as String?;
    final id = message?["id"];
    requests.add((method: request.method, rpcMethod: rpcMethod, headers: request.headers, body: body));
    if (pages[request.uri.path] case final page? when request.method == "GET") {
      return await json(request: request, body: page);
    }
    if (status case final status?) return await refuse(request: request, status: status);
    if (key != null && (request.headers.value("x-key") ?? request.headers.value("authorization")) != key) {
      if (challenge case final challenge?) request.response.headers.set("www-authenticate", challenge);
      return await refuse(request: request, status: keyRefusal);
    }
    final session = request.headers.value("mcp-session-id");
    if (request.method == "DELETE") {
      await holdsGoodbye;
      sessions.remove(session);
      await request.response.close();
      return;
    }
    switch (rpcMethod) {
      case "server/discover":
        await refuse(request: request, status: 400);
      case "initialize":
        if (hangsOnInitialize) return;
        final started = "s${++_lastSession}";
        sessions.add(started);
        request.response.headers.set("mcp-session-id", started);
        await json(
          request: request,
          body: {
            "jsonrpc": "2.0",
            "id": id,
            "result": {
              "protocolVersion": "2025-06-18",
              "capabilities": {"tools": <String, Object?>{}},
              "serverInfo": {"name": "stub", "version": "1", "icons": icons},
            },
          },
        );
      case _ when !sessions.contains(session):
        await refuse(request: request, status: unknownSessionStatus);
      case "tools/list":
        await holdsList;
        await json(
          request: request,
          body: {
            "jsonrpc": "2.0",
            "id": id,
            "result": {
              "tools": [
                for (final tool in tools)
                  {
                    "name": tool,
                    "description": "Does $tool",
                    "icons": icons,
                    "inputSchema": inputSchemas[tool] ?? inputSchema,
                    "outputSchema": ?outputSchema,
                  },
              ],
            },
          },
        );
      case "tools/call":
        await onCall(request: request, id: id);
      default:
        await holdsInitialized;
        request.response.statusCode = 202;
        await request.response.close();
    }
  }
}
