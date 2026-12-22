import "dart:async";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:omp_plugin/omp_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  group("OmpPlugin", () {
    late FakeAcpProcess fake;
    late OmpPlugin plugin;
    late List<BridgeSseEvent> events;
    late AcpLaunchSpec launchSpec;
    late int spawns;

    setUp(() {
      fake = FakeAcpProcess();
      events = [];
      spawns = 0;
      plugin = OmpPlugin(
        sesoriMcp: null,
        userMcp: OmpUserMcpApi(homeDirectory: null, stateDirectory: "/unused"),
        binaryPath: OmpBinary.defaultBinary,
        launchDirectory: "/repo",
        scratchDirectory: null,
        clock: const ServerClock(),
        processFactory: (spec) async {
          launchSpec = spec;
          spawns++;
          return fake;
        },
      );
      plugin.events.listen(events.add);
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
    });

    List<Map<String, dynamic>> frames(String method) =>
        fake.written.where((frame) => frame["method"] == method).toList(growable: false);

    Future<Map<String, dynamic>> waitForFrame(String method, {int count = 1}) async {
      for (var i = 0; i < 200; i++) {
        final matches = frames(method);
        if (matches.length >= count) return matches[count - 1];
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      throw StateError("OMP never wrote $count '$method' frame(s)");
    }

    void respond(Map<String, dynamic> frame, Map<String, dynamic> result) {
      fake.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
    }

    Future<void> connect({Map<String, dynamic>? capabilities, Map<String, dynamic>? meta}) async {
      final connecting = plugin.ensureConnected();
      final initialize = await waitForFrame(AcpMethods.initialize);
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": capabilities ?? <String, dynamic>{},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
        "_meta": ?meta,
      });
      final authenticate = await waitForFrame(AcpMethods.authenticate);
      expect(authenticate["params"], {"methodId": "agent"});
      respond(authenticate, const {});
      expect(await connecting, isTrue);
    }

    Future<PluginSession> create(String id) async {
      final expected = frames(AcpMethods.sessionNew).length + 1;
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
      final frame = await waitForFrame(AcpMethods.sessionNew, count: expected);
      respond(frame, {"sessionId": id});
      return await creating;
    }

    Future<void> send(String sessionId, String text) => plugin.sendPrompt(
      accountId: null,
      origin: PluginPromptOrigin.user,
      fastMode: false,
      promptId: "prompt-1",
      sessionId: sessionId,
      parts: [PluginPromptPart.text(text: text)],
      variant: null,
      agent: null,
      model: null,
    );

    const steeringMethod = "_session/steering";
    const steeringMeta = {
      "steering": {"supported": true},
    };

    Future<void> sendFollowUp(
      String sessionId,
      String promptId,
      String text, {
      ({String providerID, String modelID})? model,
      PluginPromptOrigin origin = PluginPromptOrigin.user,
    }) => plugin.sendPrompt(
      accountId: null,
      origin: origin,
      fastMode: false,
      promptId: promptId,
      sessionId: sessionId,
      parts: [PluginPromptPart.text(text: text)],
      variant: null,
      agent: null,
      model: model,
    );

    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

    bool hasUserMessage(String promptId) => events.whereType<BridgeSseMessageUpdated>().any(
      (event) => switch (event.info) {
        PluginMessageUser(promptId: final id) => id == promptId,
        _ => false,
      },
    );

    test("launches omp acp with intent tracing and local agent auth", () async {
      final connecting = plugin.ensureConnected();
      final initialize = await waitForFrame(AcpMethods.initialize);
      expect(launchSpec.command, "omp");
      expect(launchSpec.args, ["acp"]);
      expect(launchSpec.cwd, "/repo");
      expect(launchSpec.environment, {"PI_INTENT_TRACING": "1"});
      final params = (initialize["params"] as Map).cast<String, dynamic>();
      expect((params["clientCapabilities"] as Map)["elicitation"], {
        "form": <String, dynamic>{},
      });

      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": <String, dynamic>{},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      final authenticate = await waitForFrame(AcpMethods.authenticate);
      expect(authenticate["params"], {"methodId": "agent"});
      respond(authenticate, const {});
      expect(await connecting, isTrue);
    });

    test("launches the live process with the user's MCP servers named in a config overlay", () async {
      await plugin.dispose();
      final home = Directory.systemTemp.createTempSync("omp-home-");
      addTearDown(() => home.deleteSync(recursive: true));
      Directory("${home.path}/.omp/agent").createSync(recursive: true);
      File("${home.path}/.omp/agent/mcp.json").writeAsStringSync('{"mcpServers": {"probe": {"command": "x"}}}');
      plugin = OmpPlugin(
        sesoriMcp: null,
        userMcp: OmpUserMcpApi(homeDirectory: home.path, stateDirectory: "${home.path}/state"),
        binaryPath: OmpBinary.defaultBinary,
        launchDirectory: "/repo",
        scratchDirectory: null,
        clock: const ServerClock(),
        processFactory: (spec) async {
          launchSpec = spec;
          return fake;
        },
      );

      unawaited(plugin.ensureConnected());
      await waitForFrame(AcpMethods.initialize);

      expect(launchSpec.args, ["acp", "--config", "${home.path}/state/omp-acp-mcp.yml"]);

      await plugin.replayProcessFactory(plugin.launchSpec);
      expect(launchSpec.args, ["acp"], reason: "history replay starts no user MCP servers");
    });

    test("launches without the overlay when the user's MCP config is broken", () async {
      await plugin.dispose();
      final home = Directory.systemTemp.createTempSync("omp-home-");
      addTearDown(() => home.deleteSync(recursive: true));
      Directory("${home.path}/.omp/agent").createSync(recursive: true);
      File("${home.path}/.omp/agent/mcp.json").writeAsStringSync("[1]");
      plugin = OmpPlugin(
        sesoriMcp: null,
        userMcp: OmpUserMcpApi(homeDirectory: home.path, stateDirectory: "${home.path}/state"),
        binaryPath: OmpBinary.defaultBinary,
        launchDirectory: "/repo",
        scratchDirectory: null,
        clock: const ServerClock(),
        processFactory: (spec) async {
          launchSpec = spec;
          return fake;
        },
      );

      unawaited(plugin.ensureConnected());
      await waitForFrame(AcpMethods.initialize);

      expect(launchSpec.args, ["acp"]);
    });

    test("advertises form elicitation", () {
      expect(plugin.supportsFormElicitation, isTrue);
    });

    test("shows automatic compaction from OMP's compaction notifications", () async {
      await connect();
      final session = await create("session-1");
      void emit(String method, Map<String, dynamic> params) => fake.emit({
        "jsonrpc": "2.0",
        "method": method,
        "params": {"sessionId": session.id, ...params},
      });

      emit("_omp/compaction/start", {"reason": "threshold", "action": "context-full"});
      await settle();
      // OMP's idle compaction runs outside a prompt turn: the session reads as
      // working, so a history read leaves the running row alone.
      expect((await plugin.getSessionStatuses())[session.id], const PluginSessionStatus.busy());

      emit("_omp/compaction/end", {"action": "context-full", "aborted": false, "willRetry": false});
      await settle();
      expect((await plugin.getSessionStatuses())[session.id], isNot(const PluginSessionStatus.busy()));

      final states = events
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .whereType<PluginMessagePartCompaction>()
          .map((part) => part.compactionState);
      expect(states, [
        const PluginCompactionState.running(summary: null),
        const PluginCompactionState.completed(summary: null, freedTokens: null, trigger: .auto),
      ]);
      expect(events.whereType<BridgeSseSessionCompacted>(), hasLength(1));
    });

    test("keeps a provider retry in the status snapshot until it ends or the turn settles", () async {
      await connect();
      final session = await create("session-1");
      void emit(String method, Map<String, dynamic> params) => fake.emit({
        "jsonrpc": "2.0",
        "method": method,
        "params": {"sessionId": session.id, "attempt": 1, ...params},
      });
      const retryStart = {"maxAttempts": 3, "delayMs": 4000, "errorMessage": "429 Too Many Requests"};
      final isRetry = isA<PluginSessionStatusRetry>()
          .having((status) => status.attempt, "attempt", 1)
          .having((status) => status.message, "message", "429 Too Many Requests");

      await send(session.id, "go");
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);
      await settle();

      emit("_omp/retry/start", retryStart);
      await settle();
      expect((await plugin.getSessionStatuses())[session.id], isRetry);

      emit("_omp/retry/end", {"success": true});
      await settle();
      expect((await plugin.getSessionStatuses())[session.id], const PluginSessionStatus.busy());

      // A retry whose end never arrives does not outlive the turn.
      emit("_omp/retry/start", retryStart);
      await settle();
      expect((await plugin.getSessionStatuses())[session.id], isRetry);
      respond(prompt, {"stopReason": "end_turn"});
      await settle();
      expect((await plugin.getSessionStatuses())[session.id], const PluginSessionStatus.idle());
    });

    test("returns scoped authentication guidance when option discovery has no models", () async {
      final discovery = plugin.getSessionOptions(
        projectId: "/repo",
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      final initialize = await waitForFrame(AcpMethods.initialize);
      final params = (initialize["params"] as Map).cast<String, dynamic>();
      expect((params["clientCapabilities"] as Map).containsKey("elicitation"), isFalse);
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": {
          "sessionCapabilities": {"close": <String, dynamic>{}},
        },
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      final authenticate = await waitForFrame(AcpMethods.authenticate);
      respond(authenticate, const {});
      final create = await waitForFrame(AcpMethods.sessionNew);
      respond(create, {"sessionId": "catalog-session"});
      final close = await waitForFrame(AcpMethods.sessionClose);
      respond(close, const {});

      expect(
        await discovery,
        isA<PluginSessionOptionsDiscoveryAuthenticationRequired>()
            .having((value) => value.actionHint, "action hint", contains("/login"))
            .having((value) => value.actionHint, "privacy-safe action hint", isNot(contains("/repo"))),
      );
      expect(events, isEmpty);
    });

    test("refuses a send whose model OMP no longer offers before accepting it", () async {
      await connect();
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
      respond(await waitForFrame(AcpMethods.sessionNew), {
        "sessionId": "session-1",
        "configOptions": [
          {
            "id": "model",
            "category": "model",
            "currentValue": "one/model",
            "options": const [
              {"value": "one/model", "name": "One"},
            ],
          },
        ],
      });
      await creating;

      await expectLater(
        plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "session-1",
          parts: const [PluginPromptPart.text(text: "hello")],
          variant: null,
          agent: null,
          model: (providerID: "gone", modelID: "gone/model"),
        ),
        throwsA(isA<PluginStaleOptionsException>()),
      );
      expect(await plugin.getQueuedPrompts(sessionId: "session-1"), isEmpty);
      expect(frames(AcpMethods.sessionSetConfigOption), isEmpty);
    });

    test("forgets the session it created when the create's selection is refused as stale", () async {
      await connect();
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
        model: (providerID: "gone", modelID: "gone/model"),
      );
      respond(await waitForFrame(AcpMethods.sessionNew), {
        "sessionId": "session-1",
        "configOptions": [
          {
            "id": "model",
            "category": "model",
            "currentValue": "one/model",
            "options": const [
              {"value": "one/model", "name": "One"},
            ],
          },
        ],
      });

      await expectLater(
        creating,
        throwsA(isA<PluginStaleOptionsException>().having((e) => e.operation, "operation", "createSession")),
      );
      expect(plugin.knownSessionDirectory(sessionId: "session-1"), isNull);
    });

    test("does not prompt after a partially applied model selection", () async {
      await connect();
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
      final createFrame = await waitForFrame(AcpMethods.sessionNew);
      respond(createFrame, {
        "sessionId": "session-1",
        "configOptions": [
          {
            "id": "model",
            "category": "model",
            "currentValue": "one/model",
            "options": const [
              {"value": "one/model", "name": "One"},
              {"value": "other/team/model", "name": "Other"},
            ],
          },
        ],
      });
      await creating;

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "session-1",
        parts: const [PluginPromptPart.text(text: "private prompt")],
        variant: null,
        agent: null,
        model: (providerID: "other", modelID: "other/team/model"),
      );
      final selection = await waitForFrame(AcpMethods.sessionSetConfigOption);
      expect(selection["params"], {
        "sessionId": "session-1",
        "configId": "model",
        "value": "other/team/model",
      });
      respond(selection, {
        "sessionId": "session-1",
        "configOptions": [
          {
            "id": "model",
            "category": "model",
            "currentValue": "one/model",
            "options": const [
              {"value": "one/model", "name": "One"},
              {"value": "other/team/model", "name": "Other"},
            ],
          },
        ],
      });
      for (var i = 0; i < 200 && events.whereType<BridgeSseSessionError>().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(frames(AcpMethods.sessionPrompt), isEmpty);
      expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
    });

    test("lists all sessions with the global form alone and a project with the cwd form", () async {
      await connect(
        capabilities: const {
          "sessionCapabilities": {
            "list": <String, dynamic>{},
          },
        },
      );
      final global = plugin.listAllSessions(knownDirectories: const {"/work/a", "/work/b"});
      final globalFrame = await waitForFrame(AcpMethods.sessionList);
      expect(globalFrame["params"], isEmpty);
      respond(globalFrame, {
        "sessions": [
          {"sessionId": "a", "cwd": "/work/a"},
        ],
      });
      expect((await global).map((session) => session.id), ["a"]);
      expect(frames(AcpMethods.sessionList), hasLength(1), reason: "OMP's global list covers every directory");

      final project = plugin.getSessions(projectId: "/repo");
      final cwdFrame = await waitForFrame(AcpMethods.sessionList, count: 2);
      expect(cwdFrame["params"], {"cwd": "/repo"});
      respond(cwdFrame, {"sessions": <Object?>[]});
      expect(await project, isEmpty);
    });

    test("hides listed sessions with zero messages and no title", () async {
      await connect(
        capabilities: const {
          "sessionCapabilities": {
            "list": <String, dynamic>{},
          },
        },
      );
      final project = plugin.getSessions(projectId: "/repo");
      respond(await waitForFrame(AcpMethods.sessionList), {
        "sessions": [
          {
            "sessionId": "leftover",
            "cwd": "/repo",
            "_meta": {"messageCount": 0, "size": 793},
          },
          {
            "sessionId": "blank-title",
            "cwd": "/repo",
            "title": " ",
            "_meta": {"messageCount": 0},
          },
          {
            "sessionId": "titled",
            "cwd": "/repo",
            "title": "Fix the build",
            "_meta": {"messageCount": 0},
          },
          {
            "sessionId": "untitled-with-messages",
            "cwd": "/repo",
            "_meta": {"messageCount": 2},
          },
          {"sessionId": "no-meta", "cwd": "/repo"},
        ],
      });

      expect((await project).map((session) => session.id), ["titled", "untitled-with-messages", "no-meta"]);
    });

    test("runs sessions concurrently and routes forms by explicit session id", () async {
      await connect();
      final first = await create("first");
      final second = await create("second");

      await send(first.id, "one");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);
      await send(second.id, "two");
      final secondPrompt = await waitForFrame(AcpMethods.sessionPrompt, count: 2);
      expect((secondPrompt["params"] as Map)["sessionId"], second.id);

      fake.emit({
        "jsonrpc": "2.0",
        "id": 41,
        "method": AcpMethods.elicitationCreate,
        "params": {
          "sessionId": first.id,
          "mode": "form",
          "message": "Configure extension",
          "requestedSchema": {
            "type": "object",
            "properties": {
              "confirm": {"type": "boolean", "title": "Continue?"},
            },
          },
        },
      });
      await Future<void>.delayed(Duration.zero);
      final questions = await plugin.getPendingQuestions(sessionId: first.id);
      expect(questions, hasLength(1));
      expect(await plugin.getPendingQuestions(sessionId: second.id), isEmpty);
      await plugin.replyToQuestion(
        questionId: questions.single.id,
        sessionId: first.id,
        answers: const [
          ["Yes"],
        ],
      );
      expect(fake.written.where((frame) => frame["id"] == 41).single["result"], {
        "action": "accept",
        "content": {"confirm": true},
      });

      respond(firstPrompt, {"stopReason": "end_turn"});
      respond(secondPrompt, {"stopReason": "end_turn"});
    });

    test("maps an upstream-shaped askDialog array and its custom property to one question", () async {
      await connect();
      final session = await create("dialog-session");
      fake.emit({
        "jsonrpc": "2.0",
        "id": 41,
        "method": AcpMethods.elicitationCreate,
        "params": {
          "sessionId": session.id,
          "mode": "form",
          "message": "Choose deployment targets",
          "requestedSchema": {
            "type": "object",
            "properties": {
              "q0": {
                "type": "array",
                "title": "Choose deployment targets",
                "items": {
                  "anyOf": [
                    {"const": "iOS", "title": "iOS"},
                    {"const": "Android", "title": "Android"},
                  ],
                },
              },
              "q0__other": {"type": "string", "title": "Other"},
            },
          },
        },
      });
      await Future<void>.delayed(Duration.zero);
      final pending = (await plugin.getPendingQuestions(sessionId: session.id)).single;
      final question = pending.questions.single;
      expect(question.multiple, isTrue);
      expect(question.custom, isTrue);

      await plugin.replyToQuestion(
        questionId: pending.id,
        sessionId: session.id,
        answers: const [
          ["iOS", "watchOS"],
        ],
      );

      expect(fake.written.where((frame) => frame["id"] == 41).single["result"], {
        "action": "accept",
        "content": {
          "q0": ["iOS"],
          "q0__other": "watchOS",
        },
      });
      expect(await plugin.getPendingQuestions(sessionId: session.id), isEmpty);
    });

    group("a single-choice HTML form with a default and an Other field", () {
      Future<PluginPendingQuestion> ask() async {
        await connect();
        final session = await create("form-session");
        fake.emit({
          "jsonrpc": "2.0",
          "id": 42,
          "method": AcpMethods.elicitationCreate,
          "params": {
            "sessionId": session.id,
            "mode": "form",
            "message": "Choose one",
            "requestedSchema": {
              "type": "object",
              "properties": {
                "color": {
                  "type": "string",
                  "title": "Choose one",
                  "oneOf": [
                    {"const": "red", "title": "Red"},
                    {"const": "blue", "title": "Blue"},
                  ],
                  "default": "blue",
                },
                "color_other": {
                  "type": "string",
                  "title": "Choose one \u2014 Other",
                  "description": "Your own answer instead",
                },
              },
              "required": ["color"],
            },
          },
        });
        await Future<void>.delayed(Duration.zero);
        return (await plugin.getPendingQuestions(sessionId: session.id)).single;
      }

      Future<Object?> reply({required List<String> answer}) async {
        final pending = await ask();
        await plugin.replyToQuestion(questionId: pending.id, sessionId: pending.sessionID, answers: [answer]);
        return fake.written.where((frame) => frame["id"] == 42).single["result"];
      }

      test("arrives as one question with the default marked", () async {
        final question = (await ask()).questions.single;
        expect(question.custom, isTrue);
        expect(question.options.map((option) => (option.label, option.isDefault)), [("Red", false), ("Blue", true)]);
      });

      test("sends the default when accepted", () async {
        expect(await reply(answer: ["Blue"]), {
          "action": "accept",
          "content": {"color": "blue"},
        });
      });

      test("sends another option", () async {
        expect(await reply(answer: ["Red"]), {
          "action": "accept",
          "content": {"color": "red"},
        });
      });

      test("sends an Other answer through the paired property", () async {
        expect(await reply(answer: ["Green"]), {
          "action": "accept",
          "content": {"color_other": "Green"},
        });
      });
    });

    test("without advertised steering, a prompt queued on the active session cancels that turn first", () async {
      await connect();
      final session = await create("session");

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: session.id,
        parts: const [PluginPromptPart.text(text: "keep searching")],
        variant: null,
        agent: null,
        model: null,
      );
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: session.id,
        parts: const [PluginPromptPart.text(text: "stop")],
        variant: null,
        agent: null,
        model: null,
      );
      final cancel = await waitForFrame(AcpMethods.sessionCancel);
      expect(cancel["params"], {"sessionId": session.id});
      expect(frames(steeringMethod), isEmpty);
      expect(frames(AcpMethods.sessionPrompt), hasLength(1));
      expect((await plugin.getQueuedPrompts(sessionId: session.id)).single.id, "prompt-2");

      respond(firstPrompt, {"stopReason": "cancelled"});
      final replacement = await waitForFrame(AcpMethods.sessionPrompt, count: 2);
      expect((replacement["params"] as Map)["sessionId"], session.id);
      expect(await plugin.getQueuedPrompts(sessionId: session.id), isEmpty);
      expect(
        events
            .whereType<BridgeSseMessageUpdated>()
            .singleWhere(
              (event) => switch (event.info) {
                PluginMessageUser(promptId: final id) => id == "prompt-2",
                _ => false,
              },
            )
            .info,
        isA<PluginMessageUser>(),
      );
      respond(replacement, {"stopReason": "end_turn"});
    });

    test("steers a follow-up into the running turn when OMP advertises steering", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "keep searching");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

      await sendFollowUp(session.id, "prompt-2", "also check the tests");
      final steering = await waitForFrame(steeringMethod);
      expect(steering["params"], {
        "sessionId": session.id,
        "prompt": [
          {"type": "text", "text": "also check the tests"},
        ],
      });
      final queued = (await plugin.getQueuedPrompts(sessionId: session.id)).single;
      expect(queued.id, "prompt-2");
      expect(queued.dispatchState, PluginQueuedPromptDispatchState.dispatched);
      expect(await plugin.cancelQueuedPrompt(sessionId: session.id, promptId: "prompt-2"), isFalse);
      expect(hasUserMessage("prompt-2"), isFalse);

      respond(steering, {"outcome": "injected", "queue": "steering"});
      await settle();
      expect(hasUserMessage("prompt-2"), isTrue);
      expect(await plugin.getQueuedPrompts(sessionId: session.id), isEmpty);
      expect(events.whereType<BridgeSseSessionIdle>(), isEmpty);

      respond(firstPrompt, {"stopReason": "end_turn"});
      await settle();
      expect(frames(AcpMethods.sessionCancel), isEmpty);
      expect(frames(AcpMethods.sessionPrompt), hasLength(1));
      expect(events.whereType<BridgeSseSessionIdle>().single.sessionID, session.id);
    });

    test("sends a follow-up OMP does not admit as the next turn without cancelling", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "keep searching");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

      await sendFollowUp(session.id, "prompt-2", "next");
      respond(await waitForFrame(steeringMethod), {"outcome": "promptRequired", "queue": "steering"});
      await settle();
      final queued = (await plugin.getQueuedPrompts(sessionId: session.id)).single;
      expect(queued.dispatchState, PluginQueuedPromptDispatchState.queued);
      expect(frames(AcpMethods.sessionCancel), isEmpty);
      expect(hasUserMessage("prompt-2"), isFalse);

      respond(firstPrompt, {"stopReason": "end_turn"});
      final next = await waitForFrame(AcpMethods.sessionPrompt, count: 2);
      expect((next["params"] as Map)["prompt"], [
        {"type": "text", "text": "next"},
      ]);
      expect(hasUserMessage("prompt-2"), isTrue);
      expect(frames(AcpMethods.sessionCancel), isEmpty);
      respond(next, {"stopReason": "end_turn"});
    });

    for (final (name, reply) in [
      (
        "a failed outcome",
        <String, dynamic>{
          "result": {"outcome": "failed", "reason": "image preprocessing failed"},
        },
      ),
      (
        "an RPC error",
        <String, dynamic>{
          "error": {"code": -32602, "message": "unknown session"},
        },
      ),
    ]) {
      test("falls back to stop-and-send when steering returns $name", () async {
        await connect(meta: steeringMeta);
        final session = await create("session");
        await sendFollowUp(session.id, "prompt-1", "keep searching");
        final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

        await sendFollowUp(session.id, "prompt-2", "stop");
        final steering = await waitForFrame(steeringMethod);
        fake.emit({"jsonrpc": "2.0", "id": steering["id"], ...reply});
        final cancel = await waitForFrame(AcpMethods.sessionCancel);
        expect(cancel["params"], {"sessionId": session.id});
        expect(
          (await plugin.getQueuedPrompts(sessionId: session.id)).single.dispatchState,
          PluginQueuedPromptDispatchState.queued,
        );

        respond(firstPrompt, {"stopReason": "cancelled"});
        final replacement = await waitForFrame(AcpMethods.sessionPrompt, count: 2);
        expect((replacement["params"] as Map)["prompt"], [
          {"type": "text", "text": "stop"},
        ]);
        expect(hasUserMessage("prompt-2"), isTrue);
        respond(replacement, {"stopReason": "end_turn"});
      });
    }

    test("keeps stop-and-send for a follow-up that changes the running turn's model", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "keep searching");
      await waitForFrame(AcpMethods.sessionPrompt);

      await sendFollowUp(
        session.id,
        "prompt-2",
        "switch models",
        model: (providerID: "anthropic", modelID: "claude-opus"),
      );
      final cancel = await waitForFrame(AcpMethods.sessionCancel);
      expect(cancel["params"], {"sessionId": session.id});
      expect(frames(steeringMethod), isEmpty);
    });

    test("steers a second follow-up only after the first one is injected", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "keep searching");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

      await sendFollowUp(session.id, "prompt-2", "first");
      final first = await waitForFrame(steeringMethod);
      await sendFollowUp(session.id, "prompt-3", "second");
      await settle();
      expect(frames(steeringMethod), hasLength(1));

      respond(first, {"outcome": "injected", "queue": "steering"});
      final second = await waitForFrame(steeringMethod, count: 2);
      expect((second["params"] as Map)["prompt"], [
        {"type": "text", "text": "second"},
      ]);
      respond(second, {"outcome": "injected", "queue": "steering"});
      await settle();
      final userPromptIds = [
        for (final event in events.whereType<BridgeSseMessageUpdated>())
          if (event.info case PluginMessageUser(:final promptId?)) promptId,
      ];
      expect(userPromptIds.toSet().toList(), ["prompt-1", "prompt-2", "prompt-3"]);
      respond(firstPrompt, {"stopReason": "end_turn"});
    });

    test("a follow-up behind a failed steering attempt waits instead of overtaking it", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "keep searching");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

      await sendFollowUp(session.id, "prompt-2", "first");
      final first = await waitForFrame(steeringMethod);
      await sendFollowUp(session.id, "prompt-3", "second");
      fake.emit({
        "jsonrpc": "2.0",
        "id": first["id"],
        "error": {"code": -32603, "message": "boom"},
      });
      await waitForFrame(AcpMethods.sessionCancel);
      await settle();
      expect(frames(steeringMethod), hasLength(1));
      expect(frames(AcpMethods.sessionCancel), hasLength(1));
      expect(
        (await plugin.getQueuedPrompts(sessionId: session.id)).map((prompt) => (prompt.id, prompt.dispatchState)),
        [
          ("prompt-2", PluginQueuedPromptDispatchState.queued),
          ("prompt-3", PluginQueuedPromptDispatchState.queued),
        ],
      );

      respond(firstPrompt, {"stopReason": "cancelled"});
      final replacement = await waitForFrame(AcpMethods.sessionPrompt, count: 2);
      expect((replacement["params"] as Map)["prompt"], [
        {"type": "text", "text": "first"},
      ]);
      respond(replacement, {"stopReason": "end_turn"});
      final last = await waitForFrame(AcpMethods.sessionPrompt, count: 3);
      expect((last["params"] as Map)["prompt"], [
        {"type": "text", "text": "second"},
      ]);
      respond(last, {"stopReason": "end_turn"});
    });

    test("an abort during a steering attempt discards the follow-up", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "keep searching");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

      await sendFollowUp(session.id, "prompt-2", "late");
      final steering = await waitForFrame(steeringMethod);
      await plugin.abortSession(
        sessionId: session.id,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      expect(await plugin.getQueuedPrompts(sessionId: session.id), isEmpty);

      respond(steering, {"outcome": "injected", "queue": "steering"});
      respond(firstPrompt, {"stopReason": "cancelled"});
      await settle();
      expect(hasUserMessage("prompt-2"), isFalse);
      expect(await plugin.getQueuedPrompts(sessionId: session.id), isEmpty);
      expect(frames(AcpMethods.sessionPrompt), hasLength(1));
      expect(events.whereType<BridgeSseSessionIdle>().single.sessionID, session.id);
    });

    group("a follow-up the bridge keeps until OMP has it", () {
      late RecordingPromptHold hold;
      late String sessionId;
      late Map<String, dynamic> firstPrompt;
      late Map<String, dynamic> steering;
      late Future<PluginSesoriPromptReach>? reach;

      Future<void> steer() async {
        await connect(meta: steeringMeta);
        sessionId = (await create("session")).id;
        await sendFollowUp(sessionId, "prompt-1", "keep searching");
        firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);
        hold = RecordingPromptHold();
        plugin.takePromptHold(promptId: "prompt-2", hold: hold);
        await sendFollowUp(sessionId, "prompt-2", "also");
        reach = plugin.sesoriPromptReachesAgent(sessionId: sessionId, promptId: "prompt-2");
        steering = await waitForFrame(steeringMethod);
        expect(hold.handOvers, 1);
      }

      test("is taken back when OMP does not admit it, and handed over again as the next turn", () async {
        await steer();
        respond(steering, {"outcome": "promptRequired", "queue": "steering"});
        await settle();
        expect(hold.takeBacks, 1);
        respond(firstPrompt, {"stopReason": "end_turn"});
        await waitForFrame(AcpMethods.sessionPrompt, count: 2);
        expect(hold.handOvers, 2);
        expect(await reach, PluginSesoriPromptReach.read);
      });

      test("is uncertain and not sent again when OMP exits without an answer", () async {
        await steer();
        fake.exit(1);
        expect(await reach, PluginSesoriPromptReach.uncertain);
        await settle();
        expect(await plugin.getQueuedPrompts(sessionId: sessionId), isEmpty);
        expect(frames(AcpMethods.sessionPrompt), hasLength(1));
        expect(hold.takeBacks, 0);
      });

      test("is uncertain when a stop lands before OMP says it took it", () async {
        await steer();
        await plugin.abortSession(
          sessionId: sessionId,
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );
        respond(steering, {"outcome": "injected", "queue": "steering"});
        respond(firstPrompt, {"stopReason": "cancelled"});
        expect(await reach, PluginSesoriPromptReach.uncertain);
        expect(frames(AcpMethods.sessionPrompt), hasLength(1));
      });
    });

    group("a Sesori notice", () {
      Future<void> notice(String sessionId, String promptId) =>
          sendFollowUp(sessionId, promptId, "[SESORI NOTICE] $promptId", origin: PluginPromptOrigin.sesori);

      test("steered into the running turn is accepted only once OMP injected it", () async {
        await connect(meta: steeringMeta);
        final session = await create("session");
        await sendFollowUp(session.id, "prompt-1", "keep searching");
        final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

        var accepted = false;
        final sent = notice(session.id, "notice-1").then((_) => accepted = true);
        final steering = await waitForFrame(steeringMethod);
        await settle();
        expect(accepted, isFalse, reason: "not accepted before OMP took it");

        respond(steering, {"outcome": "injected", "queue": "steering"});
        await sent;
        await settle();
        expect(hasUserMessage("notice-1"), isTrue);
        respond(firstPrompt, {"stopReason": "end_turn"});
        await settle();
        expect(frames(AcpMethods.sessionCancel), isEmpty);
        expect(frames(AcpMethods.sessionPrompt), hasLength(1));
      });

      for (final (name, reply) in [
        (
          "a failed outcome",
          <String, dynamic>{
            "result": {"outcome": "failed", "reason": "image preprocessing failed"},
          },
        ),
        (
          "an RPC error",
          <String, dynamic>{
            "error": {"code": -32602, "message": "unknown session"},
          },
        ),
        (
          "a not-admitted outcome",
          <String, dynamic>{
            "result": {"outcome": "promptRequired", "queue": "steering"},
          },
        ),
      ]) {
        test("OMP does not steer ($name) is deferred: nothing queued, nothing cancelled", () async {
          await connect(meta: steeringMeta);
          final session = await create("session");
          await sendFollowUp(session.id, "prompt-1", "keep searching");
          final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

          final sent = notice(session.id, "notice-1");
          final steering = await waitForFrame(steeringMethod);
          fake.emit({"jsonrpc": "2.0", "id": steering["id"], ...reply});
          await expectLater(sent, throwsA(isA<PluginPromptDeferredException>()));
          await settle();
          expect(frames(AcpMethods.sessionCancel), isEmpty);
          expect(await plugin.getQueuedPrompts(sessionId: session.id), isEmpty);

          respond(firstPrompt, {"stopReason": "end_turn"});
          await settle();
          expect(frames(AcpMethods.sessionPrompt), hasLength(1));
          expect(hasUserMessage("notice-1"), isFalse);
        });
      }

      test("without advertised steering is deferred and never cancels the turn", () async {
        await connect();
        final session = await create("session");
        await sendFollowUp(session.id, "prompt-1", "keep searching");
        await waitForFrame(AcpMethods.sessionPrompt);

        await expectLater(notice(session.id, "notice-1"), throwsA(isA<PluginPromptDeferredException>()));
        await settle();
        expect(frames(AcpMethods.sessionCancel), isEmpty);
        expect(await plugin.getQueuedPrompts(sessionId: session.id), isEmpty);
      });

      test("behind a queued user prompt is deferred so the user's prompt goes first", () async {
        await connect();
        final session = await create("session");
        await sendFollowUp(session.id, "prompt-1", "keep searching");
        await waitForFrame(AcpMethods.sessionPrompt);
        await sendFollowUp(session.id, "prompt-2", "stop");

        await expectLater(notice(session.id, "notice-1"), throwsA(isA<PluginPromptDeferredException>()));
        expect((await plugin.getQueuedPrompts(sessionId: session.id)).map((prompt) => prompt.id), ["prompt-2"]);
      });

      test("stopped while it steers is deferred, not dropped", () async {
        await connect(meta: steeringMeta);
        final session = await create("session");
        await sendFollowUp(session.id, "prompt-1", "keep searching");
        final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

        final sent = notice(session.id, "notice-1");
        final steering = await waitForFrame(steeringMethod);
        await plugin.abortSession(
          sessionId: session.id,
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );
        respond(steering, {"outcome": "injected", "queue": "steering"});
        respond(firstPrompt, {"stopReason": "cancelled"});
        await expectLater(sent, throwsA(isA<PluginPromptDeferredException>()));
        expect(hasUserMessage("notice-1"), isFalse);
      });

      test("a user prompt sent while the notice's steering fails cancels the turn and goes first", () async {
        await connect(meta: steeringMeta);
        final session = await create("session");
        await sendFollowUp(session.id, "prompt-1", "keep searching");
        final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

        final sent = notice(session.id, "notice-1");
        final steering = await waitForFrame(steeringMethod);
        await sendFollowUp(session.id, "prompt-2", "stop that");
        fake.emit({
          "jsonrpc": "2.0",
          "id": steering["id"],
          "error": {"code": -32603, "message": "boom"},
        });
        await expectLater(sent, throwsA(isA<PluginPromptDeferredException>()));
        final cancel = await waitForFrame(AcpMethods.sessionCancel);
        expect(cancel["params"], {"sessionId": session.id});
        expect((await plugin.getQueuedPrompts(sessionId: session.id)).map((prompt) => prompt.id), ["prompt-2"]);

        respond(firstPrompt, {"stopReason": "cancelled"});
        final replacement = await waitForFrame(AcpMethods.sessionPrompt, count: 2);
        expect((replacement["params"] as Map)["prompt"], [
          {"type": "text", "text": "stop that"},
        ]);
        respond(replacement, {"stopReason": "end_turn"});
      });
    });

    test("the running turn's reply to a steered follow-up opens a new assistant message", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "keep searching");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);

      void chunk(String text) => fake.emit({
        "jsonrpc": "2.0",
        "method": AcpMethods.sessionUpdate,
        "params": {
          "sessionId": session.id,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": text},
          },
        },
      });
      String messageIdOf(String delta) =>
          events.whereType<BridgeSseMessagePartDelta>().singleWhere((event) => event.delta == delta).messageID;

      chunk("before");
      await settle();
      await sendFollowUp(session.id, "prompt-2", "also check the tests");
      respond(await waitForFrame(steeringMethod), {"outcome": "injected", "queue": "steering"});
      await settle();
      chunk("after");
      await settle();

      expect(hasUserMessage("prompt-2"), isTrue);
      expect(messageIdOf("after"), isNot(messageIdOf("before")));
      respond(firstPrompt, {"stopReason": "end_turn"});
    });

    test("a steered follow-up leaves a pending permission request answerable", () async {
      await connect(meta: steeringMeta);
      final session = await create("session");
      await sendFollowUp(session.id, "prompt-1", "run it");
      final firstPrompt = await waitForFrame(AcpMethods.sessionPrompt);
      fake.emit({
        "jsonrpc": "2.0",
        "id": 61,
        "method": AcpMethods.sessionRequestPermission,
        "params": {
          "sessionId": session.id,
          "toolCall": {"toolCallId": "tool-1", "title": "Run command", "kind": "execute"},
          "options": [
            {"optionId": "once", "name": "Allow", "kind": "allow_once"},
            {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
          ],
        },
      });
      for (var i = 0; i < 200 && events.whereType<BridgeSsePermissionAsked>().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      await sendFollowUp(session.id, "prompt-2", "and then the tests");
      respond(await waitForFrame(steeringMethod), {"outcome": "injected", "queue": "steering"});
      await settle();
      expect(fake.written.where((frame) => frame["id"] == 61), isEmpty);
      expect(frames(AcpMethods.sessionCancel), isEmpty);

      await plugin.replyToPermission(
        requestId: events.whereType<BridgeSsePermissionAsked>().single.requestID,
        sessionId: session.id,
        reply: PluginPermissionReply.once,
      );
      expect(fake.written.where((frame) => frame["id"] == 61).single["result"], {
        "outcome": {"outcome": "selected", "optionId": "once"},
      });
      respond(firstPrompt, {"stopReason": "end_turn"});
    });

    test("maps live reasoning, tools, images, and final text", () async {
      await connect();
      final session = await create("session-1");
      await send(session.id, "inspect it");
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);
      events.clear();

      for (final update in <Map<String, dynamic>>[
        {
          "sessionUpdate": "agent_thought_chunk",
          "content": {"type": "text", "text": "Thinking"},
        },
        {
          "sessionUpdate": "tool_call",
          "toolCallId": "tool-1",
          "kind": "read",
          "status": "completed",
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": "tool output"},
            },
          ],
        },
        {
          "sessionUpdate": "agent_message_chunk",
          "content": {
            "type": "image",
            "data": "AA==",
            "mimeType": "image/png",
            "uri": "file:///private/result.png",
          },
        },
        {
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "Finished"},
        },
      ]) {
        fake.emit({
          "jsonrpc": "2.0",
          "method": AcpMethods.sessionUpdate,
          "params": {"sessionId": session.id, "update": update},
        });
      }
      respond(prompt, {"stopReason": "end_turn"});
      for (var i = 0; i < 200 && events.whereType<BridgeSseSessionIdle>().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      final parts = events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
      expect(
        parts.map((part) => part.type),
        containsAll(<PluginMessagePartType>[
          PluginMessagePartType.reasoning,
          PluginMessagePartType.tool,
          PluginMessagePartType.file,
          PluginMessagePartType.text,
        ]),
      );
      final finalizedReasoning = parts.indexWhere(
        (part) => part is PluginMessagePartReasoning && part.text == "Thinking",
      );
      final tool = parts.indexWhere((part) => part.type == PluginMessagePartType.tool);
      expect(finalizedReasoning, isNonNegative);
      expect(finalizedReasoning, lessThan(tool));
      expect(parts.whereType<PluginMessagePartTool>().single.state.output, "tool output");
      final image = parts.whereType<PluginMessagePartFile>().single.attachment;
      expect(image, isA<PluginMessageAttachmentInlineImage>());
      expect(image.toString(), isNot(contains("/private/")));
      expect(parts.whereType<PluginMessagePartText>().last.text, "Finished");
    });

    test("names live tool cards with OMP's own tool name", () async {
      await connect();
      final session = await create("session-1");
      await send(session.id, "explore it");
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);
      events.clear();

      for (final update in <Map<String, dynamic>>[
        {
          "sessionUpdate": "tool_call",
          "toolCallId": "tool-1",
          "name": "task",
          "kind": "other",
          "title": "Explore the repo",
          "status": "pending",
        },
        {"sessionUpdate": "tool_call_update", "toolCallId": "tool-1", "status": "completed"},
      ]) {
        fake.emit({
          "jsonrpc": "2.0",
          "method": AcpMethods.sessionUpdate,
          "params": {"sessionId": session.id, "update": update},
        });
      }
      respond(prompt, {"stopReason": "end_turn"});
      for (var i = 0; i < 200 && events.whereType<BridgeSseSessionIdle>().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      final tools = events
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .whereType<PluginMessagePartTool>()
          .toList();
      expect(tools, isNotEmpty);
      expect(tools.map((part) => part.tool), everyElement("task"));
      expect(tools.last.state.status, PluginToolStatus.completed);
    });

    const unrestorableMessage = "Oh My Pi can no longer restore this session's model (anthropic/claude-old).";
    const unrestorableError = {
      "code": -32603,
      "message": "Internal error",
      "data": {"details": "Could not restore model anthropic/claude-old"},
    };

    test("reports a history replay whose model OMP cannot restore as unrestorable", () async {
      plugin.primeSessionDirectory(sessionId: "stored", directory: "/repo");
      final loading = plugin.getSessionMessages("stored");
      final initialize = await waitForFrame(AcpMethods.initialize);
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      final authenticate = await waitForFrame(AcpMethods.authenticate);
      respond(authenticate, const {});
      final load = await waitForFrame(AcpMethods.sessionLoad);
      fake.emit({"jsonrpc": "2.0", "id": load["id"], "error": unrestorableError});

      await expectLater(
        loading,
        throwsA(
          isA<PluginSessionUnrestorableException>()
              .having((error) => error.message, "message", unrestorableMessage)
              .having((error) => error.cause, "cause", isA<AcpRpcException>()),
        ),
      );
    });

    test("replays stored OMP history through session load", () async {
      plugin.primeSessionDirectory(sessionId: "stored", directory: "/repo");
      final loading = plugin.getSessionMessages("stored");
      final initialize = await waitForFrame(AcpMethods.initialize);
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      final authenticate = await waitForFrame(AcpMethods.authenticate);
      respond(authenticate, const {});
      final load = await waitForFrame(AcpMethods.sessionLoad);
      expect(load["params"], {
        "sessionId": "stored",
        "cwd": "/repo",
        "mcpServers": <Object?>[],
      });
      for (final update in <Map<String, dynamic>>[
        {
          "sessionUpdate": "user_message_chunk",
          "content": {"type": "text", "text": "Question"},
        },
        {
          "sessionUpdate": "agent_message_chunk",
          "content": [
            {"type": "text", "text": "Answer"},
            {
              "type": "image",
              "data": "AQ==",
              "mimeType": "image/webp",
              "uri": "file:///private/history.webp",
            },
          ],
        },
      ]) {
        fake.emit({
          "jsonrpc": "2.0",
          "method": AcpMethods.sessionUpdate,
          "params": {"sessionId": "stored", "update": update},
        });
      }
      respond(load, {"sessionId": "stored"});

      final messages = await loading;
      expect(messages, hasLength(2));
      expect((messages.first.parts.single as PluginMessagePartText).text, "Question");
      expect(messages.last.parts.map((part) => part.type), [
        PluginMessagePartType.text,
        PluginMessagePartType.file,
      ]);
      final image =
          (messages.last.parts.last as PluginMessagePartFile).attachment as PluginMessageAttachmentInlineImage;
      expect(image.base64, "AQ==");
      expect(image.filename, "history.webp");
      expect(image.toString(), isNot(contains("/private/")));
    });

    // OMP stamps a model call's reasoning with a message id and replays under
    // fresh ids, so only the live tool message id lets a re-import match it.
    test("replays a tool call after stamped reasoning as the live tool message", () async {
      plugin.primeSessionDirectory(sessionId: "stored", directory: "/repo");
      final loading = plugin.getSessionMessages("stored");
      final initialize = await waitForFrame(AcpMethods.initialize);
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      respond(await waitForFrame(AcpMethods.authenticate), const {});
      final load = await waitForFrame(AcpMethods.sessionLoad);
      for (final update in <Map<String, dynamic>>[
        {
          "sessionUpdate": "agent_thought_chunk",
          "messageId": "replay-1",
          "content": {"type": "text", "text": "Thinking"},
        },
        {
          "sessionUpdate": "tool_call",
          "toolCallId": "call-1",
          "title": "bash",
          "kind": "execute",
          "status": "completed",
        },
      ]) {
        fake.emit({
          "jsonrpc": "2.0",
          "method": AcpMethods.sessionUpdate,
          "params": {"sessionId": "stored", "update": update},
        });
      }
      respond(load, {"sessionId": "stored"});

      final messages = await loading;
      expect(
        messages.map((message) => message.info.id).last,
        AcpEventMapper.toolMessageId(sessionId: "stored", toolCallId: "call-1"),
      );
      expect(messages, hasLength(2));
    });

    test("names a replayed OMP skill prompt as the skill run", () async {
      plugin.primeSessionDirectory(sessionId: "stored", directory: "/repo");
      final loading = plugin.getSessionMessages("stored");
      respond(await waitForFrame(AcpMethods.initialize), {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      respond(await waitForFrame(AcpMethods.authenticate), const {});
      final load = await waitForFrame(AcpMethods.sessionLoad);
      fake.emit({
        "jsonrpc": "2.0",
        "method": AcpMethods.sessionUpdate,
        "params": {
          "sessionId": "stored",
          "update": {
            "sessionUpdate": "user_message_chunk",
            "content": {
              "type": "text",
              "text":
                  '[IMPORTANT: User invoked the "hello" skill; follow its instructions. Full skill below.]\n\n'
                  "Reply briefly.\n\n---\n\n[Skill directory: /skills/hello]\n"
                  "Resolve relative paths in this skill against this absolute directory.\nUser: for Bob",
            },
          },
        },
      });
      respond(load, {"sessionId": "stored"});

      final [message] = await loading;
      expect(
        message.info,
        isA<PluginMessageUser>().having(
          (info) => info.invocation,
          "invocation",
          const PluginCommandInvocation(name: "skill:hello", source: PluginCommandSource.skill, arguments: "for Bob"),
        ),
      );
      expect((message.parts.single as PluginMessagePartText).text, "/skill:hello for Bob");
    });

    test("drops a replayed OMP harness reminder instead of showing it as a user turn", () async {
      plugin.primeSessionDirectory(sessionId: "stored", directory: "/repo");
      final loading = plugin.getSessionMessages("stored");
      respond(await waitForFrame(AcpMethods.initialize), {
        "protocolVersion": 1,
        "agentCapabilities": {"loadSession": true},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      respond(await waitForFrame(AcpMethods.authenticate), const {});
      final load = await waitForFrame(AcpMethods.sessionLoad);
      // The shape OMP 19.2.1 replays (probed offline): every message under a
      // fresh id, the developer-role reminder as a plain user chunk.
      for (final (kind, id, text) in [
        ("user_message_chunk", "u1", "start a server"),
        ("agent_message_chunk", "a1", "started it"),
        (
          "user_message_chunk",
          "u2",
          "<system-reminder>\nYour bash calls left 1 process running:\n"
              "- pid 4242 (&, started 3s ago): `sleep 600 &`\n</system-reminder>",
        ),
        ("agent_message_chunk", "a2", "registered it"),
      ]) {
        fake.emit({
          "jsonrpc": "2.0",
          "method": AcpMethods.sessionUpdate,
          "params": {
            "sessionId": "stored",
            "update": {
              "sessionUpdate": kind,
              "content": {"type": "text", "text": text},
              "messageId": id,
            },
          },
        });
      }
      respond(load, {"sessionId": "stored"});

      final messages = await loading;
      expect(messages.map((message) => message.info), [
        isA<PluginMessageUser>(),
        isA<PluginMessageAssistant>(),
        isA<PluginMessageAssistant>(),
      ]);
      expect(
        [for (final message in messages) (message.parts.single as PluginMessagePartText).text],
        ["start a server", "started it", "registered it"],
      );
    });

    test("replays a session the live process holds on that process, without a second omp", () async {
      await connect(capabilities: {"loadSession": true});
      final session = await create("live");
      final eventsBefore = events.length;

      final loading = plugin.getSessionMessages(session.id);
      final load = await waitForFrame(AcpMethods.sessionLoad);
      expect(load["params"], {"sessionId": "live", "cwd": "/repo", "mcpServers": <Object?>[]});
      // The replay and its response arrive in one stdout chunk.
      fake.emitChunk(
        messages: [
          for (final update in <Map<String, dynamic>>[
            {
              "sessionUpdate": "user_message_chunk",
              "content": {"type": "text", "text": "Question"},
            },
            {
              "sessionUpdate": "agent_message_chunk",
              "content": {"type": "text", "text": "Answer"},
            },
          ])
            {
              "jsonrpc": "2.0",
              "method": AcpMethods.sessionUpdate,
              "params": {"sessionId": "live", "update": update},
            },
          {"jsonrpc": "2.0", "id": load["id"], "result": const <String, dynamic>{}},
        ],
      );

      final messages = await loading;
      expect(messages.map((message) => (message.parts.single as PluginMessagePartText).text), ["Question", "Answer"]);
      expect(spawns, 1);
      expect(frames(AcpMethods.initialize), hasLength(1));
      // The replay never reaches the live stream.
      expect(events.skip(eventsBefore).whereType<BridgeSseMessagePartUpdated>(), isEmpty);
    });

    test("reports a held session's history as busy while its turn runs", () async {
      await connect(capabilities: {"loadSession": true});
      final session = await create("live");
      await send(session.id, "keep going");
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);

      await expectLater(plugin.getSessionMessages(session.id), throwsA(isA<PluginSessionHistoryBusyException>()));
      expect(frames(AcpMethods.sessionLoad), isEmpty);
      expect(spawns, 1);

      respond(prompt, {"stopReason": "end_turn"});
      await settle();
      final loading = plugin.getSessionMessages(session.id);
      respond(await waitForFrame(AcpMethods.sessionLoad), const {});
      expect(await loading, isEmpty);
      expect(spawns, 1);
    });

    test("resumes a prior-process session before prompting", () async {
      await connect(
        capabilities: const {
          "loadSession": false,
          "sessionCapabilities": {
            "resume": <String, dynamic>{},
          },
        },
      );
      plugin.primeSessionDirectory(sessionId: "stored", directory: "/repo");
      await send("stored", "continue");
      final resume = await waitForFrame(AcpMethods.sessionResume);
      expect(resume["params"], {
        "sessionId": "stored",
        "cwd": "/repo",
        "mcpServers": <Object?>[],
      });
      respond(resume, {"sessionId": "stored"});
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);
      respond(prompt, {"stopReason": "end_turn"});
      expect(frames(AcpMethods.sessionLoad), isEmpty);
    });

    test("routes configured permissions and returns the selected outcome", () async {
      await connect();
      final session = await create("session-1");
      await send(session.id, "run it");
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);

      fake.emit({
        "jsonrpc": "2.0",
        "id": 51,
        "method": AcpMethods.sessionRequestPermission,
        "params": {
          "sessionId": session.id,
          "toolCall": {
            "toolCallId": "tool-1",
            "title": "Run command",
            "kind": "execute",
          },
          "options": [
            {"optionId": "once", "name": "Allow", "kind": "allow_once"},
            {"optionId": "reject", "name": "Reject", "kind": "reject_once"},
          ],
        },
      });
      for (var i = 0; i < 200 && events.whereType<BridgeSsePermissionAsked>().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final permission = events.whereType<BridgeSsePermissionAsked>().single;
      expect(permission.sessionID, session.id);
      await plugin.replyToPermission(
        requestId: permission.requestID,
        sessionId: session.id,
        reply: PluginPermissionReply.once,
      );
      expect(fake.written.where((frame) => frame["id"] == 51).single["result"], {
        "outcome": {"outcome": "selected", "optionId": "once"},
      });
      respond(prompt, {"stopReason": "end_turn"});
    });

    test("settles cancellation before closing a resident session", () async {
      await connect(
        capabilities: const {
          "sessionCapabilities": {
            "close": <String, dynamic>{},
          },
        },
      );
      final session = await create("session-1");
      await send(session.id, "long turn");
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);

      final deleting = plugin.deleteSession(session.id);
      await waitForFrame(AcpMethods.sessionCancel);
      expect(frames(AcpMethods.sessionClose), isEmpty);
      respond(prompt, {"stopReason": "cancelled"});
      final close = await waitForFrame(AcpMethods.sessionClose);
      respond(close, const {});
      await deleting;
      expect(await plugin.getSessionStatuses(), isNot(contains(session.id)));
    });

    test("reconnects after process exit and disposes the replacement process", () async {
      await plugin.dispose();
      await fake.close();
      final processes = <FakeAcpProcess>[];
      final specs = <AcpLaunchSpec>[];
      plugin = OmpPlugin(
        sesoriMcp: null,
        userMcp: OmpUserMcpApi(homeDirectory: null, stateDirectory: "/unused"),
        binaryPath: OmpBinary.defaultBinary,
        launchDirectory: "/repo",
        scratchDirectory: null,
        clock: const ServerClock(),
        processFactory: (spec) async {
          specs.add(spec);
          final process = FakeAcpProcess();
          processes.add(process);
          fake = process;
          return process;
        },
      );
      plugin.events.listen(events.add);

      await connect();
      processes.single.exit(1);
      await Future<void>.delayed(Duration.zero);
      await plugin.resetConnectionAfterExit();
      final reconnecting = plugin.ensureConnected();
      // The live spawn reads the user's MCP config first, so wait for the
      // replacement process before reading its frames.
      for (var i = 0; i < 200 && processes.length < 2; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final initialize = await waitForFrame(AcpMethods.initialize);
      respond(initialize, {
        "protocolVersion": 1,
        "agentCapabilities": <String, dynamic>{},
        "authMethods": [
          {"id": "agent", "name": "Agent"},
        ],
      });
      final authenticate = await waitForFrame(AcpMethods.authenticate);
      respond(authenticate, const {});
      expect(await reconnecting, isTrue);
      expect(processes, hasLength(2));
      expect(specs.map((spec) => spec.command), everyElement("omp"));
      expect(specs.map((spec) => spec.args), everyElement(["acp"]));

      await plugin.dispose();
      expect(processes.last.exitCode, completion(-15));
      for (final process in processes) {
        await process.close();
      }
    });

    test("redacts missing-model failures and provides local login guidance", () async {
      await connect();
      final session = await create("session-1");
      await send(session.id, "private prompt");
      final prompt = await waitForFrame(AcpMethods.sessionPrompt);
      fake.emit({
        "jsonrpc": "2.0",
        "id": prompt["id"],
        "error": {
          "code": -32603,
          "message": "Internal error",
          "data": {
            "details": "No model selected. Database: /Users/private/.omp/models.db",
          },
        },
      });
      for (var i = 0; i < 200 && events.whereType<BridgeSseTuiToastShow>().isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }

      expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
      final toast = events.whereType<BridgeSseTuiToastShow>().single;
      expect(toast.sessionID, session.id);
      expect(toast.message, contains("run /login"));
      expect(toast.message, isNot(contains("/Users/private")));
      expect(toast.message, isNot(contains("private prompt")));
    });

    group("a prompt OMP rejects as busy with a turn of its own", () {
      void rejectAsBusy(Map<String, dynamic> prompt) => fake.emit({
        "jsonrpc": "2.0",
        "id": prompt["id"],
        "error": {
          "code": -32003,
          "message":
              "Agent is already processing. Use steer() or followUp() to queue messages, or wait for completion.",
          "data": {"reason": "session_busy", "hint": "steer|followUp|wait"},
        },
      });

      // The resend waits out the plugin's one-second retry interval.
      Future<Map<String, dynamic>> waitForResend() async {
        for (var i = 0; i < 100; i++) {
          if (frames(AcpMethods.sessionPrompt).length >= 2) return frames(AcpMethods.sessionPrompt)[1];
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        throw StateError("OMP never received the prompt again");
      }

      test("is sent again until OMP takes it", () async {
        await connect();
        final session = await create("session");
        await send(session.id, "check the build");
        final first = await waitForFrame(AcpMethods.sessionPrompt);
        rejectAsBusy(first);

        final resend = await waitForResend();
        expect(resend["params"], first["params"]);
        respond(resend, {"stopReason": "end_turn"});
        await settle();

        expect(
          events.whereType<BridgeSseMessageUpdated>().map((event) => event.info),
          isNot(contains(isA<PluginMessageError>())),
        );
        expect(events.whereType<BridgeSseSessionError>(), isEmpty);
        expect(
          events.whereType<BridgeSseMessageUpdated>().where((event) => event.info is PluginMessageUser),
          hasLength(1),
        );
        expect(events.whereType<BridgeSseSessionIdle>().single.sessionID, session.id);
      });

      test("stops waiting without an error when the session is stopped", () async {
        await connect();
        final session = await create("session");
        await send(session.id, "check the build");
        rejectAsBusy(await waitForFrame(AcpMethods.sessionPrompt));
        await settle();
        await plugin.abortSession(
          sessionId: session.id,
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );

        for (var i = 0; i < 100 && events.whereType<BridgeSseSessionIdle>().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
        expect(events.whereType<BridgeSseSessionIdle>().single.sessionID, session.id);
        expect(frames(AcpMethods.sessionPrompt), hasLength(1));
        expect(events.whereType<BridgeSseSessionError>(), isEmpty);
      });
    });

    for (final (method, capabilities) in [
      (AcpMethods.sessionLoad, const <String, dynamic>{"loadSession": true}),
      (
        AcpMethods.sessionResume,
        const <String, dynamic>{
          "loadSession": false,
          "sessionCapabilities": {"resume": <String, dynamic>{}},
        },
      ),
    ]) {
      test("explains an unrestorable session model when $method fails", () async {
        await connect(capabilities: capabilities);
        plugin.primeSessionDirectory(sessionId: "stored", directory: "/repo");
        await send("stored", "continue");
        final reopen = await waitForFrame(method);
        fake.emit({
          "jsonrpc": "2.0",
          "id": reopen["id"],
          "error": unrestorableError,
        });
        for (var i = 0; i < 200 && events.whereType<BridgeSseSessionError>().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }

        expect(frames(AcpMethods.sessionPrompt), isEmpty);
        final messages = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).toList();
        expect(messages.whereType<PluginMessageUser>(), hasLength(1));
        expect(
          messages.whereType<PluginMessageError>().single.errorMessage,
          unrestorableMessage,
        );
        expect(events.whereType<BridgeSseSessionError>().single.sessionID, "stored");
      });
    }
  });
}
