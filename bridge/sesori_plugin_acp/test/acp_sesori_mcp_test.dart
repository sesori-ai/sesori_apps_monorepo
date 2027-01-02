import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// Every session the live process activates carries Sesori's MCP server, one
/// launch per session; probes and the short-lived history process carry none.
void main() {
  group("AcpPlugin Sesori MCP server", () {
    late List<FakeAcpProcess> fakes;
    late RecordingSesoriMcpAccess access;
    late AcpPlugin plugin;

    _SesoriMcpTestPlugin buildPlugin({
      required bool replaysOnLiveProcess,
      bool takesSesoriServer = true,
      String? launchServerName,
      Duration releaseReloadWait = const Duration(minutes: 1),
    }) {
      final configurationTracker = AcpSessionConfigurationTracker();
      final childSessionTracker = AcpChildSessionTracker();
      return _SesoriMcpTestPlugin(
        replaysOnLiveProcess: replaysOnLiveProcess,
        id: "acp",
        agentDisplayName: "ACP",
        launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: ["acp"]),
        launchDirectory: "/repo",
        eventMapper: AcpEventMapper(
          launchDirectory: "/repo",
          pluginId: "acp",
          configurationTracker: configurationTracker,
          childSessions: childSessionTracker,
        ),
        childSessionTracker: childSessionTracker,
        commandTracker: AcpCommandTracker(selectionCommands: const {}),
        processFactory: (_) async {
          final fake = FakeAcpProcess();
          fakes.add(fake);
          return fake;
        },
        sesoriMcp: takesSesoriServer ? access : null,
        launchServerName: launchServerName,
        releaseReloadWait: releaseReloadWait,
      );
    }

    setUp(() {
      fakes = [];
      access = RecordingSesoriMcpAccess(enabled: true);
    });

    tearDown(() async {
      await plugin.dispose();
      for (final fake in fakes) {
        await fake.close();
      }
    });

    Future<Map<String, dynamic>> waitForFrame(FakeAcpProcess Function() fake, String method) async {
      for (var i = 0; i < 400; i++) {
        if (fakes.isNotEmpty) {
          final matches = fake().written.where((f) => f["method"] == method);
          if (matches.isNotEmpty) return matches.last;
        }
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      throw StateError("agent never wrote a '$method' frame");
    }

    Future<Map<String, dynamic>> respond(
      FakeAcpProcess Function() fake,
      String method,
      Map<String, dynamic> result,
    ) async {
      final frame = await waitForFrame(fake, method);
      fake().emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
      await Future<void>.delayed(Duration.zero);
      return (frame["params"] as Map).cast<String, dynamic>();
    }

    FakeAcpProcess live() => fakes.first;

    Future<void> connect({Map<String, dynamic> capabilities = const {"loadSession": true}}) async {
      final connecting = plugin.ensureConnected();
      await respond(live, "initialize", {
        "protocolVersion": 1,
        "agentCapabilities": capabilities,
        "authMethods": <Object?>[],
      });
      expect(await connecting, isTrue);
    }

    Future<Map<String, dynamic>> create(String sessionId) async {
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
      await waitForFrame(live, "session/new");
      // The token is bound only once the agent has named the session.
      expect(access.binds, isEmpty);
      final params = await respond(live, "session/new", {"sessionId": sessionId});
      await creating;
      return params;
    }

    Map<String, dynamic> httpServer(String token) => {
      "type": "http",
      "name": sesoriMcpServerName,
      "url": RecordingSesoriMcpAccess.url,
      "headers": [
        {"name": "Authorization", "value": "Bearer $token"},
      ],
    };

    test("session/new carries the server with its token in a header, bound to the new session", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();

      final params = await create("s1");

      expect(params["mcpServers"], [httpServer("token-1")]);
      expect(params["_meta"], {"skills": RecordingSesoriMcpAccess.skills.pluginRoot});
      expect(access.binds, [("token-1", "s1")]);
    });

    test("a live-process history reload re-sends the session's own launch", () async {
      plugin = buildPlugin(replaysOnLiveProcess: true);
      await connect();
      await create("s1");

      final loading = plugin.getSessionMessages("s1");
      final params = await respond(live, "session/load", {"sessionId": "s1"});
      await loading;

      expect(params["mcpServers"], [httpServer("token-1")]);
      expect(access.minted, 1);
    });

    test(
      "a session loaded after the harness stopped offering Sesori's server gets none, not its cached launch",
      () async {
        final testPlugin = buildPlugin(replaysOnLiveProcess: true);
        plugin = testPlugin;
        await connect();
        await create("s1");
        access.connectedTokens.add("token-1");

        testPlugin.offers = false;
        final loading = plugin.getSessionMessages("s1");
        final params = await respond(live, "session/load", {"sessionId": "s1"});
        await loading;

        expect(params["mcpServers"], isEmpty);
        expect(plugin.holdsSesoriServer(sessionId: "s1"), isFalse);
        expect(access.minted, 1);
        // Nothing to reload it with, so a release holds nothing.
        expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.notHeld);
        expect(access.minted, 1);
      },
    );

    test("a session holds Sesori's server only once its harness connected with the launch", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();
      await create("s1");

      // Sent but never initialized, as when the harness fails to load it.
      expect(plugin.holdsSesoriServer(sessionId: "s1"), isFalse);

      access.connectedTokens.add("token-1");
      expect(plugin.holdsSesoriServer(sessionId: "s1"), isTrue);
      expect(plugin.holdsSesoriServer(sessionId: "other"), isFalse);
    });

    test("a harness that renames its launch gets that server name, and reports it once connected", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false, launchServerName: "sesori_bridge_0a1b2c3d4e5f");
      await connect();

      final params = await create("s1");

      expect((params["mcpServers"] as List).single, containsPair("name", "sesori_bridge_0a1b2c3d4e5f"));
      expect(access.binds, [("token-1", "s1")]);
      expect(plugin.connectedSesoriServerName(sessionId: "s1"), isNull);
      access.connectedTokens.add("token-1");
      expect(plugin.connectedSesoriServerName(sessionId: "s1"), "sesori_bridge_0a1b2c3d4e5f");
    });

    test("a reload re-sending the same launch waits for the harness to connect again", () async {
      plugin = buildPlugin(replaysOnLiveProcess: true);
      await connect();
      await create("s1");
      access.connectedTokens.add("token-1");

      final loading = plugin.getSessionMessages("s1");
      await respond(live, "session/load", {"sessionId": "s1"});
      await loading;

      expect(access.resets, ["token-1"]);
      expect(plugin.holdsSesoriServer(sessionId: "s1"), isFalse);
      access.connectedTokens.add("token-1");
      expect(plugin.holdsSesoriServer(sessionId: "s1"), isTrue);
    });

    test("a prior-run session is loaded with a launch bound to it", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();

      final sending = plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "old-1",
        parts: const [PluginPromptPart.text(text: "hi")],
        variant: null,
        agent: null,
        model: null,
      );
      final params = await respond(live, "session/load", {"sessionId": "old-1"});
      await respond(live, "session/prompt", {"stopReason": "end_turn"});
      await sending;

      expect(params["mcpServers"], [httpServer("token-1")]);
      expect(params["_meta"], {"skills": RecordingSesoriMcpAccess.skills.pluginRoot});
      expect(access.binds, [("token-1", "old-1")]);
    });

    Future<void> prompt({required String sessionId, required String promptId}) => plugin.sendPrompt(
      accountId: null,
      origin: PluginPromptOrigin.user,
      fastMode: false,
      promptId: promptId,
      sessionId: sessionId,
      parts: const [PluginPromptPart.text(text: "hi")],
      variant: null,
      agent: null,
      model: null,
    );

    /// Releases [sessionId], answering the reload it makes before it returns.
    Future<(PluginSessionRelease, Map<String, dynamic>)> release(String sessionId) async {
      final releasing = plugin.releaseSession(sessionId: sessionId);
      final params = await respond(live, "session/load", {"sessionId": sessionId});
      return (await releasing, params);
    }

    Iterable<Map<String, dynamic>> written(String method) => live().written.where((frame) => frame["method"] == method);

    Future<void> untilWritten(String method, int count) async {
      for (var i = 0; i < 400 && written(method).length < count; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    test(
      "releasing an idle session loads it again before it answers, on the same process with a fresh launch",
      () async {
        plugin = buildPlugin(replaysOnLiveProcess: false);
        await connect();
        await create("s1");

        final (released, params) = await release("s1");
        expect(released, PluginSessionRelease.released);
        expect(params["mcpServers"], [httpServer("token-2")]);

        // The notice's turn then runs on the reloaded session with no load of its own.
        final sending = prompt(sessionId: "s1", promptId: "prompt-1");
        await respond(live, "session/prompt", {"stopReason": "end_turn"});
        await sending;

        expect(written("session/load"), hasLength(1));
        expect(access.binds, [("token-1", "s1"), ("token-2", "s1")]);
        expect(fakes, hasLength(1));
      },
    );

    test("releasing keeps a session with a turn running and holds nothing for one not loaded", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();
      await create("s1");

      final sending = prompt(sessionId: "s1", promptId: "prompt-1");
      await waitForFrame(live, "session/prompt");
      expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.kept);
      await respond(live, "session/prompt", {"stopReason": "end_turn"});
      await sending;

      expect(await plugin.releaseSession(sessionId: "old-1"), PluginSessionRelease.notHeld);
      expect(live().written.where((frame) => frame["method"] == "session/load"), isEmpty);
    });

    test("a released session stays resident: its history loads on the live process, with the fresh launch", () async {
      plugin = buildPlugin(replaysOnLiveProcess: true);
      await connect();
      await create("s1");

      expect((await release("s1")).$1, PluginSessionRelease.released);
      final loading = plugin.getSessionMessages("s1");
      await untilWritten("session/load", 2);
      final params = await respond(live, "session/load", {"sessionId": "s1"});
      await loading;

      expect(fakes, hasLength(1));
      expect(params["mcpServers"], [httpServer("token-2")]);
      expect(access.minted, 2);
    });

    test("deleting a released session still closes it on the live process", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(
        capabilities: {
          "loadSession": true,
          "sessionCapabilities": {"close": <String, dynamic>{}},
        },
      );
      await create("s1");

      expect((await release("s1")).$1, PluginSessionRelease.released);
      final deleting = plugin.deleteSession("s1");
      final params = await respond(live, "session/close", {});
      await deleting;

      expect(params, {"sessionId": "s1"});
    });

    test("releasing keeps a session whose sub-agent is still working", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();
      await create("s1");
      plugin.childSessionTracker.spawn(
        sessionId: "s1",
        spawn: const AcpChildSpawn(
          childSessionId: "c1",
          description: "Thing",
          agent: "worker",
          prompt: "Do it",
          isBackground: true,
        ),
        directory: "/repo",
      );

      expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.kept);
    });

    test(
      "releasing keeps a session waiting on a question, or held by a finished sub-agent's autonomous turn",
      () async {
        plugin = buildPlugin(replaysOnLiveProcess: false);
        await connect();
        await create("s1");

        live().emit({
          "jsonrpc": "2.0",
          "id": 99,
          "method": "session/request_permission",
          "params": {
            "sessionId": "s1",
            "toolCall": {"toolCallId": "tc-1", "title": "Run", "kind": "execute"},
            "options": [
              {"optionId": "opt-allow-once", "name": "Allow", "kind": "allow_once"},
            ],
          },
        });
        for (var i = 0; i < 20; i++) {
          await Future<void>.delayed(Duration.zero);
        }
        expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.kept);

        plugin.childSessionTracker.spawn(
          sessionId: "s2",
          spawn: const AcpChildSpawn(
            childSessionId: "c2",
            description: "Thing",
            agent: "worker",
            prompt: "Do it",
            isBackground: true,
          ),
          directory: "/repo",
        );
        plugin.childSessionTracker.finishAndHoldRoot(
          childSessionId: "c2",
          holdId: "wake-c2",
          status: PluginToolStatus.completed,
          output: null,
          error: null,
        );
        expect(plugin.childSessionTracker.busyChildIds(sessionId: "s2"), isEmpty);
        expect(await plugin.releaseSession(sessionId: "s2"), PluginSessionRelease.kept);
      },
    );

    void failLoad(Map<String, dynamic> load, {int code = -32000, String message = "busy"}) => live().emit({
      "jsonrpc": "2.0",
      "id": load["id"],
      "error": {"code": code, "message": message},
    });

    const closeCapable = {
      "loadSession": true,
      "sessionCapabilities": {"close": <String, dynamic>{}},
    };

    test("a failed reload answers kept, and the next release retries it with the same launch", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: closeCapable);
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      failLoad(await waitForFrame(live, "session/load"));
      expect(await releasing, PluginSessionRelease.kept);
      // A transient failure is no "already loaded" refusal: nothing is closed.
      expect(written("session/close"), isEmpty);

      final releasingAgain = plugin.releaseSession(sessionId: "s1");
      await untilWritten("session/load", 2);
      final params = await respond(live, "session/load", {"sessionId": "s1"});
      expect(await releasingAgain, PluginSessionRelease.released);
      expect(params["mcpServers"], [httpServer("token-2")]);
      expect(access.minted, 2);
    });

    test(
      "a turn racing an in-flight reload waits for it, and runs on the old tools when the reload keeps failing",
      () async {
        plugin = buildPlugin(replaysOnLiveProcess: false);
        await connect();
        await create("s1");

        final releasing = plugin.releaseSession(sessionId: "s1");
        final first = await waitForFrame(live, "session/load");
        // The bridge gave up waiting and sends the takeover notice anyway.
        final notice = prompt(sessionId: "s1", promptId: "notice");
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(written("session/prompt"), isEmpty);
        failLoad(first);
        expect(await releasing, PluginSessionRelease.kept);

        // The notice's turn tries the owed reload once more, with the same launch.
        await untilWritten("session/load", 2);
        expect((written("session/load").last["params"] as Map)["mcpServers"], [httpServer("token-2")]);
        failLoad(written("session/load").last);
        await respond(live, "session/prompt", {"stopReason": "end_turn"});
        await notice;
        expect(written("session/prompt"), hasLength(1));

        // That turn dropped the owed reload, so the next turn runs as before.
        final next = prompt(sessionId: "s1", promptId: "prompt-2");
        await untilWritten("session/prompt", 2);
        await respond(live, "session/prompt", {"stopReason": "end_turn"});
        await next;
        expect(written("session/load"), hasLength(2));
      },
    );

    test("a release that finds work started while it reached the agent answers kept without a reload", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      plugin.childSessionTracker.spawn(
        sessionId: "s1",
        spawn: const AcpChildSpawn(
          childSessionId: "c1",
          description: "Thing",
          agent: "worker",
          prompt: "Do it",
          isBackground: true,
        ),
        directory: "/repo",
      );

      expect(await releasing, PluginSessionRelease.kept);
      expect(written("session/load"), isEmpty);
    });

    test("a load that fails after the close leaves the session to load again rather than resident", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: closeCapable);
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      failLoad(await waitForFrame(live, "session/load"), code: -32602, message: "Session s1 is already loaded");
      await respond(live, "session/close", {});
      await untilWritten("session/load", 2);
      failLoad(written("session/load").last, code: -32602, message: "Invalid params");
      expect(await releasing, PluginSessionRelease.kept);

      // Not resident, so the next turn loads it before its prompt.
      final sending = prompt(sessionId: "s1", promptId: "prompt-1");
      await untilWritten("session/load", 3);
      await respond(live, "session/load", {"sessionId": "s1"});
      await respond(live, "session/prompt", {"stopReason": "end_turn"});
      await sending;
      expect(live().written.map((frame) => frame["method"]).where((m) => m != null).toList(), [
        "initialize",
        "session/new",
        "session/load",
        "session/close",
        "session/load",
        "session/load",
        "session/prompt",
      ]);
    });

    test("a session deleted while its reload runs is closed again, not brought back", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: closeCapable);
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      final load = await waitForFrame(live, "session/load");
      final deleting = plugin.deleteSession("s1");
      await respond(live, "session/close", {});
      await deleting;
      live().emit({
        "jsonrpc": "2.0",
        "id": load["id"],
        "result": {"sessionId": "s1"},
      });
      await untilWritten("session/close", 2);
      live().emit({"jsonrpc": "2.0", "id": written("session/close").last["id"], "result": <String, dynamic>{}});
      await releasing;

      expect(written("session/close"), hasLength(2));
    });

    List<Object?> methods() => live().written.map((frame) => frame["method"]).where((m) => m != null).toList();

    test("a session deleted between the close and the second load is closed again and never left resident", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: closeCapable);
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      failLoad(await waitForFrame(live, "session/load"), code: -32602, message: "Session s1 is already loaded");
      final close = await waitForFrame(live, "session/close");
      // No longer resident once the close went out, so the delete sends none.
      await plugin.deleteSession("s1");
      live().emit({"jsonrpc": "2.0", "id": close["id"], "result": <String, dynamic>{}});
      await untilWritten("session/load", 2);
      live().emit({
        "jsonrpc": "2.0",
        "id": written("session/load").last["id"],
        "result": {"sessionId": "s1"},
      });
      await untilWritten("session/close", 2);
      live().emit({"jsonrpc": "2.0", "id": written("session/close").last["id"], "result": <String, dynamic>{}});
      await releasing;

      // Not resident, so a later turn loads it before its prompt.
      final sending = prompt(sessionId: "s1", promptId: "prompt-1");
      await untilWritten("session/load", 3);
      await respond(live, "session/load", {"sessionId": "s1"});
      await respond(live, "session/prompt", {"stopReason": "end_turn"});
      await sending;
      expect(methods(), [
        "initialize",
        "session/new",
        "session/load",
        "session/close",
        "session/load",
        "session/close",
        "session/load",
        "session/prompt",
      ]);
    });

    test("a release chained behind one that hit the wait cap loads nothing once the session is deleted", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false, releaseReloadWait: const Duration(milliseconds: 50));
      await connect(capabilities: closeCapable);
      await create("s1");

      final first = plugin.releaseSession(sessionId: "s1");
      final load = await waitForFrame(live, "session/load");
      expect(await first, PluginSessionRelease.kept);
      // The follow-up release chains behind the unanswered load.
      expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.kept);

      final deleting = plugin.deleteSession("s1");
      await respond(live, "session/close", {});
      await deleting;
      live().emit({
        "jsonrpc": "2.0",
        "id": load["id"],
        "result": {"sessionId": "s1"},
      });
      await untilWritten("session/close", 2);
      live().emit({"jsonrpc": "2.0", "id": written("session/close").last["id"], "result": <String, dynamic>{}});
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(written("session/load"), hasLength(1));

      // Nothing marked it resident again, so a later turn loads it first.
      final sending = prompt(sessionId: "s1", promptId: "prompt-1");
      await untilWritten("session/load", 2);
      await respond(live, "session/load", {"sessionId": "s1"});
      await respond(live, "session/prompt", {"stopReason": "end_turn"});
      await sending;
      expect(methods(), [
        "initialize",
        "session/new",
        "session/load",
        "session/close",
        "session/close",
        "session/load",
        "session/prompt",
      ]);
    });

    test("a session deleted while its resume runs is closed again, its result never captured", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(
        capabilities: {
          "sessionCapabilities": {"resume": <String, dynamic>{}, "close": <String, dynamic>{}},
        },
      );
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      final resume = await waitForFrame(live, "session/resume");
      final deleting = plugin.deleteSession("s1");
      await respond(live, "session/close", {});
      await deleting;
      live().emit({
        "jsonrpc": "2.0",
        "id": resume["id"],
        "result": {"sessionId": "s1"},
      });
      await untilWritten("session/close", 2);
      live().emit({"jsonrpc": "2.0", "id": written("session/close").last["id"], "result": <String, dynamic>{}});
      expect(await releasing, PluginSessionRelease.notHeld);
      expect((plugin as _SesoriMcpTestPlugin).captured, isEmpty);

      // Not resident, so a later turn resumes it first.
      final sending = prompt(sessionId: "s1", promptId: "prompt-1");
      await untilWritten("session/resume", 2);
      await respond(live, "session/resume", {"sessionId": "s1"});
      await respond(live, "session/prompt", {"stopReason": "end_turn"});
      await sending;
      expect((plugin as _SesoriMcpTestPlugin).captured, ["s1"]);
    });

    test("a load result arriving after the delete is never captured", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: closeCapable);
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      final load = await waitForFrame(live, "session/load");
      final deleting = plugin.deleteSession("s1");
      await respond(live, "session/close", {});
      await deleting;
      live().emit({
        "jsonrpc": "2.0",
        "id": load["id"],
        "result": {"sessionId": "s1"},
      });
      await untilWritten("session/close", 2);
      live().emit({"jsonrpc": "2.0", "id": written("session/close").last["id"], "result": <String, dynamic>{}});
      expect(await releasing, PluginSessionRelease.notHeld);
      expect((plugin as _SesoriMcpTestPlugin).captured, isEmpty);
    });

    test("a deleted session holds nothing to release", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: closeCapable);
      await create("s1");
      final deleting = plugin.deleteSession("s1");
      await respond(live, "session/close", {});
      await deleting;

      expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.notHeld);
      expect(written("session/load"), isEmpty);
      expect(access.minted, 1);
    });

    test("after a failed close, an agent still holding the session gets it closed again on the next try", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: closeCapable);
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      failLoad(await waitForFrame(live, "session/load"), code: -32602, message: "Session s1 is already loaded");
      // The close fails, though the agent may or may not have closed it.
      failLoad(await waitForFrame(live, "session/close"));
      expect(await releasing, PluginSessionRelease.kept);

      // The agent did not close it: the next try closes it and loads again.
      final again = plugin.releaseSession(sessionId: "s1");
      await untilWritten("session/load", 2);
      failLoad(written("session/load").last, code: -32602, message: "Session s1 is already loaded");
      await untilWritten("session/close", 2);
      await respond(live, "session/close", {});
      await untilWritten("session/load", 3);
      final params = await respond(live, "session/load", {"sessionId": "s1"});
      expect(await again, PluginSessionRelease.released);
      expect(params["mcpServers"], [httpServer("token-2")]);
    });

    test(
      "an agent that refuses to reload a session it holds gets it closed, then loaded again with the fresh launch",
      () async {
        plugin = buildPlugin(replaysOnLiveProcess: false);
        await connect(
          capabilities: {
            "loadSession": true,
            "sessionCapabilities": {"close": <String, dynamic>{}},
          },
        );
        await create("s1");

        final releasing = plugin.releaseSession(sessionId: "s1");
        final refused = await waitForFrame(live, "session/load");
        live().emit({
          "jsonrpc": "2.0",
          "id": refused["id"],
          "error": {"code": -32602, "message": "Session s1 is already loaded"},
        });
        expect(await respond(live, "session/close", {}), {"sessionId": "s1"});
        await untilWritten("session/load", 2);
        final params = await respond(live, "session/load", {"sessionId": "s1"});
        expect(await releasing, PluginSessionRelease.released);

        final sending = prompt(sessionId: "s1", promptId: "prompt-1");
        await respond(live, "session/prompt", {"stopReason": "end_turn"});
        await sending;

        expect((refused["params"] as Map)["mcpServers"], [httpServer("token-2")]);
        expect(params["mcpServers"], [httpServer("token-2")]);
        expect(live().written.map((frame) => frame["method"]).where((m) => m != null).toList(), [
          "initialize",
          "session/new",
          "session/load",
          "session/close",
          "session/load",
          "session/prompt",
        ]);
      },
    );

    test("an agent that rejects session/load outright holds nothing to release, and turns run as before", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();
      await create("s1");

      final releasing = plugin.releaseSession(sessionId: "s1");
      final load = await waitForFrame(live, "session/load");
      live().emit({
        "jsonrpc": "2.0",
        "id": load["id"],
        "error": {"code": -32601, "message": "no"},
      });
      expect(await releasing, PluginSessionRelease.notHeld);

      final sending = prompt(sessionId: "s1", promptId: "prompt-1");
      await respond(live, "session/prompt", {"stopReason": "end_turn"});
      await sending;
      expect(written("session/load"), hasLength(1));
    });

    test("a harness that takes no Sesori server holds nothing to release", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false, takesSesoriServer: false);
      await connect();
      await create("s1");

      expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.notHeld);
    });

    test("an agent that can neither load nor resume a session holds nothing to release", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect(capabilities: const {});
      await create("s1");

      expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.notHeld);
    });

    test("the short-lived history process gets no server, but the live sessions' activation meta", () async {
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();

      final loading = plugin.getSessionMessages("old-1");
      for (var i = 0; i < 400 && fakes.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      FakeAcpProcess replay() => fakes.last;
      await respond(replay, "initialize", {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": <Object?>[],
      });
      final params = await respond(replay, "session/load", {"sessionId": "old-1"});
      await loading;

      expect(fakes, hasLength(2));
      expect(params["mcpServers"], isEmpty);
      // The commands it advertises replace the shared snapshot, so it loads
      // the same skills as a live session.
      expect(params["_meta"], {"skills": RecordingSesoriMcpAccess.skills.pluginRoot});
      expect(access.minted, 0);
    });

    test("with agent tools off, sessions get no server and nothing is bound", () async {
      access.enabled = false;
      plugin = buildPlugin(replaysOnLiveProcess: false);
      await connect();

      final params = await create("s1");

      expect(params["mcpServers"], isEmpty);
      expect(params, isNot(contains("_meta")));
      expect(access.binds, isEmpty);
    });

    test("a harness that does not offer the server gets none, and nothing is minted or held", () async {
      final testPlugin = buildPlugin(replaysOnLiveProcess: false)..offers = false;
      plugin = testPlugin;
      await connect();

      final params = await create("s1");

      expect(params["mcpServers"], isEmpty);
      expect(params, isNot(contains("_meta")));
      expect(access.minted, 0);
      expect(plugin.holdsSesoriServer(sessionId: "s1"), isFalse);
      expect(await plugin.releaseSession(sessionId: "s1"), PluginSessionRelease.notHeld);
    });
  });
}

