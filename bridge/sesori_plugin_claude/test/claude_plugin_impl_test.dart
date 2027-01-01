import "dart:async";
import "dart:convert";
import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:claude_plugin/src/repositories/mappers/claude_quota_interruption_mapper.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/claude_stream_client_test_factory.dart";
import "support/fake_claude_process.dart";
import "support/fake_sesori_mcp_access.dart";
import "support/memory_host_json_store.dart";

const _testIds = [
  "11111111-2222-4333-8444-555555555555",
  "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee",
];

void main() {
  group("ClaudePlugin", () {
    late _PluginHarness harness;

    setUp(() {
      harness = _PluginHarness();
    });

    tearDown(() => harness.close());

    test("discovers and caches a complete catalog in the selected project", () async {
      final project = harness.createProjectDirectory(name: "project");
      final options = await harness.plugin.getSessionOptions(
        projectId: project,
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );

      final observed = options as PluginSessionOptionsDiscoveryObserved;
      expect(observed.options.agents.map((agent) => agent.name), ["Agent"]);
      expect(observed.options.providers.providers.single.models, hasLength(2));
      expect(observed.options.commands.single.name, "review");
      expect(harness.processes, hasLength(1));
      expect(harness.specs.single.workingDirectory, _isProbeMirror);
      expect(harness.specs.single.purpose, ClaudeProcessPurpose.catalogProbe);
      expect(_controlSubtypes(harness.processes.single), ["initialize"]);
      expect(harness.processes.single.killed, isTrue);
      expect(await harness.plugin.listAllSessions(knownDirectories: const {}), isEmpty);

      // A cached read is served without spawning a second probe.
      await harness.plugin.getCommands(projectId: project);
      expect(harness.processes, hasLength(1));

      await harness.plugin.getSessionOptions(
        projectId: project,
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      expect(harness.processes, hasLength(2));
      expect(harness.specs.map((spec) => spec.workingDirectory), everyElement(_isProbeMirror));
      expect(_controlSubtypes(harness.processes.last), contains("list_models"));
    });

    test("lists commands without a project from the state directory", () async {
      await harness.plugin.getCommands(projectId: null);

      expect(harness.specs.single.workingDirectory, harness.temporary.path);
    });

    test("shares one catalog probe across concurrent reads of a project", () async {
      final results = await Future.wait([
        harness.plugin.getAgents(projectId: "/tmp/project"),
        harness.plugin.getProviders(projectId: "/tmp/project"),
        harness.plugin.getCommands(projectId: "/tmp/project"),
      ]);

      expect(results, hasLength(3));
      expect(harness.processes, hasLength(1));
    });

    test("probes each project in its own mirror", () async {
      await harness.plugin.getSessionOptions(
        projectId: harness.createProjectDirectory(name: "project"),
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );
      await harness.plugin.getSessionOptions(
        projectId: harness.createProjectDirectory(name: "other-project"),
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );

      expect(harness.specs.map((spec) => spec.workingDirectory), everyElement(_isProbeMirror));
      expect(harness.specs.map((spec) => spec.workingDirectory).toSet(), hasLength(2));
    });

    test("creates under the generated id and buffers creation before listening", () async {
      final session = await harness.createSession();
      expect(session.id, testSessionId);
      expect(session.directory, "/tmp/project");

      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await pump();
      expect(events.first, isA<BridgeSseSessionCreated>());
      expect(events.whereType<BridgeSseSessionStatus>().single.sessionID, testSessionId);

      final process = harness.processes.single;
      final user = await waitForFrame(process, "user");
      expect(user["session_id"], testSessionId);
      expect(user.field<Map<String, Object?>>("message")["content"], [
        {"type": "text", "text": "hello"},
      ]);

      final statuses = await harness.plugin.getSessionStatuses();
      expect(statuses[testSessionId], isA<PluginSessionStatusBusy>());
      final summary = harness.plugin.getActiveSessionsSummary().single;
      expect(summary.id, "/tmp/project");
      expect(summary.activeSessions.single.id, testSessionId);
      expect(summary.activeSessions.single.mainAgentRunning, isTrue);
      await subscription.cancel();
    });

    test("a replayed execution context keeps its replay identity for the bridge to strip", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/tmp/project",
        parentSessionId: null,
        parts: const [
          PluginPromptPart.text(text: _worktreeContext),
          PluginPromptPart.text(text: "visible prompt"),
        ],
        userVisibleText: "visible prompt",
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      final process = harness.processes.single;
      final written = await waitForFrame(process, "user");
      final executionText = _userTexts(process).join("\n");
      expect(executionText, contains("private-branch"));
      final uuid = written.field<String>("uuid");
      process.emit(_replayOf(written, uuid: uuid));
      await pump();

      final visibleParts = events.whereType<BridgeSseMessagePartUpdated>().where(
        (event) => event.part.type == PluginMessagePartType.text,
      );
      // The bridge hides the worktree note at its own seams; the plugin
      // forwards the replayed frame as written.
      expect(visibleParts.map((event) => event.part.text), [_worktreeContext, "visible prompt"]);
      expect(visibleParts.map((event) => event.part.messageID), everyElement(uuid));
      final user = events.whereType<BridgeSseMessageUpdated>().where(
        (event) => event.info is PluginMessageUser,
      );
      expect(user.single.info.id, uuid);
      await subscription.cancel();
    });

    test("marks only a Sesori-origin prompt synthetic, and shows it as it is written", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/tmp/project",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "first prompt")],
        userVisibleText: "first prompt",
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      final process = harness.processes.single;
      process.emit(_replayOf(await waitForFrame(process, "user"), uuid: "first"));
      process.emit({"type": "result", "subtype": "success", "session_id": testSessionId, "is_error": false});
      await pump();

      await harness.plugin.sendPrompt(
        accountId: null,
        sessionId: testSessionId,
        promptId: "prompt-notice",
        parts: const [PluginPromptPart.text(text: "[SESORI NOTICE]\nA page was answered.")],
        origin: PluginPromptOrigin.sesori,
        variant: null,
        fastMode: false,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      for (var attempt = 0; attempt < 100 && _userFrames(process).length < 2; attempt++) {
        await pump();
      }
      final frames = _userFrames(process);
      expect(frames.first.containsKey("isSynthetic"), isFalse);
      expect(frames.last["isSynthetic"], isTrue);
      await pump();
      // The CLI does not echo a synthetic message that opens a turn.
      final uuid = frames.last.field<String>("uuid");
      expect(
        events.whereType<BridgeSseMessageUpdated>().where((event) => event.info.id == uuid).single.info,
        isA<PluginMessageUser>(),
      );
      await subscription.cancel();
    });

    test("shows a new session's prompt as it is written, before the starting CLI echoes it", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/tmp/project",
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "first prompt")],
        userVisibleText: "first prompt",
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      final process = harness.processes.single;
      final written = process.written.lastWhere((frame) => frame["type"] == "user");
      final uuid = written.field<String>("uuid");
      await pump();

      // A new process echoes its first prompt only once it has started up.
      final prompt = events.whereType<BridgeSseMessageUpdated>().where((event) => event.info is PluginMessageUser);
      expect(prompt.map((event) => event.info.id), [uuid]);
      expect(
        events
            .whereType<BridgeSseMessagePartUpdated>()
            .where((event) => event.part.messageID == uuid)
            .map((event) => event.part.text),
        ["first prompt"],
      );

      process.emit(_replayOf(written, uuid: uuid));
      await pump();
      expect(
        events.whereType<BridgeSseMessageUpdated>().where((event) => event.info.id == uuid),
        hasLength(1),
        reason: "the CLI's own echo is dropped",
      );
      await subscription.cancel();
    });

    test("publishes injected peer messages as automation without changing human echoes", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      final written = await waitForFrame(process, "user");
      process.emit(_replayOf(written, uuid: "human-echo"));
      process.emit({
        "type": "user",
        "session_id": testSessionId,
        "uuid": "peer-report",
        "origin": {"kind": "peer", "from": "unknown"},
        "isSynthetic": true,
        "message": {"role": "user", "content": "Synthetic plugin report"},
      });
      await pump();

      final messages = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).toList();
      expect(messages.firstWhere((info) => info.id == "human-echo"), isA<PluginMessageUser>());
      final peer = messages.firstWhere((info) => info.id == "peer-report") as PluginMessageAssistant;
      expect(peer.sender, PluginMessageSender.system);
      expect(peer.agent, isNull);
      expect(peer.modelID, isNull);
      expect(peer.providerID, isNull);
      expect(
        events
            .whereType<BridgeSseMessagePartUpdated>()
            .singleWhere((event) => event.part.messageID == peer.id)
            .part
            .text,
        "Synthetic plugin report",
      );
      await subscription.cancel();
    });

    test("fails closed when init violates the pre-bound session identity", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      process.emit(sampleInit(sessionId: otherTestSessionId));
      for (var attempt = 0; attempt < 50 && !process.killed; attempt++) {
        await pump();
      }

      expect(process.killed, isTrue);
      expect(events.whereType<BridgeSseSessionError>().single.sessionID, testSessionId);
      expect(await harness.plugin.getSessionStatuses(), isEmpty);
      await subscription.cancel();
    });

    test("rejects a stale agent selection before enqueueing", () async {
      await harness.createSession();

      await expectLater(
        harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: testSessionId,
          parts: const [PluginPromptPart.text(text: "hello")],
          variant: null,
          agent: "Default",
          model: (providerID: "anthropic", modelID: "default"),
        ),
        throwsA(
          isA<PluginStaleOptionsException>()
              .having((error) => error.statusCode, "status", 409)
              .having((error) => error.message, "message", "unsupported Claude agent"),
        ),
      );
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
    });

    test("rejects Claude's synthetic model before enqueueing", () async {
      await harness.createSession();

      await expectLater(
        harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: testSessionId,
          parts: const [PluginPromptPart.text(text: "hello")],
          variant: null,
          agent: "Agent",
          model: (providerID: "anthropic", modelID: "<synthetic>"),
        ),
        throwsA(
          isA<PluginStaleOptionsException>()
              .having((error) => error.statusCode, "status", 409)
              .having((error) => error.message, "message", "unsupported Claude model"),
        ),
      );
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
    });

    group("a model or command Claude no longer lists", () {
      late String directory;

      setUp(() => directory = harness.createProjectDirectory(name: "listed"));

      Future<void> readLists() => harness.plugin.getSessionOptions(
        projectId: directory,
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );

      Future<void> send({required String modelId}) => harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "again")],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: modelId),
      );

      Matcher refuses({required String message}) => throwsA(
        isA<PluginStaleOptionsException>()
            .having((error) => error.statusCode, "status", 409)
            .having((error) => error.message, "message", message),
      );

      void writeReplyFrom({required String apiModel}) => _writeTranscript(
        harness: harness,
        records: [
          _transcriptRecord(
            type: "assistant",
            uuid: "reply",
            message: {
              "id": "msg-reply",
              "role": "assistant",
              "model": apiModel,
              "content": [
                {"type": "text", "text": "hi"},
              ],
            },
          ),
        ],
      );

      test("refuses a prompt with the model before enqueueing", () async {
        await readLists();
        await harness.createSession();
        writeReplyFrom(apiModel: "test-model-large");

        await expectLater(
          send(modelId: "claude-gone-1"),
          refuses(message: "Claude no longer offers the selected model"),
        );
        expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
      });

      test("refuses an edited message with the model", () async {
        await readLists();
        await harness.createSession();

        await expectLater(
          harness.plugin.rewindAndSendPrompt(
            accountId: null,
            fastMode: false,
            promptId: "prompt-1",
            sessionId: testSessionId,
            beforeMessageId: "message-1",
            parts: const [PluginPromptPart.text(text: "again")],
            variant: null,
            agent: "Agent",
            model: (providerID: "anthropic", modelID: "claude-gone-1"),
          ),
          refuses(message: "Claude no longer offers the selected model"),
        );
      });

      test("keeps the unlisted model the session's replies came from", () async {
        await readLists();
        await harness.createSession();
        writeReplyFrom(apiModel: "claude-own-1-20260101");

        await send(modelId: "claude-own-1");
      });

      test("sends a listed model under its API name", () async {
        await readLists();
        await harness.createSession();

        await send(modelId: "test-model-small");
      });

      test("leaves the model to Claude until its list was read", () async {
        await harness.createSession();

        await send(modelId: "claude-gone-1");
      });

      test("refuses a command Claude's list dropped, but not one it never had", () async {
        Future<void> sendGone({required String promptId}) => harness.plugin.sendCommand(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: promptId,
          sessionId: testSessionId,
          command: "gone-command",
          arguments: "hi",
          userVisibleArguments: "hi",
          variant: null,
          agent: null,
          model: null,
        );
        await harness.createSession(directory: directory);
        await harness.plugin.getCommands(projectId: directory);
        await sendGone(promptId: "never-listed");

        Future<void> refreshLists() => harness.plugin.getSessionOptions(
          projectId: directory,
          discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
        );
        harness.extraCommands = ["gone-command"];
        await refreshLists();
        harness.extraCommands = [];
        await refreshLists();
        await expectLater(
          sendGone(promptId: "dropped"),
          refuses(message: "Claude no longer offers the selected command"),
        );
      });
    });

    test("rejects unsupported selections on session creation", () async {
      await expectLater(
        harness.plugin.createSession(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          directory: "/tmp/project",
          parentSessionId: null,
          parts: const [],
          userVisibleText: null,
          variant: null,
          agent: "Default",
          model: (providerID: "anthropic", modelID: "default"),
        ),
        throwsA(
          isA<PluginOperationException>()
              .having((error) => error.statusCode, "status", 400)
              .having((error) => error.message, "message", "unsupported Claude agent"),
        ),
      );
    });

    test("dispatches a slash command as an accepted queued turn", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      first.emit(_result());
      await pump();
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        command: "review",
        arguments: "${_worktreeContext.trimRight()}\n\nsrc",
        userVisibleArguments: "src",
        variant: null,
        agent: "Plan",
        model: (providerID: "anthropic", modelID: "small"),
      );
      final permission = await _waitForControl(first, "set_permission_mode");
      expect(_request(permission)["mode"], "plan");
      await _waitForUserText(first, "/review ${_worktreeContext.trimRight()}\n\nsrc");
      await pump();
      final visible = events.whereType<BridgeSseMessagePartUpdated>().where(
        (event) => event.part.text == "/review src",
      );
      expect(visible, hasLength(1));
      // The CLI records the command's envelope under the uuid it was sent
      // with, so the live row takes that id and history replays the same row.
      final sent = first.written.lastWhere((frame) => frame["type"] == "user");
      expect(visible.single.part.messageID, sent["uuid"]);

      // Naming the advertised agent returns the session to the default mode.
      first.emit(_result());
      await pump();
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "now build it")],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "small"),
      );
      await _waitForUserText(first, "now build it");
      final modes = [
        for (final frame in first.written)
          if (frame["type"] == "control_request" && _request(frame)["subtype"] == "set_permission_mode")
            _request(frame)["mode"],
      ];
      expect(modes, ["plan", "default"]);
      await subscription.cancel();
    });

    test("compactSession runs /compact with the applied selection and refuses a working session", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      first.emit(_result());
      await pump();
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "plan it")],
        variant: null,
        agent: "Plan",
        model: (providerID: "anthropic", modelID: "small"),
      );
      await _waitForUserText(first, "plan it");
      first.emit(_result());
      await pump();
      int selectionChanges() => first.written
          .where(
            (frame) =>
                frame["type"] == "control_request" &&
                {"set_model", "set_permission_mode"}.contains(_request(frame)["subtype"]),
          )
          .length;
      final changesBefore = selectionChanges();

      expect(
        await harness.plugin.compactSession(accountId: null, sessionId: testSessionId, promptId: "prompt-compact"),
        PluginCompactionResult.accepted,
      );
      await _waitForUserText(first, "/compact");
      expect(selectionChanges(), changesBefore, reason: "compaction keeps the session's model and mode");
      expect(harness.processes, hasLength(1));

      expect(
        await harness.plugin.compactSession(accountId: null, sessionId: testSessionId, promptId: "prompt-again"),
        PluginCompactionResult.sessionBusy,
      );
      first.emit(_result());
      await pump();
    });

    test("declares side questions and implements them", () {
      expect(const ClaudePluginDescriptor().supportsSideQuestions, isTrue);
      expect(harness.plugin, isA<SideQuestionPluginApi>());
    });

    test("a side question on a session with no turn yet refuses without a process", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/tmp/project",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );

      final answer = await harness.plugin.askSideQuestion(
        accountId: null,
        sessionId: session.id,
        question: "Why?",
        history: const [],
      );

      expect(answer, isA<PluginSideRefused>().having((r) => r.reason, "reason", PluginSideRefusal.noTurnYet));
      expect(harness.processes, isEmpty);
    });

    test("a side question on an unknown session is not found and starts nothing", () async {
      await expectLater(
        harness.plugin.askSideQuestion(
          accountId: null,
          sessionId: otherTestSessionId,
          question: "Why?",
          history: const [],
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "not found", isTrue)),
      );
      expect(harness.processes, isEmpty);
    });

    test("creates an empty session and surfaces command initialization failure as a session error", () async {
      await harness.close();
      harness = _PluginHarness(failInitialize: true);
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: "/tmp/project",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      // Accepted at enqueue: the spawn failure surfaces on the event stream
      // (queue removal plus session error), not as a send failure.
      await harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: session.id,
        command: "review",
        arguments: "src",
        userVisibleArguments: "src",
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      for (var attempt = 0; attempt < 100; attempt++) {
        if (events.whereType<BridgeSseSessionError>().isNotEmpty) break;
        await pump();
      }

      expect(events.whereType<BridgeSseSessionError>().single.sessionID, session.id);
      expect(events.whereType<BridgeSseQueuedPromptsUpdated>().last.prompts, isEmpty);
      expect(await harness.plugin.getQueuedPrompts(sessionId: session.id), isEmpty);
      await subscription.cancel();
    });

    test("a first prompt whose CLI fails to start ends in a failed row, not an empty chat", () async {
      await harness.close();
      harness = _PluginHarness(failInitialize: true);
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.sesori,
        fastMode: false,
        directory: "/tmp/project",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendPrompt(
        accountId: null,
        sessionId: session.id,
        promptId: "prompt-1",
        parts: const [PluginPromptPart.text(text: "hello")],
        origin: PluginPromptOrigin.sesori,
        variant: null,
        fastMode: false,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      for (var attempt = 0; attempt < 100; attempt++) {
        if (events.whereType<BridgeSseSessionError>().isNotEmpty) break;
        await pump();
      }
      await subscription.cancel();

      final failed = events
          .whereType<BridgeSseMessageUpdated>()
          .map((event) => event.info)
          .whereType<PluginMessageError>()
          .single;
      expect(failed.sessionID, session.id);
      expect(failed.kind, PluginErrorKind.failure);
      expect(failed.errorMessage, "Claude Code didn't start on this computer. The bridge log there has the details.");
      expect(events.whereType<BridgeSseSessionError>().single.sessionID, session.id);
    });

    test("a CLI that exits mid-turn without a result ends the turn in a failed row", () async {
      await harness.createSession();
      final process = harness.processes.single;
      process.emit({"type": "result", "subtype": "success", "session_id": testSessionId, "is_error": false});
      await pump();
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendPrompt(
        accountId: null,
        sessionId: testSessionId,
        promptId: "prompt-2",
        parts: const [PluginPromptPart.text(text: "next")],
        origin: PluginPromptOrigin.user,
        variant: null,
        fastMode: false,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      for (var attempt = 0; attempt < 100 && _userFrames(process).length < 2; attempt++) {
        await pump();
      }
      process.exit(1);
      for (var attempt = 0; attempt < 100; attempt++) {
        if (events.whereType<BridgeSseSessionError>().isNotEmpty) break;
        await pump();
      }
      await subscription.cancel();

      final failed = events
          .whereType<BridgeSseMessageUpdated>()
          .map((event) => event.info)
          .whereType<PluginMessageError>()
          .single;
      expect(failed.errorMessage, ClaudeEventDispatcher.turnFailedMessage);
    });

    test("rejects the native /model, /effort and /fast commands as stale options", () async {
      await harness.createSession();

      for (final command in ["model", "effort", "fast"]) {
        await expectLater(
          harness.plugin.sendCommand(
            accountId: null,
            origin: PluginPromptOrigin.user,
            fastMode: true,
            promptId: "prompt-$command",
            sessionId: testSessionId,
            command: command,
            arguments: "on",
            userVisibleArguments: "on",
            variant: null,
            agent: null,
            model: null,
          ),
          throwsA(isA<PluginStaleOptionsException>()),
        );
      }
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
    });

    test("renders a follow-up prompt from its replayed user frame", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      first.emit(_result());
      await pump();
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "follow-up")],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      await _waitForUserText(first, "follow-up");
      final written = first.written.lastWhere((frame) => frame["type"] == "user");
      first.emit(_replayOf(written, uuid: "replay-user-2"));
      await pump();

      final visible = events.whereType<BridgeSseMessagePartUpdated>().where(
        (event) => event.part.text == "follow-up",
      );
      expect(visible.single.part.messageID, "replay-user-2");
      final message = events.whereType<BridgeSseMessageUpdated>().where(
        (event) => event.info.id == "replay-user-2" && event.info is PluginMessageUser,
      );
      expect(message, hasLength(1));
      await subscription.cancel();
    });

    test("shows a prompt above the compaction Claude runs before echoing it", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      first.emit(_result());
      await pump();
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "follow-up")],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      await _waitForUserText(first, "follow-up");
      final written = first.written.lastWhere((frame) => frame["type"] == "user");
      final uuid = written.field<String>("uuid");
      // Claude compacts first and echoes the prompt only afterwards.
      first.emit({
        "type": "system",
        "subtype": "status",
        "status": "compacting",
        "session_id": testSessionId,
        "uuid": "compact-start",
      });
      await pump();
      first.emit(_replayOf(written, uuid: uuid));
      await pump();

      final ids = [
        for (final event in events)
          if (event is BridgeSseMessageUpdated) event.info.id,
      ];
      expect(ids.skipWhile((id) => id != uuid), [
        uuid,
        "compact-start",
      ], reason: "the prompt shows once, above the compaction");
      final prompt = events.whereType<BridgeSseMessageUpdated>().firstWhere((event) => event.info.id == uuid).info;
      expect((prompt as PluginMessageUser).promptId, "prompt-1");
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
      await subscription.cancel();
    });

    // Frames as Claude Code 2.1.358 sent them when a scheduled wake-up compacted
    // first: nothing but the status, repeated every 30 seconds, says it works.
    test("keeps one compaction row when a message arrives while a wake-up turn compacts", () async {
      await harness.createSession();
      final first = harness.processes.single;
      final opener = await waitForFrame(first, "user");
      first.emit(_replayOf(opener, uuid: opener.field<String>("uuid")));
      first.emit(_result());
      await pump();
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await pump();
      expect(events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      events.clear();
      Map<String, Object?> status({required String uuid, required String? status, required String? result}) => {
        "type": "system",
        "subtype": "status",
        "status": status,
        "compact_result": ?result,
        "session_id": testSessionId,
        "uuid": uuid,
      };

      first.emit(status(uuid: "compact-start", status: "compacting", result: null));
      await pump();
      expect(events.whereType<BridgeSseSessionStatus>().map((event) => event.status), [
        const PluginSessionStatus.busy(),
      ], reason: "the wake-up turn has begun");
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "meanwhile")],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      await _waitForUserText(first, "meanwhile");
      final written = first.written.lastWhere((frame) => frame["type"] == "user");
      final uuid = written.field<String>("uuid");
      first.emit(status(uuid: "compact-repeat", status: "compacting", result: null));
      await pump();
      first.emit(status(uuid: "compact-end", status: null, result: "success"));
      first.emit({
        "type": "system",
        "subtype": "compact_boundary",
        "session_id": testSessionId,
        "uuid": "boundary",
        "compact_metadata": {"trigger": "auto", "pre_tokens": 190000, "post_tokens": 3000},
      });
      first.emit({
        "type": "user",
        "session_id": testSessionId,
        "uuid": "summary",
        "isSynthetic": true,
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "The summary."},
          ],
        },
      });
      first.emit(_replayOf(written, uuid: uuid));
      first.emit(_result());
      await pump();

      expect(
        [
          for (final event in events)
            if (event is BridgeSseMessageUpdated) event.info.id,
        ],
        ["compact-start", "compact-start", uuid],
        reason: "one compaction row, its settled update, then the message",
      );
      expect(
        events
            .whereType<BridgeSseMessagePartUpdated>()
            .map((event) => event.part)
            .whereType<PluginMessagePartCompaction>()
            .last
            .compactionState,
        const PluginCompactionState.completed(
          summary: "The summary.",
          freedTokens: 187000,
          trigger: PluginCompactionTrigger.auto,
        ),
      );
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
      expect(events.whereType<BridgeSseSessionIdle>(), hasLength(1));
      await subscription.cancel();
    });

    test("stamps an unmarked re-encoded image echo and consumes its queued entry", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      first.emit(_result());
      await pump();
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_image",
        sessionId: testSessionId,
        parts: const [
          PluginPromptPart.text(text: "inspect image"),
          PluginPromptPart.fileData(mime: "image/png", base64: "iVBORw0KGgo=", filename: "image.png"),
        ],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      await _waitForUserText(first, "inspect image");
      final written = first.written.lastWhere((frame) => frame["type"] == "user");

      first.emit(_reencodedImageEcho(written: written, uuid: "echo-image"));
      await pump();
      await pump();

      final user = events.whereType<BridgeSseMessageUpdated>().singleWhere(
        (event) => event.info.id == "echo-image",
      );
      expect((user.info as PluginMessageUser).promptId, "prm_image");
      expect(
        events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.type),
        containsAll([
          PluginMessagePartType.text,
          PluginMessagePartType.file,
        ]),
      );
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
      await subscription.cancel();
    });

    // The frames and records of Claude Code 2.1.354 for prompts that wait
    // together as a turn ends, captured live with synthetic text.
    group("prompts Claude Code joins into one as a turn ends", () {
      const image = PluginPromptPart.fileData(mime: "image/png", base64: "iVBORw0KGgo=", filename: "a.png");

      /// Sends [prompts] into a running turn, plays Claude Code joining them,
      /// and returns the rows shown live and after reopening the session.
      Future<({List<String> live, List<String?> promptIds, List<String> reopened, List<String> sentIds})> join({
        required List<List<PluginPromptPart>> prompts,
      }) async {
        await harness.createSession();
        final process = harness.processes.single;
        final events = <BridgeSseEvent>[];
        final subscription = harness.plugin.events.listen(events.add);
        await pump();
        events.clear();
        for (final (index, parts) in prompts.indexed) {
          await harness.sendQueued(promptId: "prompt-$index", parts: parts, origin: PluginPromptOrigin.user);
        }
        await _waitForUserFrames(process, prompts.length + 1);
        final sent = _userFrames(process).skip(1).toList();
        final ids = [for (final frame in sent) frame.field<String>("uuid")];

        process.emit(_result());
        for (final frame in sent.take(sent.length - 1)) {
          process.emit({...frame, "isReplay": true});
        }
        final message = {"role": "user", "content": _joinedContent(sent)};
        process.emit({...sent.last, "isReplay": true, "timestamp": "2026-12-22T18:59:17.480Z", "message": message});
        process.emit(_result());
        await pump();
        await pump();
        expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);
        await subscription.cancel();

        _writeTranscript(
          harness: harness,
          records: [
            {
              ..._transcriptRecord(uuid: ids.last, message: message),
              "mergedSendUuids": ids.sublist(0, ids.length - 1),
            },
          ],
        );
        final infos = [for (final event in events.whereType<BridgeSseMessageUpdated>()) event.info];
        final parts = [for (final event in events.whereType<BridgeSseMessagePartUpdated>()) event.part];
        return (
          live: [
            for (final info in infos)
              _row(
                info: info,
                parts: [
                  for (final part in parts)
                    if (part.messageID == info.id) part,
                ],
              ),
          ],
          promptIds: [for (final info in infos.whereType<PluginMessageUser>()) info.promptId],
          reopened: [
            for (final message in await harness.plugin.getSessionMessages(testSessionId))
              _row(info: message.info, parts: message.parts),
          ],
          sentIds: ids,
        );
      }

      test("two prompts show once each, live and reopened", () async {
        final result = await join(
          prompts: const [
            [PluginPromptPart.text(text: "a2")],
            [PluginPromptPart.text(text: "b2")],
          ],
        );

        expect(result.live, ["${result.sentIds[0]}: a2", "${result.sentIds[1]}: b2"]);
        expect(result.promptIds, ["prompt-0", "prompt-1"]);
        expect(result.reopened, result.live);
      });

      test("three prompts, one with a picture, show once each live and as one message reopened", () async {
        final result = await join(
          prompts: const [
            [PluginPromptPart.text(text: "a3")],
            [PluginPromptPart.text(text: "b3"), image],
            [PluginPromptPart.text(text: "c3")],
          ],
        );

        expect(result.live, [
          "${result.sentIds[0]}: a3",
          "${result.sentIds[1]}: b3, file",
          "${result.sentIds[2]}: c3",
        ]);
        expect(result.promptIds, ["prompt-0", "prompt-1", "prompt-2"]);
        // The picture could also be a prompt of its own with "c3" as its note.
        expect(result.reopened, ["${result.sentIds[2]}: a3\n, b3, file, c3"]);
      });

      test("the same text sent twice shows twice, each under its own id", () async {
        final result = await join(
          prompts: const [
            [PluginPromptPart.text(text: "same")],
            [PluginPromptPart.text(text: "same")],
          ],
        );

        expect(result.live, ["${result.sentIds[0]}: same", "${result.sentIds[1]}: same"]);
        expect(result.promptIds, ["prompt-0", "prompt-1"]);
        expect(result.reopened, result.live);
      });

      test("a prompt of several texts stays one prompt", () async {
        final result = await join(
          prompts: const [
            [PluginPromptPart.text(text: "a1"), PluginPromptPart.text(text: "a2")],
            [PluginPromptPart.text(text: "b1")],
          ],
        );

        expect(result.live, ["${result.sentIds[0]}: a1, a2", "${result.sentIds[1]}: b1"]);
        expect(result.reopened, result.live);
      });

      test("a reopened record whose prompts cannot be told apart keeps all of its text", () async {
        final result = await join(
          prompts: const [
            [PluginPromptPart.text(text: "a1"), image, PluginPromptPart.text(text: "a2")],
            [PluginPromptPart.text(text: "b1")],
          ],
        );

        expect(result.live, ["${result.sentIds[0]}: a1, file, a2", "${result.sentIds[1]}: b1"]);
        expect(result.reopened, ["${result.sentIds[1]}: a1, file, a2\n, b1"]);
      });

      test("a reopened record is not split at an attachment's note instead of the next picture", () async {
        final result = await join(
          prompts: const [
            [PluginPromptPart.text(text: "a1"), image, PluginPromptPart.text(text: "a note")],
            [image],
          ],
        );

        expect(result.live, ["${result.sentIds[0]}: a1, file, a note", "${result.sentIds[1]}: file"]);
        expect(result.reopened, ["${result.sentIds[1]}: a1, file, a note, file"]);
      });

      // Claude Code gives a waiting notice a turn of its own, beside the user's.
      test("a Sesori notice waiting with a user prompt shows once, as does the prompt", () async {
        await harness.createSession();
        final process = harness.processes.single;
        final events = <BridgeSseEvent>[];
        final subscription = harness.plugin.events.listen(events.add);
        await pump();
        events.clear();
        await harness.sendQueued(
          promptId: "notice",
          parts: const [PluginPromptPart.text(text: "a notice")],
          origin: PluginPromptOrigin.sesori,
        );
        await harness.sendQueued(
          promptId: "prompt",
          parts: const [PluginPromptPart.text(text: "a prompt")],
          origin: PluginPromptOrigin.user,
        );
        await _waitForUserFrames(process, 3);

        process.emit(_result());
        process.emit(_result());
        process.emit({..._userFrames(process).last, "isReplay": true});
        process.emit(_result());
        await pump();
        await pump();

        expect(
          [
            for (final event in events)
              if (event case BridgeSseMessageUpdated(info: PluginMessageUser(:final promptId))) promptId,
          ],
          ["notice", "prompt"],
        );
        await subscription.cancel();
      });
    });

    test("a queued prompt's preview keeps its text parts a blank line apart, in order", () async {
      await harness.createSession();
      await waitForFrame(harness.processes.single, "user");
      const note = 'Attached file "notes.txt": `/uploads/notes.txt`';

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_note",
        sessionId: testSessionId,
        parts: const [
          PluginPromptPart.text(text: "Read this exactly."),
          PluginPromptPart.text(text: note),
        ],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );

      final entry = (await harness.plugin.getQueuedPrompts(sessionId: testSessionId)).single;
      expect(entry.text, "Read this exactly.\n\n$note");
    });

    test("queues a steering prompt, stamps its echo, and consumes the entry after the message", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      // Accepted instantly while the first turn is still running.
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_steer",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "steer it")],
        variant: null,
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      final entry = (await harness.plugin.getQueuedPrompts(sessionId: testSessionId)).single;
      expect(entry.id, "prm_steer");
      expect(entry.text, "steer it");
      expect(entry.command, isNull);
      expect(entry.attachmentCount, 0);
      await pump();
      expect(
        events.whereType<BridgeSseQueuedPromptsUpdated>().last.prompts.single.id,
        "prm_steer",
      );

      await _waitForUserText(first, "steer it");
      final written = first.written.lastWhere((frame) => frame["type"] == "user");
      expect(written["priority"], "next");
      // Native peer provenance takes precedence over replay metadata and an
      // exact content match; it cannot acknowledge a queued human prompt.
      first.emit({
        ..._replayOf(written, uuid: "peer-before-echo"),
        "origin": {"kind": "peer"},
        "isSynthetic": true,
      });
      await pump();
      final peer = events.whereType<BridgeSseMessageUpdated>().singleWhere(
        (event) => event.info.id == "peer-before-echo",
      );
      expect((peer.info as PluginMessageAssistant).sender, PluginMessageSender.system);
      expect((await harness.plugin.getQueuedPrompts(sessionId: testSessionId)).single.id, "prm_steer");
      first.emit(_replayOf(written, uuid: "replay-steer"));
      await pump();
      await pump();

      final messageIndex = events.indexWhere(
        (event) => event is BridgeSseMessageUpdated && event.info.id == "replay-steer",
      );
      final message = events[messageIndex] as BridgeSseMessageUpdated;
      expect((message.info as PluginMessageUser).promptId, "prm_steer");
      final emptyQueueIndex = events.indexWhere(
        (event) => event is BridgeSseQueuedPromptsUpdated && event.prompts.isEmpty,
      );
      expect(emptyQueueIndex, greaterThan(messageIndex), reason: "the message must land before its entry disappears");
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);

      first.emit(_result());
      await pump();
      await subscription.cancel();
    });

    test("queues a steering command and consumes the entry after its synthetic message", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_cmd",
        sessionId: testSessionId,
        command: "review",
        arguments: "src",
        userVisibleArguments: "src",
        variant: null,
        agent: null,
        model: null,
      );
      final queued = await harness.plugin.getQueuedPrompts(sessionId: testSessionId);
      expect(queued.single.command, "review");
      expect(queued.single.text, "src");
      expect(_userTexts(first), isNot(contains("/review src")), reason: "commands wait for the active turn");

      first.emit(_result());
      await _waitForUserText(first, "/review src");
      await pump();
      await pump();

      final messageIndex = events.indexWhere(
        (event) =>
            event is BridgeSseMessageUpdated &&
            event.info is PluginMessageUser &&
            switch (event.info) {
              PluginMessageUser(promptId: final id) => id == "prm_cmd",
              _ => false,
            },
      );
      expect(messageIndex, greaterThanOrEqualTo(0));
      final emptyQueueIndex = events.indexWhere(
        (event) => event is BridgeSseQueuedPromptsUpdated && event.prompts.isEmpty,
      );
      expect(emptyQueueIndex, greaterThan(messageIndex));
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);

      first.emit(_result());
      await pump();
      await subscription.cancel();
    });

    test("a replay that maps to nothing keeps the queued prompt visible", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      first.emit(_result());
      await pump();
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_unmappable",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "no uuid")],
        variant: null,
        agent: null,
        model: null,
      );
      await _waitForUserText(first, "no uuid");
      final written = first.written.lastWhere((frame) => frame["type"] == "user");
      // An uuid-less replay produces no visible message; releasing the queued
      // entry here would erase the prompt from the transcript entirely.
      first.emit(_replayOf(written, uuid: ""));
      await pump();
      await pump();

      expect(
        events.whereType<BridgeSseMessageUpdated>().where(
          (event) => switch (event.info) {
            PluginMessageUser(promptId: final id) => id == "prm_unmappable",
            _ => false,
          },
        ),
        isEmpty,
      );
      final queued = await harness.plugin.getQueuedPrompts(sessionId: testSessionId);
      expect(queued.single.id, "prm_unmappable");
      await subscription.cancel();
    });

    test("a late echo after abort is not stamped with the aborted prompt id", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");
      first.emit(_result());
      await pump();

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_aborted",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "interrupted early")],
        variant: null,
        agent: null,
        model: null,
      );
      await _waitForUserText(first, "interrupted early");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      final written = first.written.lastWhere((frame) => frame["type"] == "user");
      first.emit(_replayOf(written, uuid: "late-echo"));
      final abort = harness.plugin.abortSession(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      final interrupt = await _waitForControl(first, "interrupt");
      first.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      await pump();
      await pump();

      // A buffered frame delivered while abort clears the queue must not
      // inherit the aborted turn's identity.
      final lateEchoes = events.whereType<BridgeSseMessageUpdated>().where((event) => event.info.id == "late-echo");
      expect(lateEchoes, hasLength(1));
      expect((lateEchoes.single.info as PluginMessageUser).promptId, isNull);
      await subscription.cancel();
    });

    test("cancelQueuedPrompt removes a pending steering prompt before dispatch", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prm_cancel",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "never runs")],
        variant: const PluginSessionVariant(id: "high"),
        agent: null,
        model: null,
      );
      expect(await harness.plugin.cancelQueuedPrompt(sessionId: testSessionId, promptId: "prm_cancel"), isTrue);
      expect(await harness.plugin.cancelQueuedPrompt(sessionId: testSessionId, promptId: "prm_cancel"), isFalse);
      expect(await harness.plugin.getQueuedPrompts(sessionId: testSessionId), isEmpty);

      first.emit(_result());
      await pump();
      final userFrames = first.written.where((frame) => frame["type"] == "user");
      expect(userFrames, hasLength(1), reason: "the cancelled prompt must never reach the CLI");
    });

    test("respawns between turns when launch-only effort changes", () async {
      await harness.createSession();
      final first = harness.processes.single;
      await waitForFrame(first, "user");

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "deeper")],
        variant: const PluginSessionVariant(id: "high"),
        agent: "Agent",
        model: (providerID: "anthropic", modelID: "default"),
      );
      await pump();
      expect(harness.processes, hasLength(1));
      expect(_userTexts(first), isNot(contains("deeper")), reason: "effort is launch-only");

      first.emit(_result());
      for (var attempt = 0; attempt < 50 && harness.processes.length < 2; attempt++) {
        await pump();
      }

      expect(harness.processes, hasLength(2));
      expect(harness.specs.last.launch, isA<ClaudeResumedSession>());
      expect(harness.specs.last.effort, ClaudeEffortLevel.high);
      await waitForFrame(harness.processes.last, "user");
    });

    test("throws not found instead of creating a process for an unknown session", () async {
      await expectLater(
        harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: otherTestSessionId,
          parts: const [PluginPromptPart.text(text: "hello")],
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "not found", isTrue)),
      );
      await expectLater(
        harness.plugin.getSessionMessages(otherTestSessionId),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "not found", isTrue)),
      );
      expect(harness.processes, isEmpty);
    });

    test("a fork writes its own transcript, announces itself untitled, and resumes from it", () async {
      // The id the linear fixture records for itself.
      const origin = "11111111-1111-4111-8111-111111111111";
      File("test/fixtures/transcripts/linear.jsonl").copySync(
        (File("${harness.temporary.path}/projects/project/$origin.jsonl")..createSync(recursive: true)).path,
      );
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      final fork = await harness.plugin.forkSession(
        accountId: null,
        sessionId: origin,
        throughMessageId: "1794774680780",
      );
      await pump();

      expect(fork.id, testSessionId);
      expect(fork.directory, "/work/fixture-project");
      final created = events.whereType<BridgeSseSessionCreated>().single.info;
      expect(created["id"], testSessionId);
      expect(created["title"], isNull);
      expect(harness.processes, isEmpty);
      expect(File("${harness.temporary.path}/projects/project/$testSessionId.jsonl").existsSync(), isTrue);

      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "next")],
        variant: null,
        agent: null,
        model: null,
      );
      expect(
        harness.specs.last.launch,
        isA<ClaudeResumedSession>().having((launch) => launch.sessionId, "sessionId", testSessionId),
      );
      await subscription.cancel();
    });

    test("a fork of a session without a transcript is refused before anything is created", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await expectLater(
        harness.plugin.forkSession(accountId: null, sessionId: otherTestSessionId, throughMessageId: "message"),
        throwsA(isA<PluginBranchPointUnavailableException>()),
      );
      await pump();

      expect(events.whereType<BridgeSseSessionCreated>(), isEmpty);
      expect(Directory("${harness.temporary.path}/projects").existsSync(), isFalse);
      await subscription.cancel();
    });

    test("a primed session without a transcript is taken as unstarted after a restart", () async {
      harness.plugin.primeSessionDirectory(sessionId: otherTestSessionId, directory: "/tmp/project");

      expect(await harness.plugin.getSessionMessages(otherTestSessionId), isEmpty);
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: otherTestSessionId,
        parts: const [PluginPromptPart.text(text: "first")],
        variant: null,
        agent: null,
        model: null,
      );

      expect(
        harness.specs.last.launch,
        isA<ClaudeNewSession>().having((launch) => launch.sessionId, "sessionId", otherTestSessionId),
      );
      expect(harness.specs.last.workingDirectory, "/tmp/project");
    });

    test("delete fences the turn, reaps the process, and forgets the session", () async {
      final session = await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      await harness.plugin.deleteSession(session.id);

      expect(process.killed, isTrue);
      expect(await harness.plugin.getSessions(projectId: "/tmp/project"), isEmpty);
      expect(await harness.plugin.getSessionStatuses(), isEmpty);
      await expectLater(
        harness.plugin.deleteSession(session.id),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "not found", isTrue)),
      );
    });

    test("finishes in-memory deletion when transcript cleanup fails", () async {
      await harness.close();
      harness = _PluginHarness(failTranscriptDelete: true);
      final session = await harness.createSession();

      await expectLater(
        harness.plugin.deleteSession(session.id),
        throwsA(
          isA<PluginOperationException>()
              .having((error) => error.operation, "operation", "deleteSession")
              .having((error) => error.cause, "cause", isA<StateError>()),
        ),
      );

      expect(await harness.plugin.getSessions(projectId: "/tmp/project"), isEmpty);
      expect(await harness.plugin.getSessionStatuses(), isEmpty);
    });

    test("quota readiness recognizes a nonresident transcript without launching Claude", () async {
      final transcript = File("${harness.temporary.path}/projects/project/$testSessionId.jsonl");
      transcript.parent.createSync(recursive: true);
      transcript.writeAsStringSync("{}\n");
      expect(
        await harness.plugin.getSessionReadiness(sessionId: testSessionId),
        PluginSessionReadiness.idle,
      );
      expect(
        await harness.plugin.getSessionReadiness(sessionId: "missing"),
        PluginSessionReadiness.unknown,
      );
      expect(harness.processes, isEmpty);
    });

    test("names a replayed command with its kind from the session project's list", () async {
      final project = harness.createProjectDirectory(name: "project");
      final transcript = File("${harness.temporary.path}/projects/project/$testSessionId.jsonl");
      transcript.parent.createSync(recursive: true);
      transcript.writeAsStringSync(
        jsonEncode({
          "type": "user",
          "sessionId": testSessionId,
          "cwd": project,
          "uuid": "command-run",
          "timestamp": "2026-08-09T10:00:00Z",
          "message": {
            "role": "user",
            "content": "<command-name>/review</command-name>\n<command-args>src</command-args>",
          },
        }),
      );

      final messages = await harness.plugin.getSessionMessages(testSessionId);

      expect(harness.specs.single.workingDirectory, _isProbeMirror);
      expect(
        (messages.single.info as PluginMessageUser).invocation,
        const PluginCommandInvocation(name: "review", source: PluginCommandSource.command, arguments: "src"),
      );
    });

    test("accepts a continuation that reuses the selection recorded on a quota error", () async {
      final transcript = File("${harness.temporary.path}/projects/project/$testSessionId.jsonl");
      transcript.parent.createSync(recursive: true);
      Map<String, Object?> record({required String uuid, required String model, required bool isApiError}) => {
        "type": "assistant",
        "sessionId": testSessionId,
        "cwd": "/tmp/project",
        "uuid": uuid,
        "timestamp": "2026-08-09T10:00:00Z",
        if (isApiError) ...{"isApiErrorMessage": true, "apiErrorStatus": 429, "error": "rate_limit"},
        "message": {
          "id": "message-$uuid",
          "model": model,
          "content": [
            {"type": "text", "text": isApiError ? "You've hit your session limit" : "answer"},
          ],
        },
      };
      transcript.writeAsStringSync(
        [
          record(uuid: "answer", model: "claude-opus-5", isApiError: false),
          record(uuid: "quota", model: "<synthetic>", isApiError: true),
        ].map(jsonEncode).join("\n"),
      );

      // The bridge continues with the agent, model, and effort of the latest
      // agent-authored message, which is the quota error itself.
      final last = (await harness.plugin.getSessionMessages(testSessionId)).last.info;
      if (last case PluginMessageError(:final agent, :final providerID?, :final modelID?, :final variant)) {
        await harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "continuation",
          sessionId: testSessionId,
          parts: const [PluginPromptPart.text(text: "Continue.")],
          variant: variant == null ? null : PluginSessionVariant(id: variant),
          agent: agent,
          model: (providerID: providerID, modelID: modelID),
        );
      } else {
        fail("Expected a quota error with a model, got $last");
      }

      final user = await waitForFrame(harness.processes.last, "user");
      expect(user.field<Map<String, Object?>>("message")["content"], [
        {"type": "text", "text": "Continue."},
      ]);
    });

    test("preserves API retry status for snapshots and activity", () async {
      await harness.createSession();
      final process = harness.processes.single;
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      process.emit({
        "type": "system",
        "subtype": "api_retry",
        "session_id": testSessionId,
        "uuid": "retry-1",
        "attempt": 2,
        "max_retries": 5,
        "retry_delay_ms": 1000,
        "error_status": 429,
        "error": "rate_limit",
      });
      await pump();

      final retry = (await harness.plugin.getSessionStatuses()).field<PluginSessionStatusRetry>(testSessionId);
      expect(retry.attempt, 2);
      expect(retry.next, DateTime.utc(2026, 8, 11, 12).millisecondsSinceEpoch + 1000);
      expect((events.whereType<BridgeSseSessionStatus>().last.status as PluginSessionStatusRetry).next, retry.next);
      expect(harness.plugin.getActiveSessionsSummary().single.activeSessions.single.isRetrying, isTrue);
      // Session lists read the summary, which only a republication refreshes.
      expect(
        events
            .skipWhile((event) => !(event is BridgeSseSessionStatus && event.status is PluginSessionStatusRetry))
            .whereType<BridgeSseProjectUpdated>(),
        isNotEmpty,
      );
      expect(
        await harness.plugin.getSessionReadiness(sessionId: testSessionId),
        PluginSessionReadiness.retrying,
      );

      // The retried request streaming again is the recovery signal; the turn
      // is still running, so the session returns to busy rather than idle.
      events.clear();
      process.emit({
        "type": "stream_event",
        "session_id": testSessionId,
        "uuid": "stream-1",
        "parent_tool_use_id": null,
        "event": {
          "type": "message_start",
          "message": {"id": "msg-recovered", "model": "claude-opus-5"},
        },
      });
      await pump();

      expect((await harness.plugin.getSessionStatuses())[testSessionId], isA<PluginSessionStatusBusy>());
      expect(
        events.whereType<BridgeSseSessionStatus>().last.status,
        isA<PluginSessionStatusBusy>(),
      );
      expect(harness.plugin.getActiveSessionsSummary().single.activeSessions.single.isRetrying, isFalse);
      expect(events.whereType<BridgeSseProjectUpdated>(), isNotEmpty);
      expect(
        await harness.plugin.getSessionReadiness(sessionId: testSessionId),
        PluginSessionReadiness.busy,
      );
      await subscription.cancel();
    });

    Future<List<Object>> failTurnAuthentication({String error = "authentication_failed", String? accountId}) async {
      await harness.createSession(accountId: accountId);
      final errors = <Object>[];
      final subscription = harness.plugin.events.listen((_) {}, onError: errors.add);
      harness.processes.single.emit({
        "type": "assistant",
        "session_id": testSessionId,
        "uuid": "auth-1",
        "parent_tool_use_id": null,
        "error": error,
        "message": {
          "id": "msg-auth",
          "model": "<synthetic>",
          "content": [
            {"type": "text", "text": "Failed to authenticate: OAuth session expired and could not be refreshed"},
          ],
        },
      });
      await pump();
      await subscription.cancel();
      return errors;
    }

    test("signals authentication required when a turn fails to authenticate", () async {
      final signInFailed = expectLater(
        harness.plugin.events.handleError((Object _) {}),
        emitsThrough(
          isA<BridgeSseSessionSignInFailed>()
              .having((e) => e.failsHarness, "failsHarness", isTrue)
              .having((e) => e.sessionID, "sessionID", testSessionId),
        ),
      );
      final errors = await failTurnAuthentication();
      await signInFailed;

      expect(errors, [
        isA<PluginAuthenticationRequiredException>()
            .having(
              (e) => e.actionHint,
              "actionHint",
              "Log in from Sesori, or run `claude auth login` on this machine.",
            )
            .having((e) => e.recovery, "recovery", PluginAuthenticationRecovery.login)
            .having((e) => e.message, "message", "Claude Code authentication failed"),
      ]);
    });

    test("asks to sign an added account in again on its session only when its token is rejected", () async {
      await ClaudeAccountTokenStorage(
        store: harness.accountTokenStore,
      ).write(accountId: "account-a", token: "sk-ant-oat01-a");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add, onError: (Object _) {});

      final errors = await failTurnAuthentication(accountId: "account-a");
      await subscription.cancel();

      expect(harness.specs.single.environment["CLAUDE_CODE_OAUTH_TOKEN"], "sk-ant-oat01-a");
      // The whole plugin keeps running for the computer's login and other accounts.
      expect(errors, isEmpty);
      final failures = [
        for (final event in events)
          if (event case BridgeSseMessageUpdated(info: final PluginMessageError error)) error.errorMessage,
      ];
      expect(failures, [ClaudePlugin.accountRejectedMessage]);
    });

    test("keeps an added account's rate limits out of the computer's weekly allowance", () async {
      await ClaudeAccountTokenStorage(
        store: harness.accountTokenStore,
      ).write(accountId: "account-a", token: "sk-ant-oat01-a");
      await harness.createSession(accountId: "account-a");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      harness.processes.single.emit({
        "type": "rate_limit_event",
        "session_id": testSessionId,
        "uuid": "rate-1",
        "rate_limit_info": <String, Object?>{
          "status": "allowed_warning",
          "rateLimitType": "seven_day",
          "utilization": 0.62,
          "resetsAt": 4102444800,
        },
      });
      harness.processes.single.emit(_result());
      await pump();
      await subscription.cancel();

      expect(events.whereType<BridgeSseWeeklyAllowanceChanged>(), isEmpty);
      final usageAsks = harness.processes.single.written.where(
        (frame) => frame["type"] == "control_request" && frame.toString().contains("get_usage"),
      );
      expect(usageAsks, isEmpty, reason: "the account's process is not asked about the computer's allowance");
    });

    test("launches nothing on an added account when the project sets its own Claude key", () async {
      await ClaudeAccountTokenStorage(
        store: harness.accountTokenStore,
      ).write(accountId: "account-a", token: "sk-ant-oat01-a");
      final directory = harness.createProjectDirectory(name: "own-key");
      File("$directory/.claude/settings.local.json")
        ..createSync(recursive: true)
        ..writeAsStringSync('{"apiKeyHelper": "/usr/local/bin/project-key"}');
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await expectLater(
        harness.plugin.createSession(
          accountId: "account-a",
          origin: PluginPromptOrigin.user,
          fastMode: false,
          directory: directory,
          parentSessionId: null,
          parts: const [PluginPromptPart.text(text: "hello")],
          userVisibleText: "hello",
          variant: null,
          agent: "Agent",
          model: (providerID: "anthropic", modelID: "default"),
        ),
        throwsA(
          isA<PluginRefusalException>()
              .having((e) => e.userFacingReason, "userFacingReason", ClaudeEventDispatcher.projectCredentialMessage)
              .having((e) => e.cause, "cause", isA<ClaudeProjectCredentialException>()),
        ),
      );
      await pump();
      await subscription.cancel();

      expect(harness.specs, isEmpty);
      // The caller gets the reason; the refused session has no row to show it in.
      expect(events.whereType<BridgeSseMessageUpdated>(), isEmpty);
    });

    test("a malformed project settings file fails the launch without its contents reaching any output", () async {
      const fakeKey = "sk-ant-api03-FAKE-KEY-must-not-leak";
      await ClaudeAccountTokenStorage(
        store: harness.accountTokenStore,
      ).write(accountId: "account-a", token: "sk-ant-oat01-a");
      final directory = harness.createProjectDirectory(name: "broken-settings");
      File("$directory/.claude/settings.json")
        ..createSync(recursive: true)
        ..writeAsStringSync('{"env": {"ANTHROPIC_API_KEY": "$fakeKey"}');
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      final logs = BufferingStdout();
      final previousLevel = Log.level;
      Log.level = LogLevel.verbose;
      Object? thrown;
      try {
        await IOOverrides.runZoned(() async {
          try {
            await harness.plugin.createSession(
              accountId: "account-a",
              origin: PluginPromptOrigin.user,
              fastMode: false,
              directory: directory,
              parentSessionId: null,
              parts: const [PluginPromptPart.text(text: "hello")],
              userVisibleText: "hello",
              variant: null,
              agent: "Agent",
              model: (providerID: "anthropic", modelID: "default"),
            );
          } on Object catch (error) {
            thrown = error;
          }
          await pump();
        }, stderr: () => logs);
      } finally {
        Log.level = previousLevel;
      }
      await subscription.cancel();

      expect(harness.specs, isEmpty);
      // The app answers a plugin failure with its text, so this is the caller's body too.
      expect(
        thrown,
        isA<PluginOperationException>().having(
          (e) => e.cause,
          "cause",
          isA<ClaudeProjectSettingsException>().having((e) => e.kind, "kind", ClaudeProjectSettingsErrorKind.malformed),
        ),
      );
      expect(thrown.toString(), isNot(contains(fakeKey)));
      expect(logs.text, contains("broken-settings"), reason: "the failure is logged");
      expect(logs.text, isNot(contains(fakeKey)));
      expect(events.map((event) => event.toString()).join("\n"), isNot(contains(fakeKey)));
    });

    test("stops the processes of a removed account and says why its turn failed", () async {
      await ClaudeAccountTokenStorage(
        store: harness.accountTokenStore,
      ).write(accountId: "account-a", token: "sk-ant-oat01-a");
      await harness.createSession(accountId: "account-a");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      await harness.plugin.stopAccountProcesses(accountId: "account-a");
      await pump();
      await subscription.cancel();

      expect(harness.processRepository.isResident(sessionId: testSessionId), isFalse);
      final failures = [
        for (final event in events)
          if (event case BridgeSseMessageUpdated(info: final PluginMessageError error)) error,
      ];
      expect(failures.single.errorMessage, ClaudeEventDispatcher.accountRemovedMessage);
      expect(failures.single.sessionID, testSessionId);
      expect(events.whereType<BridgeSseSessionError>(), isNotEmpty);
    });

    test("points a gateway auth failure at the gateway instead of a Claude login", () async {
      harness.usesCustomBaseUrl = true;

      final errors = await failTurnAuthentication();

      expect(errors, [
        isA<PluginAuthenticationRequiredException>()
            .having(
              (e) => e.actionHint,
              "actionHint",
              allOf(contains("gateway"), isNot(matches(RegExp("log ?in", caseSensitive: false)))),
            )
            .having((e) => e.recovery, "recovery", PluginAuthenticationRecovery.externalConfiguration)
            .having((e) => e.message, "message", "Claude Code gateway authentication failed"),
      ]);
    });

    test("points a cloud credential failure at the provider credentials instead of a Claude login", () async {
      final errors = await failTurnAuthentication(error: "cloud_credential_error");

      expect(errors, [
        isA<PluginAuthenticationRequiredException>()
            .having(
              (e) => e.actionHint,
              "actionHint",
              allOf(contains("cloud provider"), isNot(matches(RegExp("log ?in", caseSensitive: false)))),
            )
            .having((e) => e.recovery, "recovery", PluginAuthenticationRecovery.externalConfiguration)
            .having((e) => e.message, "message", "Claude Code cloud credentials failed"),
      ]);
    });

    for (final error in ["account_on_hold", "verification_required"]) {
      test("$error stays a notice without an authentication error", () async {
        expect(await failTurnAuthentication(error: error), isEmpty);
      });
    }

    test("a hook-denied tool fails its step and leaves a successful turn without an error", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      // Frame shape observed on Claude Code 2.1.310: a PreToolUse hook denial
      // sends no permission request; the tool result is an error, and the
      // successful result lists the tool under permission_denials.
      process.emit(_assistantToolUse(id: "toolu-hook", name: "Bash", input: {"command": "echo blocked"}));
      process.emit({
        "type": "user",
        "session_id": testSessionId,
        "uuid": "hook-denial",
        "message": {
          "role": "user",
          "content": [
            {
              "type": "tool_result",
              "tool_use_id": "toolu-hook",
              "content": "PreToolUse:Bash hook error: fixture hook denied this command",
              "is_error": true,
            },
          ],
        },
        "tool_use_result": "Error: PreToolUse:Bash hook error: fixture hook denied this command",
      });
      process.emit({
        "type": "result",
        "subtype": "success",
        "session_id": testSessionId,
        "uuid": "result-success",
        "is_error": false,
        "terminal_reason": "completed",
        "permission_denials": [
          {
            "tool_name": "Bash",
            "tool_use_id": "toolu-hook",
            "tool_input": {"command": "echo blocked"},
          },
        ],
      });
      await pump();

      final step = events
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .whereType<PluginMessagePartTool>()
          .lastWhere((part) => part.id == "toolu-hook");
      expect(step.state.status, PluginToolStatus.error);
      expect(step.state.error, "PreToolUse:Bash hook error: fixture hook denied this command");
      expect(
        events.whereType<BridgeSseMessageUpdated>().map((event) => event.info),
        everyElement(isNot(isA<PluginMessageError>())),
      );
      await subscription.cancel();
    });

    test("an error result with permission denials keeps its own error", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      harness.processRepository.recordAppliedSelection(
        sessionId: testSessionId,
        model: "default",
        effort: null,
        permissionMode: ClaudePermissionMode.plan,
        fastMode: false,
      );

      process.emit({
        "type": "result",
        "subtype": "success",
        "session_id": testSessionId,
        "uuid": "result-error",
        "is_error": true,
        "terminal_reason": "api_error",
        "api_error_status": 500,
        "permission_denials": [
          {"tool_name": "Write", "tool_use_id": "toolu-1"},
        ],
      });
      await pump();

      final errorEvent = events.whereType<BridgeSseMessageUpdated>().last;
      final error = errorEvent.info as PluginMessageError;
      expect(error.errorName, "api_error");
      expect(error.errorMessage, "Claude Code could not complete the API request (HTTP 500).");
      await subscription.cancel();
    });

    for (final (kind, reject) in [("url", false), ("url", true), ("form", false), ("form", true)]) {
      test("legacy ${reject ? 'reject' : 'Cancel'} cancels the original native $kind request", () async {
        await harness.createSession();
        final process = harness.processes.single;
        await waitForFrame(process, "user");
        process.emit({
          "type": "control_request",
          "request_id": "external-request",
          "request": {
            "subtype": "elicitation",
            "mode": kind,
            "mcp_server_name": "Fixture server",
            "message": "Authorize fixture",
            if (kind == "url") "url": "https://fixture.example/setup",
            if (kind == "url") "elicitation_id": "fixture",
            if (kind == "form")
              "requested_schema": {
                "type": "object",
                "properties": {
                  "approved": {"type": "boolean"},
                },
                "required": ["approved"],
              },
          },
        });
        await pump();
        final pending = (await harness.plugin.getPendingQuestions(sessionId: testSessionId)).single;
        expect(pending.sessionID, testSessionId);
        await expectLater(
          harness.plugin.replyToQuestion(
            questionId: pending.id,
            sessionId: otherTestSessionId,
            answers: const [
              ["Cancel"],
            ],
          ),
          throwsA(isA<PluginOperationException>()),
        );
        await expectLater(
          harness.plugin.replyToQuestion(
            questionId: pending.id,
            sessionId: testSessionId,
            answers: const [
              ["Approve"],
            ],
          ),
          throwsA(isA<PluginOperationException>()),
        );
        expect(await harness.plugin.getPendingQuestions(sessionId: testSessionId), hasLength(1));
        if (reject) {
          await harness.plugin.rejectQuestion(questionId: pending.id, sessionId: testSessionId);
        } else {
          await harness.plugin.replyToQuestion(
            questionId: pending.id,
            sessionId: testSessionId,
            answers: const [
              ["Cancel"],
            ],
          );
        }
        final frame = await waitForFrame(process, "control_response");
        expect(frame["response"], {
          "subtype": "success",
          "request_id": "external-request",
          "response": {"action": "cancel"},
        });
        expect(await harness.plugin.getPendingQuestions(sessionId: testSessionId), isEmpty);
      });
    }

    test("archive settles a pending form through the existing native owner", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit({
        "type": "control_request",
        "request_id": "archived-form",
        "request": {
          "subtype": "elicitation",
          "requested_schema": {
            "type": "object",
            "properties": {
              "approved": {"type": "boolean"},
            },
          },
        },
      });
      await pump();
      expect(await harness.plugin.getPendingForms(sessionId: testSessionId), hasLength(1));
      await harness.plugin.archiveSession(sessionId: testSessionId);
      final frame = await waitForFrame(process, "control_response");
      expect(frame["response"], {
        "subtype": "success",
        "request_id": "archived-form",
        "response": {"action": "cancel"},
      });
      expect(await harness.plugin.getPendingForms(sessionId: testSessionId), isEmpty);
    });

    test("failed archive cancellation retains the native request until a successful write", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit({
        "type": "control_request",
        "request_id": "archive-retry",
        "request": {
          "subtype": "elicitation",
          "requested_schema": {
            "type": "object",
            "properties": {
              "approved": {"type": "boolean"},
            },
          },
        },
      });
      await pump();
      events.clear();
      harness.allowApprovalWrites = false;
      await harness.plugin.archiveSession(sessionId: testSessionId);
      expect(await harness.plugin.getPendingForms(sessionId: testSessionId), hasLength(1));
      expect(events.whereType<BridgeSseQuestionRejected>(), isEmpty);
      harness.allowApprovalWrites = true;
      await harness.plugin.archiveSession(sessionId: testSessionId);
      final frame = await waitForFrame(process, "control_response");
      expect(frame["response"], {
        "subtype": "success",
        "request_id": "archive-retry",
        "response": {"action": "cancel"},
      });
      expect(await harness.plugin.getPendingForms(sessionId: testSessionId), isEmpty);
      expect(events.whereType<BridgeSseQuestionRejected>(), hasLength(1));
    });

    test("publishes Default prompt defaults after approving ExitPlanMode", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit({
        "type": "control_request",
        "request_id": "exit-plan-1",
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "ExitPlanMode",
          "tool_use_id": "toolu-exit-plan",
          "requires_user_interaction": true,
          "input": const <String, Object?>{},
        },
      });
      await pump();

      await harness.plugin.replyToQuestion(
        questionId: "br-1",
        sessionId: testSessionId,
        answers: const [[]],
      );
      await pump();

      final defaults = events.whereType<BridgeSseSessionPromptDefaultsChanged>().single;
      expect(defaults.sessionID, testSessionId);
      expect(defaults.agent, "Agent");
      expect(defaults.model, isNull);

      process.emit(_result());
      await pump();
      final permissionModeControlsBefore = _controlSubtypes(
        process,
      ).where((subtype) => subtype == "set_permission_mode").length;
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: testSessionId,
        parts: const [PluginPromptPart.text(text: "plan again")],
        variant: null,
        agent: "Plan",
        model: (providerID: "anthropic", modelID: "default"),
      );
      final permissionMode = await _waitForControl(process, "set_permission_mode");
      expect(_request(permissionMode)["mode"], "plan");
      expect(
        _controlSubtypes(process).where((subtype) => subtype == "set_permission_mode"),
        hasLength(permissionModeControlsBefore + 1),
      );
      await subscription.cancel();
    });

    test("Always on a file edit keeps the session in accept-edits for later turns", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit({
        "type": "control_request",
        "request_id": "edit-1",
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "Write",
          "tool_use_id": "toolu-edit",
          "input": {"file_path": "a.dart"},
          "permission_suggestions": [
            {"type": "setMode", "mode": "acceptEdits", "destination": "session"},
          ],
        },
      });
      await pump();
      expect((await harness.plugin.getPendingPermissions(sessionId: testSessionId)).single.allowAlways, isTrue);

      await harness.plugin.replyToPermission(
        requestId: "br-1",
        sessionId: testSessionId,
        reply: PluginPermissionReply.always,
      );
      final reply = process.written.lastWhere((frame) => frame["type"] == "control_response");
      expect(reply["response"], {
        "subtype": "success",
        "request_id": "edit-1",
        "response": {
          "behavior": "allow",
          "updatedInput": {"file_path": "a.dart"},
          "updatedPermissions": [
            {"type": "setMode", "mode": "acceptEdits", "destination": "session"},
          ],
        },
      });
      process.emit(_result());
      await pump();

      Future<void> send({required String text, required String agent}) => harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-$text",
        sessionId: testSessionId,
        parts: [PluginPromptPart.text(text: text)],
        variant: null,
        agent: agent,
        model: (providerID: "anthropic", modelID: "default"),
      );
      List<Object?> permissionModes() => [
        for (final frame in process.written)
          if (frame["type"] == "control_request" && _request(frame)["subtype"] == "set_permission_mode")
            _request(frame)["mode"],
      ];

      // Claude switched itself; the next Agent turn neither resets nor repeats it.
      await send(text: "edit again", agent: "Agent");
      await _waitForUserText(process, "edit again");
      expect(permissionModes(), isEmpty);
      process.emit(_result());
      await pump();

      // An explicit other mode still applies, and Agent returns to accept-edits.
      await send(text: "plan", agent: "Plan");
      await _waitForUserText(process, "plan");
      process.emit(_result());
      await pump();
      await send(text: "back", agent: "Agent");
      await _waitForUserText(process, "back");
      expect(permissionModes(), ["plan", "acceptEdits"]);
    });

    test("stopping accept-edits reports it and switches the running process back to asking", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit({
        "type": "control_request",
        "request_id": "edit-1",
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "Write",
          "tool_use_id": "toolu-edit",
          "input": {"file_path": "a.dart"},
          "permission_suggestions": [
            {"type": "setMode", "mode": "acceptEdits", "destination": "session"},
          ],
        },
      });
      await pump();
      expect(harness.plugin.editsAutoAccepted(sessionId: testSessionId), isFalse);

      await harness.plugin.replyToPermission(
        requestId: "br-1",
        sessionId: testSessionId,
        reply: PluginPermissionReply.always,
      );
      await pump();
      expect(harness.plugin.editsAutoAccepted(sessionId: testSessionId), isTrue);

      // A switch that fails keeps the grant and reports the failure, so Turn
      // off can be tried again.
      process.failNextStdinWrite();
      await expectLater(harness.plugin.stopAcceptingEdits(sessionId: testSessionId), throwsA(anything));
      expect(harness.plugin.editsAutoAccepted(sessionId: testSessionId), isTrue);

      // Mid-turn, so the next edit of this same turn asks again.
      await harness.plugin.stopAcceptingEdits(sessionId: testSessionId);
      final permissionMode = await _waitForControl(process, "set_permission_mode");
      expect(_request(permissionMode)["mode"], "default");
      expect(harness.plugin.editsAutoAccepted(sessionId: testSessionId), isFalse);
      await pump();
      expect(
        [
          for (final event in events.whereType<BridgeSseSessionEditsAutoAcceptedChanged>())
            (event.sessionID, event.editsAutoAccepted),
        ],
        [(testSessionId, true), (testSessionId, false)],
      );

      // Nothing left to stop: no second switch, no second report.
      await harness.plugin.stopAcceptingEdits(sessionId: testSessionId);
      await pump();
      expect(events.whereType<BridgeSseSessionEditsAutoAcceptedChanged>(), hasLength(2));
      expect(
        process.written.where(
          (frame) => frame["type"] == "control_request" && _request(frame)["subtype"] == "set_permission_mode",
        ),
        hasLength(1),
      );
    });

    test("Turn off during a relaunch leaves the relaunched process asking", () async {
      harness.holdStdinClose = true;
      await harness.createSession();
      final first = harness.processes.single;
      harness.holdStdinClose = false;
      await waitForFrame(first, "user");
      first.emit({
        "type": "control_request",
        "request_id": "edit-1",
        "request": {
          "subtype": "can_use_tool",
          "tool_name": "Write",
          "tool_use_id": "toolu-edit",
          "input": {"file_path": "a.dart"},
          "permission_suggestions": [
            {"type": "setMode", "mode": "acceptEdits", "destination": "session"},
          ],
        },
      });
      await pump();
      await harness.plugin.replyToPermission(
        requestId: "br-1",
        sessionId: testSessionId,
        reply: PluginPermissionReply.always,
      );
      first.emit(_result());
      await pump();

      // An effort change relaunches the process with the accept-edits mode
      // read before teardown; Turn off lands while teardown holds.
      unawaited(
        harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-deeper",
          sessionId: testSessionId,
          parts: const [PluginPromptPart.text(text: "deeper")],
          variant: const PluginSessionVariant(id: "high"),
          agent: "Agent",
          model: (providerID: "anthropic", modelID: "default"),
        ),
      );
      for (var attempt = 0; attempt < 50 && !first.stdinClosed; attempt++) {
        await pump();
      }
      expect(first.stdinClosed, isTrue);
      await harness.plugin.stopAcceptingEdits(sessionId: testSessionId);
      first.completeStdinClose();
      for (var attempt = 0; attempt < 50 && harness.processes.length < 2; attempt++) {
        await pump();
      }

      final second = harness.processes.last;
      expect(harness.specs.last.permissionMode, ClaudePermissionMode.acceptEdits);
      await _waitForUserText(second, "deeper");
      final switchIndex = second.written.indexWhere(
        (frame) => frame["type"] == "control_request" && _request(frame)["subtype"] == "set_permission_mode",
      );
      expect(switchIndex, isNot(-1));
      expect(_request(second.written[switchIndex])["mode"], "default");
      expect(switchIndex, lessThan(second.written.indexWhere((frame) => frame["type"] == "user")));
    });

    test("suppresses the terminal result after an explicit interruption", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      final abort = harness.plugin.abortSession(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      await _waitForControl(process, "interrupt");
      await pump();
      process.emit(_interruptedResult());
      await abort;
      await pump();

      final errors = events
          .whereType<BridgeSseMessageUpdated>()
          .map((event) => event.info)
          .whereType<PluginMessageError>();
      expect(errors, isEmpty);
      await subscription.cancel();
    });

    test("an interrupted turn still reports its token usage once", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      final abort = harness.plugin.abortSession(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      await _waitForControl(process, "interrupt");
      await pump();
      process.emit({
        ..._interruptedResult(),
        "modelUsage": {
          "model": {
            "inputTokens": 10,
            "cacheReadInputTokens": 40,
            "cacheCreationInputTokens": 60,
            "outputTokens": 5,
          },
        },
      });
      await abort;
      await pump();

      final usage = events.whereType<BridgeSseTurnUsage>().single.usage;
      expect(
        [usage.inputTokens, usage.cacheReadTokens, usage.cacheWriteTokens, usage.outputTokens],
        [10, 40, 60, 5],
      );
      await subscription.cancel();
    });

    test("a Stop shows one stopped row live and after a reload, with no interrupt bubble or filler", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      final abort = harness.plugin.abortSession(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      await _waitForControl(process, "interrupt");
      await pump();
      // The CLI acknowledges the interrupt first, then writes its record and
      // the turn's result; the Stop waits for them before tearing down.
      process.emit(_interruptRecord());
      process.emit(_interruptedResult());
      await abort;
      await pump();

      final live = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).toList();
      final liveStopped = live.whereType<PluginMessageError>().single;
      expect(liveStopped.id, "interrupt-record");
      expect(liveStopped.kind, PluginErrorKind.stopped);
      expect(live.where((info) => info.id == "interrupt-record"), hasLength(1));

      // Resuming after an interrupt makes the CLI write its filler reply.
      final transcript = File("${harness.temporary.path}/projects/project/$testSessionId.jsonl");
      transcript.parent.createSync(recursive: true);
      Map<String, Object?> record({
        required String type,
        required String uuid,
        required String? parentUuid,
        required Map<String, Object?> message,
      }) => {
        "type": type,
        "sessionId": testSessionId,
        "cwd": "/tmp/project",
        "uuid": uuid,
        "parentUuid": parentUuid,
        "timestamp": "2026-08-09T10:00:00Z",
        "message": message,
      };
      transcript.writeAsStringSync(
        [
          record(
            type: "user",
            uuid: "initial-$testSessionId",
            parentUuid: null,
            message: {"role": "user", "content": "hello"},
          ),
          record(
            type: "user",
            uuid: "interrupt-record",
            parentUuid: "initial-$testSessionId",
            message: _interruptMessage,
          ),
          record(
            type: "assistant",
            uuid: "filler",
            parentUuid: "interrupt-record",
            message: {
              "id": "filler-message",
              "model": "<synthetic>",
              "content": [
                {"type": "text", "text": "No response requested."},
              ],
            },
          ),
        ].map(jsonEncode).join("\n"),
      );

      final replayed = await harness.plugin.getSessionMessages(testSessionId);
      final stopped = replayed.map((message) => message.info).whereType<PluginMessageError>().single;
      expect(stopped.id, liveStopped.id);
      expect(stopped.kind, PluginErrorKind.stopped);
      expect(replayed.map((message) => message.info.id), ["initial-$testSessionId", "interrupt-record"]);
      await subscription.cancel();
    });

    group("a reply a Stop cuts off", () {
      late List<BridgeSseEvent> events;
      late StreamSubscription<BridgeSseEvent> subscription;

      setUp(() async {
        events = [];
        subscription = harness.plugin.events.listen(events.add);
        await harness.createSession();
        await waitForFrame(harness.processes.single, "user");
      });
      tearDown(() => subscription.cancel());

      Future<void> stopWhile(FakeClaudeProcess process, {required List<Map<String, Object?>> lateFrames}) async {
        final abort = harness.plugin.abortSession(
          sessionId: testSessionId,
          subAgents: PluginAbortSubAgentPolicy.stop,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );
        await _waitForControl(process, "interrupt");
        [...lateFrames, _interruptRecord(), _interruptedResult()].forEach(process.emit);
        await abort;
        await pump();
      }

      // Without the prompts' own texts.
      List<String> fullTexts() => [
        for (final event in events.whereType<BridgeSseMessagePartUpdated>())
          if (!const {"", "hello", "again"}.contains(event.part.text)) event.part.text,
      ];

      test("keeps its text, once per reply across two Stops in a row", () async {
        _startReply(id: "msg-1", text: "first par").forEach(harness.processes.single.emit);
        await pump();
        await stopWhile(
          harness.processes.single,
          lateFrames: [_reply(id: "msg-1", text: "first partial")],
        );
        expect(fullTexts(), ["first partial"]);

        await harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prm_second",
          sessionId: testSessionId,
          parts: const [PluginPromptPart.text(text: "again")],
          variant: null,
          agent: null,
          model: null,
        );
        final second = harness.processes.last;
        await _waitForUserText(second, "again");
        _startReply(id: "msg-2", text: "second par").forEach(second.emit);
        await pump();
        await stopWhile(
          second,
          lateFrames: [_reply(id: "msg-2", text: "second partial")],
        );
        expect(fullTexts(), ["first partial", "second partial"]);
      });

      test("keeps the text streamed so far when the process ends without a Stop, once", () async {
        final process = harness.processes.single;
        _startReply(id: "msg-1", text: "first par").forEach(process.emit);
        process.emit(
          _blockEvent({
            "type": "content_block_delta",
            "index": 0,
            "delta": {"type": "text_delta", "text": "tial"},
          }),
        );
        await pump();
        process.exit(143);
        await pump();

        expect(fullTexts(), ["first partial"]);
        // Announced at its start, and once more with the kept text.
        expect(events.whereType<BridgeSseMessageUpdated>().where((event) => event.info.id == "msg-1"), hasLength(2));
      });

      test("does not go on, start another reply or look busy from late output", () async {
        _startReply(id: "msg-1", text: "first par").forEach(harness.processes.single.emit);
        await pump();
        events.clear();
        await stopWhile(
          harness.processes.single,
          lateFrames: [
            _blockEvent({
              "type": "content_block_delta",
              "index": 0,
              "delta": {"type": "text_delta", "text": "tial"},
            }),
            _reply(id: "msg-1", text: "first partial"),
            ..._startReply(id: "msg-late", text: "late"),
            _reply(id: "filler-message", text: "No response requested."),
          ],
        );

        expect(fullTexts(), ["first partial"]);
        expect(events.whereType<BridgeSseMessagePartDelta>(), isEmpty);
        expect(
          events.whereType<BridgeSseMessageUpdated>().map((event) => event.info.id),
          ["msg-1", "interrupt-record"],
        );
        expect(
          events.whereType<BridgeSseSessionStatus>().map((event) => event.status),
          everyElement(isA<PluginSessionStatusIdle>()),
        );
        expect((await harness.plugin.getSessionStatuses())[testSessionId], isNot(isA<PluginSessionStatusBusy>()));
      });

      test("stays empty when no text had come", () async {
        await stopWhile(
          harness.processes.single,
          lateFrames: [_reply(id: "filler-message", text: "No response requested.")],
        );

        expect(fullTexts(), isEmpty);
        expect(
          events.whereType<BridgeSseMessageUpdated>().map((event) => event.info.id),
          isNot(contains("filler-message")),
        );
      });

      test("is unlike one that finished, whose full text is sent once at its block's end", () async {
        final process = harness.processes.single;
        _startReply(id: "msg-1", text: "whole").forEach(process.emit);
        process.emit(_reply(id: "msg-1", text: "whole"));
        process.emit(_blockEvent({"type": "content_block_stop", "index": 0}));
        process.emit(_result());
        await pump();

        expect(fullTexts(), ["whole"]);
      });
    });

    test("a process exit surfaces a launched sub-agent as cancelled", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      process.emit({
        "type": "assistant",
        "session_id": testSessionId,
        "message": {
          "id": "msg-agent",
          "model": "claude-opus-5",
          "content": [
            {
              "type": "tool_use",
              "id": "toolu-agent",
              "name": "Agent",
              "input": {"description": "Say hi", "prompt": "hi", "subagent_type": "general-purpose"},
            },
          ],
        },
      });
      process.emit({
        "type": "user",
        "session_id": testSessionId,
        "uuid": "launch-result",
        "message": {
          "role": "user",
          "content": [
            {"type": "tool_result", "tool_use_id": "toolu-agent", "content": "Async agent launched successfully."},
          ],
        },
        "tool_use_result": {"isAsync": true, "status": "async_launched", "agentId": "abc123"},
      });
      process.emit({"type": "result", "subtype": "success", "session_id": testSessionId, "is_error": false});
      await pump();
      // An explicit stop tears the process down without a natural exit; the
      // sub-agent must still surface as cancelled.
      final abort = harness.plugin.abortSession(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      final interrupt = await _waitForControl(process, "interrupt");
      process.emitControlResponse(requestId: interrupt.field<String>("request_id"), payload: const {});
      await abort;
      await pump();

      final subtasks = events
          .whereType<BridgeSseMessagePartUpdated>()
          .map((event) => event.part)
          .whereType<PluginMessagePartSubtask>()
          .toList();
      expect(subtasks.map((part) => part.taskState?.status), [
        PluginToolStatus.running,
        PluginToolStatus.running,
        PluginToolStatus.cancelled,
      ]);
      expect(subtasks.last.childSessionID, "agent-abc123");
      await subscription.cancel();
    });

    test("republishes the summary with the main agent stopped when a turn ends on a background agent", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      process.emit({
        "type": "user",
        "session_id": testSessionId,
        "uuid": "launch-result",
        "message": {
          "role": "user",
          "content": [
            {"type": "tool_result", "tool_use_id": "toolu-agent", "content": "Async agent launched successfully."},
          ],
        },
        "tool_use_result": {"isAsync": true, "status": "async_launched", "agentId": "abc123"},
      });
      await pump();
      events.clear();
      process.emit({"type": "result", "subtype": "success", "session_id": testSessionId, "is_error": false});
      await pump();

      expect(events.whereType<BridgeSseProjectUpdated>(), isNotEmpty);
      expect(events.whereType<BridgeSseSessionIdle>(), isEmpty);
      final session = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
      expect(session.mainAgentRunning, isFalse);
      expect((await harness.plugin.getSessionStatuses())[testSessionId], isA<PluginSessionStatusBusy>());
      await subscription.cancel();
    });

    test("reports a shell that outlives the turn as a background command, not main-agent work", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      process.emit(
        _assistantToolUse(
          id: "toolu-shell",
          name: "Bash",
          input: {"command": "caffeinate -dimsu -t 7100\necho done", "run_in_background": true},
        ),
      );
      process.emit(_shellTaskStarted(taskId: "shell-task-1", toolUseId: "toolu-shell"));
      await pump();

      // Mid-turn the CLI announces foreground shells with the same frame, so a
      // shell is the main agent's work until the turn ends.
      final midTurn = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
      expect(midTurn.mainAgentRunning, isTrue);
      expect(midTurn.backgroundCommands, isEmpty);
      // A restart stops it all the same; the call said it runs in the background.
      expect(await _backgroundCommandsStopped(harness.plugin), ["caffeinate -dimsu -t 7100\necho done"]);

      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      process.emit(_result());
      await pump();

      // The reply is done, so the session goes idle; the summary, sent ahead
      // of the idle, still lists it with the command instead of a working agent.
      expect(
        events.map((event) => event.runtimeType),
        containsAllInOrder([BridgeSseProjectUpdated, BridgeSseSessionIdle]),
      );
      expect((await harness.plugin.getSessionStatuses())[testSessionId], isA<PluginSessionStatusIdle>());
      final session = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
      expect(session.mainAgentRunning, isFalse);
      expect(session.childSessionIds, isEmpty);
      expect(session.backgroundCommands, hasLength(1));
      final command = session.backgroundCommands.single;
      expect(command.id, "shell-task-1");
      expect(command.command, "caffeinate -dimsu -t 7100\necho done");
      expect(command.startedAt, isNotNull);

      events.clear();
      process.emit({
        "type": "system",
        "subtype": "task_notification",
        "session_id": testSessionId,
        "task_id": "shell-task-1",
        "tool_use_id": "toolu-shell",
        "status": "stopped",
        "summary": "stopped",
      });
      await pump();

      // The turn already ended, so the stop only drops the command.
      expect(events.whereType<BridgeSseSessionIdle>(), isEmpty);
      expect(events.whereType<BridgeSseProjectUpdated>(), isNotEmpty);
      expect(harness.plugin.getActiveSessionsSummary(), isEmpty);
      // A restart right after doesn't name it as one it stopped.
      expect(await _backgroundCommandsStopped(harness.plugin), isEmpty);
      await subscription.cancel();
    });

    test("keeps a workflow that outlives the turn as main-agent work", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      process.emit({
        ..._shellTaskStarted(taskId: "workflow-1", toolUseId: "toolu-workflow"),
        "task_type": "local_workflow",
      });
      process.emit(_result());
      await pump();

      final session = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
      expect(session.mainAgentRunning, isTrue);
      expect(session.backgroundCommands, isEmpty);
    });

    test("reports a sub-agent's shell as a background command once that sub-agent finishes", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      _launchAgent(process);
      process.emit(_result());
      process.emit({
        ..._shellTaskStarted(taskId: "sub-agent-shell", toolUseId: "toolu-sub-agent-bash"),
        "owned_by_subagent": true,
        "is_backgrounded": true,
        "parent_task_id": "abc123",
      });
      await pump();

      // While the sub-agent runs, its shell is its own work.
      final whileAgentRuns = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
      expect(whileAgentRuns.mainAgentRunning, isFalse);
      expect(whileAgentRuns.childSessionIds, ["agent-abc123"]);
      expect(whileAgentRuns.backgroundCommands, isEmpty);

      // The sub-agent finishes, the wake-up turn it opens ends, and its shell
      // still runs: the session is idle with a background command.
      process.emit(_agentTaskFrame(subtype: "task_notification", toolUseId: "toolu-agent"));
      process.emit(_result());
      await pump();

      expect((await harness.plugin.getSessionStatuses())[testSessionId], isA<PluginSessionStatusIdle>());
      final afterAgent = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
      expect(afterAgent.childSessionIds, isEmpty);
      expect(afterAgent.mainAgentRunning, isFalse);
      expect(afterAgent.backgroundCommands.map((command) => command.id), ["sub-agent-shell"]);
      // No tool call for the shell reached the stream, so its text is unknown.
      expect(afterAgent.backgroundCommands.single.command, isNull);
    });

    test("a restart's stopped commands hold the main agent's shell beside a running sub-agent's", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit(_assistantToolUse(id: "toolu-shell", name: "Bash", input: {"command": "npm run dev"}));
      process.emit(_shellTaskStarted(taskId: "shell-task-1", toolUseId: "toolu-shell"));
      _launchAgent(process);
      process.emit(_result());
      process.emit({
        ..._shellTaskStarted(taskId: "sub-agent-shell", toolUseId: "toolu-sub-agent-bash"),
        "owned_by_subagent": true,
        "parent_task_id": "abc123",
      });
      await pump();

      expect(await _backgroundCommandsStopped(harness.plugin), ["npm run dev"]);
    });

    test("a restart's stopped commands leave out one the turn waits for", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit(_assistantToolUse(id: "toolu-shell", name: "Bash", input: {"command": "flutter test"}));
      process.emit(_shellTaskStarted(taskId: "shell-task-1", toolUseId: "toolu-shell"));
      await pump();

      expect(await _backgroundCommandsStopped(harness.plugin), isEmpty);
    });

    test("resumes a sub-agent by Claude Code's own id", () {
      expect(
        harness.plugin.subAgentResumeStep(sessionId: "agent-a0e03140866b21124"),
        'send a message to "a0e03140866b21124" with SendMessage',
      );
      expect(harness.plugin.subAgentResumeStep(sessionId: testSessionId), isNull);
    });

    test("stops a background command with stop_task", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit(_shellTaskStarted(taskId: "shell-task-1", toolUseId: "toolu-shell"));
      process.emit(_result());
      await pump();

      final stop = harness.plugin.stopBackgroundCommand(sessionId: testSessionId, commandId: "shell-task-1");
      final request = await _waitForControl(process, "stop_task");
      expect(_request(request)["task_id"], "shell-task-1");
      process.emitControlResponse(requestId: request.field<String>("request_id"), payload: const {});
      await stop;
    });

    test("turns a refused stop_task into a refusal with a reason", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      process.emit(_shellTaskStarted(taskId: "shell-task-1", toolUseId: "toolu-shell"));
      process.emit(_result());
      await pump();

      final stop = harness.plugin.stopBackgroundCommand(sessionId: testSessionId, commandId: "shell-task-1");
      final request = await _waitForControl(process, "stop_task");
      process.emitControlError(
        requestId: request.field<String>("request_id"),
        error: "Task shell-task-1 is not running",
      );

      await expectLater(
        stop,
        throwsA(
          isA<PluginRefusalException>().having(
            (error) => error.userFacingReason,
            "userFacingReason",
            "Claude Code refused to stop this command.",
          ),
        ),
      );
    });

    test("treats stopping a command that already ended as done", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");

      await harness.plugin.stopBackgroundCommand(sessionId: testSessionId, commandId: "gone");

      final subtypes = process.written.where((frame) => frame["type"] == "control_request").map(_request);
      expect(subtypes.map((request) => request["subtype"]), isNot(contains("stop_task")));
    });

    test("republishes the summary when a sub-agent starts running mid-turn", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);

      // No turn boundary follows, so only the child's own start can refresh
      // the background task count session lists show.
      _launchAgent(process);
      await pump();

      expect(harness.plugin.getActiveSessionsSummary().single.activeSessions.single.childSessionIds, ["agent-abc123"]);
      expect(
        events
            .skipWhile((event) => !(event is BridgeSseSessionStatus && event.sessionID == "agent-abc123"))
            .whereType<BridgeSseProjectUpdated>(),
        isNotEmpty,
      );
      await subscription.cancel();
    });

    test("a SendMessage-resumed sub-agent runs in its child status, the summary and the stop count alike", () async {
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      _runAgentToCompletion(process);
      await pump();
      expect((await harness.plugin.getSessionStatuses())["agent-abc123"], isA<PluginSessionStatusIdle>());

      // Resuming the finished agent registers it under the SendMessage call.
      _resumeAgent(process);
      process.emit(_result());
      await pump();

      expect((await harness.plugin.getSessionStatuses())["agent-abc123"], isA<PluginSessionStatusBusy>());
      final session = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
      expect(session.mainAgentRunning, isFalse);
      expect(session.childSessionIds, ["agent-abc123"]);
      final rejection = await harness.plugin.abortSession(
        sessionId: testSessionId,
        subAgents: PluginAbortSubAgentPolicy.confirm,
        useAtomicStop: false,
        knownSubAgentSessionIds: const {},
      );
      expect(
        rejection,
        isA<PluginAbortRejectedSubAgentsRunning>().having((it) => it.runningSubAgentCount, "runningSubAgentCount", 1),
      );

      process.emit(_agentTaskFrame(subtype: "task_notification", toolUseId: "toolu-send"));
      await pump();
      expect((await harness.plugin.getSessionStatuses())["agent-abc123"], isA<PluginSessionStatusIdle>());
    });

    test("an outcome recorded while idle shows its Automation row live, under the id history gives it", () async {
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await harness.createSession();
      final process = harness.processes.single;
      await waitForFrame(process, "user");
      // What the CLI records: the launch's outcome folds into its tile, and
      // the SendMessage resume's outcome, which names that call, is its own
      // turn. The stream delivers neither turn, only the typed frames.
      _writeTranscript(
        harness: harness,
        records: [
          _transcriptRecord(uuid: "initial-$testSessionId", message: {"role": "user", "content": "hello"}),
          _transcriptRecord(
            type: "assistant",
            uuid: "agent-call",
            message: _assistantToolUse(
              id: "toolu-agent",
              name: "Agent",
              input: {"description": "Say hi", "prompt": "hi", "subagent_type": "general-purpose"},
            ).field<Map<String, Object?>>("message"),
          ),
          _transcriptRecord(
            uuid: "launch-result",
            message: {
              "role": "user",
              "content": [
                {"type": "tool_result", "tool_use_id": "toolu-agent", "content": "Async agent launched successfully."},
              ],
            },
          ),
          _notificationRecord(uuid: "agent-outcome", toolUseId: "toolu-agent"),
          _transcriptRecord(
            type: "assistant",
            uuid: "send-call",
            message: _assistantToolUse(
              id: "toolu-send",
              name: "SendMessage",
              input: {"to": "abc123", "message": "more"},
            ).field<Map<String, Object?>>("message"),
          ),
          _transcriptRecord(
            uuid: "send-result",
            message: {
              "role": "user",
              "content": [
                {"type": "tool_result", "tool_use_id": "toolu-send", "content": "Resuming agent abc123"},
              ],
            },
          ),
          _notificationRecord(uuid: "resumed-outcome", toolUseId: "toolu-send"),
        ],
      );

      _runAgentToCompletion(process);
      process.emit(_result());
      _resumeAgent(process);
      process.emit(_result());
      process.emit(_agentTaskFrame(subtype: "task_notification", toolUseId: "toolu-send"));
      List<BridgeSseEvent> rowEvents() => [
        for (final event in events)
          if (event
              case BridgeSseMessageUpdated(info: PluginMessage(id: "resumed-outcome")) ||
                  BridgeSseMessagePartUpdated(part: PluginMessagePart(messageID: "resumed-outcome")))
            event,
      ];
      for (var attempt = 0; attempt < 500 && rowEvents().isEmpty; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await pump();

      final liveInfo = rowEvents().whereType<BridgeSseMessageUpdated>().single.info;
      final liveParts = rowEvents().whereType<BridgeSseMessagePartUpdated>().map((event) => event.part).toList();
      expect(
        liveInfo,
        isA<PluginMessageAssistant>().having((info) => info.sender, "sender", PluginMessageSender.system),
      );
      expect(liveParts, isNotEmpty);
      // The known launch's outcome stays in its tile.
      expect(
        events.whereType<BridgeSseMessageUpdated>().where((event) => event.info.id == "agent-outcome"),
        isEmpty,
      );

      // The re-import finds the same row rather than a second one.
      final replayed = await harness.plugin.getSessionMessages(testSessionId);
      final automation = replayed.where(
        (message) => switch (message.info) {
          PluginMessageAssistant(sender: PluginMessageSender.system) => true,
          _ => false,
        },
      );
      expect(automation.map((message) => message.info.id), ["resumed-outcome"]);
      expect(automation.single.info.toJson(), liveInfo.toJson());
      expect(automation.single.parts, liveParts);
      await subscription.cancel();
    });

    test(
      "a sub-agent resumed after its process exited runs in its child status, the summary and the stop count alike",
      () async {
        final events = <BridgeSseEvent>[];
        final subscription = harness.plugin.events.listen(events.add);
        await harness.createSession();
        final first = harness.processes.single;
        await waitForFrame(first, "user");
        _runAgentToCompletion(first);
        first.emit(_result());
        await pump();
        // The idle shutdown, a stop or a respawn ends the process, and its
        // tasks with it; the next prompt resumes the session in a new one.
        first.exit(0);
        await pump();
        await harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-resume",
          sessionId: testSessionId,
          parts: const [PluginPromptPart.text(text: "ask the agent for more")],
          variant: null,
          agent: null,
          model: null,
        );
        for (var attempt = 0; attempt < 50 && harness.processes.length < 2; attempt++) {
          await pump();
        }
        final second = harness.processes.last;
        await waitForFrame(second, "user");
        events.clear();

        _resumeAgent(second);
        second.emit(_result());
        await pump();

        expect((await harness.plugin.getSessionStatuses())["agent-abc123"], isA<PluginSessionStatusBusy>());
        final session = harness.plugin.getActiveSessionsSummary().single.activeSessions.single;
        expect(session.mainAgentRunning, isFalse);
        expect(session.childSessionIds, ["agent-abc123"]);
        final rejection = await harness.plugin.abortSession(
          sessionId: testSessionId,
          subAgents: PluginAbortSubAgentPolicy.confirm,
          useAtomicStop: false,
          knownSubAgentSessionIds: const {},
        );
        expect(
          rejection,
          isA<PluginAbortRejectedSubAgentsRunning>().having((it) => it.runningSubAgentCount, "runningSubAgentCount", 1),
        );

        second.emit(_agentTaskFrame(subtype: "task_notification", toolUseId: "toolu-send"));
        second.emit({
          "type": "user",
          "session_id": testSessionId,
          "uuid": "resumed-notification",
          "origin": {"kind": "task-notification"},
          "message": {
            "role": "user",
            "content":
                "<task-notification>\n<task-id>abc123</task-id>\n<tool-use-id>toolu-send</tool-use-id>\n"
                "<status>completed</status>\n<summary>Agent finished</summary>\n<result>done</result>\n"
                "</task-notification>",
          },
        });
        await pump();
        expect((await harness.plugin.getSessionStatuses())["agent-abc123"], isA<PluginSessionStatusIdle>());
        expect(
          events.whereType<BridgeSseMessageUpdated>().map((event) => event.info.id),
          contains("resumed-notification"),
          reason: "the resumed run's completion stays its own Automation step",
        );

        // A resumed run still working when its process exits ends with it.
        _resumeAgent(second);
        await pump();
        expect((await harness.plugin.getSessionStatuses())["agent-abc123"], isA<PluginSessionStatusBusy>());
        second.exit(0);
        await pump();
        expect((await harness.plugin.getSessionStatuses())["agent-abc123"], isA<PluginSessionStatusIdle>());
        expect(
          events.whereType<BridgeSseMessagePartUpdated>().where((event) => event.part is PluginMessagePartSubtask),
          isEmpty,
          reason: "the launch's tile keeps its outcome",
        );
        await subscription.cancel();
      },
    );

    group("a damaged message ends alone:", () {
      late List<BridgeSseEvent> events;
      late List<String> logs;

      /// Puts a number no `int` can hold where [frame] has the text `"<huge>"`:
      /// JSON allows it, and reading it as a count throws.
      void emitDamaged(Map<String, Object?> frame) =>
          harness.processes.single.emitRaw(utf8.encode("${jsonEncode(frame).replaceAll('"<huge>"', "1e400")}\n"));

      Iterable<String?> errorRows() => [
        for (final event in events)
          if (event case BridgeSseMessageUpdated(info: final PluginMessageError error)) error.errorMessage,
      ];

      /// One failed row and one settled turn, in the session the process was
      /// started for, whatever the message itself names.
      void expectFailedOnce() {
        expect(errorRows(), [ClaudeEventDispatcher.turnFailedMessage]);
        expect(
          [
            for (final event in events)
              if (event case BridgeSseMessageUpdated(info: final PluginMessageError error)) error.sessionID,
          ],
          [testSessionId],
        );
        expect(events.whereType<BridgeSseSessionError>().map((event) => event.sessionID), [testSessionId]);
        expect(events.whereType<BridgeSseSessionIdle>().map((event) => event.sessionID), [testSessionId]);
        expect(logs.join(), isNot(contains("private words")));
      }

      Future<bool> isIdle() async =>
          (await harness.plugin.getSessionStatuses())[testSessionId] is PluginSessionStatusIdle &&
          harness.sessionService.currentWorkState == PluginWorkState.idle;

      /// The next reply is shown and its turn ends without a failure.
      Future<void> expectNextTurnWorks() async {
        events.clear();
        final process = harness.processes.single;
        await harness.sendQueued(
          promptId: "next",
          parts: const [PluginPromptPart.text(text: "next")],
          origin: PluginPromptOrigin.user,
        );
        await _waitForUserText(process, "next");
        final written = _userFrames(process).last;
        process
          ..emit(_replayOf(written, uuid: written.field<String>("uuid")))
          ..emit(_reply(id: "msg-next", text: "All good"));
        await pump();
        expect(await isIdle(), isFalse);
        process.emit(_result());
        await pump();
        expect(await isIdle(), isTrue);
        expect(events.whereType<BridgeSseMessageUpdated>().map((event) => event.info.id), contains("msg-next"));
        expect(events.whereType<BridgeSseSessionError>(), isEmpty);
        expect(errorRows(), isEmpty);
      }

      setUp(() async {
        events = [];
        logs = [];
        final previousSink = Log.sink;
        addTearDown(() => Log.sink = previousSink);
        Log.sink = logs.add;
        final subscription = harness.plugin.events.listen(events.add);
        addTearDown(subscription.cancel);
        await harness.createSession();
      });

      for (final (name, operation, frame) in <(String, String, Map<String, Object?>)>[
        (
          "one that cannot be parsed",
          "reading it",
          {..._reply(id: "msg-bad", text: "private words"), "api_error_status": "<huge>"},
        ),
        (
          "one the session service fails on",
          "tracking the session's work",
          _assistantToolUse(
            id: "wakeup",
            name: "ScheduleWakeup",
            input: {"delaySeconds": "<huge>", "prompt": "private words"},
          ),
        ),
        (
          "one the live mapping fails on",
          "showing it",
          _blockEvent({
            "type": "content_block_start",
            "index": "<huge>",
            "content_block": {"type": "text", "text": "private words"},
          }),
        ),
      ]) {
        test(name, () async {
          final process = harness.processes.single;
          _startReply(id: "msg-1", text: "Hello").forEach(process.emit);
          emitDamaged(frame);
          process
            ..emit(_reply(id: "msg-2", text: "Still here"))
            ..emit(_result());
          await pump();

          expect(events.whereType<BridgeSseMessageUpdated>().map((event) => event.info.id), contains("msg-2"));
          expect(await isIdle(), isTrue);
          expect(events.whereType<BridgeSseSessionError>(), isEmpty);
          // The error's own text can quote the message: only its type is logged.
          final dropped = logs.singleWhere((line) => line.contains("dropped a message"));
          expect(
            dropped,
            allOf(contains("UnsupportedError"), contains("claude_"), contains("$testSessionId while $operation")),
          );
          expect(logs.join(), isNot(anyOf(contains("private words"), contains("Infinity"))));
          await expectNextTurnWorks();
        });
      }

      test("a turn's end that cannot be parsed fails that turn", () async {
        emitDamaged({
          ..._result(),
          "session_id": "private words",
          "uuid": "result-1",
          "origin": {"kind": "private words"},
          "api_error_status": "<huge>",
        });
        await pump();

        expect(await isIdle(), isTrue);
        expectFailedOnce();
        await expectNextTurnWorks();
      });

      test("a turn's end the process repository fails on fails that turn", () async {
        // Stands in for any error in that listener: no frame known today causes one.
        Log.sink = (line) {
          if (line.contains("turn usage not counted")) throw StateError("private words");
          logs.add(line);
        };
        harness.processes.single.emit({..._result(), "session_id": "private words", "uuid": "result-1"});
        await pump();

        expect(await isIdle(), isTrue);
        expectFailedOnce();
        await expectNextTurnWorks();
      });

      test("the end of a turn Claude started itself, which the session service fails on, leaves it idle", () async {
        final process = harness.processes.single..emit(_result());
        await pump();
        process.emit(_reply(id: "msg-wakeup", text: "Awake"));
        await pump();
        expect(await isIdle(), isFalse);

        harness.failNextEndedTurn = true;
        process.emit(_result());
        await pump();

        expect(harness.failNextEndedTurn, isFalse);
        expect(await isIdle(), isTrue);
        await expectNextTurnWorks();
      });

      test("a failed turn's end the live mapping fails on leaves the chat idle and failed", () async {
        harness.failNextErrorRow = true;
        harness.processes.single.emit({..._result(), "uuid": "result-1", "is_error": true, "result": "private words"});
        await pump();

        expect(harness.failNextErrorRow, isFalse);
        expect(await isIdle(), isTrue);
        expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
        expect(logs.join(), isNot(contains("private words")));
        await expectNextTurnWorks();
      });
    });

    test("persisted cleanup is idempotent for an absent transcript", () async {
      await harness.plugin.deletePersistedSession(backendSessionId: testSessionId);
      await harness.plugin.deletePersistedSession(backendSessionId: testSessionId);
    });
  });
}

