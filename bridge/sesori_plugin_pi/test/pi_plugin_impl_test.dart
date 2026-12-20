import "dart:async";
import "dart:convert";
import "dart:io";

import "package:pi_plugin/pi_plugin.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/fake_pi_process.dart";
import "support/fake_sesori_mcp_access.dart";
import "support/pi_rpc_client_test_factory.dart";

void main() {
  group("PiPlugin", () {
    late _Harness harness;

    setUp(() => harness = _Harness(failCommandDiscovery: false));
    tearDown(() => harness.dispose());

    test("creates a lazy session and buffers creation before any backend output", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: "pi",
        model: null,
      );

      expect(harness.processes, isEmpty);
      expect(
        (await harness.plugin.getSessions(projectId: harness.project.path)).single.id,
        session.id,
      );
      expect(await harness.plugin.getSessionMessages(session.id), isEmpty);

      final events = <BridgeSseEvent>[];
      final created = Completer<void>();
      // Buffered events reach only the first listener, so wait inside it.
      final subscription = harness.plugin.events.listen((event) {
        events.add(event);
        if (event is BridgeSseSessionCreated) created.complete();
      });
      await created.future;
      await pump();
      expect(events.single, isA<BridgeSseSessionCreated>());
      await subscription.cancel();
    });

    test("session snapshot includes an active compaction for late viewers", () async {
      harness.writeSession(id: "session", parentPath: null);
      await harness.plugin.getSessions(projectId: harness.project.path);
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: "session",
        promptId: "prompt",
        parts: const [PluginPromptPart.text(text: "continue")],
        variant: null,
        agent: null,
        model: null,
      );
      final process = await harness.nextSessionProcess();
      await waitForCommand(process: process, type: "prompt");
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      process.emit(frame: {"type": "compaction_start", "reason": "threshold"});
      await pump();

      final messages = await harness.plugin.getSessionMessages("session");

      expect(messages, hasLength(1));
      final live = events.whereType<BridgeSseMessageUpdated>().single.info;
      expect(messages.single.info.id, live.id);
      expect(messages.single.info.time, allOf(isNotNull, live.time));
      expect(
        messages.single.parts.single,
        isA<PluginMessagePartCompaction>().having(
          (part) => part.compactionState,
          "compactionState",
          const PluginCompactionState.running(summary: null),
        ),
      );
    });

    test("a logged-out turn reaches the bridge as authentication required", () async {
      harness.writeSession(id: "session", parentPath: null);
      await harness.plugin.getSessions(projectId: harness.project.path);
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: "session",
        promptId: "prompt",
        parts: const [PluginPromptPart.text(text: "continue")],
        variant: null,
        agent: null,
        model: null,
      );
      final process = await harness.nextSessionProcess();
      final prompt = await waitForCommand(process: process, type: "prompt");
      final failure = Completer<Object>();
      final subscription = harness.plugin.events.listen((_) {}, onError: failure.complete);
      addTearDown(subscription.cancel);
      process.emitFailure(
        id: prompt.requestId,
        command: "prompt",
        error: "No API key found for the selected model.\n\nUse /login to log into a provider via OAuth or API key.",
      );

      expect(await failure.future, isA<PluginAuthenticationRequiredException>());
    });

    test("buffers created before busy when the first turn starts", () async {
      await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "hello")],
        userVisibleText: "hello",
        variant: const PluginSessionVariant(id: "high"),
        agent: "pi",
        model: (providerID: "provider", modelID: "model"),
      );

      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      await pump();
      expect(events.first, isA<BridgeSseSessionCreated>());
      expect(events[1], isA<BridgeSseSessionStatus>());
      expect(events.whereType<BridgeSseQueuedPromptsUpdated>(), isEmpty);
      expect(harness.plugin.getActiveSessionsSummary().single.activeSessions.single.mainAgentRunning, isTrue);
      await subscription.cancel();
    });

    test("exposes one coherent project catalog and validates selections and commands", () async {
      expect((await harness.plugin.getAgents(projectId: harness.project.path)).single.name, "pi");
      expect((await harness.plugin.getProviders(projectId: harness.project.path)).providers.single.id, "provider");
      expect((await harness.plugin.getCommands(projectId: harness.project.path)).map((command) => command.name), [
        "review",
        PiCatalogService.compactionCommandName,
      ]);
      final options = await harness.plugin.getSessionOptions(
        projectId: harness.project.path,
        discoveryMode: PluginSessionOptionsDiscoveryMode.reuse,
      );
      expect(options, isA<PluginSessionOptionsDiscoveryObserved>());

      await expectLater(
        harness.plugin.createSession(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          directory: harness.project.path,
          parentSessionId: null,
          parts: const [],
          userVisibleText: null,
          variant: null,
          agent: "other",
          model: null,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "status", 400)),
      );
      expect(harness.processes.map((entry) => entry.spec.launch), everyElement(isA<PiNoSession>()));
    });

    for (final (reasoning, accepted, rejected) in [(false, "off", "high"), (true, "high", "off")]) {
      test("restored thinking level respects reasoning=$reasoning model capabilities", () async {
        harness.catalogModelReasoning = reasoning;
        harness.writeSession(id: "session", parentPath: null);
        await harness.plugin.getSessions(projectId: harness.project.path);

        await harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          sessionId: "session",
          promptId: "continuation",
          parts: const [PluginPromptPart.text(text: "Continue.")],
          variant: PluginSessionVariant(id: accepted),
          fastMode: false,
          agent: "pi",
          model: (providerID: "provider", modelID: "model"),
        );
        final process = await harness.nextSessionProcess();
        expect((await waitForCommand(process: process, type: "prompt"))["message"], "Continue.");
        await expectLater(
          harness.plugin.sendPrompt(
            accountId: null,
            origin: PluginPromptOrigin.user,
            sessionId: "session",
            promptId: "invalid-variant",
            parts: const [PluginPromptPart.text(text: "Continue.")],
            variant: PluginSessionVariant(id: rejected),
            fastMode: false,
            agent: "pi",
            model: (providerID: "provider", modelID: "model"),
          ),
          throwsA(isA<PluginStaleOptionsException>()),
        );
      });
    }

    test("command discovery failure still accepts a non-reasoning model's restored off level", () async {
      final partial = _Harness(failCommandDiscovery: true)..catalogModelReasoning = false;
      addTearDown(partial.dispose);
      partial.writeSession(id: "session", parentPath: null);
      await partial.plugin.getSessions(projectId: partial.project.path);

      final discovery = await partial.plugin.getSessionOptions(
        projectId: partial.project.path,
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      final options = (discovery as PluginSessionOptionsDiscoveryObserved).options;
      expect(options.completeness, PluginSessionOptionsCompleteness.partial);
      expect(options.providers.providers.single.models.single.variants, isEmpty);

      await partial.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        sessionId: "session",
        promptId: "continuation",
        parts: const [PluginPromptPart.text(text: "Continue.")],
        variant: const PluginSessionVariant(id: "off"),
        fastMode: false,
        agent: "pi",
        model: (providerID: "provider", modelID: "model"),
      );
      final process = await partial.nextSessionProcess();
      expect((await waitForCommand(process: process, type: "prompt"))["message"], "Continue.");
    });

    test("catalog refresh replaces the model's implicit off capability with its options", () async {
      harness.catalogModelReasoning = false;
      harness.writeSession(id: "session", parentPath: null);
      await harness.plugin.getSessions(projectId: harness.project.path);
      await harness.plugin.getSessionOptions(
        projectId: harness.project.path,
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );

      // Reuse retains the known capability until the model catalog is refreshed.
      harness.catalogModelReasoning = true;
      harness.failThinkingDiscovery = true;
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        sessionId: "session",
        promptId: "cached-capability",
        parts: const [PluginPromptPart.text(text: "Continue.")],
        variant: const PluginSessionVariant(id: "off"),
        fastMode: false,
        agent: "pi",
        model: (providerID: "provider", modelID: "model"),
      );
      final process = await harness.nextSessionProcess();
      expect((await waitForCommand(process: process, type: "prompt"))["message"], "Continue.");

      await harness.plugin.getSessionOptions(
        projectId: harness.project.path,
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await expectLater(
        harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          sessionId: "session",
          promptId: "refreshed-capability",
          parts: const [PluginPromptPart.text(text: "Continue.")],
          variant: const PluginSessionVariant(id: "off"),
          fastMode: false,
          agent: "pi",
          model: (providerID: "provider", modelID: "model"),
        ),
        throwsA(isA<PluginStaleOptionsException>()),
      );
    });

    test("partial thinking discovery cannot establish an implicit off level", () async {
      harness.failThinkingDiscovery = true;
      harness.writeSession(id: "session", parentPath: null);
      await harness.plugin.getSessions(projectId: harness.project.path);

      await expectLater(
        harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          sessionId: "session",
          promptId: "continuation",
          parts: const [PluginPromptPart.text(text: "Continue.")],
          variant: const PluginSessionVariant(id: "off"),
          fastMode: false,
          agent: "pi",
          model: (providerID: "provider", modelID: "model"),
        ),
        throwsA(isA<PluginStaleOptionsException>()),
      );
      expect(harness.processes.map((entry) => entry.spec.launch), everyElement(isA<PiNoSession>()));
    });

    test("missing catalog models return scoped privacy-safe authentication guidance", () async {
      final missingModels = _Harness(
        failCommandDiscovery: false,
        catalogModelsAvailable: false,
      );
      addTearDown(missingModels.dispose);
      final events = <BridgeSseEvent>[];
      final subscription = missingModels.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      final result = await missingModels.plugin.getSessionOptions(
        projectId: missingModels.project.path,
        discoveryMode: PluginSessionOptionsDiscoveryMode.refresh,
      );
      await pump();

      expect(
        result,
        isA<PluginSessionOptionsDiscoveryAuthenticationRequired>()
            .having((value) => value.actionHint, "action hint", contains("/login"))
            .having((value) => value.actionHint, "privacy-safe action hint", isNot(contains("/private"))),
      );
      expect(events, isEmpty);
    });

    test("reports a command missing from the current catalog as stale options", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );

      await expectLater(
        harness.plugin.sendCommand(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          sessionId: session.id,
          promptId: "prompt-unsupported",
          command: "removed-command",
          arguments: "src",
          userVisibleArguments: "src",
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(
          isA<PluginStaleOptionsException>()
              .having((error) => error.statusCode, "status", 409)
              .having((error) => error.message, "message", "Pi no longer offers this command."),
        ),
      );
      expect(harness.processes.map((entry) => entry.spec.launch), everyElement(isA<PiNoSession>()));
    });

    test("failed command discovery does not claim that a command was removed", () async {
      final partial = _Harness(failCommandDiscovery: true);
      addTearDown(partial.dispose);
      final session = await partial.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: partial.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );

      await expectLater(
        partial.plugin.sendCommand(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          sessionId: session.id,
          promptId: "prompt-review",
          command: "review",
          arguments: "src",
          userVisibleArguments: "src",
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(
          isA<PluginOperationException>()
              .having((error) => error is PluginStaleOptionsException, "stale options", isFalse)
              .having((error) => error.statusCode, "status", 503),
        ),
      );
      expect(partial.processes.map((entry) => entry.spec.launch), everyElement(isA<PiNoSession>()));
    });

    test("starts an empty session through command acceptance and rejects missing paths", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );

      final accepted = harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: session.id,
        promptId: "prompt-1",
        command: "review",
        arguments: "src",
        userVisibleArguments: "src",
        variant: null,
        agent: "pi",
        model: null,
      );
      final process = await harness.nextSessionProcess();
      final prompt = await waitForCommand(process: process, type: "prompt");
      process.emitResponse(id: prompt.requestId, command: "prompt");
      final state = await waitForCommand(process: process, type: "get_state");
      process.emitResponse(
        id: state.requestId,
        command: "get_state",
        data: const {"isStreaming": false, "pendingMessageCount": 0},
      );
      final confirmedState = await waitForNthCommand(process: process, type: "get_state", count: 2);
      process.emitResponse(
        id: confirmedState.requestId,
        command: "get_state",
        data: const {"isStreaming": false, "pendingMessageCount": 0},
      );
      await accepted;

      await expectLater(
        harness.plugin.sendPrompt(
          accountId: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          sessionId: "missing",
          promptId: "prompt-2",
          parts: const [PluginPromptPart.text(text: "no")],
          variant: null,
          agent: null,
          model: null,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "not found", isTrue)),
      );
      expect(
        harness.processes.where((entry) => entry.spec.launch is! PiNoSession),
        hasLength(1),
      );
    });

    test("exposes and dispatches native manual compaction", () async {
      final commands = await harness.plugin.getCommands(projectId: harness.project.path);
      final compaction = commands.singleWhere(
        (command) => command.name == PiCatalogService.compactionCommandName,
      );
      expect(compaction.description, isNotNull);
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      final accepted = harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: session.id,
        promptId: "prompt-compact",
        command: PiCatalogService.compactionCommandName,
        arguments: "secret-instructions",
        userVisibleArguments: "architecture decisions",
        variant: null,
        agent: "pi",
        model: null,
      );
      var completed = false;
      unawaited(accepted.then((_) => completed = true));
      final process = await harness.nextSessionProcess();
      final request = await waitForCommand(process: process, type: "compact");
      expect(request["customInstructions"], "secret-instructions");
      expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
      expect(completed, isFalse);

      process.emit(frame: {"type": "compaction_start", "reason": "manual"});
      await accepted;
      expect(completed, isTrue);

      final idle = harness.plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);
      process.emit(frame: {"type": "compaction_end", "reason": "manual", "aborted": false, "willRetry": false});
      process.emitResponse(id: request.requestId, command: "compact", data: const {});
      await idle;

      expect(events.whereType<BridgeSseSessionCompacted>(), hasLength(1));
      expect((events.whereType<BridgeSseMessageUpdated>().first.info as PluginMessageUser).promptId, "prompt-compact");
      final visibleText = events
          .whereType<BridgeSseMessagePartUpdated>()
          .where((event) => event.part.type == PluginMessagePartType.text)
          .map((event) => event.part.text);
      expect(visibleText, contains("/compact architecture decisions"));
      expect(visibleText, everyElement(isNot(contains("secret-instructions"))));
    });

    test("compactSession runs RPC compact on a quiet session and refuses while it works", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );

      final accepted = harness.plugin.compactSession(
        accountId: null,
        sessionId: session.id,
        promptId: "prompt-compact",
      );
      final process = await harness.nextSessionProcess();
      final request = await waitForCommand(process: process, type: "compact");
      expect(request["customInstructions"], isNull);
      process.emit(frame: {"type": "compaction_start", "reason": "manual"});
      expect(await accepted, PluginCompactionResult.accepted);

      expect(
        await harness.plugin.compactSession(accountId: null, sessionId: session.id, promptId: "prompt-again"),
        PluginCompactionResult.sessionBusy,
      );
      expect(process.written.where((frame) => frame["type"] == "compact"), hasLength(1));

      final idle = harness.plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);
      process.emit(frame: {"type": "compaction_end", "reason": "manual", "aborted": false, "willRetry": false});
      process.emitResponse(id: request.requestId, command: "compact", data: const {});
      await idle;
    });

    test("native compaction settles before the session goes idle", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      final accepted = harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: session.id,
        promptId: "prompt-compact",
        command: PiCatalogService.compactionCommandName,
        arguments: "",
        userVisibleArguments: null,
        variant: null,
        agent: "pi",
        model: null,
      );
      final process = await harness.nextSessionProcess();
      final request = await waitForCommand(process: process, type: "compact");
      process.emit(frame: {"type": "compaction_start", "reason": "manual"});
      await accepted;

      final idle = harness.plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);
      // Pi writes compaction_end just before its reply, so both usually arrive
      // in one stdout read.
      _emitTogether(
        process: process,
        frames: [
          {
            "type": "compaction_end",
            "reason": "manual",
            "result": {"summary": "Summary", "tokensBefore": 1000},
            "aborted": false,
            "willRetry": false,
          },
          {"id": request["id"], "type": "response", "command": "compact", "success": true, "data": const {}},
        ],
      );
      await idle;

      final idleIndex = events.indexWhere((event) => event is BridgeSseSessionIdle);
      final settledIndex = events.indexWhere(
        (event) => switch (event) {
          BridgeSseMessagePartUpdated(
            part: PluginMessagePartCompaction(compactionState: PluginCompactionStateCompleted()),
          ) =>
            true,
          _ => false,
        },
      );
      expect(settledIndex, isNot(-1));
      expect(settledIndex, lessThan(idleIndex));
      expect(events.indexWhere((event) => event is BridgeSseSessionCompacted), lessThan(idleIndex));
    });

    test("a rejected native compaction reports only its failure note", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      final accepted = harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: session.id,
        promptId: "prompt-failed-compact",
        command: PiCatalogService.compactionCommandName,
        arguments: "",
        userVisibleArguments: null,
        variant: null,
        agent: "pi",
        model: null,
      );
      final process = await harness.nextSessionProcess();
      final request = await waitForCommand(process: process, type: "compact");
      final idle = harness.plugin.events.firstWhere((event) => event is BridgeSseSessionIdle);
      // Pi rejects a too-small session at once, in this order and one write.
      _emitTogether(
        process: process,
        frames: [
          {"type": "compaction_start", "reason": "manual"},
          {
            "type": "compaction_end",
            "reason": "manual",
            "aborted": false,
            "willRetry": false,
            "errorMessage": "Compaction failed: Nothing to compact (session too small)",
          },
          {
            "id": request["id"],
            "type": "response",
            "command": "compact",
            "success": false,
            "error": "Nothing to compact (session too small)",
          },
        ],
      );

      await accepted;
      await idle;

      final compactionParts = [
        for (final event in events.whereType<BridgeSseMessagePartUpdated>())
          if (event.part case final PluginMessagePartCompaction part) part,
      ];
      expect(compactionParts.map((part) => part.compactionState), [
        const PluginCompactionState.running(summary: null),
        const PluginCompactionState.failed(reason: PluginCompactionFailureReason.nothingToCompact),
      ]);
      expect(events.whereType<BridgeSseMessageRemoved>().single.messageID, compactionParts.first.messageID);
      expect(events.whereType<BridgeSseSessionError>(), isEmpty);
      expect(harness.plugin.getActiveSessionsSummary(), isEmpty);
    });

    test("an upstream compact command remains an ordinary slash command", () async {
      final custom = _Harness(failCommandDiscovery: false, catalogCommand: PiCatalogService.compactionCommandName);
      addTearDown(custom.dispose);
      final commands = await custom.plugin.getCommands(projectId: custom.project.path);
      expect(commands, hasLength(1));
      expect(commands.single.description, isNull);
      final session = await custom.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: custom.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );

      final accepted = custom.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: session.id,
        promptId: "prompt-custom-compact",
        command: PiCatalogService.compactionCommandName,
        arguments: "custom",
        userVisibleArguments: "custom",
        variant: null,
        agent: "pi",
        model: null,
      );
      final process = await custom.nextSessionProcess();
      final prompt = await waitForCommand(process: process, type: "prompt");
      expect(prompt["message"], "/compact custom");
      expect(process.written.where((frame) => frame["type"] == "compact"), isEmpty);
      process.emitResponse(id: prompt.requestId, command: "prompt");
      final state = await waitForCommand(process: process, type: "get_state");
      process.emitResponse(
        id: state.requestId,
        command: "get_state",
        data: const {"isStreaming": false, "pendingMessageCount": 0},
      );
      final confirmedState = await waitForNthCommand(process: process, type: "get_state", count: 2);
      process.emitResponse(
        id: confirmedState.requestId,
        command: "get_state",
        data: const {"isStreaming": false, "pendingMessageCount": 0},
      );
      await accepted;
    });

    test("wrapped command failures retain the backend stack", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
      );
      final command = harness.plugin.sendCommand(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: session.id,
        promptId: "prompt-3",
        command: "review",
        arguments: "src",
        userVisibleArguments: "src",
        variant: null,
        agent: "pi",
        model: null,
      );
      final process = await harness.nextSessionProcess();
      final prompt = await waitForCommand(process: process, type: "prompt");
      process.emitFailure(id: prompt.requestId, command: "prompt", error: "failed");

      try {
        await command;
        fail("command should fail");
      } on PluginOperationException catch (error, stackTrace) {
        expect(error.cause, isA<PiRpcCommandFailureException>());
        expect(stackTrace.toString(), contains("pi_rpc_client.dart"));
      }
    });

    test("maps questions and toasts while permissions remain unsupported", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "hello")],
        userVisibleText: "hello",
        variant: null,
        agent: "pi",
        model: null,
      );
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      final process = await harness.nextSessionProcess();
      await waitForCommand(process: process, type: "prompt");
      final projectUpdatesBeforeQuestion = events.whereType<BridgeSseProjectUpdated>().length;
      final asked = harness.plugin.events.firstWhere((event) => event is BridgeSseQuestionAsked);
      final toastShown = harness.plugin.events.firstWhere((event) => event is BridgeSseTuiToastShow);
      process.emit(
        frame: {
          "type": "extension_ui_request",
          "id": "input",
          "method": "input",
          "title": "Value",
        },
      );
      process.emit(
        frame: {
          "type": "extension_ui_request",
          "id": "notify",
          "method": "notify",
          "message": "done",
          "notifyType": "warning",
        },
      );
      await (asked, toastShown).wait;
      // Let the project update emitted with the question reach `events`.
      await pump();

      expect(events.whereType<BridgeSseQuestionAsked>().single.sessionID, session.id);
      final toast = events.whereType<BridgeSseTuiToastShow>().single;
      expect(toast.sessionID, session.id);
      expect(toast.variant, "warning");
      expect(events.whereType<BridgeSseProjectUpdated>(), hasLength(projectUpdatesBeforeQuestion + 1));
      expect(await harness.plugin.getPendingPermissions(sessionId: session.id), isEmpty);
      await expectLater(
        harness.plugin.replyToPermission(
          requestId: "missing",
          sessionId: session.id,
          reply: PluginPermissionReply.once,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "not found", isTrue)),
      );
      await subscription.cancel();
    });

    test("archiving a session cancels its pending dialog and invalidates the summary", () async {
      final session = await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "archive")],
        userVisibleText: "archive",
        variant: null,
        agent: null,
        model: null,
      );
      final process = await harness.nextSessionProcess();
      await waitForCommand(process: process, type: "prompt");
      final asked = harness.plugin.events.firstWhere((event) => event is BridgeSseQuestionAsked);
      process.emit(
        frame: {
          "type": "extension_ui_request",
          "id": "archive-input",
          "method": "input",
        },
      );
      await asked;
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);

      await harness.plugin.archiveSession(sessionId: session.id);
      await pump();

      expect(await harness.plugin.getPendingQuestions(sessionId: session.id), isEmpty);
      expect(events.whereType<BridgeSseQuestionRejected>().single.sessionID, session.id);
      expect(events.whereType<BridgeSseProjectUpdated>(), isNotEmpty);
      expect(
        harness.plugin.getActiveSessionsSummary().expand((summary) => summary.activeSessions),
        everyElement(isA<PluginActiveSession>().having((active) => active.awaitingInput, "awaitingInput", isFalse)),
      );
      expect(
        process.written.where((frame) => frame["type"] == "extension_ui_response").single,
        containsPair("cancelled", true),
      );
    });

    test("deleting a root fences descendant dialogs but removes only the root file", () async {
      harness.writeSession(id: "root", parentPath: null);
      final rootPath = harness.sessionPath("root");
      harness.writeSession(id: "child", parentPath: rootPath);
      await harness.plugin.listAllSessions(knownDirectories: {harness.project.path});
      await harness.plugin.sendPrompt(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        sessionId: "child",
        promptId: "prompt-4",
        parts: const [PluginPromptPart.text(text: "child work")],
        variant: null,
        agent: null,
        model: null,
      );
      final childProcess = await harness.nextSessionProcess();
      await waitForCommand(process: childProcess, type: "prompt");
      childProcess.emit(
        frame: {
          "type": "extension_ui_request",
          "id": "input",
          "method": "input",
        },
      );
      await pump();

      await harness.plugin.deleteSession("root");

      expect(File(rootPath).existsSync(), isFalse);
      expect(File(harness.sessionPath("child")).existsSync(), isTrue);
      expect(await harness.plugin.getPendingQuestions(sessionId: "root"), isEmpty);
      expect(await harness.plugin.getPendingQuestions(sessionId: "child"), isEmpty);
    });

    test("failed physical deletion does not emit a session-deleted event", () async {
      if (Platform.isWindows) return;
      harness.writeSession(id: "root", parentPath: null);
      final events = <BridgeSseEvent>[];
      final subscription = harness.plugin.events.listen(events.add);
      addTearDown(subscription.cancel);
      Process.runSync("chmod", ["500", harness.sessions.path]);
      try {
        await expectLater(
          harness.plugin.deleteSession("root"),
          throwsA(isA<PluginOperationException>()),
        );
      } finally {
        Process.runSync("chmod", ["700", harness.sessions.path]);
      }

      expect(events.whereType<BridgeSseSessionDeleted>(), isEmpty);
      expect(File(harness.sessionPath("root")).existsSync(), isTrue);
    });

    test("persisted cleanup resolves via scan and is idempotent", () async {
      harness.writeSession(id: "persisted", parentPath: null);

      await harness.plugin.deletePersistedSession(backendSessionId: "persisted");
      await harness.plugin.deletePersistedSession(backendSessionId: "persisted");

      expect(File(harness.sessionPath("persisted")).existsSync(), isFalse);
    });

    test("disposal rejects dialogs before closing events", () async {
      await harness.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: harness.project.path,
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "dispose")],
        userVisibleText: "dispose",
        variant: null,
        agent: null,
        model: null,
      );
      final events = <BridgeSseEvent>[];
      var closed = false;
      harness.plugin.events.listen(events.add, onDone: () => closed = true);
      final process = await harness.nextSessionProcess();
      await waitForCommand(process: process, type: "prompt");
      final asked = harness.plugin.events.firstWhere((event) => event is BridgeSseQuestionAsked);
      process.emit(
        frame: {
          "type": "extension_ui_request",
          "id": "dispose-input",
          "method": "input",
        },
      );
      await asked;

      await harness.plugin.dispose();
      await harness.plugin.dispose();

      expect(events.whereType<BridgeSseQuestionRejected>(), hasLength(1));
      expect(closed, isTrue);
    });

    test("shutdown bounds stalled process teardown by its caller budget", () async {
      final bounded = _Harness(failCommandDiscovery: false, stdinCloseCompletes: false);
      addTearDown(bounded.dispose);
      await bounded.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: bounded.project.path,
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "bounded")],
        userVisibleText: "bounded",
        variant: null,
        agent: null,
        model: null,
      );
      final process = await bounded.nextSessionProcess();
      final stopwatch = Stopwatch()..start();

      await bounded.plugin.shutdown(shutdownBudget: const Duration(milliseconds: 30));

      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
      expect(process.killed, isTrue);
    });

    test("API disposal cannot lock in a longer lifecycle shutdown budget", () async {
      final bounded = _Harness(failCommandDiscovery: false, stdinCloseCompletes: false);
      addTearDown(bounded.dispose);
      await bounded.plugin.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        directory: bounded.project.path,
        parentSessionId: null,
        parts: const [PluginPromptPart.text(text: "bounded")],
        userVisibleText: "bounded",
        variant: null,
        agent: null,
        model: null,
      );
      final process = await bounded.nextSessionProcess();
      final stopwatch = Stopwatch()..start();

      await bounded.plugin.dispose();
      await bounded.plugin.shutdown(shutdownBudget: const Duration(milliseconds: 30));

      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
      expect(process.killed, isTrue);
    });
  });

  group("PiPlugin without access to a project folder", () {
    late Directory root;
    late String project;
    late String projectSessions;

    setUp(() {
      root = Directory(Directory.systemTemp.createTempSync("pi-plugin-access-").resolveSymbolicLinksSync());
      project = "${root.path}/Documents/thesis";
      projectSessions = "$project/project-sessions";
      Directory("$project/.pi").createSync(recursive: true);
      File("$project/.pi/settings.json").writeAsStringSync(jsonEncode({"sessionDir": "project-sessions"}));
      Directory(projectSessions).createSync(recursive: true);
      File("$projectSessions/in-project.jsonl").writeAsStringSync(
        "${jsonEncode({"type": "session", "version": 3, "id": "in-project", "timestamp": "2026-08-01T00:00:00Z", "cwd": project})}\n",
      );
    });
    tearDown(() => root.deleteSync(recursive: true));

    PiPlugin pluginWith({required PathAccessGuard pathAccess}) => PiPlugin(
      binaryPath: "pi",
      storageEnvironment: const {},
      processEnvironment: const {},
      processFactory: ({required spec}) async => FakePiProcess(),
      sesoriMcp: FakeSesoriMcpAccess(enabled: false),
      clock: const _Clock(),
      launchDirectory: root.path,
      startupExitTimeout: const Duration(milliseconds: 100),
      historyRpcTimeout: const Duration(seconds: 2),
      catalogTimeout: const Duration(seconds: 2),
      resolveIdleTimeout: () => const Duration(minutes: 5),
      idleTimeoutChanges: const Stream<Duration?>.empty(),
      editorTimeout: const Duration(minutes: 1),
      pathAccess: pathAccess,
    );

    test("listing never reads the project's .pi/settings.json", () async {
      final plugin = pluginWith(pathAccess: _RefusingUnder(folder: "${root.path}/Documents"));
      addTearDown(plugin.dispose);

      final sessions = await plugin.listAllSessions(knownDirectories: {project});

      expect(sessions, isEmpty);
    });

    test("listing finds sessions in the project's own session folder when it may read it", () async {
      final plugin = pluginWith(pathAccess: const AllPathsReadable());
      addTearDown(plugin.dispose);

      final sessions = await plugin.listAllSessions(knownDirectories: {project});

      expect(sessions.map((session) => session.id), ["in-project"]);
    });

    test("a guard that fails refuses that path, and the listing still finishes", () async {
      final plugin = pluginWith(pathAccess: const _Failing());
      addTearDown(plugin.dispose);

      final sessions = await plugin.listAllSessions(knownDirectories: {project}).timeout(const Duration(seconds: 5));

      expect(sessions, isEmpty);
    });

    test("a session the user opens is found in its own folder, while background listings stay out", () async {
      final catalog = PiSessionCatalogRepository(
        storageApi: PiSessionStorageApi(environment: const {}),
        pathAccess: _RefusingUnder(folder: "${root.path}/Documents"),
      );
      catalog.primeSessionDirectory(sessionId: "in-project", directory: project);

      final found = await catalog.findSessionById(sessionId: "in-project");
      final resolved = await catalog.resolveSession(sessionId: "in-project", knownDirectories: {project});

      expect(found?.time, isNotNull, reason: "the persisted session, not the primed placeholder");
      expect(resolved?.path, "$projectSessions/in-project.jsonl");
      // A listing the bridge runs on its own still reads nothing there.
      final background = PiSessionCatalogRepository(
        storageApi: PiSessionStorageApi(environment: const {}),
        pathAccess: _RefusingUnder(folder: "${root.path}/Documents"),
      );
      expect(await background.listAllSessions(knownDirectories: {project}), isEmpty);
    });

    test("a session opened in the project earlier does not lead a later listing into it", () async {
      final plugin = pluginWith(pathAccess: _RefusingUnder(folder: "${root.path}/Documents"));
      addTearDown(plugin.dispose);
      plugin.primeSessionDirectory(sessionId: "primed-id", directory: project);

      final sessions = await plugin.listAllSessions(knownDirectories: const {});

      expect(sessions.map((session) => session.id), isNot(contains("in-project")));
    });

    group("from a readable project", () {
      late String linkedSettings;
      late String foreignSessionDir;
      late String externalParent;

      String session({required String folder, required String id, required String cwd, String? parentSession}) {
        Directory(folder).createSync(recursive: true);
        final path = "$folder/$id.jsonl";
        File(path).writeAsStringSync(
          "${jsonEncode({"type": "session", "version": 3, "id": id, "timestamp": "2026-08-01T00:00:00Z", "cwd": cwd, "parentSession": parentSession})}\n",
        );
        return path;
      }

      void settings({required String project, required String sessionDir}) {
        Directory("$project/.pi").createSync(recursive: true);
        File("$project/.pi/settings.json").writeAsStringSync(jsonEncode({"sessionDir": sessionDir}));
      }

      setUp(() {
        // Its settings file links to one in Documents, which names a readable session folder.
        linkedSettings = "${root.path}/linked";
        File("${root.path}/Documents/settings.json").writeAsStringSync(
          jsonEncode({"sessionDir": "${root.path}/linked-sessions"}),
        );
        Directory("$linkedSettings/.pi").createSync(recursive: true);
        Link("$linkedSettings/.pi/settings.json").createSync("${root.path}/Documents/settings.json");
        session(folder: "${root.path}/linked-sessions", id: "via-link", cwd: linkedSettings);
        // Its settings name a session folder in Documents.
        foreignSessionDir = "${root.path}/foreign";
        settings(project: foreignSessionDir, sessionDir: projectSessions);
        // A session of it names a parent session file in Documents.
        externalParent = "${root.path}/child";
        settings(project: externalParent, sessionDir: "${root.path}/child-sessions");
        session(
          folder: "${root.path}/child-sessions",
          id: "child",
          cwd: externalParent,
          parentSession: "$projectSessions/in-project.jsonl",
        );
        // A link in its readable session folder points at a session file in Documents.
        Link("${root.path}/child-sessions/alias.jsonl").createSync("$projectSessions/in-project.jsonl");
      });

      test("listing reads no settings file, session folder or parent session in Documents", () async {
        final plugin = pluginWith(pathAccess: _RefusingUnder(folder: "${root.path}/Documents"));
        addTearDown(plugin.dispose);

        final sessions = await plugin.listAllSessions(
          knownDirectories: {linkedSettings, foreignSessionDir, externalParent},
        );

        expect(sessions.map((session) => (session.id, session.parentID)), [("child", null)]);
      });

      test("listing follows all three when it may read them", () async {
        final plugin = pluginWith(pathAccess: const AllPathsReadable());
        addTearDown(plugin.dispose);

        final sessions = await plugin.listAllSessions(
          knownDirectories: {linkedSettings, foreignSessionDir, externalParent},
        );

        expect(
          sessions.map((session) => (session.id, session.parentID)),
          unorderedEquals([("via-link", null), ("in-project", null), ("child", "in-project")]),
        );
      });
    });
  });
}

