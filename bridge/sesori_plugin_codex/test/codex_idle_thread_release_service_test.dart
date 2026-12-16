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
      fake = await _FakeAppServer.start();
      plugin = createInjectedCodexPlugin(
        serverUrl: "ws://127.0.0.1:${fake.port}",
        environment: {"CODEX_HOME": codexHome.path},
        projectCwd: "/work/sample",
        clientFactory: null,
        keepaliveInterval: const Duration(seconds: 30),
        toolOutcomeRepository: createMemoryCodexToolOutcomeRepository(),
        runtimeExit: runningCodexRuntime,
        idleThreadTimeout: _idleTimeout,
      );
      await plugin.initialize();
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
      codexHome.deleteSync(recursive: true);
    });

    Future<void> sendPrompt({required String threadId}) => plugin.sendPrompt(
      accountId: null,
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
      fake.pushNotification(
        method: "turn/started",
        params: {
          "threadId": threadId,
          "turn": {"id": "turn-$threadId", "status": "inProgress"},
        },
      );
    }

    Future<void> runTurn({required String threadId}) async {
      await startTurn(threadId: threadId);
      fake.pushNotification(
        method: "turn/completed",
        params: {
          "threadId": threadId,
          "turn": {"id": "turn-$threadId", "status": "completed"},
        },
      );
      await Future<void>.delayed(Duration.zero);
    }

    Future<void> outlastIdleTimeout() => Future<void>.delayed(_idleTimeout * 4);

    test("unsubscribes from a thread idle for the timeout and resumes it on the next prompt", () async {
      await runTurn(threadId: "t-idle");

      await _eventually(condition: () => fake.unsubscribedThreadIds.contains("t-idle"));
      expect(fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list"), contains("t-idle"));
      expect(fake.unsubscribedThreadIds, ["t-idle"]);

      await sendPrompt(threadId: "t-idle");

      expect(fake.sentThreadIdsFor(method: "thread/resume"), ["t-idle", "t-idle"]);
      expect(fake.sentThreadIdsFor(method: "turn/start"), ["t-idle", "t-idle"]);
    });

    /// Runs a turn and waits until the plugin reports [threadId] idle, as
    /// the bridge does before it asks for a release.
    Future<void> runTurnToIdle({required String threadId}) async {
      final idle = plugin.events.firstWhere((event) => event is BridgeSseSessionIdle && event.sessionID == threadId);
      await runTurn(threadId: threadId);
      await idle.timeout(const Duration(seconds: 1));
    }

    test("a release lets go of a thread at once, and the next prompt resumes it", () async {
      await runTurnToIdle(threadId: "t-handover");

      expect(await plugin.releaseSession(sessionId: "t-handover"), PluginSessionRelease.released);
      expect(fake.unsubscribedThreadIds, ["t-handover"]);

      await sendPrompt(threadId: "t-handover");
      expect(fake.sentThreadIdsFor(method: "thread/resume"), ["t-handover", "t-handover"]);
    });

    test("a release keeps a thread whose turn or background command still runs", () async {
      await startTurn(threadId: "t-running");
      fake.backgroundTerminals["t-terminal"] = [
        {"itemId": "item-1", "processId": "41", "command": "npm run dev", "cwd": "/work/sample"},
      ];
      await runTurnToIdle(threadId: "t-terminal");

      expect(await plugin.releaseSession(sessionId: "t-running"), PluginSessionRelease.kept);
      expect(await plugin.releaseSession(sessionId: "t-terminal"), PluginSessionRelease.kept);
      // A thread this connection never loaded has nothing to release.
      expect(await plugin.releaseSession(sessionId: "t-unknown"), PluginSessionRelease.notHeld);

      expect(fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list"), contains("t-terminal"));
      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("a release keeps a thread when Codex refuses the unsubscribe or cannot list background commands", () async {
      await runTurnToIdle(threadId: "t-refused");
      fake.errors["thread/unsubscribe"] = (code: -32603, message: "internal error");
      expect(await plugin.releaseSession(sessionId: "t-refused"), PluginSessionRelease.kept);

      await runTurnToIdle(threadId: "t-old");
      fake.errors["thread/backgroundTerminals/list"] = (code: -32601, message: "method not found");
      expect(await plugin.releaseSession(sessionId: "t-old"), PluginSessionRelease.kept);
      // The idle sweep may retry the refused one; nothing unsubscribes the other.
      expect(fake.unsubscribedThreadIds, everyElement("t-refused"));
    });

    test("a release under way when the connection drops does nothing on the next one", () async {
      await runTurnToIdle(threadId: "t-dropped");
      final listGate = Completer<void>();
      fake.heldReplies["thread/backgroundTerminals/list"] = listGate.future;
      final release = plugin.releaseSession(sessionId: "t-dropped");
      await _eventually(condition: () => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").isNotEmpty);

      await fake.dropConnection();
      // A request on the next connection does not wait on the old release.
      expect(
        await plugin.releaseSession(sessionId: "t-dropped").timeout(const Duration(seconds: 1)),
        PluginSessionRelease.notHeld,
      );
      listGate.complete();
      expect(await release, isNot(PluginSessionRelease.released));
      expect(fake.unsubscribedThreadIds, isEmpty);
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

      await _eventually(
        condition: () => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").contains("t-terminal"),
      );
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("keeps a thread when Codex can't list its background commands", () async {
      fake.errors["thread/backgroundTerminals/list"] = (code: -32603, message: "internal error");
      await runTurn(threadId: "t-unknown");

      await _eventually(
        condition: () => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").contains("t-unknown"),
      );
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("releases an idle thread while another thread's turn keeps running", () async {
      await runTurn(threadId: "t-quiet");
      await startTurn(threadId: "t-busy");

      await _eventually(condition: () => fake.unsubscribedThreadIds.contains("t-quiet"));
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, ["t-quiet"]);
    });

    test("keeps a thread while a sub-agent below it runs", () async {
      await runTurn(threadId: _parentId);
      fake.pushNotification(
        method: "turn/started",
        params: {
          "threadId": _subAgentId,
          "turn": {"id": "turn-$_subAgentId", "status": "inProgress"},
        },
      );

      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("never releases a sub-agent thread on its own", () async {
      await runTurn(threadId: _subAgentId);
      await runTurn(threadId: _parentId);

      await _eventually(condition: () => fake.unsubscribedThreadIds.contains(_parentId));
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, [_parentId]);
    });

    test("keeps a thread while a side question samples it", () async {
      final answerGate = Completer<void>();
      fake.heldReplies["thread/sample"] = answerGate.future;
      await runTurn(threadId: "t-side");
      final answer = plugin.askSideQuestion(accountId: null, sessionId: "t-side", question: "why?", history: const []);
      await _eventually(condition: () => fake.sentThreadIdsFor(method: "thread/sample").isNotEmpty);

      await outlastIdleTimeout();
      expect(fake.unsubscribedThreadIds, isEmpty);

      answerGate.complete();
      await answer;
      await _eventually(condition: () => fake.unsubscribedThreadIds.contains("t-side"));
    });

    test("resumes a thread only after its unsubscribe is answered", () async {
      final unsubscribeGate = Completer<void>();
      fake.heldReplies["thread/unsubscribe"] = unsubscribeGate.future;
      await runTurn(threadId: "t-race");
      await _eventually(condition: () => fake.unsubscribedThreadIds.contains("t-race"));

      final prompt = sendPrompt(threadId: "t-race");
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(fake.sentThreadIdsFor(method: "thread/resume"), ["t-race"]);

      unsubscribeGate.complete();
      await prompt;
      expect(fake.sentThreadIdsFor(method: "thread/resume"), ["t-race", "t-race"]);
      expect(fake.replied.lastIndexOf("thread/unsubscribe"), lessThan(fake.replied.lastIndexOf("thread/resume")));
    });

    test("sends no unsubscribe when a prompt arrives while background commands are listed", () async {
      final listGate = Completer<void>();
      fake.heldReplies["thread/backgroundTerminals/list"] = listGate.future;
      await runTurn(threadId: "t-busy-again");
      await _eventually(condition: () => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").isNotEmpty);

      await sendPrompt(threadId: "t-busy-again");
      listGate.complete();
      await Future<void>.delayed(_idleTimeout ~/ 2);

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("sends no unsubscribe when the connection drops while background commands are listed", () async {
      final listGate = Completer<void>();
      fake.heldReplies["thread/backgroundTerminals/list"] = listGate.future;
      await runTurn(threadId: "t-dropped");
      await _eventually(condition: () => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").isNotEmpty);

      await fake.dropConnection();
      listGate.complete();
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("sends no unsubscribe when the plugin is disposed while background commands are listed", () async {
      final listGate = Completer<void>();
      fake.heldReplies["thread/backgroundTerminals/list"] = listGate.future;
      await runTurn(threadId: "t-disposed");
      await _eventually(condition: () => fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").isNotEmpty);

      await plugin.dispose();
      listGate.complete();
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
    });

    test("keeps the thread loaded and retries later when the unsubscribe fails", () async {
      fake.errors["thread/unsubscribe"] = (code: -32603, message: "internal error");
      await runTurn(threadId: "t-failed");
      await _eventually(condition: () => fake.replied.contains("thread/unsubscribe"));
      await Future<void>.delayed(Duration.zero);

      await sendPrompt(threadId: "t-failed");
      expect(fake.sentThreadIdsFor(method: "thread/resume"), ["t-failed"]);

      fake.pushNotification(
        method: "turn/completed",
        params: {
          "threadId": "t-failed",
          "turn": {"id": "turn-t-failed", "status": "completed"},
        },
      );
      await _eventually(condition: () => fake.unsubscribedThreadIds.length >= 2);
    });

    test("resumes on a new connection while the old connection's unsubscribe is unanswered", () async {
      fake.heldReplies["thread/unsubscribe"] = Completer<void>().future;
      await runTurn(threadId: "t-reconnect");
      await _eventually(condition: () => fake.unsubscribedThreadIds.contains("t-reconnect"));

      await fake.dropConnection();
      await sendPrompt(threadId: "t-reconnect").timeout(const Duration(seconds: 2));

      expect(fake.sentThreadIdsFor(method: "thread/resume", connection: 2), ["t-reconnect"]);
      await sendPrompt(threadId: "t-reconnect");
      expect(fake.sentThreadIdsFor(method: "thread/resume", connection: 2), ["t-reconnect"]);
    });

    test("releases a thread Codex already unloaded", () async {
      fake.errors["thread/backgroundTerminals/list"] = (code: -32600, message: "thread not found: t-gone");
      await runTurn(threadId: "t-gone");

      await _eventually(condition: () => fake.unsubscribedThreadIds.contains("t-gone"));
    });

    test("stops releasing, once, on a Codex without the background-command list", () async {
      fake.errors["thread/backgroundTerminals/list"] = (code: -32601, message: "method not found");
      await runTurn(threadId: "t-old-1");
      await runTurn(threadId: "t-old-2");

      await _eventually(condition: () => fake.replied.contains("thread/backgroundTerminals/list"));
      await outlastIdleTimeout();
      await outlastIdleTimeout();

      expect(fake.unsubscribedThreadIds, isEmpty);
      expect(fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list"), hasLength(lessThanOrEqualTo(2)));
      final listedBefore = fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list").length;
      await outlastIdleTimeout();
      expect(fake.sentThreadIdsFor(method: "thread/backgroundTerminals/list"), hasLength(listedBefore));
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

Future<void> _eventually({required bool Function() condition}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 3));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) fail("condition not met within 3 s");
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

/// Answers the app-server requests the release path sends, by method.
class _FakeAppServer({required final HttpServer _server}) {
  static Future<_FakeAppServer> start() async {
    final fake = _FakeAppServer(server: await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    fake._server.transform(WebSocketTransformer()).listen(fake._accept);
    return fake;
  }

  int get port => _server.port;

  /// Connections accepted so far; each reconnect opens a new one.
  int connections = 0;
  WebSocket? _socket;

  void _accept(WebSocket socket) {
    connections++;
    _socket = socket;
    final connection = connections;
    socket.listen((frame) => unawaited(_onClientFrame(frame: frame, connection: connection, reply: socket)));
  }

  /// Closes the current connection from the app-server's side.
  Future<void> dropConnection() async {
    await _socket?.close(WebSocketStatus.goingAway);
    // Lets the plugin see the drop before the test's next request.
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }

  Future<void> close() async {
    await _socket?.close();
    await _server.close(force: true);
  }

  final List<({String method, Map<String, dynamic> params, int connection})> _sent = [];

  /// Background terminals `thread/backgroundTerminals/list` reports, by thread.
  final Map<String, List<Map<String, Object?>>> backgroundTerminals = {};

  /// JSON-RPC errors to answer, by method.
  final Map<String, ({int code, String message})> errors = {};

  /// Replies held until their future completes, by method.
  final Map<String, Future<void>> heldReplies = {};

  /// Methods in the order their replies went out.
  final List<String> replied = [];

  List<String> sentThreadIdsFor({required String method, int? connection}) => [
    for (final frame in _sent)
      if (frame.method == method && (connection == null || frame.connection == connection))
        frame.params["threadId"] as String,
  ];

  List<String> get unsubscribedThreadIds => sentThreadIdsFor(method: "thread/unsubscribe");

  void pushNotification({required String method, required Map<String, dynamic> params}) {
    _socket?.add(jsonEncode({"jsonrpc": "2.0", "method": method, "params": params}));
  }

  void pushServerRequest({required Object id, required String method, required Map<String, dynamic> params}) {
    _socket?.add(jsonEncode({"jsonrpc": "2.0", "id": id, "method": method, "params": params}));
  }

  Future<void> _onClientFrame({
    required Object? frame,
    required int connection,
    required WebSocket reply,
  }) async {
    if (frame is! String) return;
    final decoded = jsonDecode(frame) as Map<String, dynamic>;
    final method = decoded["method"] as String?;
    final id = decoded["id"] as Object?;
    if (method == null || id == null) return;
    final params = (decoded["params"] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    _sent.add((method: method, params: params, connection: connection));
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
      "thread/backgroundTerminals/list" => {
        "data": backgroundTerminals[threadId] ?? const <Object?>[],
        "nextCursor": null,
      },
      "thread/unsubscribe" => {"status": "unsubscribed"},
      "thread/loaded/list" => {"data": <Object?>[]},
      "thread/turns/list" => {
        "data": [
          {"id": "turn-$threadId"},
        ],
      },
      "thread/sample" => {"text": "an answer"},
      _ => null,
    };
    final error = errors[method] ?? (result == null ? (code: -32601, message: "unsupported $method") : null);
    await heldReplies[method];
    if (reply.readyState != WebSocket.open) return;
    replied.add(method);
    reply.add(
      jsonEncode({
        "jsonrpc": "2.0",
        "id": id,
        if (error != null) "error": {"code": error.code, "message": error.message} else "result": result,
      }),
    );
    // The bridge's threads unload as soon as they are idle with no
    // subscriber, and Codex tells every connection.
    if (method == "thread/unsubscribe" && error == null) {
      pushNotification(method: "thread/closed", params: {"threadId": threadId});
    }
  }
}