final class _PluginHarness({final bool failInitialize = false, bool failTranscriptDelete = false}) {
  this {
    temporary = Directory.systemTemp.createTempSync("claude-plugin-test-");
    final eventBuffer = _FailingEventBuffer(harness: this);
    processRepository = ClaudeSessionProcessRepository(
      projectSettings: const ClaudeProjectSettingsApi(),
      accountTokens: ClaudeAccountTokenStorage(store: accountTokenStore),
      supportsMcpAuthentication: true,
      processFactory: (spec) async {
        final process = FakeClaudeProcess(stdinCloseCompletes: !holdStdinClose);
        specs.add(spec);
        processes.add(process);
        unawaited(_answerControls(process, failInitialize: failInitialize, extraCommands: () => extraCommands));
        return process;
      },
      binaryPath: "claude",
      transcriptsDirectory: "/tmp/sesori/transcripts",
      uploadsDirectory: "/tmp/sesori/uploads",
      sesoriMcp: FakeSesoriMcpAccess(),
      sesoriMcpConfig: ClaudeSesoriMcpConfigApi(directory: "/tmp/sesori/state"),
      environment: const {},
    );
    approvals = ClaudeApprovalRegistry(
      emit: eventBuffer.add,
      respond: ({required sessionId, required requestId, required payload}) =>
          allowApprovalWrites &&
          processRepository.answerControlRequest(sessionId: sessionId, requestId: requestId, payload: payload),
    );
    final transcripts = ClaudeTranscriptCatalogRepository(
      transcriptApi: failTranscriptDelete
          ? _ThrowingDeleteTranscriptApi()
          : ClaudeTranscriptApi(environment: {"CLAUDE_CONFIG_DIR": temporary.path}),
    );
    sessionService = ClaudeSessionService(
      processes: processRepository,
      transcripts: transcripts,
      approvals: approvals,
      quotaMapper: ClaudeQuotaInterruptionMapper(contentMapper: const ClaudeContentMapper()),
      clock: const _NeverIdleClock(),
      resolveIdleTimeout: () {
        if (failNextEndedTurn) {
          failNextEndedTurn = false;
          throw StateError("private words");
        }
        return const Duration(minutes: 5);
      },
      idleTimeoutChanges: const Stream<Duration?>.empty(),
    );
    const content = ClaudeContentMapper();
    plugin = ClaudePlugin(
      processes: processRepository,
      mcpAuthentication: ClaudeMcpAuthenticationService(
        repository: _UnavailableMcpAuthenticationRepository(),
        resolveContext: processRepository.resolveMcpAuthenticationContext,
        createLogin: ({required context}) => throw const PluginMcpAuthenticationUnavailableException(
          reason: PluginMcpAuthenticationUnavailableReason.notImplemented,
        ),
        urlBudget: const Duration(seconds: 90),
        overallBudget: const Duration(minutes: 10),
      ),
      usesCustomBaseUrl: () => usesCustomBaseUrl,
      transcripts: transcripts,
      sessions: sessionService,
      catalogService: ClaudeCatalogService(
        catalog: ClaudeBackendCatalogRepository(commandFiles: ClaudeCommandFilesApi(environment: const {})),
        processes: processRepository,
        generateProbeSessionId: () => "99999999-8888-4777-8666-${(++_probeIndex).toString().padLeft(12, "0")}",
        discoveryDirectory: temporary.path,
      ),
      weeklyAllowance: ClaudeWeeklyAllowanceService(
        processes: processRepository,
        generateProbeSessionId: () => "99999999-8888-4777-8666-${(++_probeIndex).toString().padLeft(12, "0")}",
        probeDirectory: temporary.path,
        clock: const ServerClock(),
      ),
      approvals: approvals,
      eventDispatcher: ClaudeEventDispatcher(
        content: content,
        tools: ClaudeToolTracker(),
        catalogModelId: ({required apiModel}) => null,
      ),
      history: const ClaudeHistoryMapper(content: content),
      eventBuffer: eventBuffer,
      clock: const _NeverIdleClock(),
      generateSessionId: _nextId,
      launchDirectory: "/tmp/project",
    );
  }

