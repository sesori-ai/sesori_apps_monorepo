import "dart:async";
import "dart:convert";
import "dart:io";

import "package:http/http.dart" as http;
import "package:opencode_plugin/src/open_code_raw_http_client.dart";
import "package:opencode_plugin/src/v2/api/opencode_v2_api.dart";
import "package:opencode_plugin/src/v2/api/sesori_bridge_mcp_api.dart";
import "package:opencode_plugin/src/v2/mappers/v2_form_answer_mapper.dart";
import "package:opencode_plugin/src/v2/mappers/v2_form_answer_validator.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_activity_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_command_echo_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_compaction_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_repository.dart";
import "package:opencode_plugin/src/v2/repositories/opencode_v2_turn_usage_tracker.dart";
import "package:opencode_plugin/src/v2/repositories/v2_message_mapper.dart";
import "package:opencode_plugin/src/v2/repositories/v2_model_mapper.dart";
import "package:opencode_plugin/src/v2/repositories/v2_sesori_tools_repository.dart";
import "package:opencode_plugin/src/v2/services/opencode_v2_service.dart";
import "package:opencode_plugin/src/v2/services/v2_mcp_authentication_service.dart";
import "package:opencode_plugin/src/v2/services/v2_sesori_tools_service.dart";
import "package:opencode_plugin/src/v2/sse/v2_event_mapper.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const _directory = "/fixture/project";
const _other = "/fixture/other";

Future<bool> _idle() async => false;