final class _Harness({
  required bool failCommandDiscovery,
  bool stdinCloseCompletes = true,
  bool catalogModelsAvailable = true,
  String catalogCommand = "review",
}) {
  this {
    root = Directory.systemTemp.createTempSync("pi-plugin-");
    project = Directory("${root.path}/project")..createSync();
    sessions = Directory("${root.path}/sessions")..createSync();
    final environment = {"PI_CODING_AGENT_SESSION_DIR": sessions.path};
    plugin = PiPlugin(
      binaryPath: "pi",
      storageEnvironment: environment,
      processEnvironment: const {},
      processFactory: ({required spec}) async {
        final process = FakePiProcess(stdinCloseCompletes: stdinCloseCompletes);
        processes.add((spec: spec, process: process));
        if (spec.launch is! PiNoSession) _sessionProcessStarted.add(process);
        unawaited(
          _answerProcess(
            process: process,
            spec: spec,
            catalogModelsAvailable: catalogModelsAvailable,
            catalogModelReasoning: catalogModelReasoning,
            failThinkingDiscovery: failThinkingDiscovery,
            catalogCommand: catalogCommand,
            failCommandDiscovery: failCommandDiscovery,
          ),
        );
        return process;
      },
      sesoriMcp: FakeSesoriMcpAccess(enabled: false),
      clock: const _Clock(),
      launchDirectory: project.path,
      startupExitTimeout: const Duration(milliseconds: 100),
      historyRpcTimeout: const Duration(seconds: 2),
      catalogTimeout: const Duration(seconds: 2),
      resolveIdleTimeout: () => const Duration(minutes: 5),
      idleTimeoutChanges: const Stream<Duration?>.empty(),
      editorTimeout: const Duration(minutes: 1),
      pathAccess: const AllPathsReadable(),
    );
  }

  late final Directory root;
  late final Directory project;
  late final Directory sessions;
  late final PiPlugin plugin;
  final List<({PiLaunchSpec spec, FakePiProcess process})> processes = [];
  final StreamController<FakePiProcess> _sessionProcessStarted = StreamController.broadcast();
  bool catalogModelReasoning = true;
  bool failThinkingDiscovery = false;

  Future<FakePiProcess> nextSessionProcess() async {
    final sessions = processes.where((entry) => entry.spec.launch is! PiNoSession);
    if (sessions.isNotEmpty) return sessions.last.process;
    return await _sessionProcessStarted.stream.first;
  }

  String sessionPath(String id) => "${sessions.path}/$id.jsonl";

  void writeSession({required String id, required String? parentPath}) {
    File(sessionPath(id)).writeAsStringSync(
      "${jsonEncode({
        "type": "session",
        "version": 3,
        "id": id,
        "timestamp": "2026-08-15T12:00:00Z",
        "cwd": project.path,
        "parentSession": parentPath,
      })}\n",
    );
  }

  Future<void> dispose() async {
    await plugin.dispose();
    await _sessionProcessStarted.close();
    for (final entry in processes) {
      await entry.process.close();
    }
    if (root.existsSync()) root.deleteSync(recursive: true);
  }
}

