import "package:acp_plugin/acp_testing.dart";
import "package:cursor_plugin/cursor_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/memory_host_json_store.dart";

const String _file = "sesori-server-names.json";

void main() {
  late MemoryHostJsonStore store;
  late RecordingSesoriMcpAccess access;
  late List<_Run> runs;

  setUp(() {
    store = MemoryHostJsonStore();
    access = RecordingSesoriMcpAccess(enabled: true);
    runs = [];
  });

  tearDown(() async {
    for (final run in runs) {
      await run.stop();
    }
  });

  /// One run of the plugin over [store], connected to its own Cursor process.
  Future<_Run> start() async {
    final process = FakeAcpProcess();
    final plugin = CursorPlugin(
      sesoriMcp: access,
      launchDirectory: "/repo",
      apiEndpoint: null,
      processFactory: (_) async => process,
      sessionCleanupService: _FakeCleanup(),
      workspaceTrust: _FakeTrust(),
      sesoriServerNames: await CursorSesoriServerNameRepository.load(store: store),
    );
    final run = _Run(plugin: plugin, process: process);
    runs.add(run);
    await run.connect();
    return run;
  }

  test("a session keeps its server name after a restart, with a new token", () async {
    final before = await start();
    final created = await before.create(sessionId: "s1");
    expect(created.name, matches(RegExp(r"^sesori_bridge_[0-9a-f]{12}$")));
    await before.stop();

    final after = await start();
    final loaded = await after.load(sessionId: "s1");

    expect(loaded.name, created.name);
    expect(created.authorization, "Bearer token-1");
    expect(loaded.authorization, "Bearer token-2");
    access.connectedTokens.add("token-2");
    expect(await after.asks(sessionId: "s1", title: "${created.name}-list_tasks: list_tasks"), isFalse);
  });

  test("a session from before names were kept gets one, and keeps it", () async {
    final first = await start();
    final name = (await first.load(sessionId: "old")).name;
    await first.stop();

    expect((await (await start()).load(sessionId: "old")).name, name);
  });

  test("each session gets a name of its own", () async {
    final run = await start();
    final one = await run.create(sessionId: "s1");
    final two = await run.create(sessionId: "s2");
    access.connectedTokens.addAll(["token-1", "token-2"]);

    expect(two.name, isNot(one.name));
    expect(await run.asks(sessionId: "s1", title: "${two.name}-list_tasks: list_tasks"), isTrue);
  });

  test("a tool under the kept name asks until this launch's connection is complete", () async {
    final before = await start();
    final name = (await before.create(sessionId: "s1")).name;
    access.connectedTokens.add("token-1");
    expect(await before.asks(sessionId: "s1", title: "$name-list_tasks: list_tasks"), isFalse);
    await before.stop();

    // Another server has the name here: this launch never connected.
    final after = await start();
    await after.load(sessionId: "s1");

    expect(await after.asks(sessionId: "s1", title: "$name-list_tasks: list_tasks"), isTrue);
  });

  test("a tool under a similar name asks", () async {
    final run = await start();
    final name = (await run.create(sessionId: "s1")).name;
    access.connectedTokens.add("token-1");

    for (final similar in [
      "sesori_bridge",
      name.toUpperCase(),
      "${name}0",
      "$name-",
      "$name ",
      "$name-list_tasks",
      " $name",
      "my-$name",
      name.substring(0, name.length - 1),
      name.replaceAll("_", "-"),
    ]) {
      expect(
        await run.asks(sessionId: "s1", title: "$similar-list_tasks: list_tasks"),
        isTrue,
        reason: "'$similar'",
      );
    }
    expect(await run.asks(sessionId: "s1", title: "$name-list_tasks: list_tasks"), isFalse);
  });

  for (final (how, delete) in [
    ("deleting the session", (_Run run) => run.plugin.deleteSession("s1")),
    ("cleaning up its storage", (_Run run) => run.plugin.deletePersistedSession(backendSessionId: "s1")),
  ]) {
    test("$how drops its name and leaves the others", () async {
      final before = await start();
      final gone = (await before.create(sessionId: "s1")).name;
      final kept = (await before.create(sessionId: "s2")).name;

      await delete(before);
      await before.stop();

      expect(store.files[_file], allOf(isNot(contains(gone)), contains(kept)));
    });
  }

  test("the names stay out of the logs, also when their file is damaged or can't be written", () async {
    final logged = <String>[];
    final (sink, level) = (Log.sink, Log.level);
    Log.sink = logged.add;
    Log.level = LogLevel.verbose;
    addTearDown(() {
      Log.sink = sink;
      Log.level = level;
    });

    final run = await start();
    final name = (await run.create(sessionId: "s1")).name;
    await run.asks(sessionId: "s1", title: "$name-list_tasks: list_tasks");
    await run.stop();
    store.files[_file] = '{"names": {"s1": "$name"';
    await CursorSesoriServerNameRepository.load(store: store);
    final unwritable = await CursorSesoriServerNameRepository.load(store: _UnwritableStore());
    unwritable.keep(sessionId: "s1", serverName: name);
    await unwritable.flush();
    Log.w("${SesoriMcpLaunch(serverName: name, url: "u", token: "t", carriesAgentTools: true)}");

    expect(logged, hasLength(greaterThanOrEqualTo(3)));
    expect(logged.join("\n"), isNot(contains(name)));
  });

  test("a damaged file counts as empty, and a name of another shape is not used", () async {
    store.files[_file] = "not json";
    expect((await CursorSesoriServerNameRepository.load(store: store)).nameOf(sessionId: "s1"), isNull);

    store.files[_file] = '{"names": {"s1": "sesori_bridge", "s2": "sesori_bridge_0a1b2c3d4e5f"}}';
    final names = await CursorSesoriServerNameRepository.load(store: store);
    expect(names.nameOf(sessionId: "s1"), isNull);
    expect(names.nameOf(sessionId: "s2"), "sesori_bridge_0a1b2c3d4e5f");
  });
}