void main() {
  late _Fixture fixture;
  late _RecordingAccess access;
  late V2SesoriToolsService service;

  V2SesoriToolsService build({
    Duration idleRelease = const Duration(hours: 1),
    Duration attachWait = const Duration(seconds: 5),
  }) => V2SesoriToolsService(
    repository: V2SesoriToolsRepository(
      api: OpenCodeV2Api(
        client: OpenCodeRawHttpClient(serverURL: fixture.url, password: "secret", client: http.Client()),
        defaultDirectory: "/scratch",
      ),
      bridge: SesoriBridgeMcpApi(client: http.Client()),
    ),
    access: access,
    idleRelease: idleRelease,
    retryDelay: const Duration(minutes: 1),
    attachWait: attachWait,
  );

  setUp(() async {
    fixture = await _Fixture.start();
    access = _RecordingAccess(mcpUrl: "${fixture.url}/mcp");
    service = build();
  });
  tearDown(() async {
    await service.dispose();
    await fixture.close();
  });

  group("releaseFor", () {
    test("reopens a socket minted before Sesori had a profile, on a fresh grant, before it returns", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      final old = fixture.sockets.single;
      access.agentTools = true;

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);

      await old.closed.timeout(const Duration(seconds: 5));
      expect(fixture.sockets, hasLength(2));
      // The new socket listed before releaseFor returned, on its own grant.
      expect(fixture.bridgeTokens, ["token-1", "token-1", "token-2", "token-2"]);
    });

    test("waits out a connect in flight, then reopens it, so the folder never holds two sockets", () async {
      access.agentTools = false;
      service.touch(directory: _directory);
      access.agentTools = true;

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);

      expect(fixture.sockets, hasLength(2));
      await fixture.sockets.first.closed.timeout(const Duration(seconds: 5));
      expect(fixture.bridgeTokens.last, "token-2");
    });

    test("activity during the swap waits for the new socket instead of opening a third", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      access.agentTools = true;

      final releasing = service.releaseFor(directory: _directory, folderBusy: _idle);
      await Future<void>.delayed(Duration.zero);
      service.touch(directory: _directory);
      await service.attach(directory: _directory);

      expect(await releasing, PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(2));
      expect(fixture.bridgeTokens, ["token-1", "token-1", "token-2", "token-2"]);
    });

    test("connects a folder in retry backoff now, rather than letting the notice run without tools", () async {
      fixture.refuseSockets = true;
      await service.attach(directory: _directory);
      expect(fixture.sockets, isEmpty);
      fixture.refuseSockets = false;

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(1));
    });

    test("keeps the session while the new socket cannot connect, on every attempt until it does", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      access.agentTools = true;
      fixture.refuseSockets = true;

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      fixture.refuseSockets = false;
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(2));
    });

    test("keeps the session, within the attach wait, while a socket connects but OpenCode never lists", () async {
      await service.dispose();
      service = build(attachWait: const Duration(milliseconds: 200));
      fixture.skipListing = true;
      service.touch(directory: _directory);

      expect(
        await service.releaseFor(directory: _directory, folderBusy: _idle).timeout(const Duration(seconds: 2)),
        PluginSessionRelease.kept,
      );
      await fixture.attached(count: 1);
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);

      // Once OpenCode lists, the folder holds the agent tools.
      await fixture.sockets.single.request(method: "tools/list", params: null);
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.notHeld);
      expect(fixture.sockets, hasLength(1));
    });

    test("does not count a listing the bridge failed, and reopens that socket", () async {
      fixture.failBridge = true;
      await service.attach(directory: _directory);
      final failed = fixture.sockets.single;

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      expect(fixture.sockets, hasLength(2));
      await failed.closed.timeout(const Duration(seconds: 5));

      fixture.failBridge = false;
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(3));
    });

    test("does not count a listing the bridge answered with a JSON-RPC error, until a real one", () async {
      fixture.listError = true;
      await service.attach(directory: _directory);

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      fixture.listError = false;
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(4));
    });

    test("does not count a listing without the agent tools, until one has them", () async {
      fixture.listedTools = const [];
      await service.attach(directory: _directory);

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      fixture.listedTools = const ["list_projects"];
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      fixture.listedTools = const ["get_brief", "message_sesori"];
      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(4));
    });

    test("keeps a folder whose busy check does not answer within the attach wait", () async {
      await service.dispose();
      service = build(attachWait: const Duration(milliseconds: 100));
      access.agentTools = false;
      await service.attach(directory: _directory);
      access.agentTools = true;

      expect(
        await service.releaseFor(directory: _directory, folderBusy: () => Completer<bool>().future),
        PluginSessionRelease.kept,
      );
      expect(fixture.sockets, hasLength(1));
    });

    test("drops a session's call grant minted before Sesori had a profile, and keeps a fresh one", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      final socket = fixture.sockets.single;
      expect(
        _text(
          await socket.request(
            method: "tools/call",
            params: _call(sessionId: "ses_a"),
          ),
        ),
        "token-2 tools/call",
      );
      access.agentTools = true;

      service.forgetStaleGrant(sessionId: "ses_a");
      expect(
        _text(
          await socket.request(
            method: "tools/call",
            params: _call(sessionId: "ses_a"),
          ),
        ),
        "token-3 tools/call",
      );
      service.forgetStaleGrant(sessionId: "ses_a");
      expect(
        _text(
          await socket.request(
            method: "tools/call",
            params: _call(sessionId: "ses_a"),
          ),
        ),
        "token-3 tools/call",
      );
      expect(access.bound, {"token-2": "ses_a", "token-3": "ses_a"});
    });

    test("keeps a socket with a Sesori tool call in flight, or a folder with a session at work", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      final socket = fixture.sockets.single;
      access.agentTools = true;
      fixture.holdBridge = Completer<void>();
      final call = socket.request(
        method: "tools/call",
        params: _call(sessionId: "ses_a"),
      );
      await fixture.bridgeHeld.future.timeout(const Duration(seconds: 5));

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.kept);
      expect(await service.releaseFor(directory: _directory, folderBusy: () async => true), PluginSessionRelease.kept);
      fixture.holdBridge?.complete();
      expect(_text(await call), "token-2 tools/call");
      expect(await service.releaseFor(directory: _directory, folderBusy: () async => true), PluginSessionRelease.kept);
      expect(fixture.sockets, hasLength(1));

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(2));
    });

    test("holds nothing for a socket that already lists the agent tools, or a folder with none", () async {
      await service.attach(directory: _directory);

      expect(await service.releaseFor(directory: _directory, folderBusy: _idle), PluginSessionRelease.notHeld);
      expect(await service.releaseFor(directory: _other, folderBusy: _idle), PluginSessionRelease.notHeld);
      expect(fixture.sockets, hasLength(1));
    });

    OpenCodeV2Service plugin({required V2SesoriToolsService? tools, OpenCodeV2ActivityTracker? tracker}) {
      final client = http.Client();
      addTearDown(client.close);
      final repository = OpenCodeV2Repository(
        api: OpenCodeV2Api(
          client: OpenCodeRawHttpClient(serverURL: fixture.url, password: "secret", client: client),
          defaultDirectory: "/scratch",
        ),
        modelMapper: const V2ModelMapper(pluginId: "fixture"),
        messageMapper: const V2MessageMapper(),
      );
      return OpenCodeV2Service(
        repository: repository,
        mcpAuthentication: V2McpAuthenticationService(repository: repository, pollInterval: const Duration(seconds: 1)),
        sesoriTools: tools,
        tracker: tracker ?? OpenCodeV2ActivityTracker(),
        compactions: OpenCodeV2CompactionTracker(),
        commandEchoes: OpenCodeV2CommandEchoTracker(),
        turnUsage: OpenCodeV2TurnUsageTracker(),
        mapper: const V2EventMapper(
          modelMapper: V2ModelMapper(pluginId: "fixture"),
          messageMapper: V2MessageMapper(),
        ),
        modelMapper: const V2ModelMapper(pluginId: "fixture"),
        formAnswerMapper: const V2FormAnswerMapper(),
        formAnswerValidator: const V2FormAnswerValidator(),
        pathAccess: const AllPathsReadable(),
      );
    }

    test("OpenCodeV2Service.releaseSession reopens the session's own folder, and keeps it when that fails", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      access.agentTools = true;

      expect(await plugin(tools: null).releaseSession(sessionId: "ses_a"), PluginSessionRelease.notHeld);
      fixture.failSessions = HttpStatus.internalServerError;
      expect(await plugin(tools: service).releaseSession(sessionId: "ses_a"), PluginSessionRelease.kept);
      fixture.failSessions = HttpStatus.notFound;
      expect(await plugin(tools: service).releaseSession(sessionId: "ses_a"), PluginSessionRelease.notHeld);
      fixture.failSessions = null;
      expect(await plugin(tools: service).releaseSession(sessionId: "ses_a"), PluginSessionRelease.released);
      expect(fixture.sockets, hasLength(2));
    });

    test("OpenCodeV2Service.releaseSession keeps the folder while one of its sessions is at work", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      access.agentTools = true;

      fixture.activeSessions.add("ses_b");
      expect(await plugin(tools: service).releaseSession(sessionId: "ses_a"), PluginSessionRelease.kept);
      expect(fixture.sockets, hasLength(1));
      fixture.activeSessions.clear();
      expect(await plugin(tools: service).releaseSession(sessionId: "ses_a"), PluginSessionRelease.released);
    });

    test("OpenCodeV2Service.releaseSession ignores an active session OpenCode no longer has", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      access.agentTools = true;

      fixture.activeSessions.add("ses_gone");
      fixture.goneSessions.add("ses_gone");
      expect(await plugin(tools: service).releaseSession(sessionId: "ses_a"), PluginSessionRelease.released);
    });

    test(
      "OpenCodeV2Service.releaseSession keeps the folder for a prompt the server does not list as active yet",
      () async {
        access.agentTools = false;
        await service.attach(directory: _directory);
        access.agentTools = true;

        final tracker = OpenCodeV2ActivityTracker()
          ..seed(sessions: const [], activeSessionIds: {"ses_b"}, permissions: const [], forms: const []);
        expect(
          await plugin(tools: service, tracker: tracker).releaseSession(sessionId: "ses_a"),
          PluginSessionRelease.kept,
        );
        expect(fixture.sockets, hasLength(1));
        tracker.seed(sessions: const [], activeSessionIds: const {}, permissions: const [], forms: const []);
        expect(
          await plugin(tools: service, tracker: tracker).releaseSession(sessionId: "ses_a"),
          PluginSessionRelease.released,
        );
      },
    );

    test("OpenCodeV2Service.releaseSession gives the session a fresh call grant", () async {
      access.agentTools = false;
      await service.attach(directory: _directory);
      await fixture.sockets.single.request(
        method: "tools/call",
        params: _call(sessionId: "ses_a"),
      );
      access.agentTools = true;

      expect(await plugin(tools: service).releaseSession(sessionId: "ses_a"), PluginSessionRelease.released);
      final reply = await fixture.sockets.last.request(
        method: "tools/call",
        params: _call(sessionId: "ses_a"),
      );
      // token-3 is the new folder grant; the call mints its own.
      expect(_text(reply), "token-4 tools/call");
      expect(access.bound, {"token-2": "ses_a", "token-4": "ses_a"});
    });
  });

  test("relays the folder's listing with one grant and each session's calls with its own", () async {
    await service.attach(directory: _directory);
    final socket = fixture.sockets.single;
    expect(socket.directory, _directory);
    expect(socket.name, sesoriMcpServerName);
    expect(socket.authorization, "Basic ${base64.encode(utf8.encode("opencode:secret"))}");
    // The listing happened before attach returned, with the folder's unbound grant.
    expect(fixture.bridgeTokens, ["token-1", "token-1"]);
    expect(access.bound, isEmpty);

    final first = await socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_a"),
    );
    final second = await socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_b"),
    );
    final again = await socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_a"),
    );

    expect(_text(first), "token-2 tools/call");
    expect(_text(second), "token-3 tools/call");
    expect(_text(again), "token-2 tools/call");
    expect(access.bound, {"token-2": "ses_a", "token-3": "ses_b"});
  });

  test("a damaged message is dropped alone", () async {
    final logs = <String>[];
    final previousSink = Log.sink;
    addTearDown(() => Log.sink = previousSink);
    Log.sink = logs.add;
    await service.attach(directory: _directory);
    final socket = fixture.sockets.single
      ..send(
        frame: {
          "jsonrpc": "2.0",
          "id": 900,
          "method": "tools/call",
          "params": "private words",
        },
      );

    final reply = await socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_a"),
    );

    expect(_text(reply), "token-2 tools/call");
    expect(logs.join(), contains("dropped a tools message"));
    expect(logs.join(), isNot(contains("private words")));
  });

  test("attributes a subagent's calls to its root session", () async {
    fixture.parents.addAll({"ses_grandchild": "ses_child", "ses_child": "ses_a"});
    await service.attach(directory: _directory);
    final socket = fixture.sockets.single;

    final child = await socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_grandchild"),
    );
    final root = await socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_a"),
    );

    expect(_text(child), "token-2 tools/call");
    expect(_text(root), "token-2 tools/call");
    expect(access.bound, {"token-2": "ses_a"});
  });

  test("refuses a call without a session and one made while agent tools are off", () async {
    await service.attach(directory: _directory);
    final socket = fixture.sockets.single;

    final unattributed = await socket.request(method: "tools/call", params: {"name": "list_tasks"});
    access.enabled = false;
    final off = await socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_a"),
    );

    expect(_text(unattributed), contains("only inside an OpenCode session"));
    expect(_text(off), contains("turned off"));
    expect(jsonDecode(off), containsPair("result", containsPair("isError", true)));
    expect(access.bound, isEmpty);
  });

  test("opens no socket while agent tools are off", () async {
    access.enabled = false;
    await service.attach(directory: _directory);
    expect(fixture.sockets, isEmpty);
  });

  test("links again after OpenCode closes a socket only once its event stream reconnects", () async {
    await service.attach(directory: _directory);
    await fixture.sockets.single.close();
    await fixture.sockets.single.closed;
    await pumpEventQueue();

    // Activity alone waits out the retry delay.
    service.touch(directory: _directory);
    await pumpEventQueue();
    expect(fixture.sockets, hasLength(1));

    service.reconnect(loaded: {_other});
    await fixture.attached(count: 3);
    expect([for (final socket in fixture.sockets) socket.directory], unorderedEquals([_directory, _directory, _other]));
  });

  test("lets a folder's socket go once its sessions stay idle", () async {
    await service.dispose();
    service = build(idleRelease: const Duration(milliseconds: 120));
    await service.attach(directory: _directory);
    await fixture.sockets.single.closed.timeout(const Duration(seconds: 5));
  });

  test("keeps an idle folder's socket while a Sesori tool call runs on it", () async {
    await service.dispose();
    service = build(idleRelease: const Duration(milliseconds: 120));
    await service.attach(directory: _directory);
    final socket = fixture.sockets.single;
    fixture.holdBridge = Completer<void>();
    final call = socket.request(
      method: "tools/call",
      params: _call(sessionId: "ses_a"),
    );
    await fixture.bridgeHeld.future.timeout(const Duration(seconds: 5));

    var closed = false;
    unawaited(socket.closed.then((_) => closed = true));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(closed, isFalse);
    fixture.holdBridge?.complete();
    expect(_text(await call), "token-2 tools/call");
    await socket.closed.timeout(const Duration(seconds: 5));
  });

  test("closes its sockets on dispose", () async {
    await service.attach(directory: _directory);
    await service.dispose();
    await fixture.sockets.single.closed.timeout(const Duration(seconds: 5));
  });
}