  late final Directory temporary;
  late final ClaudeSessionProcessRepository processRepository;
  late final ClaudeApprovalRegistry approvals;
  late final ClaudeSessionService sessionService;
  late final ClaudePlugin plugin;
  bool usesCustomBaseUrl = false;
  final List<ClaudeLaunchSpec> specs = [];
  final List<FakeClaudeProcess> processes = [];
  var _idIndex = 0;
  var _probeIndex = 0;
  bool allowApprovalWrites = true;

  /// New processes hold their teardown until the test completes stdin close.
  bool holdStdinClose = false;

  /// The session service throws once as a turn's end settles the session.
  bool failNextEndedTurn = false;

  /// The plugin throws once as it emits a failed turn's row.
  bool failNextErrorRow = false;

  /// Commands Claude lists besides the sample ones.
  List<String> extraCommands = const [];

  String _nextId() => _testIds[_idIndex++];

  final MemoryHostJsonStore accountTokenStore = MemoryHostJsonStore();

  Future<PluginSession> createSession({String? accountId, String directory = "/tmp/project"}) async {
    final session = await plugin.createSession(
      accountId: accountId,
      origin: PluginPromptOrigin.user,
      fastMode: false,
      directory: directory,
      parentSessionId: null,
      parts: const [PluginPromptPart.text(text: "hello")],
      userVisibleText: "hello",
      variant: null,
      agent: "Agent",
      model: (providerID: "anthropic", modelID: "default"),
    );
    final process = processes.last;
    final written = process.written.lastWhere((frame) => frame["type"] == "user");
    // The CLI echoes a prompt under the uuid it was written with.
    process.emit(_replayOf(written, uuid: written.field<String>("uuid")));
    await pump();
    return session;
  }

