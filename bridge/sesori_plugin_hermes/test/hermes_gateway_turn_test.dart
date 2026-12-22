import "dart:io";

import "package:acp_plugin/acp_testing.dart";
import "package:hermes_plugin/hermes_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/fake_hermes_gateway.dart";
import "support/hermes_plugin_fixture.dart";
import "support/memory_host_json_store.dart";

void main() {
  late FakeHermesGateway gateway;
  late MemoryHostJsonStore startedSessions;
  late FakeAcpProcess fake;
  late HermesPlugin plugin;
  late Set<Object?> answered;
  late BufferingStdout logs;

  /// Starts what one bridge run holds. The gateway and the record stay.
  void startRun({bool canAttach = true}) {
    fake = FakeAcpProcess();
    answered = {};
    plugin = buildHermesPlugin(
      fake: fake,
      gateway: gateway,
      startedSessions: startedSessions,
      canAttach: canAttach,
    );
  }

  Future<void> endRun() async {
    await plugin.dispose();
    await fake.close();
  }

  setUp(() async {
    gateway = await FakeHermesGateway.start();
    gateway.sessions["user"] = FakeGatewaySession(generation: 3, state: "running");
    startedSessions = MemoryHostJsonStore();
    logs = BufferingStdout();
    startRun();
  });

  tearDown(() async {
    await endRun();
    await gateway.close();
  });

  Future<void> answer(String method, {Map<String, dynamic>? result, Map<String, dynamic>? error}) async {
    for (var i = 0; i < 200; i++) {
      final frame = fake.written
          .where((frame) => frame["method"] == method && !answered.contains(frame["id"]))
          .firstOrNull;
      if (frame == null) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        continue;
      }
      answered.add(frame["id"]);
      fake.emit({"jsonrpc": "2.0", "id": frame["id"], "result": ?result, "error": ?error});
      return;
    }
    throw StateError("the plugin never sent $method");
  }

  Future<void> connect() async {
    final connecting = plugin.ensureConnected();
    await answer(
      "initialize",
      result: {
        "protocolVersion": 1,
        "agentCapabilities": {
          "loadSession": true,
          "sessionCapabilities": {"close": <String, dynamic>{}, "list": <String, dynamic>{}},
        },
        "authMethods": <Object>[],
      },
    );
    expect(await connecting, isTrue);
    // A start reads the running turns once; the tests count what follows.
    gateway.attaches = 0;
  }

  Future<void> create(String id) async {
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
    await answer("session/new", result: {"sessionId": id});
    await creating;
    gateway.sessions[id] = FakeGatewaySession(generation: 7, state: "running");
  }

  /// Deletes [id] and waits until its work ended; [close] answers the close.
  Future<void> delete(String id, {Future<void> Function()? close}) => IOOverrides.runZoned(() async {
    await plugin.deleteSession(id);
    final ended = plugin.deletedSessionWorkEnded(sessionId: id);
    await close?.call();
    await ended.timeout(const Duration(seconds: 5));
  }, stderr: () => logs);

  void expectNoSecretsLogged() {
    for (final secret in gateway.secrets) {
      expect(logs.text, isNot(contains(secret)));
    }
  }

  const notFound = {
    "code": -32603,
    "message": "Internal error",
    "data": {"details": "not_found"},
  };

  test("a close refused as not_found stops the turn on the gateway and leaves the user's own running", () async {
    await connect();
    await create("mine");
    await delete("mine", close: () => answer("session/close", error: notFound));

    expect(gateway.sessions["mine"]?.state, "idle");
    expect(gateway.sessions["user"]?.state, "running");
    expect(plugin.client, isNotNull, reason: "the process has nothing left to end");
    expect(startedSessions.files, isEmpty);
    expectNoSecretsLogged();
  });

  test("a close that ended the turn asks the gateway nothing", () async {
    await connect();
    await create("mine");
    await delete("mine", close: () => answer("session/close", result: const {}));

    expect(gateway.attaches, 0);
    expect(startedSessions.files, isEmpty);
  });

  test("a turn of an earlier bridge run is stopped, without loading the session", () async {
    await connect();
    await create("mine");
    await endRun();
    expect(startedSessions.files, hasLength(1), reason: "the record outlives the run");
    startRun();

    await delete("mine");
    expect(gateway.sessions["mine"]?.state, "idle");
    expect(gateway.sessions["user"]?.state, "running");
    expect(startedSessions.files, isEmpty);
  });

  test("a session Sesori did not start is sent nothing, and the log says why", () async {
    await delete("user");
    expect(gateway.attaches, 0);
    expect(gateway.sessions["user"]?.state, "running");
    expect(logs.text, allOf(contains("user"), contains("no record that Sesori started")));
  });

  test("a Hermes without gateway attach is asked nothing, and the log says why", () async {
    await endRun();
    startRun(canAttach: false);
    await connect();
    await create("mine");
    await delete("mine", close: () => answer("session/close", error: notFound));

    expect(gateway.attaches, 0);
    expect(logs.text, contains("not known to have gateway attach"));
    expect(startedSessions.files, isEmpty);
  });

  test("an unknown refusal is reported and the session is still deleted", () async {
    await connect();
    await create("mine");
    gateway.refusal = "brand_new_reason";
    await delete("mine", close: () => answer("session/close", error: notFound));

    expect(logs.text, contains("session.resume refused: brand_new_reason"));
    expect(await plugin.getSessionStatuses(), isNot(contains("mine")));
    expectNoSecretsLogged();
  });

  test("ending the run sends the gateway nothing", () async {
    await connect();
    await create("mine");
    await endRun();
    expect(gateway.attaches, 0);
    startRun();
  });

  group("a turn that outlived the bridge run that started it", () {
    /// Kills the run while "mine" works, and connects the next one.
    Future<void> restart() async {
      await connect();
      await create("mine");
      await endRun();
      startRun();
      await connect();
    }

    Future<void> eventually(Future<bool> Function() condition) async {
      for (var i = 0; i < 200; i++) {
        if (await condition()) return;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      throw StateError("the condition never held");
    }

    Future<bool> isIdle() async => (await plugin.getSessionStatuses())["mine"] == const PluginSessionStatus.idle();

    /// Until the plugin listens for the turn's end.
    Future<void> followed() => eventually(() async => gateway.sent("session.resume").isNotEmpty);

    Future<void> send(String text) => plugin.sendPrompt(
      accountId: null,
      sessionId: "mine",
      promptId: "prompt-1",
      parts: [PluginPromptPart.text(text: text)],
      origin: PluginPromptOrigin.user,
      variant: null,
      fastMode: false,
      agent: null,
      model: null,
    );

    Iterable<Map<String, dynamic>> prompts() => fake.written.where((frame) => frame["method"] == "session/prompt");

    Future<PluginAbortResult> stop() => plugin.abortSession(
      sessionId: "mine",
      subAgents: PluginAbortSubAgentPolicy.confirm,
      useAtomicStop: false,
      knownSubAgentSessionIds: const {},
    );

    test("keeps its session busy, and the message behind it goes out once when it ends", () async {
      await restart();
      expect(await plugin.getSessionStatuses(), {"mine": const PluginSessionStatus.busy()});
      await expectLater(plugin.getSessionMessages("mine"), throwsA(isA<PluginSessionHistoryBusyException>()));
      await send("next");
      await followed();
      expect(prompts(), isEmpty);
      expect(gateway.sent("session.resume").map((request) => request["params"]), [
        {"session_id": "mine"},
      ]);

      gateway.endTurn("mine");
      await answer(
        "session/list",
        result: {
          "sessions": [
            {"sessionId": "mine", "cwd": "/repo"},
          ],
        },
      );
      await answer("session/load", result: const {});
      await answer("session/prompt", result: {"stopReason": "end_turn"});
      await eventually(isIdle);
      expect(prompts(), hasLength(1));
      expect(gateway.sessions["user"]?.state, "running");
      expectNoSecretsLogged();
    });

    test("is still followed after the gateway drops the connection or fails to answer", () async {
      await restart();
      await followed();
      await gateway.dropConnections();
      await eventually(() async => gateway.sent("session.resume").length == 2);
      expect(await isIdle(), isFalse);
      gateway.refusal = "brand_new_reason";
      await gateway.dropConnections();
      await eventually(() async => gateway.sent("session.resume").length == 3);
      gateway.refusal = null;
      expect(await isIdle(), isFalse);
      await Future<void>.delayed(const Duration(seconds: 2));
      await eventually(() async => gateway.sent("session.resume").length == 4);

      gateway.endTurn("mine");
      await eventually(isIdle);
    });

    test("a stop ends it and drops the message behind it", () async {
      await restart();
      await send("next");
      await followed();

      expect(await stop(), isA<PluginAbortAccepted>());
      await eventually(isIdle);
      expect(gateway.sessions["mine"]?.state, "idle");
      expect(gateway.sessions["user"]?.state, "running");
      expect(prompts(), isEmpty);
      // Hermes refuses the next prompt of an idle session that got a cancel.
      expect(fake.written.where((frame) => frame["method"] == "session/cancel"), isEmpty);
    });

    test("an unconfirmed stop is refused and keeps everything", () async {
      await restart();
      await send("next");
      await followed();
      gateway.refusal = "brand_new_reason";

      final result = await IOOverrides.runZoned(stop, stderr: () => logs);
      expect(
        result,
        isA<PluginAbortNotPerformed>().having((r) => r.reason, "reason", PluginAbortRefusalReason.turnStopUnconfirmed),
      );
      expect(await isIdle(), isFalse);
      expect(await plugin.getQueuedPrompts(sessionId: "mine"), hasLength(1));
      expectNoSecretsLogged();
    });

    test("reports the message behind it as never sent when the plugin closes, run after run", () async {
      await restart();
      for (var run = 0; run < 2; run++) {
        final hold = RecordingPromptHold();
        plugin.takePromptHold(promptId: "prompt-1", hold: hold);
        await send("next");
        final reach = plugin.sesoriPromptReachesAgent(sessionId: "mine", promptId: "prompt-1");
        await followed();
        await endRun();
        expect(await reach, PluginSesoriPromptReach.failed);
        // So the bridge knows Hermes has none of it, and sends it in the next run.
        expect(hold.handOvers, 0);
        expect(prompts(), isEmpty);
        startRun();
        await connect();
      }
    });

    test("that is gone leaves its session idle", () async {
      await connect();
      await create("mine");
      await endRun();
      gateway.state = "absent";
      startRun();
      await connect();
      expect(await plugin.getSessionStatuses(), isEmpty);
    });
  });
}