Map<String, Object?> _session({required String id, required String? parentId}) => {
  "id": id,
  "parentID": parentId,
  "projectID": "prj_fixture",
  "cost": 0,
  "tokens": {
    "input": 0,
    "output": 0,
    "reasoning": 0,
    "cache": {"read": 0, "write": 0},
  },
  "time": {"created": 0, "updated": 0},
  "location": {"directory": _directory},
};

Map<String, Object?> _call({required String sessionId}) => {
  "name": "list_tasks",
  "arguments": <String, Object?>{},
  "_meta": {"ai.opencode/sessionID": sessionId},
};

String _text(String reply) => switch (jsonDecode(reply)) {
  {"result": {"content": [{"text": final String text}]}} => text,
  final Object? other => throw StateError("Not a tool result: $other"),
};

/// Stands in for both OpenCode (the client-MCP WebSocket, acting as the MCP
/// client) and the bridge's MCP endpoint, which echoes the bearer token.
class _Fixture({required final HttpServer _server}) {
  final List<_OpenCodeSocket> sockets = [];
  final List<String?> bridgeTokens = [];

  /// Refuses new client-MCP sockets, as a stopped OpenCode would.
  bool refuseSockets = false;

  /// The status every session lookup fails with, or null to answer it.
  int? failSessions;