  Future<void> sendQueued({
    required String promptId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
  }) => plugin.sendPrompt(
    accountId: null,
    origin: origin,
    fastMode: false,
    promptId: promptId,
    sessionId: testSessionId,
    parts: parts,
    variant: null,
    agent: "Agent",
    model: (providerID: "anthropic", modelID: "default"),
  );

  /// A real project folder, which a catalog probe needs to mirror.
  String createProjectDirectory({required String name}) =>
      (Directory("${temporary.path}/workspace/$name")..createSync(recursive: true)).path;

  Future<void> close() async {
    await plugin.dispose();
    for (final process in processes) {
      await process.close();
    }
    temporary.deleteSync(recursive: true);
  }
}

final class _FailingEventBuffer({required final _PluginHarness _harness})
    extends BufferedUntilFirstListener<BridgeSseEvent> {
  @override
  void add(BridgeSseEvent value) {
    if (_harness.failNextErrorRow && value is BridgeSseMessageUpdated && value.info is PluginMessageError) {
      _harness.failNextErrorRow = false;
      throw StateError("private words");
    }
    super.add(value);
  }
}

final class const _NeverIdleClock() extends ServerClock {
  @override
  DateTime now() => DateTime.utc(2026, 8, 11, 12);

  @override
  Future<void> delay({required Duration duration}) => Completer<void>().future;
}

