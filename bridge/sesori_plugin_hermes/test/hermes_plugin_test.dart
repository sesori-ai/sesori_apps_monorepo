import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:fake_async/fake_async.dart";
import "package:hermes_plugin/hermes_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/hermes_plugin_fixture.dart";

/// The `initialize` result Hermes advertises before 1.0.8 (verified 2026-08-20
/// against Hermes Agent 0.20.4): load/list/resume/fork session capabilities,
/// image prompt support, and no `closeSession`. The base must therefore
/// never call `session/close`. Auth mirrors `build_auth_methods()`: the
/// configured provider as an agent method first, then a terminal-setup
/// method.
const Map<String, dynamic> hermesInitializeResult = {
  "protocolVersion": 1,
  "agentCapabilities": {
    "loadSession": true,
    "promptCapabilities": {"image": true},
    "sessionCapabilities": {
      "fork": <String, dynamic>{},
      "list": <String, dynamic>{},
      "resume": <String, dynamic>{},
    },
  },
  "authMethods": [
    {
      "id": "opencode-go",
      "name": "opencode-go runtime credentials",
      "description": "Authenticate Hermes using the currently configured opencode-go runtime credentials.",
    },
    {
      "type": "terminal",
      "id": "hermes-setup",
      "name": "Configure Hermes provider",
      "description": "Open Hermes' interactive model/provider setup in a terminal.",
    },
  ],
};