/// Writes [frames] as one stdout chunk, as a single pipe read delivers them.
void _emitTogether({required FakePiProcess process, required List<Map<String, Object?>> frames}) =>
    process.emitRaw(bytes: utf8.encode(frames.map((frame) => "${jsonEncode(frame)}\n").join()));

Future<void> _answerProcess({
  required FakePiProcess process,
  required PiLaunchSpec spec,
  required bool catalogModelsAvailable,
  required bool catalogModelReasoning,
  required bool failThinkingDiscovery,
  required String catalogCommand,
  required bool failCommandDiscovery,
}) async {
  final answered = <String>{};
  while (!process.killed && !process.stdinClosed) {
    for (final command in process.written.toList()) {
      final id = command["id"] as String?;
      if (id == null || !answered.add(id)) continue;
      final type = command["type"];
      if (type is! String) fail("expected a string command type, got $type");
      switch (type) {
        case "get_entries":
          process.emitResponse(
            id: id,
            command: type,
            data: const {"entries": <Object?>[], "leafId": null},
          );
        case "get_state":
          final selectedModel = spec.model;
          process.emitResponse(
            id: id,
            command: type,
            data: {
              "model": {
                "provider": selectedModel?.providerID ?? "provider",
                "id": selectedModel?.modelID ?? "model",
                "name": "Model",
                "reasoning": catalogModelReasoning,
              },
              "thinkingLevel": spec.thinkingLevel ?? "high",
              "isStreaming": false,
              "pendingMessageCount": 0,
            },
          );
        case "get_available_models":
          if (!catalogModelsAvailable) {
            process.emitStderrRaw(
              bytes: utf8.encode("${PiRpcClient.noModelsDiagnosticPrefix} /private/provider/path\n"),
            );
          }
          process.emitResponse(
            id: id,
            command: type,
            data: {
              "models": catalogModelsAvailable
                  ? [
                      {"provider": "provider", "id": "model", "name": "Model", "reasoning": catalogModelReasoning},
                    ]
                  : const <Object?>[],
            },
          );
        case "set_model":
        case "set_thinking_level":
          process.emitResponse(id: id, command: type);
        case "get_available_thinking_levels" when failThinkingDiscovery:
          process.emitFailure(id: id, command: type, error: "thinking discovery temporarily unavailable");
        case "get_available_thinking_levels":
          process.emitResponse(
            id: id,
            command: type,
            data: const {
              "levels": ["high"],
            },
          );
        case "get_commands" when failCommandDiscovery:
          process.emitFailure(id: id, command: type, error: "command discovery temporarily unavailable");
        case "get_commands":
          process.emitResponse(
            id: id,
            command: type,
            data: {
              "commands": [
                {"name": catalogCommand, "source": "extension"},
              ],
            },
          );
      }
    }
    await pump();
  }
}

final class const _Clock() extends ServerClock {
  @override
  DateTime now() => DateTime.utc(2026, 8, 15, 12);

  @override
  Future<void> delay({required Duration duration}) => Completer<void>().future;
}

/// Refuses [_folder] and anything in it, and any path whose links lead into it.
final class const _RefusingUnder({required final String _folder}) implements PathAccessGuard {
  @override
  Future<bool> mayRead({required String path}) async {
    final exists = FileSystemEntity.typeSync(path, followLinks: false) != FileSystemEntityType.notFound;
    final real = exists ? File(path).resolveSymbolicLinksSync() : path;
    return !path.startsWith(_folder) && !real.startsWith(_folder);
  }
}

final class const _Failing() implements PathAccessGuard {
  @override
  Future<bool> mayRead({required String path}) async => throw FileSystemException("Gone while checked", path);
}
