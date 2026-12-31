import "dart:async";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:muse_plugin/src/muse_binary.dart";
import "package:muse_plugin/src/serve/muse_serve_agent.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:test/test.dart";

import "../fixtures/muse_serve_fixtures.dart";
import "../support/muse_serve_peer.dart";

const Map<String, dynamic> _sesoriServer = {
  "type": "http",
  "name": "sesori_bridge",
  "url": "http://127.0.0.1:4100/mcp",
  "headers": [
    {"name": "Authorization", "value": "Bearer t1"},
  ],
};

void main() {
  late MuseServePeer muse;
  late AcpStdioClient acp;
  late List<Map<String, dynamic>> updates;
  late List<AcpServerRequest> permissionRequests;
  late List<AcpNotification> cancelRequests;

  Future<void> start({required bool readOnly}) async {
    muse = MuseServePeer();
    acp = AcpStdioClient(
      launchSpec: MuseBinary.serveLaunchSpec(binary: "muse", cwd: "/work/repo", environment: const {}),
      processFactory: MuseServeAgent.processFactory(spawn: (_) async => muse.process, readOnly: readOnly),
      logTag: "muse-agent-test",
    );
    updates = [];
    permissionRequests = [];
    cancelRequests = [];
    acp.notifications.listen((notification) {
      if (notification.method == AcpMethods.cancelRequest) cancelRequests.add(notification);
      if (notification.params["update"] case final Map<String, dynamic> update) updates.add(update);
    });
    acp.serverRequests.listen(permissionRequests.add);
    await acp.connect();
    final initializing = acp.request(
      method: "initialize",
      params: {
        "clientInfo": {"name": "sesori", "version": "9.9"},
      },
    );
    await muse.initialize();
    await initializing;
  }

  tearDown(() async {
    await acp.dispose(gracefulTimeout: Duration.zero);
    await muse.process.close();
  });

  Future<Map<String, dynamic>> newSession({List<Map<String, dynamic>> mcpServers = const [_sesoriServer]}) async {
    final creating = acp.request(method: "session/new", params: {"cwd": "/work/repo", "mcpServers": mcpServers});
    await muse.answer(method: "session/start", result: sessionStartResult());
    await muse.answer(method: "model/list", result: modelListResult());
    return await creating as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> load({
    required List<Map<String, dynamic>> mcpServers,
    required String museMethod,
  }) async {
    final loading = acp.request(
      method: "session/load",
      params: {"sessionId": fixtureSessionId, "cwd": "/work/repo", "mcpServers": mcpServers},
    );
    final params = await muse.answer(
      method: museMethod,
      result: museMethod == "session/read" ? sessionReadResult() : sessionResumeResult(),
    );
    await muse.answer(method: "model/list", result: modelListResult());
    await loading;
    return params;
  }

  /// Sends a prompt, acknowledges its turn, and returns the pending answer.
  Future<({Future<Object?> answer})> prompt({required List<Map<String, dynamic>> blocks}) async {
    final prompting = acp.request(method: "session/prompt", params: {"sessionId": fixtureSessionId, "prompt": blocks});
    await muse.answer(method: "turn/start", result: turnStartResult());
    await pumpEventQueue();
    return (answer: prompting);
  }

  void completeTurn({required String terminal}) => muse.notify(
    method: "turn/completed",
    params: {"sessionId": fixtureSessionId, "turnId": fixtureTurnId, "terminal": terminal},
  );

  group("live", () {
    /// Lets requests sent from now on time out at once instead of after a minute.
    var skipTimeouts = false;

    setUp(() {
      skipTimeouts = false;
      return runZoned(
        () => start(readOnly: false),
        zoneSpecification: ZoneSpecification(
          createTimer: (_, parent, zone, duration, callback) =>
              parent.createTimer(zone, skipTimeouts ? Duration.zero : duration, callback),
        ),
      );
    });

    test("initialize asks for session MCP and advertises load, list and images", () async {
      final initialize = muse.process.written.firstWhere((frame) => frame["method"] == "initialize");
      final params = initialize["params"] as Map<String, dynamic>;
      expect(params["clientInfo"], {"name": "sesori", "version": "9.9"});
      expect((params["capabilities"] as Map<String, dynamic>)["requestedCapabilities"], ["sessionMcp"]);
    });

    test("a new session admits exactly the servers it is given, then names its commands", () async {
      final result = await newSession();
      final start = muse.process.written.firstWhere((frame) => frame["method"] == "session/start");

      expect((start["params"] as Map<String, dynamic>)["workspaceRoot"], "/work/repo");
      expect((start["params"] as Map<String, dynamic>)["config"], {
        "admitSessionMcpServers": true,
        "mcpServers": {
          "sesori_bridge": {
            "transport": "streamableHttp",
            "url": "http://127.0.0.1:4100/mcp",
            "headers": {"Authorization": "Bearer t1"},
          },
        },
      });
      expect(result["sessionId"], fixtureSessionId);
      final options = (result["configOptions"] as List<Object?>).cast<Map<String, dynamic>>();
      expect(options.map((option) => option["id"]), ["model", "thought_level"]);
      expect(options.first["currentValue"], "test-oai");
      expect(options.last["currentValue"], "high");
      expect((options.last["options"] as List<Object?>).cast<Map<String, dynamic>>().map((option) => option["value"]), [
        "minimal",
        "low",
        "medium",
        "high",
        "xhigh",
      ]);
      await pumpEventQueue();
      expect(updates.single, {
        "sessionUpdate": "available_commands_update",
        "availableCommands": [
          {"name": "compact", "description": "Compact the conversation context"},
        ],
      });
    });

    test("a session given no servers asks for no admission", () async {
      await newSession(mcpServers: const []);
      final start = muse.process.written.firstWhere((frame) => frame["method"] == "session/start");
      expect((start["params"] as Map<String, dynamic>).containsKey("config"), isFalse);
    });

    test("a turn streams text, reasoning and a Sesori tool call, then ends", () async {
      await newSession();
      final (:answer) = await prompt(
        blocks: [
          {"type": "text", "text": "list my tasks"},
          {"type": "image", "data": "aGk=", "mimeType": "image/png"},
          {"type": "resource_link", "uri": "file:///work/repo/a.txt", "name": "a.txt"},
        ],
      );
      final turnStart = muse.process.written.firstWhere((frame) => frame["method"] == "turn/start");
      expect((turnStart["params"] as Map<String, dynamic>)["input"], [
        {"type": "text", "text": "list my tasks"},
        {"type": "image", "base64Data": "aGk=", "mediaType": "image/png"},
        {"type": "text", "text": "Attached file: a.txt (file:///work/repo/a.txt)"},
      ]);
      updates.clear();

      muse.notify(method: "item/delta", params: reasoningDelta());
      final tool = toolCallCompleted()["item"] as Map<String, dynamic>;
      muse.notify(
        method: "item/started",
        params: {
          "sessionId": fixtureSessionId,
          "item": {...tool, "status": "inProgress", "visibleOutput": null},
        },
      );
      muse.notify(method: "item/completed", params: toolCallCompleted());
      muse.notify(
        method: "item/delta",
        params: {"sessionId": fixtureSessionId, "itemId": "m1", "delta": "Tasks: alpha"},
      );
      muse.notify(
        method: "item/completed",
        params: {
          "sessionId": fixtureSessionId,
          "item": {"itemId": "m1", "kind": "agentMessage", "status": "completed", "text": "Tasks: alpha"},
        },
      );
      completeTurn(terminal: "completed");

      expect(await answer, {"stopReason": "end_turn"});
      expect(updates.map((update) => update["sessionUpdate"]), [
        "agent_thought_chunk",
        "tool_call",
        "tool_call_update",
        "agent_message_chunk",
      ]);
      expect(updates[1]["_meta"], {"museTool": "mcp__sesori_bridge__list_tasks"});
      expect(updates[1]["status"], "in_progress");
      expect(updates[2]["status"], "completed");
      expect(updates[2]["_meta"], {"museTool": "mcp__sesori_bridge__list_tasks"});
      expect(updates[2]["content"], [
        {
          "type": "content",
          "content": {"type": "text", "text": "TASKS: alpha-task, beta-task"},
        },
      ]);
      expect(updates[3]["content"], {"type": "text", "text": "Tasks: alpha"});
    });

    test("a logged-out turn fails with ACP auth_required and the login hint", () async {
      await newSession();
      final (:answer) = await prompt(
        blocks: [
          {"type": "text", "text": "hi"},
        ],
      );
      muse.notify(method: "turn/completed", params: turnCompletedLoggedOut());

      await expectLater(
        answer,
        throwsA(
          isA<AcpRpcException>()
              .having((error) => error.isAuthRequired, "auth required", isTrue)
              .having((error) => error.message, "message", contains("muse login")),
        ),
      );
    });

    test("a turn that completes in the same chunk as its ack still ends", () async {
      await newSession();
      final prompting = acp.request(
        method: "session/prompt",
        params: {
          "sessionId": fixtureSessionId,
          "prompt": [
            {"type": "text", "text": "hi"},
          ],
        },
      );
      final turnStart = await muse.next(method: "turn/start");
      muse.process.emitChunk(
        messages: [
          {"jsonrpc": "2.0", "id": turnStart["id"], "result": turnStartResult()},
          {
            "jsonrpc": "2.0",
            "method": "turn/completed",
            "params": {"sessionId": fixtureSessionId, "turnId": fixtureTurnId, "terminal": "completed"},
          },
        ],
      );
      expect(await prompting, {"stopReason": "end_turn"});
    });

    test("Stop interrupts the acknowledged turn", () async {
      await newSession();
      final (:answer) = await prompt(
        blocks: [
          {"type": "text", "text": "hi"},
        ],
      );
      acp.notify(method: "session/cancel", params: {"sessionId": fixtureSessionId});
      final interrupt = await muse.answer(method: "turn/interrupt", result: const <String, dynamic>{});
      completeTurn(terminal: "cancelled");

      expect(interrupt["turnId"], fixtureTurnId);
      expect(await answer, {"stopReason": "cancelled"});
    });

    test("a Stop before the ack interrupts the turn once it is known", () async {
      await newSession();
      final prompting = acp.request(
        method: "session/prompt",
        params: {
          "sessionId": fixtureSessionId,
          "prompt": [
            {"type": "text", "text": "hi"},
          ],
        },
      );
      final turnStart = await muse.next(method: "turn/start");
      acp.notify(method: "session/cancel", params: {"sessionId": fixtureSessionId});
      await pumpEventQueue();
      expect(muse.methods, isNot(contains("turn/interrupt")));

      muse.process.emit({"jsonrpc": "2.0", "id": turnStart["id"], "result": turnStartResult()});
      final interrupt = await muse.answer(method: "turn/interrupt", result: const <String, dynamic>{});
      completeTurn(terminal: "cancelled");

      expect(interrupt["turnId"], fixtureTurnId);
      expect(await prompting, {"stopReason": "cancelled"});
    });

    test("a Stop before a failed start does not stop the next prompt", () async {
      await newSession();
      Future<Object?> send() => acp.request(
        method: "session/prompt",
        params: {
          "sessionId": fixtureSessionId,
          "prompt": [
            {"type": "text", "text": "hi"},
          ],
        },
      );
      final failing = send();
      final failedStart = await muse.next(method: "turn/start");
      acp.notify(method: "session/cancel", params: {"sessionId": fixtureSessionId});
      await pumpEventQueue();
      muse.process.emit({
        "jsonrpc": "2.0",
        "id": failedStart["id"],
        "error": {"code": -32603, "message": "busy"},
      });
      await expectLater(failing, throwsA(isA<AcpRpcException>()));

      final retry = send();
      await muse.answer(method: "turn/start", result: turnStartResult());
      await pumpEventQueue();
      expect(muse.methods, isNot(contains("turn/interrupt")));
      completeTurn(terminal: "completed");
      expect(await retry, {"stopReason": "end_turn"});
    });

    test("/compact runs session/compact, and a no-op says why", () async {
      await newSession();
      await pumpEventQueue();
      updates.clear();
      final compacting = acp.request(
        method: "session/prompt",
        params: {
          "sessionId": fixtureSessionId,
          "prompt": [
            {"type": "text", "text": "/compact"},
          ],
        },
      );
      await muse.answer(method: "session/compact", result: compactNoopResult());

      expect(await compacting, {"stopReason": "end_turn"});
      expect(muse.methods, isNot(contains("turn/start")));
      expect(
        (updates.single["content"] as Map<String, dynamic>)["text"],
        "Nothing to compact (no_compactable_history).",
      );
    });

    group("compact ack status", () {
      late BufferingStdout log;

      setUp(() {
        log = BufferingStdout();
        IOOverrides.global = _StderrOverrides(output: log);
        addTearDown(() => IOOverrides.global = null);
      });

      Future<Object?> compactWith({required Map<String, dynamic> ack}) async {
        await newSession();
        final compacting = acp.request(
          method: "session/prompt",
          params: {
            "sessionId": fixtureSessionId,
            "prompt": [
              {"type": "text", "text": "/compact"},
            ],
          },
        );
        await muse.answer(method: "session/compact", result: ack);
        muse.notify(method: "item/completed", params: compactionCompacted());
        return await compacting;
      }

      test("a steered compaction waits for its compaction item, with no error log", () async {
        expect(await compactWith(ack: compactSteeredResult()), {"stopReason": "end_turn"});
        expect(log.text, isNot(contains("compact status")));
      });

      test("an unknown compact status logs an error and still waits for the compaction item", () async {
        expect(await compactWith(ack: {...compactAcceptedResult(), "status": "deferred"}), {"stopReason": "end_turn"});
        expect(log.text, contains("unknown compact status"));
      });
    });

    test("an admitted compaction that fails fails the command", () async {
      await newSession();
      final compacting = acp.request(
        method: "session/prompt",
        params: {
          "sessionId": fixtureSessionId,
          "prompt": [
            {"type": "text", "text": "/compact"},
          ],
        },
      );
      await muse.answer(method: "session/compact", result: compactAcceptedResult());
      muse.notify(method: "item/completed", params: compactionFailed());

      await expectLater(
        compacting,
        throwsA(isA<AcpRpcException>().having((error) => error.message, "message", contains("summarizer_failed"))),
      );
    });

    test("Stop during a compaction frees the prompt as cancelled", () async {
      await newSession();
      final compacting = acp.request(
        method: "session/prompt",
        params: {
          "sessionId": fixtureSessionId,
          "prompt": [
            {"type": "text", "text": "/compact"},
          ],
        },
      );
      await muse.answer(method: "session/compact", result: compactAcceptedResult());
      acp.notify(method: "session/cancel", params: {"sessionId": fixtureSessionId});

      expect(await compacting, {"stopReason": "cancelled"});
      // Muse's late outcome lands on nothing.
      muse.notify(method: "item/completed", params: compactionFailed());
      await pumpEventQueue();
    });

    test("loading resumes once with the servers, reads after, and resumes again for new servers", () async {
      final resumed = await load(mcpServers: const [_sesoriServer], museMethod: "session/resume");
      await pumpEventQueue();
      expect(resumed["history"], "inline");
      expect((resumed["config"] as Map<String, dynamic>)["admitSessionMcpServers"], isTrue);
      expect(updates.map((update) => update["sessionUpdate"]), [
        "user_message_chunk",
        "tool_call",
        "agent_message_chunk",
        "available_commands_update",
      ]);

      final read = await load(mcpServers: const [_sesoriServer], museMethod: "session/read");
      expect(read["excludeItems"], isFalse);

      final refreshed = {
        ..._sesoriServer,
        "headers": [
          {"name": "Authorization", "value": "Bearer t2"},
        ],
      };
      final resumedAgain = await load(mcpServers: [refreshed], museMethod: "session/resume");
      expect(
        (((resumedAgain["config"] as Map<String, dynamic>)["mcpServers"] as Map)["sesori_bridge"] as Map)["headers"],
        {"Authorization": "Bearer t2"},
      );
    });

    test("set_config_option sets the effort and answers the new state", () async {
      await newSession();
      final setting = acp.request(
        method: "session/set_config_option",
        params: {"sessionId": fixtureSessionId, "configId": "thought_level", "value": "low"},
      );
      final effort = await muse.answer(method: "session/setReasoningEffort", result: const <String, dynamic>{});
      await muse.answer(method: "model/list", result: modelListResult());
      final result = await setting as Map<String, dynamic>;

      expect(effort["reasoningEffort"], "low");
      final options = (result["configOptions"] as List<Object?>).cast<Map<String, dynamic>>();
      expect(options.last["currentValue"], "low");

      final unknown = acp.request(
        method: "session/set_config_option",
        params: {"sessionId": fixtureSessionId, "configId": "thought_level", "value": "hyper"},
      );
      await expectLater(unknown, throwsA(isA<AcpRpcException>().having((error) => error.code, "code", -32602)));
    });

    test("an approval asks the plugin, then decides the current stage", () async {
      muse.process.emit({"jsonrpc": "2.0", "id": 77, "method": "approval/request", "params": approvalRequest()});
      await pumpEventQueue();
      expect(muse.process.written.firstWhere((frame) => frame["id"] == 77)["result"], <String, dynamic>{});

      final ask = permissionRequests.single;
      expect(ask.method, "session/request_permission");
      expect((ask.params["toolCall"] as Map<String, dynamic>)["title"], "rm -rf build");
      expect((ask.params["options"] as List<Object?>).cast<Map<String, dynamic>>().map((option) => option["kind"]), [
        "allow_once",
        "allow_always",
        "reject_once",
      ]);
      acp.respondToServerRequest(
        id: ask.id,
        result: {
          "outcome": {"outcome": "selected", "optionId": "session"},
        },
      );
      final decide = await muse.answer(method: "approval/decide", result: const <String, dynamic>{});

      expect(decide["choiceId"], "session");
      expect(decide["requirementId"], {"approvalId": "01a26c10-0000-7000-8000-000000000001", "sourceIndex": 0});
    });

    for (final (stages, numbered, label) in [(1, true, "bash"), (3, true, "bash · part 3 of 3"), (3, false, "bash")]) {
      test("an approval for a command of $stages part(s), numbered: $numbered, is labelled '$label'", () async {
        final params = approvalRequest();
        final approvalId = params["approvalId"];
        params["currentRequirementId"] = {"approvalId": approvalId, "sourceIndex": stages - 1};
        params["subject"] = {
          "kind": "shell",
          "command": "a; b; c",
          "stages": [
            for (var i = 0; i < stages; i++)
              {
                "requirementId": {"approvalId": approvalId, "sourceIndex": i},
                if (numbered) ...{"position": i + 1, "totalStages": stages},
              },
          ],
        };
        muse.process.emit({"jsonrpc": "2.0", "id": 78, "method": "approval/request", "params": params});
        await pumpEventQueue();

        final toolCall = permissionRequests.single.params["toolCall"] as Map<String, dynamic>;
        expect(toolCall["kind"], label);
        expect(toolCall["title"], "a; b; c");
      });
    }

    // Muse 1.5.1 offers only "Allow once" and "Reject" (abort) for a shell command.
    for (final (answer, result) in [
      ("refused", {"outcome": "selected", "optionId": "abort"}),
      ("dismissed", {"outcome": "cancelled"}),
    ]) {
      test("a $answer approval reaches Muse when its only refusal is abort", () async {
        final params = approvalRequest()
          ..["availableChoices"] = [
            {"choiceId": "allow_once", "decision": "approved", "label": "Allow once", "scope": "once"},
            {"choiceId": "abort", "decision": "abort", "label": "Reject", "scope": "once", "acceptsFeedback": true},
          ];
        muse.process.emit({"jsonrpc": "2.0", "id": 79, "method": "approval/request", "params": params});
        await pumpEventQueue();

        final ask = permissionRequests.single;
        expect((ask.params["options"] as List<Object?>).cast<Map<String, dynamic>>().map((option) => option["kind"]), [
          "allow_once",
          "reject_once",
        ]);
        acp.respondToServerRequest(id: ask.id, result: {"outcome": result});
        final decide = await muse.answer(method: "approval/decide", result: const <String, dynamic>{});

        expect(decide["choiceId"], "abort");
      });
    }

    group("an approval nobody can answer", () {
      late Future<Object?> prompting;

      Future<void> ask({required List<Map<String, dynamic>> choices, required Map<String, dynamic> outcome}) async {
        await newSession();
        final (:answer) = await prompt(
          blocks: [
            {"type": "text", "text": "hi"},
          ],
        );
        prompting = answer;
        final params = approvalRequest()
          ..["turnId"] = fixtureTurnId
          ..["availableChoices"] = choices;
        muse.process.emit({"jsonrpc": "2.0", "id": 80, "method": "approval/request", "params": params});
        await pumpEventQueue();
        acp.respondToServerRequest(id: permissionRequests.single.id, result: {"outcome": outcome});
      }

      Future<void> failDecision() async {
        final decide = await muse.next(method: "approval/decide");
        muse.process.emit({
          "jsonrpc": "2.0",
          "id": decide["id"],
          "error": {"code": -32603, "message": "broken"},
        });
      }

      Matcher failsWith({required String message}) =>
          throwsA(isA<AcpRpcException>().having((error) => error.message, "message", message));

      const allow = {"choiceId": "allow_once", "decision": "approved", "label": "Allow once", "scope": "once"};

      test("stops the turn when Muse offers no refusal", () async {
        await ask(
          choices: [
            allow,
            {"choiceId": "nope", "decision": "renamed", "label": "Reject", "scope": "once"},
          ],
          outcome: {"outcome": "cancelled"},
        );
        final failure = expectLater(
          prompting,
          failsWith(message: "Muse didn't offer a way to refuse this, so the turn was stopped."),
        );
        final interrupt = await muse.next(method: "turn/interrupt");
        // Muse may end the turn before it answers the interrupt.
        completeTurn(terminal: "cancelled");
        muse.process.emit({"jsonrpc": "2.0", "id": interrupt["id"], "result": const <String, dynamic>{}});

        await failure;
        expect((interrupt["params"] as Map<String, dynamic>)["turnId"], fixtureTurnId);
      });

      test("stops the turn when the answer can't be sent", () async {
        await ask(choices: [allow], outcome: {"outcome": "selected", "optionId": "allow_once"});
        final failure = expectLater(
          prompting,
          failsWith(message: "Your answer didn't reach Muse, so the turn was stopped."),
        );
        await failDecision();
        await muse.answer(method: "turn/interrupt", result: const <String, dynamic>{});

        await failure;
      });

      test("lets the turn go on when Muse only confirms the answer late", () async {
        await ask(choices: [allow], outcome: {"outcome": "selected", "optionId": "allow_once"});
        skipTimeouts = true;
        await muse.next(method: "approval/decide");
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(muse.methods, isNot(contains("turn/interrupt")));
        completeTurn(terminal: "completed");

        expect(await prompting, {"stopReason": "end_turn"});
      });

      test("shows no error when the user is already stopping the turn", () async {
        await ask(choices: [allow], outcome: {"outcome": "selected", "optionId": "allow_once"});
        acp.notify(method: "session/cancel", params: {"sessionId": fixtureSessionId});
        await failDecision();
        await muse.answer(method: "turn/interrupt", result: const <String, dynamic>{});
        await pumpEventQueue();
        completeTurn(terminal: "cancelled");

        expect(await prompting, {"stopReason": "cancelled"});
      });
    });

    test("an approval Muse settles itself is withdrawn from the plugin", () async {
      muse.process.emit({"jsonrpc": "2.0", "id": 78, "method": "approval/request", "params": approvalRequest()});
      await pumpEventQueue();
      final ask = permissionRequests.single;
      muse.notify(
        method: "approval/resolved",
        params: {"sessionId": fixtureSessionId, "approvalId": "01a26c10-0000-7000-8000-000000000001"},
      );
      await pumpEventQueue();

      expect(cancelRequests.single.params["requestId"], ask.id);
      expect(muse.methods, isNot(contains("approval/decide")));
    });

    test("a request the plugin can't answer is refused", () async {
      muse.process.emit({"jsonrpc": "2.0", "id": 79, "method": "userInput/request", "params": <String, dynamic>{}});
      await pumpEventQueue();
      final answer = muse.process.written.firstWhere((frame) => frame["id"] == 79);
      expect((answer["error"] as Map<String, dynamic>)["code"], -32601);
    });

    test("listing names each session by its Muse name", () async {
      final listing = acp.request(method: "session/list", params: {"cwd": "/work/repo"});
      final params = await muse.answer(method: "session/list", result: sessionListResult());
      final result = await listing as Map<String, dynamic>;

      expect(params["workspaceRoot"], "/work/repo");
      expect(result["nextCursor"], "cursor-2");
      expect((result["sessions"] as List<Object?>).single, {
        "sessionId": fixtureSessionId,
        "cwd": "/work/repo",
        "title": "vivid-umbra",
        "updatedAt": DateTime.parse("2026-12-12T20:46:50.465837Z").millisecondsSinceEpoch,
      });
    });
  });

  group("read-only", () {
    setUp(() => start(readOnly: true));

    test("history Muse can't return inline fails the load", () async {
      final loading = acp.request(
        method: "session/load",
        params: {"sessionId": fixtureSessionId, "cwd": "/work/repo", "mcpServers": <Object?>[]},
      );
      await muse.answer(
        method: "session/read",
        result: {
          ...sessionReadResult(),
          "history": {"mode": "none", "noneReason": "projectionUnavailable", "snapshot": null, "items": null},
        },
      );
      await expectLater(loading, throwsA(isA<AcpRpcException>()));
    });

    test("loading reads the session and never resumes it", () async {
      final loading = acp.request(
        method: "session/load",
        params: {"sessionId": fixtureSessionId, "cwd": "/work/repo", "mcpServers": <Object?>[]},
      );
      await muse.answer(method: "session/read", result: sessionReadResult());

      expect(await loading, {"configOptions": <Object?>[]});
      expect(muse.methods, isNot(contains("session/resume")));
      expect(updates.first, {
        "sessionUpdate": "user_message_chunk",
        "content": {"type": "text", "text": "/compact"},
        "messageId": "d45c2495-f3ab-4552-9e56-3c16748a1f45",
      });
    });
  });
}

final class _StderrOverrides({required final BufferingStdout _output}) extends IOOverrides {
  @override
  Stdout get stderr => _output;
}