class _SesoriMcpTestPlugin({
  required final bool replaysOnLiveProcess,
  required super.id,
  required super.agentDisplayName,
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,

  /// The server name each launch is handed over under, or null to keep the
  /// minted one.
  required final String? launchServerName,
  @override required final Duration releaseReloadWait,
}) extends TestAcpPlugin {
  @override
  SesoriMcpLaunch harnessSesoriLaunch({required SesoriMcpLaunch launch, required String? sessionId}) =>
      switch (launchServerName) {
        final name? => SesoriMcpLaunch(
          serverName: name,
          url: launch.url,
          token: launch.token,
          carriesAgentTools: launch.carriesAgentTools,
        ),
        null => launch,
      };

  /// Sessions whose load or resume result was captured, in order.
  final List<String?> captured = [];

  /// What [offersSesoriServer] answers; a test flips it as a harness's
  /// eligibility changes.
  bool offers = true;

  @override
  bool get offersSesoriServer => offers;

  @override
  bool get replaysResidentHistoryOnLiveProcess => replaysOnLiveProcess;

  @override
  void captureSessionConfig(AcpNewSessionResult result, {required String? sessionId, required bool fromNewSession}) {
    if (!fromNewSession) captured.add(sessionId);
  }

  @override
  Map<String, dynamic>? sessionActivationMeta({required SesoriSkillBundle? skills}) => switch (skills) {
    final skills? => {"skills": skills.pluginRoot},
    null => null,
  };
}