  /// Has OpenCode's side skip `tools/list` on attach.
  bool skipListing = false;

  /// Has the bridge's MCP endpoint fail every request.
  bool failBridge = false;

  /// Has the bridge's MCP endpoint answer `tools/list` with a JSON-RPC error.
  bool listError = false;

  /// The tool names the bridge's MCP endpoint lists.
  List<String> listedTools = const ["get_brief", "message_sesori"];

  /// While set, the bridge's MCP endpoint answers only once it completes.
  Completer<void>? holdBridge;

  /// Completes once a request waits on [holdBridge].
  final Completer<void> bridgeHeld = Completer<void>();

  /// Sessions OpenCode reports with a turn running.
  final Set<String> activeSessions = {};

  /// Sessions OpenCode answers 404 for.
  final Set<String> goneSessions = {};

  /// Child session id to parent session id, as OpenCode reports them.
  final Map<String, String> parents = {};
  final StreamController<void> _attaches = StreamController<void>.broadcast();
  var _handshakes = 0;

  String get url => "http://127.0.0.1:${_server.port}";

  static Future<_Fixture> start() async {
    final fixture = _Fixture(server: await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    fixture._server.listen(fixture._handle);
    return fixture;
  }

  /// Waits until [count] sockets have finished OpenCode's attach handshake.
  Future<void> attached({required int count}) async {
    while (_handshakes < count) {
      await _attaches.stream.first.timeout(const Duration(seconds: 5));
    }
  }

  Future<void> close() async {
    for (final socket in sockets) {
      await socket.close();
    }
    await _server.close(force: true);
  }

  Future<void> _handle(HttpRequest request) async {
    if (request.uri.path == "/api/experimental/client-mcp" && refuseSockets) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      await request.response.close();
      return;
    }
    if (request.uri.path == "/api/experimental/client-mcp") {
      final socket = _OpenCodeSocket(
        socket: await WebSocketTransformer.upgrade(request),
        directory: request.uri.queryParameters["location[directory]"],
        name: request.uri.queryParameters["name"],
        authorization: request.headers.value(HttpHeaders.authorizationHeader),
      );
      sockets.add(socket);
      await socket.handshake(list: !skipListing);
      _handshakes++;
      _attaches.add(null);
      return;
    }
    if (request.uri.path == "/api/project") {
      request.response
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode([
            {
              "id": "prj_fixture",
              "canonical": _directory,
              "time": {"created": 1, "updated": 1, "active": 1},
              "sandboxes": <Object>[],
            },
          ]),
        );
      await request.response.close();
      return;
    }
    if (request.uri.path == "/api/session/active") {
      request.response
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            "data": {
              for (final id in activeSessions) id: {"type": "busy"},
            },
          }),
        );
      await request.response.close();
      return;
    }
    if (request.uri.path.startsWith("/api/session/") && failSessions != null) {
      request.response.statusCode = failSessions ?? HttpStatus.internalServerError;
      await request.response.close();
      return;
    }
    if (request.uri.path.startsWith("/api/session/") && goneSessions.contains(request.uri.pathSegments.last)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    if (request.uri.path.startsWith("/api/session/")) {
      final id = request.uri.pathSegments.last;
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({"data": _session(id: id, parentId: parents[id])}));
      await request.response.close();
      return;
    }
    if (failBridge) {
      request.response.statusCode = HttpStatus.internalServerError;
      await request.response.close();
      return;
    }
    if (holdBridge case final hold? when !hold.isCompleted) {
      if (!bridgeHeld.isCompleted) bridgeHeld.complete();
      await hold.future;
    }
    final token = request.headers.value(HttpHeaders.authorizationHeader)?.replaceFirst("Bearer ", "");
    bridgeTokens.add(token);
    final message = jsonDecode(await utf8.decodeStream(request)) as Map<String, dynamic>;
    if (listError && message["method"] == "tools/list") {
      request.response
        ..headers.contentType = ContentType.json
        ..write(
          jsonEncode({
            "jsonrpc": "2.0",
            "id": message["id"],
            "error": {"code": -32603, "message": "boom"},
          }),
        );
      await request.response.close();
      return;
    }
    request.response
      ..headers.contentType = ContentType.json
      ..write(
        jsonEncode({
          "jsonrpc": "2.0",
          "id": message["id"],
          "result": {
            if (message["method"] == "tools/list")
              "tools": [
                for (final name in listedTools) {"name": name},
              ],
            "content": [
              {"type": "text", "text": "$token ${message["method"]}"},
            ],
          },
        }),
      );
    await request.response.close();
  }
}

