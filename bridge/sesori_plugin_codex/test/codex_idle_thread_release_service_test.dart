// Idle thread release: the plugin unsubscribes from a thread nothing has
// used for the idle timeout, so Codex unloads it and other Codex apps can
// write to it, and never while the thread or its sub-agents hold work.

import "dart:async";
import "dart:convert";
import "dart:io";

import "package:codex_plugin/codex_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/codex_plugin_test_factory.dart";
import "support/stub_web_socket_channel.dart";

const _idleTimeout = Duration(milliseconds: 120);
const _parentId = "0199a0f0-0000-7000-8000-000000000001";
const _subAgentId = "0199a0f0-0000-7000-8000-000000000002";

void main() {
  group("CodexPlugin idle thread release", () {
    late Directory codexHome;
    late _FakeAppServer fake;
    late CodexPlugin plugin;

    setUp(() async {
      codexHome = Directory.systemTemp.createTempSync("codex-home-idle-");
      _writeRollout(codexHome: codexHome, id: _parentId, parentId: null);
      _writeRollout(codexHome: codexHome, id: _subAgentId, parentId: _parentId);
      fake = _FakeAppServer();
      const serverUrl = "ws://127.0.0.1:0";
      plugin = createInjectedCodexPlugin(
        serverUrl: serverUrl,
        environment: {"CODEX_HOME": codexHome.path},
        projectCwd: "/work/sample",
        clientFactory: () => CodexAppServerClient(
          serverUrl: serverUrl,
          channelFactory: (_) => fake.channel,
          onDisconnected: null,
        ),
        keepaliveInterval: const Duration(seconds: 30),
        toolOutcomeRepository: createMemoryCodexToolOutcomeRepository(),
        runtimeExit: runningCodexRuntime,
        idleThreadTimeout: _idleTimeout,
      );
      await plugin.initialize();
    });

    tearDown(() async {
      await plugin.dispose();
      codexHome.deleteSync(recursive: true);
    });

    Future<void> sendPrompt({required String threadId}) => plugin.sendPrompt(
      origin: PluginPromptOrigin.user,
      fastMode: false,
      promptId: "prompt-$threadId",
      sessionId: threadId,
      parts: const [PluginPromptPart.text(text: "go on")],
      variant: null,
      agent: null,
      model: null,
    );

    Future<void> startTurn({required String threadId}) async {
      await sendPrompt(threadId: threadId);
      fake.pushNotification("turn/started", {
        "threadId": threadId,
        "turn": {"id": "turn-$threadId", "status": "inProgress"},
      });
    }

    Future<void> runTurn({required String threadId}) async {
      await startTurn(threadId: threadId);
      fake.pushNotification("turn/completed", {
        "threadId": threadId,
        "turn": {"id": "turn-$threadId", "status": "completed"},
      });
      await Future<void>.delayed(Duration.zero);
    }

    Future<void> outlastIdleTimeout() => Future<void>.delayed(_idleTimeout * 4);

    test("unsubscribes from a thread idle for the timeout and resumes it on the next prompt", () async {
      await runTurn(threadId: "t-idle");

      await _eventually(() => fake.unsubscribedThreadIds.contains("t-idle"));
      expect(fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list"), contains("t-idle"));
      expect(fake.unsubscribedThreadIds, ["t-idle"]);

      await sendPrompt(threadId: "t-idle");

      expect(fake.sentThreadIdsFor(method: "thread/resume"), ["t-idle", "t-idle"]);
      expect(fake.sentThreadIdsFor(method: "turn/start"), ["t-idle", "t-idle"]);
    });

    test("keeps a thread whose turn is still running", () async {
      await startTurn(threadId: "t-running");

      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("keeps a thread waiting on a permission prompt", () async {
      await runTurn(threadId: "t-asking");
      final asked = plugin.events.firstWhere((event) => event is BridgeSsePermissionAsked);
      fake.pushServerRequest(
        id: 99,
        method: "item/commandExecution/requestApproval",
        params: {"threadId": "t-asking", "turnId": "turn-t-asking", "itemId": "item-1", "command": "ls"},
      );
      await asked.timeout(const Duration(seconds: 1));

      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("keeps a thread whose background command still runs", () async {
      fake.backgroundTerminals["t-terminal"] = [
        {"itemId": "item-1", "processId": "41", "command": "npm run dev", "cwd": "/work/sample"},
      ];
      await runTurn(threadId: "t-terminal");

      await _eventually(() => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").contains("t-terminal"));
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("keeps a thread when Codex can't list its background commands", () async {
      fake.failBackgroundTerminalList = true;
      await runTurn(threadId: "t-unknown");

      await _eventually(() => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").contains("t-unknown"));
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("releases an idle thread while another thread's turn keeps running", () async {
      await runTurn(threadId: "t-quiet");
      await startTurn(threadId: "t-busy");

      await _eventually(() => fake.unsubscribedThreadIds.contains("t-quiet"));
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, ["t-quiet"]);
    });

    test("keeps a thread while a sub-agent below it runs", () async {
      await runTurn(threadId: _parentId);
      fake.pushNotification("turn/started", {
        "threadId": _subAgentId,
        "turn": {"id": "turn-$_subAgentId", "status": "inProgress"},
      });

      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("keeps a sub-agent thread while its parent's turn runs", () async {
      await runTurn(threadId: _subAgentId);
      fake.pushNotification("turn/started", {
        "threadId": _parentId,
        "turn": {"id": "turn-$_parentId", "status": "inProgress"},
      });

      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });
  });
}

void _writeRollout({required Directory codexHome, required String id, required String? parentId}) {
  File("${codexHome.path}/sessions/2026/09/08/rollout-2026-09-08T12-00-00-$id.jsonl")
    ..createSync(recursive: true)
    ..writeAsStringSync(
      "${jsonEncode({
        "type": "session_meta",
        "payload": {
          "id": id,
          "timestamp": "2026-09-08T12:00:00Z",
          "cwd": "/work/sample",
          "parent_thread_id": ?parentId,
          if (parentId != null) "thread_source": "subagent",
        },
      })}\n",
    );
}

Future<void> _eventually(bool Function() condition) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail("condition not met within 3 s");
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// Answers the app-server requests the release path sends, by method.
class _FakeAppServer() {
  this {
    _clientToServer.stream.listen(_onClientFrame);
  }

  final StreamController<Object?> _clientToServer = StreamController<Object?>.broadcast();
  final StreamController<Object?> _serverToClient = StreamController<Object?>.broadcast();
  late final StubWebSocketChannel channel = StubWebSocketChannel(
    stream: _serverToClient.stream,
    sink: ControllerWebSocketSink(controller: _clientToServer),
  );

  final List<({String method, Map<String, dynamic> params})> _sent = [];

  /// Background terminals `thread/backgroundTerminals/list` reports, by thread.
  final Map<String, List<Map<String, Object?>>> backgroundTerminals = {};

  bool failBackgroundTerminalList = false;

  List<String> sentThreadIdsFor({required String method}) => [
    for (final frame in _sent)
      if (frame.method == method) frame.params["threadId"] as String,
  ];

  List<String> get unsubscribedThreadIds => sentThreadIdsFor(method: "thread/unsubscribe");

  void pushNotification(String method, Map<String, dynamic> params) {
    _serverToClient.add(jsonEncode({"jsonrpc": "2.0", "method": method, "params": params}));
  }

  void pushServerRequest({required Object id, required String method, required Map<String, dynamic> params}) {
    _serverToClient.add(jsonEncode({"jsonrpc": "2.0", "id": id, "method": method, "params": params}));
  }

  void _onClientFrame(Object? frame) {
    if (frame is! String) return;
    final decoded = jsonDecode(frame) as Map<String, dynamic>;
    final method = decoded["method"] as String?;
    final id = decoded["id"] as Object?;
    if (method == null || id == null) return;
    final params = (decoded["params"] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    _sent.add((method: method, params: params));
    final threadId = params["threadId"];
    final Object? result = switch (method) {
      "initialize" => {
        "userAgent": "codex-cli/0.174.0",
        "codexHome": "/Users/test/.codex",
        "platformOs": "macos",
        "platformFamily": "unix",
      },
      "config/read" => {"config": <String, Object?>{}},
      "thread/resume" => {
        "thread": {"id": threadId},
      },
      "turn/start" => {
        "turn": {"id": "turn-$threadId"},
      },
      "thread/backgroundTerminals/list" when !failBackgroundTerminalList => {
        "data": backgroundTerminals[threadId] ?? const <Object?>[],
        "nextCursor": null,
      },
      "thread/unsubscribe" => {"status": "unsubscribed"},
      "thread/loaded/list" => {"data": <Object?>[]},
      _ => null,
    };
    _serverToClient.add(
      jsonEncode({
        "jsonrpc": "2.0",
        "id": id,
        if (result == null) "error": {"code": -32601, "message": "unsupported $method"} else "result": result,
      }),
    );
  }
}