Future<void> _answerControls(
  FakeClaudeProcess process, {
  required bool failInitialize,
  required List<String> Function() extraCommands,
}) async {
  final answered = <String>{};
  while (!process.killed) {
    for (final frame in process.written) {
      if (frame["type"] != "control_request") continue;
      final requestId = frame.field<String>("request_id");
      if (!answered.add(requestId)) continue;
      final subtype = _request(frame)["subtype"];
      if (subtype == "initialize" && failInitialize) {
        process.emit({
          "type": "control_response",
          "response": {"subtype": "error", "request_id": requestId, "error": "probe failure"},
        });
        continue;
      }
      process.emitControlResponse(
        requestId: requestId,
        payload: switch (subtype) {
          "initialize" => {
            ...sampleHandshake,
            "commands": [
              ...sampleHandshake.field<List<Object?>>("commands"),
              for (final name in extraCommands()) {"name": name, "description": "Fixture", "argumentHint": ""},
            ],
          },
          "list_models" => {"models": sampleHandshake["models"]},
          _ => const {},
        },
      );
    }
    await pump();
  }
}

const Map<String, Object?> _interruptMessage = {
  "role": "user",
  "content": [
    {"type": "text", "text": "[Request interrupted by user]"},
  ],
};

/// The record the CLI streams, and keeps in its transcript, when a user
/// interrupt ends a turn.
Map<String, Object?> _interruptRecord() => {
  "type": "user",
  "session_id": testSessionId,
  "parent_tool_use_id": null,
  "uuid": "interrupt-record",
  "timestamp": "2026-08-09T10:00:00Z",
  "message": _interruptMessage,
};