/// OpenCode's side of one socket: it sends requests and reads replies.
class _OpenCodeSocket({
  required final WebSocket _socket,
  required final String? directory,
  required final String? name,
  required final String? authorization,
}) {
  final Map<int, Completer<String>> _pending = {};
  final Completer<void> _closed = Completer<void>();
  var _nextId = 0;

  this {
    _socket.listen(
      (frame) {
        final reply = jsonDecode(frame as String) as Map<String, dynamic>;
        _pending.remove(reply["id"])?.complete(frame);
      },
      onDone: _closed.complete,
    );
  }

  Future<void> get closed => _closed.future;

  /// What OpenCode does on attach: initialize, initialized, then list.
  Future<void> handshake({required bool list}) async {
    await request(method: "initialize", params: {"protocolVersion": "2025-11-25"});
    _socket.add(jsonEncode({"jsonrpc": "2.0", "method": "notifications/initialized"}));
    if (list) await request(method: "tools/list", params: null);
  }

  Future<String> request({required String method, required Map<String, Object?>? params}) {
    final id = _nextId++;
    final reply = _pending[id] = Completer<String>();
    _socket.add(jsonEncode({"jsonrpc": "2.0", "id": id, "method": method, "params": ?params}));
    return reply.future.timeout(const Duration(seconds: 5));
  }

  void send({required Map<String, Object?> frame}) => _socket.add(jsonEncode(frame));

  Future<void> close() => _socket.close();
}

class _RecordingAccess({required final String mcpUrl}) implements SesoriMcpAccess {
  bool enabled = true;
  bool agentTools = true;
  final Map<String, String> bound = {};
  var _minted = 0;

  @override
  SesoriMcpLaunch? mint() {
    if (!enabled) return null;
    _minted++;
    return SesoriMcpLaunch(
      serverName: sesoriMcpServerName,
      url: mcpUrl,
      token: "token-$_minted",
      carriesAgentTools: agentTools,
    );
  }

  @override
  bool connected({required SesoriMcpLaunch launch}) => false;

  @override
  void resetConnection({required SesoriMcpLaunch launch}) {}

  @override
  void bind({required SesoriMcpLaunch launch, required String backendSessionId}) =>
      bound[launch.token] = backendSessionId;

  @override
  SesoriSkillBundle? get skillBundle => null;
}
