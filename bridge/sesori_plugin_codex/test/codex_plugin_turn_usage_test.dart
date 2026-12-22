import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/codex_plugin_test_factory.dart";

void main() {
  test("the plugin reports each captured turn's usage once, failed and interrupted ones included", () async {
    final codexHome = Directory.systemTemp.createTempSync("codex-home-turn-usage-");
    addTearDown(() => codexHome.delete(recursive: true));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    final connected = Completer<WebSocket>();
    server.listen((request) async {
      final socket = await WebSocketTransformer.upgrade(request);
      connected.complete(socket);
      socket.listen((frame) {
        final request = jsonDecode(frame as String) as Map<String, dynamic>;
        final id = request["id"];
        final Object result = switch (request["method"]) {
          "initialize" => const {"userAgent": "codex-cli/0.178.0"},
          "config/read" => const {"config": <String, Object?>{}},
          "thread/start" => const {
            "thread": {"id": "thread-1", "cwd": "/repo/example"},
          },
          "turn/start" => const {
            "turn": {"id": "turn-1", "status": "inProgress"},
          },
          _ => const <String, Object?>{},
        };
        if (id != null) socket.add(jsonEncode({"jsonrpc": "2.0", "id": id, "result": result}));
      });
    });
    final plugin = createInjectedCodexPlugin(
      serverUrl: "ws://127.0.0.1:${server.port}",
      environment: {"CODEX_HOME": codexHome.path},
      projectCwd: "/repo/example",
      clientFactory: null,
      keepaliveInterval: const Duration(seconds: 30),
      toolOutcomeRepository: createMemoryCodexToolOutcomeRepository(),
      runtimeExit: runningCodexRuntime,
    );
    addTearDown(plugin.dispose);
    await plugin.initialize();
    await plugin.createSession(
      accountId: null,
      directory: "/repo/example",
      parentSessionId: null,
      parts: const [PluginPromptPart.text(text: "synthetic")],
      origin: PluginPromptOrigin.user,
      userVisibleText: null,
      variant: null,
      fastMode: false,
      agent: null,
      model: null,
    );

    final counts = plugin.events
        .where((event) => event is BridgeSseTurnUsage)
        .cast<BridgeSseTurnUsage>()
        .map((event) => event.usage)
        .map((usage) => [usage.inputTokens, usage.cacheReadTokens, usage.cacheWriteTokens, usage.outputTokens])
        .take(6)
        .toList();
    // Codex 0.178.0, in order: completed, completed, interrupted while a tool
    // ran, interrupted mid-reply, failed on its first call, failed after a call
    // (400), failed after a call (429), completed.
    final socket = await connected.future;
    File("test/fixtures/codex_turn_usage/run_1.jsonl").readAsLinesSync().forEach(socket.add);

    expect(await counts.timeout(const Duration(seconds: 10)), [
      [10464, 18267, 0, 84],
      [17, 14426, 0, 5],
      [35, 14440, 0, 108],
      // Nothing for the reply cut off mid-way or the call that failed outright.
      [98, 14688, 0, 79],
      [146, 14783, 0, 79],
      [138, 14926, 0, 5],
    ]);
  });
}