Map<String, Object?> _blockEvent(Map<String, Object?> event) => {
  "type": "stream_event",
  "session_id": testSessionId,
  "uuid": "stream-event",
  "parent_tool_use_id": null,
  "event": event,
};

/// The frames of a reply that streamed [text] and is still going.
List<Map<String, Object?>> _startReply({required String id, required String text}) => [
  _blockEvent({
    "type": "message_start",
    "message": {"id": id, "model": "claude-opus-5"},
  }),
  _blockEvent({
    "type": "content_block_start",
    "index": 0,
    "content_block": {"type": "text", "text": ""},
  }),
  _blockEvent({
    "type": "content_block_delta",
    "index": 0,
    "delta": {"type": "text_delta", "text": text},
  }),
];

Map<String, Object?> _reply({required String id, required String text}) => {
  "type": "assistant",
  "session_id": testSessionId,
  "uuid": "reply-$id",
  "parent_tool_use_id": null,
  "message": {
    "id": id,
    "model": "claude-opus-5",
    "content": [
      {"type": "text", "text": text},
    ],
  },
};

Map<String, Object?> _interruptedResult() => {
  "type": "result",
  "subtype": "error_during_execution",
  "session_id": testSessionId,
  "uuid": "interrupted-result",
  "is_error": true,
  "terminal_reason": "other",
};

