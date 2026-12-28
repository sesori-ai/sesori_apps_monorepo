import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// `getSessionMessages` replays a stored thread via a short-lived `session/load`
/// client. cursor-agent rejects that load for some stored sessions with
/// method-not-found / invalid-params (a session created by a prior agent
/// process, or whose worktree was moved/removed). That is not a transport
/// failure, so the read path must degrade to a usable (possibly empty) thread —
/// mirroring the resume path — instead of 502ing the whole session-detail view.
void main() {
  group("AcpPlugin history replay", () {
    late FakeAcpProcess fake;
    late AcpPlugin plugin;
    const cwd = "/repo";
    const sessionId = "prior-run-session";

    setUp(() {
      fake = FakeAcpProcess();
      plugin = composeTestAcpPlugin(sesoriMcp: null, processFactory: (_) async => fake, launchDirectory: cwd);
      // Prime the session's directory so the replay skips the live warm-up
      // enumeration and the only client it spins up is the replay client.
      plugin.primeSessionDirectory(sessionId: sessionId, directory: cwd);
    });

    tearDown(() async {
      await plugin.dispose();
      await fake.close();
    });

    Future<void> pump() => Future<void>.delayed(Duration.zero);
    Future<Map<String, dynamic>> waitForFrame(String method) async {
      for (var i = 0; i < 400; i++) {
        final matches = fake.written.where((f) => f["method"] == method);
        if (matches.isNotEmpty) return matches.last;
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      throw StateError("agent never wrote a '$method' frame");
    }

    Future<void> completeReplayHandshake() async {
      final initFrame = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initFrame["id"],
        "result": {
          "protocolVersion": 1,
          "agentCapabilities": {"loadSession": true},
          "authMethods": <Object?>[],
        },
      });
      await pump();
    }

    test("session/load rejected with -32602 degrades to a usable thread, not a 502", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      expect((loadFrame["params"] as Map)["sessionId"], sessionId);
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {"code": -32602, "message": "Invalid params"},
      });

      // The session stays openable: an empty (but usable) thread, not a throw.
      expect(await loading, isEmpty);
    });

    test("session/load rejected with -32601 also degrades to a usable thread", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {"code": -32601, "message": "Method not found"},
      });

      expect(await loading, isEmpty);
    });

    test("a null session/load result surfaces as a typed failure", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      fake.emit({"jsonrpc": "2.0", "id": loadFrame["id"], "result": null});

      await expectLater(
        loading,
        throwsA(
          isA<PluginOperationException>().having(
            (error) => error.operation,
            "operation",
            "session/load history replay",
          ),
        ),
      );
    });

    test("a load error the plugin does not recognize as unrestorable stays a plain failure", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {
          "code": -32603,
          "message": "Internal error",
          "data": {"details": "Could not restore model anthropic/claude-old"},
        },
      });

      await expectLater(
        loading,
        throwsA(
          allOf(
            isA<PluginOperationException>().having((error) => error.cause, "cause", isA<AcpRpcException>()),
            isNot(isA<PluginSessionUnrestorableException>()),
          ),
        ),
      );
    });

    test("partial history replayed before a -32602 rejection is preserved", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      // Some history streamed in before the agent rejected the load.
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "agent_message_chunk",
            "content": {"type": "text", "text": "partial reply"},
          },
        },
      });
      await pump();
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {"code": -32602, "message": "Invalid params"},
      });

      final messages = await loading;
      expect(messages, isNotEmpty, reason: "history collected before the rejection must survive");
      final text = messages
          .expand((m) => m.parts)
          .where((p) => p.type == PluginMessagePartType.text)
          .map((p) => p.text)
          .join();
      expect(text, contains("partial reply"));
    });

    test("a replayed turn that ran an advertised command is named, others stay plain", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      void emitUpdate(Map<String, dynamic> update) => fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {"sessionId": sessionId, "update": update},
      });
      emitUpdate({
        "sessionUpdate": "user_message_chunk",
        "content": {"type": "text", "text": "/review src"},
      });
      emitUpdate({
        "sessionUpdate": "agent_message_chunk",
        "content": {"type": "text", "text": "reviewed"},
      });
      emitUpdate({
        "sessionUpdate": "user_message_chunk",
        "content": {"type": "text", "text": "/tmp/x is broken"},
      });
      // The agent advertises its commands after the history, as Hermes does.
      emitUpdate({
        "sessionUpdate": "available_commands_update",
        "availableCommands": [
          {"name": "review", "description": "Review code"},
        ],
      });
      await pump();
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {"code": -32602, "message": "Invalid params"},
      });

      final invocations = [
        for (final message in await loading)
          if (message.info case PluginMessageUser(:final invocation)) invocation,
      ];
      expect(invocations, const [
        PluginCommandInvocation(name: "review", source: PluginCommandSource.command, arguments: "src"),
        null,
      ]);
    });

    test("getSessionMessages materializes standard images through its dedicated replay client", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();
      final loadFrame = await waitForFrame("session/load");

      for (final update in <Map<String, dynamic>>[
        {
          "sessionUpdate": "agent_message_chunk",
          "content": [
            {"type": "text", "text": "before"},
            {
              "type": "image",
              "data": "AA==",
              "mimeType": "image/png",
              "uri": "file:///private/assistant.png",
            },
            {"type": "text", "text": "after"},
          ],
        },
        {
          "sessionUpdate": "tool_call",
          "toolCallId": "t1",
          "kind": "read",
          "status": "completed",
          "content": [
            {
              "type": "content",
              "content": {"type": "text", "text": "tool output"},
            },
            {
              "type": "content",
              "content": {
                "type": "image",
                "data": "AQ==",
                "mimeType": "image/webp",
                "uri": "https://private.example/tool.webp?token=secret",
              },
            },
          ],
        },
        {
          "sessionUpdate": "agent_message_chunk",
          "content": {"type": "text", "text": "done"},
        },
      ]) {
        fake.emit({
          "jsonrpc": "2.0",
          "method": "session/update",
          "params": {"sessionId": sessionId, "update": update},
        });
      }
      await pump();
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "result": {"sessionId": sessionId},
      });

      final messages = await loading;
      expect(messages, hasLength(3));
      // Replayed messages carry the same `agent` the live mapper stamps (the
      // plugin id, "acp"), not the display name ("ACP") — otherwise a reloaded
      // session would report a different agent than it did live.
      expect(
        messages.first.info,
        isA<PluginMessageAssistant>().having((message) => message.agent, "agent", "acp"),
      );
      expect(messages.first.parts.map((part) => part.type), [
        PluginMessagePartType.text,
        PluginMessagePartType.file,
        PluginMessagePartType.text,
      ]);
      final assistantAttachment = messages.first.parts[1].attachment as PluginMessageAttachmentInlineImage;
      expect(assistantAttachment.base64, "AA==");
      expect(assistantAttachment.filename, "assistant.png");

      final tool = messages[1].parts.single;
      expect(tool.state.output, "tool output");
      final toolAttachment = tool.state.attachments.single as PluginMessageAttachmentInlineImage;
      expect(toolAttachment.base64, "AQ==");
      expect(toolAttachment.filename, "tool.webp");
      expect(toolAttachment.toString(), isNot(contains("private.example")));
      expect(messages.last.parts.single.text, "done");
    });

    test("a command snapshot replayed before a -32602 rejection still triggers a refresh", () async {
      final emitted = <BridgeSseEvent>[];
      plugin.events.listen(emitted.add);
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      // The agent replayed a command snapshot before rejecting the load. The
      // process-global command tracker consumed it, so consumers must still be
      // nudged to re-fetch commands on the degraded path.
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "available_commands_update",
            "availableCommands": [
              {"name": "from_replay"},
            ],
          },
        },
      });
      await pump();
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {"code": -32602, "message": "Invalid params"},
      });
      await loading;
      await pump();

      expect(emitted.whereType<BridgeSseSessionOptionsChanged>(), isNotEmpty);
    });

    test("a genuine RPC error (not -32601/-32602) still surfaces as a typed failure", () async {
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {"code": -32000, "message": "Server error"},
      });

      await expectLater(loading, throwsA(isA<PluginOperationException>()));
    });

    test("a command snapshot replayed before a genuine failure still signals option changes", () async {
      final emitted = <BridgeSseEvent>[];
      final subscription = plugin.events.listen(emitted.add);
      addTearDown(subscription.cancel);
      final loading = plugin.getSessionMessages(sessionId);
      await completeReplayHandshake();

      final loadFrame = await waitForFrame("session/load");
      fake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": sessionId,
          "update": {
            "sessionUpdate": "available_commands_update",
            "availableCommands": [
              {"name": "from_failed_replay"},
            ],
          },
        },
      });
      await pump();
      fake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "error": {"code": -32000, "message": "Server error"},
      });

      await expectLater(loading, throwsA(isA<PluginOperationException>()));
      await pump();
      expect(
        emitted.whereType<BridgeSseSessionOptionsChanged>().single.sessionID,
        sessionId,
      );
    });

    test("same-process replay reuses the synthesized initial prompt identity and time", () async {
      final liveFake = FakeAcpProcess();
      final replayFake = FakeAcpProcess();
      final availableFakes = [liveFake, replayFake];
      final createdPlugin = composeTestAcpPlugin(
        sesoriMcp: null,
        processFactory: (_) async => availableFakes.removeAt(0),
        launchDirectory: cwd,
      );
      final emitted = <BridgeSseEvent>[];
      final eventSubscription = createdPlugin.events.listen(emitted.add);
      addTearDown(() async {
        await eventSubscription.cancel();
        await createdPlugin.dispose();
        await liveFake.close();
        await replayFake.close();
      });

      Future<Map<String, dynamic>> waitOn(
        FakeAcpProcess target,
        String method,
      ) async {
        for (var i = 0; i < 400; i++) {
          final matches = target.written.where((frame) => frame["method"] == method);
          if (matches.isNotEmpty) return matches.last;
          await Future<void>.delayed(const Duration(milliseconds: 5));
        }
        throw StateError("agent never wrote a '$method' frame");
      }

      final connecting = createdPlugin.ensureConnected();
      final liveInit = await waitOn(liveFake, "initialize");
      liveFake.emit({
        "jsonrpc": "2.0",
        "id": liveInit["id"],
        "result": {
          "protocolVersion": 1,
          "agentCapabilities": {"loadSession": true},
          "authMethods": <Object?>[],
        },
      });
      expect(await connecting, isTrue);

      final creating = createdPlugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: cwd,
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "Hello")],
        userVisibleText: "Hello",
        variant: null,
        agent: null,
        model: null,
      );
      final newFrame = await waitOn(liveFake, "session/new");
      liveFake.emit({
        "jsonrpc": "2.0",
        "id": newFrame["id"],
        "result": {"sessionId": "s1"},
      });
      await creating;
      await pump();

      final liveMessage = emitted.whereType<BridgeSseMessageUpdated>().single;
      final livePart = emitted.whereType<BridgeSseMessagePartUpdated>().single.part;
      final promptFrame = await waitOn(liveFake, "session/prompt");
      liveFake.emit({
        "jsonrpc": "2.0",
        "id": promptFrame["id"],
        "result": {"stopReason": "end_turn"},
      });

      final loading = createdPlugin.getSessionMessages("s1");
      final replayInit = await waitOn(replayFake, "initialize");
      replayFake.emit({
        "jsonrpc": "2.0",
        "id": replayInit["id"],
        "result": {
          "protocolVersion": 1,
          "agentCapabilities": {"loadSession": true},
          "authMethods": <Object?>[],
        },
      });
      final loadFrame = await waitOn(replayFake, "session/load");
      replayFake.emit({
        "jsonrpc": "2.0",
        "method": "session/update",
        "params": {
          "sessionId": "s1",
          "update": {
            "sessionUpdate": "user_message_chunk",
            "messageId": "backend-message",
            "content": {"type": "text", "text": "Hello"},
          },
        },
      });
      replayFake.emit({
        "jsonrpc": "2.0",
        "id": loadFrame["id"],
        "result": {"sessionId": "s1"},
      });

      final replayed = (await loading).single;
      expect(replayed.info.id, liveMessage.info.id);
      expect(replayed.info.time, isNotNull);
      expect(replayed.info.time, liveMessage.info.time);
      expect(replayed.parts.single.id, livePart.id);
      expect(replayed.parts.single.messageID, replayed.info.id);
    });

    // The degrade is scoped to the `session/load` request alone: a rejected
    // handshake means the replay client is broken (not "this stored session is
    // unloadable"), and the getSessionMessages contract requires auth/transport
    // failures to surface typed, never as an empty thread.

    test("a -32602 rejection of `initialize` surfaces as a typed failure, not an empty thread", () async {
      final loading = plugin.getSessionMessages(sessionId);

      final initFrame = await waitForFrame("initialize");
      fake.emit({
        "jsonrpc": "2.0",
        "id": initFrame["id"],
        "error": {"code": -32602, "message": "Invalid params"},
      });

      await expectLater(loading, throwsA(isA<PluginOperationException>()));
    });

    test("an `authenticate` rejection preserves the authentication-required failure", () async {
      final loading = plugin.getSessionMessages(sessionId);

      final initFrame = await waitForFrame("initialize");
      // The agent advertises an auth method, so the replay client must
      // authenticate before loading — reject that instead of the load.
      fake.emit({
        "jsonrpc": "2.0",
        "id": initFrame["id"],
        "result": {
          "protocolVersion": 1,
          "agentCapabilities": {"loadSession": true},
          "authMethods": [
            {"id": "agent_login", "name": "Agent login"},
          ],
        },
      });
      final authFrame = await waitForFrame("authenticate");
      fake.emit({
        "jsonrpc": "2.0",
        "id": authFrame["id"],
        "error": {"code": -32601, "message": "Method not found"},
      });

      await expectLater(
        loading,
        throwsA(
          isA<PluginAuthenticationRequiredException>()
              .having((error) => error.operation, "operation", "authenticate")
              .having((error) => error.actionHint, "actionHint", isNotEmpty),
        ),
      );
    });
  });

  test("a harness's own catalog names its own history's command runs", () async {
    // DeepSeek-shaped: history and commands come from the harness's own reads,
    // never from an `available_commands_update` notification.
    final fake = FakeAcpProcess();
    final childSessions = AcpChildSessionTracker();
    final plugin = _OwnCatalogAcpPlugin(
      sesoriMcp: null,
      id: "own",
      agentDisplayName: "Own",
      launchSpec: const AcpLaunchSpec(includeParentEnvironment: true, command: "agent", args: []),
      launchDirectory: "/repo",
      eventMapper: AcpEventMapper(
        launchDirectory: "/repo",
        pluginId: "own",
        configurationTracker: AcpSessionConfigurationTracker(),
        childSessions: childSessions,
      ),
      childSessionTracker: childSessions,
      commandTracker: AcpCommandTracker(selectionCommands: const {}),
      processFactory: (_) async => fake,
    );
    addTearDown(() async {
      await plugin.dispose();
      await fake.close();
    });

    final [message] = await plugin.getSessionMessages("s1");

    expect(
      message.info,
      isA<PluginMessageUser>().having(
        (info) => info.invocation,
        "invocation",
        const PluginCommandInvocation(name: "plan", source: PluginCommandSource.command, arguments: "x"),
      ),
    );
  });
}

class _OwnCatalogAcpPlugin({
  required super.id,
  required super.agentDisplayName,
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
}) extends TestAcpPlugin {
  @override
  Future<List<PluginCommand>> replayCommands({required String sessionId}) async => const [
    PluginCommand(name: "plan", provider: null, source: PluginCommandSource.command),
  ];

  @override
  Future<List<PluginMessageWithParts>> replaySessionMessages({required String sessionId}) async => [
    PluginMessageWithParts(
      info: PluginMessage.user(
        id: "m1",
        sessionID: sessionId,
        agent: null,
        time: null,
        promptId: null,
        invocation: null,
      ),
      parts: [PluginMessagePart.text(id: "m1-text", sessionID: sessionId, messageID: "m1", text: "/plan x")],
    ),
  ];
}