void main() {
  group("HermesPlugin", () {
    late FakeAcpProcess fake;
    late HermesPlugin plugin;
    late Set<Object?> handledFrameIds;

    setUp(() {
      fake = FakeAcpProcess();
      handledFrameIds = {};
      plugin = buildHermesPlugin(fake: fake);
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);

    Future<Map<String, dynamic>> waitForFrame({required String method}) async {
      for (var i = 0; i < 50; i++) {
        final matches = fake.written.where(
          (frame) => frame["method"] == method && !handledFrameIds.contains(frame["id"]),
        );
        if (matches.isNotEmpty) {
          final frame = matches.first;
          handledFrameIds.add(frame["id"]);
          return frame;
        }
        await pump();
      }
      throw StateError("agent never wrote a '$method' frame");
    }

    Future<void> respond({
      required String method,
      required Map<String, dynamic> result,
    }) async {
      final frame = await waitForFrame(method: method);
      fake.emit({"jsonrpc": "2.0", "id": frame["id"], "result": result});
      await pump();
    }

    Future<void> connect() async {
      final connecting = plugin.ensureConnected();
      await respond(method: "initialize", result: hermesInitializeResult);
      // Hermes advertises the configured provider method first, then a
      // terminal-setup method; with authMethodId null the handshake picks the
      // first non-terminal method.
      final authFrame = await waitForFrame(method: "authenticate");
      expect(
        (authFrame["params"] as Map).cast<String, dynamic>()["methodId"],
        "opencode-go",
        reason: "the plugin must authenticate against the configured provider, not the setup method",
      );
      fake.emit({"jsonrpc": "2.0", "id": authFrame["id"], "result": <String, dynamic>{}});
      expect(await connecting, isTrue);
    }

    group("an approval Hermes stopped waiting for", () {
      const unanswered =
          "terminal failed: BLOCKED: Command timed out without user response."
          " The user has NOT consented to this action. Do NOT retry this command.";
      List<Map<String, dynamic>> content({required String text}) => [
        {
          "type": "content",
          "content": {"type": "text", "text": text},
        },
      ];
      Future<void> update({required Map<String, dynamic> update}) async {
        fake.emit({
          "jsonrpc": "2.0",
          "method": "session/update",
          "params": {"sessionId": "s1", "update": update},
        });
        await pump();
      }

      Future<void> start({required String id, required String command}) => update(
        update: {
          "sessionUpdate": "tool_call",
          "toolCallId": id,
          "title": "terminal: $command",
          "content": content(text: "\$ $command"),
        },
      );
      Future<void> end({required String id, required String status, required String text}) => update(
        update: {
          "sessionUpdate": "tool_call_update",
          "toolCallId": id,
          "status": status,
          "content": content(text: text),
        },
      );
      Future<void> close({required String id, required String status}) => update(
        update: {"sessionUpdate": "tool_call_update", "toolCallId": id, "status": status},
      );
      Future<void> request({required int number, required Map<String, dynamic> toolCall}) async {
        fake.emit({
          "jsonrpc": "2.0",
          "id": number,
          "method": "session/request_permission",
          "params": {
            "sessionId": "s1",
            "options": [
              {"kind": "allow_once", "name": "Allow once", "optionId": "allow_once"},
              {"kind": "reject_once", "name": "Deny", "optionId": "deny"},
            ],
            "toolCall": toolCall,
          },
        });
        await pump();
      }

      Future<void> ask({required int number, required String command}) => request(
        number: number,
        toolCall: {
          "toolCallId": "perm-check-$number",
          "title": command,
          "rawInput": {"command": command, "description": ""},
        },
      );
      Future<void> reply({required String requestId}) =>
          plugin.replyToPermission(requestId: requestId, sessionId: "s1", reply: PluginPermissionReply.once);
      Matcher endedAs(PluginPermissionEnd end) =>
          isA<PluginPermissionEndedException>().having((error) => error.end, "end", end);

      Future<int> open() async => (await plugin.getPendingPermissions(sessionId: "s1")).length;

      setUp(connect);

      const deniedEdit = "write_file failed for a.txt: Edit approval denied by ACP client; file was not modified.";
      Future<void> askEdit({required String id, required int number, required String path}) async {
        await update(
          update: {
            "sessionUpdate": "tool_call",
            "toolCallId": id,
            "title": "write_file: $path",
            "kind": "edit",
            "locations": [
              {"path": path},
            ],
          },
        );
        await request(
          number: number,
          toolCall: {
            "toolCallId": "edit-approval-$number",
            "title": "Approve edit: /repo/$path",
            "kind": "edit",
            "rawInput": {
              "tool": "write_file",
              "arguments": {"path": path, "content": "new"},
            },
          },
        );
      }

      test("goes away when nobody answered in time", () async {
        await start(id: "a", command: "rm -rf a");
        await ask(number: 1, command: "rm -rf a");
        await start(id: "b", command: "rm -rf b");
        await ask(number: 2, command: "rm -rf b");

        final asked = await plugin.getPendingPermissions(sessionId: "s1");
        await end(id: "a", status: "failed", text: unanswered);

        final left = await plugin.getPendingPermissions(sessionId: "s1");
        expect(left.single.description, contains("rm -rf b"));
        await expectLater(reply(requestId: asked.first.id), throwsA(endedAs(PluginPermissionEnd.unanswered)));
        await reply(requestId: left.single.id);
        expect(fake.written.where((frame) => frame["method"] == null).map((frame) => frame["id"]), [2]);
      });

      test("stays when a command only prints that sentence or fails otherwise", () async {
        await ask(number: 1, command: "rm -rf a");
        for (final (status, text) in [
          ("completed", unanswered),
          ("failed", "terminal result\n- **output:** $unanswered\n- **exit_code:** 1"),
          ("failed", "terminal failed: BLOCKED: Command denied by user."),
        ]) {
          await start(id: "a", command: "rm -rf a");
          await end(id: "a", status: status, text: text);
        }
        expect(await open(), 1);
      });

      test("stays when two open approvals are for the same command", () async {
        await start(id: "a", command: "rm -rf a");
        await ask(number: 1, command: "rm -rf a");
        await ask(number: 2, command: "rm -rf a");
        await end(id: "a", status: "failed", text: unanswered);
        expect(await open(), 2);
      });

      test("goes away for a file edit that was refused or not answered in time", () async {
        await askEdit(id: "e", number: 1, path: "a.txt");
        final asked = await plugin.getPendingPermissions(sessionId: "s1");
        await end(
          id: "e",
          status: "failed",
          text: deniedEdit,
        );
        expect(await open(), 0);
        await expectLater(
          reply(requestId: asked.single.id),
          throwsA(endedAs(PluginPermissionEnd.refusedOrUnanswered)),
        );
      });

      test("names the user's own refusal of a file edit, and no other edit", () async {
        final events = <BridgeSseEvent>[];
        final subscription = plugin.events.listen(events.add);
        addTearDown(subscription.cancel);
        await askEdit(id: "e", number: 1, path: "a.txt");
        final asked = await plugin.getPendingPermissions(sessionId: "s1");
        await plugin.replyToPermission(
          requestId: asked.single.id,
          sessionId: "s1",
          reply: PluginPermissionReply.reject,
        );
        await end(id: "e", status: "failed", text: deniedEdit);
        Matcher fails({required String error}) =>
            isA<PluginMessagePartTool>().having((part) => part.state.error, "error", error);
        expect(
          events.whereType<BridgeSseMessagePartUpdated>().last.part,
          fails(error: "You didn't allow this step"),
        );

        await askEdit(id: "e2", number: 2, path: "a.txt");
        await end(id: "e2", status: "failed", text: deniedEdit);
        expect(
          events.whereType<BridgeSseMessagePartUpdated>().last.part,
          fails(error: "Not run: refused or not answered in time"),
        );
      });

      test("keeps naming a refused file edit when another edit is allowed and the agent writes on", () async {
        final events = <BridgeSseEvent>[];
        final subscription = plugin.events.listen(events.add);
        addTearDown(subscription.cancel);
        await askEdit(id: "e", number: 1, path: "a.txt");
        await askEdit(id: "e2", number: 2, path: "b.txt");
        final asked = await plugin.getPendingPermissions(sessionId: "s1");
        for (final (index, answer) in [PluginPermissionReply.reject, PluginPermissionReply.once].indexed) {
          await plugin.replyToPermission(requestId: asked[index].id, sessionId: "s1", reply: answer);
        }
        Future<String?> shownAfterFailure() async {
          await end(id: "e", status: "failed", text: deniedEdit);
          return events
              .whereType<BridgeSseMessagePartUpdated>()
              .map((event) => event.part)
              .whereType<PluginMessagePartTool>()
              .last
              .state
              .error;
        }

        expect(await shownAfterFailure(), "You didn't allow this step");
        await update(
          update: {
            "sessionUpdate": "agent_message_chunk",
            "messageId": "m1",
            "content": {"type": "text", "text": "I will leave a.txt alone."},
          },
        );
        expect(await shownAfterFailure(), "You didn't allow this step");
      });

      test("says nothing about an approval that only closed with its turn", () async {
        await ask(number: 1, command: "rm -rf a");
        final asked = await plugin.getPendingPermissions(sessionId: "s1");
        await close(id: "perm-check-1", status: "failed");
        expect(await open(), 0);
        await reply(requestId: asked.single.id);
      });

      test("goes away when it was answered elsewhere, and only that one", () async {
        await start(id: "a", command: "rm -rf a");
        await ask(number: 1, command: "rm -rf a");
        await ask(number: 2, command: "rm -rf b");
        await close(id: "perm-check-1", status: "pending");
        expect(await open(), 2);
        final asked = await plugin.getPendingPermissions(sessionId: "s1");
        await close(id: "perm-check-1", status: "failed");
        final left = await plugin.getPendingPermissions(sessionId: "s1");
        expect(left.single.description, contains("rm -rf b"));
        await expectLater(reply(requestId: asked.first.id), throwsA(endedAs(PluginPermissionEnd.answeredElsewhere)));
      });
    });

    test("keeps waiting for the handshake while Hermes finishes a pending update", () {
      fakeAsync((async) {
        final updating = FakeAcpProcess();
        final updatingPlugin = buildHermesPlugin(fake: updating);
        bool? connected;
        int? killedWith;
        unawaited(updatingPlugin.ensureConnected().then((value) => connected = value));
        unawaited(updating.exitCode.then((code) => killedWith = code));
        async.flushMicrotasks();
        updating.emitStderr(text: "hermes: finishing an interrupted source update...\n");

        // Well past the stock 60 s handshake deadline, as a slow update takes.
        async.elapse(const Duration(minutes: 5));
        expect(connected, isNull, reason: "the agent must not be killed while it finishes the update");
        expect(killedWith, isNull);

        final initialize = updating.written.singleWhere((frame) => frame["method"] == "initialize");
        updating.emit({"jsonrpc": "2.0", "id": initialize["id"], "result": hermesInitializeResult});
        async.flushMicrotasks();
        final authenticate = updating.written.singleWhere((frame) => frame["method"] == "authenticate");
        updating.emit({"jsonrpc": "2.0", "id": authenticate["id"], "result": <String, dynamic>{}});
        async.flushMicrotasks();
        expect(connected, isTrue);

        unawaited(updatingPlugin.dispose());
        unawaited(updating.close());
        async.flushMicrotasks();
      });
    });

    test("id is hermes", () {
      expect(plugin.id, "hermes");
    });

    test("the default binary is the Hermes CLI and the launch spec drives `hermes acp`", () {
      expect(HermesBinary.defaultBinary, "hermes");
      final spec = HermesBinary.launchSpec(
        binary: HermesBinary.defaultBinary,
        cwd: "/repo",
        environment: const {},
      );
      expect(spec.command, "hermes");
      expect(spec.args, ["acp"]);
    });

    test("uses the stock ACP policies", () {
      expect(plugin.authMethodId, isNull, reason: "Hermes provider ids are dynamic");
      expect(plugin.initializeCapabilityMeta, isNull);
      expect(plugin.supportsFormElicitation, isFalse, reason: "no elicitation/create on Hermes");
      expect(plugin.sessionCloseSettlementTimeout, const Duration(seconds: 5));
    });

    test("handshake succeeds against Hermes's advertised capabilities", () async {
      await connect();
    });

    test("terminal-only setup authentication keeps the plugin blocked", () async {
      final connecting = plugin.ensureConnected();
      await respond(
        method: "initialize",
        result: {
          "protocolVersion": 1,
          "agentCapabilities": <String, dynamic>{},
          "authMethods": [
            {
              "type": "terminal",
              "id": "hermes-setup",
              "name": "Configure Hermes provider",
            },
          ],
        },
      );

      expect(fake.written.where((frame) => frame["method"] == "authenticate"), isEmpty);
      expect(await connecting, isFalse);
    });

    test("a prompt turn streams text chunks into part delta events", () async {
      await connect();
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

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
      await respond(method: "session/new", result: const {"sessionId": "s1"});
      final session = await creating;
      expect(session.id, "s1");

      final prompting = plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: session.id,
        parts: const [PluginPromptPart.text(text: "Hello")],
        variant: null,
        agent: null,
        model: null,
      );
      final promptFrame = await waitForFrame(method: "session/prompt");
      final params = (promptFrame["params"] as Map).cast<String, dynamic>();
      expect(params["sessionId"], "s1");
      final prompt = params["prompt"] as List;
      expect(
        (prompt.single as Map)["text"],
        "Hello",
        reason: "the prompt part must reach the agent verbatim",
      );
      fake.emit({"jsonrpc": "2.0", "id": promptFrame["id"], "result": <String, dynamic>{}});
      await prompting;

      // Hermes streams assistant output as session/update agent_message_chunk
      // notifications (same shape the base mapper expects).
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "s1",
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "Hello"},
          },
        },
      });
      await pump();

      expect(events.whereType<BridgeSseMessagePartDelta>().single.delta, "Hello");
    });

    test("a busy follow-up cancels the active turn before replacement dispatch", () async {
      await connect();
      final events = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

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
      await respond(method: "session/new", result: const {"sessionId": "s-follow-up"});
      final session = await creating;

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: session.id,
        parts: const [PluginPromptPart.text(text: "first")],
        variant: null,
        agent: null,
        model: null,
      );
      final firstPrompt = await waitForFrame(method: "session/prompt");

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: session.id,
        parts: const [PluginPromptPart.text(text: "replace it")],
        variant: null,
        agent: null,
        model: null,
      );
      final cancel = await waitForFrame(method: "session/cancel");
      expect(cancel["params"], {"sessionId": session.id});
      expect(fake.written.where((frame) => frame["method"] == "session/prompt"), hasLength(1));
      expect((await plugin.getQueuedPrompts(sessionId: session.id)).single.id, "prompt-2");

      fake.emit({
        "jsonrpc": "2.0",
        "id": firstPrompt["id"],
        "result": {"stopReason": "cancelled"},
      });
      final replacement = await waitForFrame(method: "session/prompt");
      final replacementParams = (replacement["params"] as Map).cast<String, dynamic>();
      expect(replacementParams["sessionId"], session.id);
      expect(((replacementParams["prompt"] as List).single as Map)["text"], "replace it");
      expect(await plugin.getQueuedPrompts(sessionId: session.id), isEmpty);
      expect(events.whereType<BridgeSseSessionIdle>(), isEmpty);

      fake.emit({
        "jsonrpc": "2.0",
        "id": replacement["id"],
        "result": {"stopReason": "end_turn"},
      });
      for (var i = 0; i < 10 && events.whereType<BridgeSseSessionIdle>().isEmpty; i++) {
        await pump();
      }
      expect(events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      expect(events.whereType<BridgeSseSessionError>(), isEmpty);
    });

    test("a stop reaches Hermes only while a turn runs", () async {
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
      await respond(method: "session/new", result: const {"sessionId": "s-stop"});
      final session = await creating;
      Future<PluginAbortResult> stop() => plugin.abortSession(
        sessionId: session.id,
        subAgents: PluginAbortSubAgentPolicy.confirm,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      Iterable<Map<String, dynamic>> cancels() => fake.written.where((frame) => frame["method"] == "session/cancel");

      // Hermes keeps a cancel sent to an idle session and refuses the next prompt.
      expect(await stop(), isA<PluginAbortAccepted>());
      await pump();
      expect(cancels(), isEmpty);

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: session.id,
        parts: const [PluginPromptPart.text(text: "work")],
        variant: null,
        agent: null,
        model: null,
      );
      await waitForFrame(method: "session/prompt");
      expect(await stop(), isA<PluginAbortAccepted>());
      expect(cancels().single["params"], {"sessionId": session.id});
    });

    test("deleteSession never calls session/close when closeSession is not advertised", () async {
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
      await respond(method: "session/new", result: const {"sessionId": "s1"});
      await creating;

      await plugin.deleteSession("s1");
      await pump();

      expect(
        fake.written.where((frame) => frame["method"] == "session/close"),
        isEmpty,
        reason: "Hermes before 1.0.8 does not advertise closeSession, so deletion must be local-only",
      );
    });

    test("a close refused as not_found means Hermes does not know the session", () {
      AcpRpcException refusal({required Object? data}) => AcpRpcException(
        method: AcpRpcException.responseMethod,
        code: -32603,
        message: "Internal error",
        data: data,
      );
      expect(plugin.isUnknownSessionRefusal(error: refusal(data: const {"details": "not_found"})), isTrue);
      expect(plugin.isUnknownSessionRefusal(error: refusal(data: const {"details": "boom"})), isFalse);
      expect(plugin.isUnknownSessionRefusal(error: refusal(data: null)), isFalse);
    });

    test("a selected catalog model is applied before session creation completes", () async {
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
        model: const (
          providerID: "opencode-go",
          modelID: "opencode-go:gpt-5",
        ),
      );
      await respond(
        method: "session/new",
        result: const {
          "sessionId": "s1",
          "models": {
            "currentModelId": "opencode-go:deepseek-v4-flash",
            "availableModels": [
              {
                "modelId": "opencode-go:deepseek-v4-flash",
                "name": "OpenCode Go · deepseek-v4-flash",
                "description": "Provider: OpenCode Go • current",
              },
              {
                "modelId": "opencode-go:gpt-5",
                "name": "OpenCode Go · GPT-5",
                "description": "Provider: OpenCode Go",
              },
            ],
          },
        },
      );

      final setModelFrame = await waitForFrame(method: "session/set_model");
      expect(
        (setModelFrame["params"] as Map).cast<String, dynamic>(),
        {"sessionId": "s1", "modelId": "opencode-go:gpt-5"},
      );
      fake.emit({
        "jsonrpc": "2.0",
        "id": setModelFrame["id"],
        "result": <String, dynamic>{},
      });

      expect((await creating).id, "s1");
    });

    test("a rejected model switch fails the turn before session/prompt", () async {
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
      await respond(
        method: "session/new",
        result: const {
          "sessionId": "s1",
          "models": {
            "currentModelId": "opencode-go:deepseek-v4-flash",
            "availableModels": [
              {
                "modelId": "opencode-go:deepseek-v4-flash",
                "name": "OpenCode Go · deepseek-v4-flash",
                "description": "Provider: OpenCode Go • current",
              },
              {
                "modelId": "opencode-go:gpt-5",
                "name": "OpenCode Go · GPT-5",
                "description": "Provider: OpenCode Go",
              },
            ],
          },
        },
      );
      await creating;
      final failedTurn = plugin.events.where((event) => event is BridgeSseSessionError).first;

      await plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s1",
        parts: const [PluginPromptPart.text(text: "Hello")],
        variant: null,
        agent: null,
        model: const (
          providerID: "opencode-go",
          modelID: "opencode-go:gpt-5",
        ),
      );
      final setModelFrame = await waitForFrame(method: "session/set_model");
      fake.emit({
        "jsonrpc": "2.0",
        "id": setModelFrame["id"],
        "error": {
          "code": -32603,
          "message": "Internal error",
        },
      });

      await failedTurn.timeout(const Duration(seconds: 1));
      expect(
        fake.written.where((frame) => frame["method"] == "session/prompt"),
        isEmpty,
      );
    });
  });
}