Future<Map<String, Object?>> _waitForControl(FakeClaudeProcess process, String subtype) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    for (final frame in process.written) {
      if (frame["type"] == "control_request" && _request(frame)["subtype"] == subtype) return frame;
    }
    await pump();
  }
  throw StateError("no '$subtype' control request written");
}

Future<void> _waitForUserText(FakeClaudeProcess process, String text) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (_userTexts(process).contains(text)) return;
    await pump();
  }
  throw StateError("no user turn containing '$text' written");
}

Map<String, Object?> _request(Map<String, Object?> frame) => frame.field<Map<String, Object?>>("request");

Iterable<String?> _controlSubtypes(FakeClaudeProcess process) => process.written
    .where((frame) => frame["type"] == "control_request")
    .map((frame) => _request(frame)["subtype"] as String?);

List<Map<String, Object?>> _userFrames(FakeClaudeProcess process) =>
    process.written.where((frame) => frame["type"] == "user").toList(growable: false);

Future<void> _waitForUserFrames(FakeClaudeProcess process, int count) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (_userFrames(process).length >= count) return;
    await pump();
  }
  throw StateError("expected $count user frames");
}

/// The content of the stdin frames [sent] as Claude Code joins it: every block
/// in order, with a line break added to a text that another prompt's text follows.
List<Object?> _joinedContent(List<Map<String, Object?>> sent) {
  final joined = <Object?>[];
  for (final frame in sent) {
    final blocks = frame.field<Map<String, Object?>>("message").field<List<Object?>>("content");
    if ((joined.lastOrNull, blocks.first) case ({"type": "text", "text": final String text}, {"type": "text"})) {
      joined.last = {"type": "text", "text": "$text\n"};
    }
    joined.addAll(blocks);
  }
  return joined;
}