typedef _SentServer = ({String name, String authorization});

class _Run({required final CursorPlugin plugin, required final FakeAcpProcess process}) {
  final Set<Object?> _handled = {};
  int _permissions = 0;
  bool _stopped = false;

  Future<void> connect() async {
    final connecting = plugin.ensureConnected();
    await _respond(
      method: "initialize",
      result: const {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": <Object?>[],
      },
    );
    expect(await connecting, isTrue);
  }

  Future<_SentServer> create({required String sessionId}) async {
    final creating = plugin.createSession(
      accountId: null,
      origin: PluginPromptOrigin.user,
      fastMode: false,
      directory: "/repo",
      parentSessionId: null,
      parts: const [],
      userVisibleText: null,
      variant: null,
      agent: null,
      model: null,
    );
    final server = _server(await _respond(method: "session/new", result: {"sessionId": sessionId}));
    await creating;
    return server;
  }

  /// Loads [sessionId] by sending it a prompt.
  Future<_SentServer> load({required String sessionId}) async {
    final sending = plugin.sendPrompt(
      accountId: null,
      origin: PluginPromptOrigin.user,
      fastMode: false,
      promptId: "prompt-$sessionId",
      sessionId: sessionId,
      parts: const [PluginPromptPart.text(text: "hi")],
      variant: null,
      agent: null,
      model: null,
    );
    final server = _server(await _respond(method: "session/load", result: {"sessionId": sessionId}));
    await _respond(method: "session/prompt", result: const {"stopReason": "end_turn"});
    await sending;
    return server;
  }

  /// Whether Cursor's permission request titled [title] reaches the user
  /// rather than being answered.
  Future<bool> asks({required String sessionId, required String title}) async {
    final id = "permission-${_permissions++}";
    final asked = <BridgeSsePermissionAsked>[];
    final events = plugin.events.listen((event) {
      if (event is BridgeSsePermissionAsked) asked.add(event);
    });
    process.emit({
      "jsonrpc": "2.0",
      "id": id,
      "method": "session/request_permission",
      "params": {
        "sessionId": sessionId,
        "toolCall": {"toolCallId": "call-$id", "title": title, "kind": "other", "status": "pending"},
        "options": [
          {"optionId": "allow-once", "name": "Allow once", "kind": "allow_once"},
          {"optionId": "reject-once", "name": "Reject", "kind": "reject_once"},
        ],
      },
    });
    await _pump();
    await events.cancel();
    final answered = process.written.any((frame) => frame["id"] == id);
    expect(asked, hasLength(answered ? 0 : 1));
    return !answered;
  }

  Future<void> stop() async {
    if (_stopped) return;
    _stopped = true;
    await plugin.dispose();
    await process.close();
  }

  Future<void> _pump() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// Answers the next [method] frame with [result], and returns its params.
  Future<Map<String, dynamic>> _respond({required String method, required Map<String, dynamic> result}) async {
    for (var i = 0; i < 400; i++) {
      for (final frame in process.written) {
        if (frame["method"] != method || !_handled.add(frame["id"])) continue;
        process.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
        await _pump();
        return switch (frame["params"]) {
          final Map<String, dynamic> params => params,
          _ => const {},
        };
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    throw StateError("Cursor never got a '$method' frame");
  }

  _SentServer _server(Map<String, dynamic> params) => switch (params["mcpServers"]) {
    [{"name": final String name, "headers": [{"value": final String authorization}]}] => (
      name: name,
      authorization: authorization,
    ),
    final other => throw StateError("expected one MCP server, got $other"),
  };
}

class _UnwritableStore() extends MemoryHostJsonStore {
  @override
  Future<void> writeRestricted({required String name, required String contents}) async =>
      throw StateError("cannot write $contents");
}

class _FakeTrust() implements CursorWorkspaceTrustService {
  @override
  Future<void> trust({required String directory}) async {}
}

class _FakeCleanup() implements CursorSessionCleanupService {
  @override
  Future<void> deletePersistedSession({required String backendSessionId}) async {}
}