/// A message's id and what its parts show.
String _row({required PluginMessage info, required List<PluginMessagePart> parts}) =>
    "${info.id}: ${[
      for (final part in parts) part is PluginMessagePartText ? part.text : part.type.name,
    ].join(", ")}";

List<String> _userTexts(FakeClaudeProcess process) => [
  for (final frame in process.written)
    if (frame["type"] == "user")
      for (final block in frame.field<Map<String, Object?>>("message").field<List<Object?>>("content"))
        if (block is Map && block["type"] == "text") block.field<String>("text"),
];

Map<String, Object?> _result() => {
  "type": "result",
  "subtype": "success",
  "session_id": testSessionId,
  "is_error": false,
};

Map<String, Object?> _agentTaskFrame({required String subtype, required String toolUseId}) => {
  "type": "system",
  "subtype": subtype,
  "session_id": testSessionId,
  "task_id": "abc123",
  "tool_use_id": toolUseId,
  "description": "Say hi",
  "task_type": "local_agent",
  "status": "completed",
  "summary": "done",
};

Map<String, Object?> _shellTaskStarted({required String taskId, required String toolUseId}) => {
  "type": "system",
  "subtype": "task_started",
  "session_id": testSessionId,
  "task_id": taskId,
  "tool_use_id": toolUseId,
  "description": "Keep the machine awake",
  "task_type": "local_bash",
};

Map<String, Object?> _assistantToolUse({required String id, required String name, required Object input}) => {
  "type": "assistant",
  "session_id": testSessionId,
  "message": {
    "id": "msg-$id",
    "model": "claude-opus-5",
    "content": [
      {"type": "tool_use", "id": id, "name": name, "input": input},
    ],
  },
};

/// Launches the background sub-agent `abc123` and has it finish.
void _runAgentToCompletion(FakeClaudeProcess process) {
  _launchAgent(process);
  process.emit(_agentTaskFrame(subtype: "task_notification", toolUseId: "toolu-agent"));
}

/// Launches the background sub-agent `abc123`, which keeps running.
void _launchAgent(FakeClaudeProcess process) {
  process.emit(
    _assistantToolUse(
      id: "toolu-agent",
      name: "Agent",
      input: {"description": "Say hi", "prompt": "hi", "subagent_type": "general-purpose"},
    ),
  );
  process.emit({
    "type": "user",
    "session_id": testSessionId,
    "uuid": "launch-result",
    "message": {
      "role": "user",
      "content": [
        {"type": "tool_result", "tool_use_id": "toolu-agent", "content": "Async agent launched successfully."},
      ],
    },
    "tool_use_result": {"isAsync": true, "status": "async_launched", "agentId": "abc123"},
  });
  process.emit(_agentTaskFrame(subtype: "task_started", toolUseId: "toolu-agent"));
}

void _writeTranscript({required _PluginHarness harness, required List<Map<String, Object?>> records}) {
  final transcript = File("${harness.temporary.path}/projects/project/$testSessionId.jsonl");
  transcript.parent.createSync(recursive: true);
  transcript.writeAsStringSync(records.map(jsonEncode).join("\n"));
}

Map<String, Object?> _transcriptRecord({
  String type = "user",
  required String uuid,
  required Map<String, Object?> message,
  Map<String, Object?>? origin,
}) => {
  "type": type,
  "sessionId": testSessionId,
  "cwd": "/tmp/project",
  "uuid": uuid,
  "timestamp": "2026-08-11T12:00:00Z",
  "message": message,
  "origin": ?origin,
};

/// The turn in which the CLI delivers `abc123`'s outcome, named by
/// [toolUseId], to the model.
Map<String, Object?> _notificationRecord({required String uuid, required String toolUseId}) => _transcriptRecord(
  uuid: uuid,
  origin: {"kind": "task-notification"},
  message: {
    "role": "user",
    "content":
        "<task-notification>\n<task-id>abc123</task-id>\n<tool-use-id>$toolUseId</tool-use-id>\n"
        '<status>completed</status>\n<summary>Agent "Say hi" finished</summary>\n'
        "<result>hi</result>\n</task-notification>",
  },
);

/// Resumes `abc123` through `SendMessage`; the CLI registers the run under
/// that call.
void _resumeAgent(FakeClaudeProcess process) {
  process.emit(_assistantToolUse(id: "toolu-send", name: "SendMessage", input: {"to": "abc123", "message": "more"}));
  process.emit(_agentTaskFrame(subtype: "task_started", toolUseId: "toolu-send"));
}

/// The CLI's `--replay-user-messages` echo of a stdin user frame [written],
/// stamped with its transcript [uuid].
Map<String, Object?> _replayOf(Map<String, Object?> written, {required String uuid}) => {
  ...written,
  "uuid": uuid,
  "isReplay": true,
  "timestamp": "2026-08-11T12:00:00.000Z",
};

Map<String, Object?> _reencodedImageEcho({required Map<String, Object?> written, required String uuid}) {
  final message = written.field<Map<String, Object?>>("message");
  final content = message.field<List<Object?>>("content");
  final image = expectType<Map<String, Object?>>(content[1]);
  final source = image.field<Map<String, Object?>>("source");
  return {
    ...written,
    "uuid": uuid,
    "message": {
      ...message,
      "content": [
        content.first,
        {
          ...image,
          "cache_control": {"type": "ephemeral"},
          "source": {
            ...source,
            "media_type": "image/jpeg",
            "data": "/9j/4AAQSkZJRg==",
            "cache_control": {"type": "ephemeral"},
          },
        },
      ],
    },
  };
}

final class _ThrowingDeleteTranscriptApi() extends ClaudeTranscriptApi {
  this : super(environment: const {});

  bool deleteAttempted = false;

  @override
  List<String> listTranscriptPaths() => deleteAttempted ? const [] : ["/tmp/$testSessionId.jsonl"];

  @override
  ClaudeFileStat? statFile({required String path}) => (size: 0, modified: DateTime.utc(2026));

  @override
  void deleteTranscript({required String transcriptPath}) {
    deleteAttempted = true;
    throw StateError("delete failed");
  }
}

const _worktreeContext = """
[SYSTEM CONTEXT \u2014 IMPORTANT]
A dedicated git worktree and branch have been created for this session:
- Branch: private-branch
- Worktree path: /private/worktree
- Based on: main

IMPORTANT: Do NOT create new worktrees.

---
""";

class _UnavailableMcpAuthenticationRepository() implements ClaudeMcpAuthenticationRepository {
  @override
  Future<void> forget({required ClaudeMcpAuthenticationContext context}) async {
    throw const PluginMcpAuthenticationUnavailableException(
      reason: PluginMcpAuthenticationUnavailableReason.notImplemented,
    );
  }
}

/// A project's catalog probe runs in a temporary mirror of its command and
/// skill folders, never in the project itself.
final Matcher _isProbeMirror = predicate<String>(
  (path) => path.split(Platform.pathSeparator).last.startsWith("sesori-claude-catalog-"),
  "a catalog probe mirror",
);

Future<List<String?>> _backgroundCommandsStopped(ClaudePlugin plugin) async => switch (await plugin.restartImpact()) {
  PluginRestartStops(:final backgroundCommands) => [
    for (final (:sessionId, :command) in backgroundCommands)
      if (sessionId == testSessionId) command else fail("Of another session: $sessionId"),
  ],
  PluginRestartGoesOn() => fail("Claude Code ends with the bridge"),
};
