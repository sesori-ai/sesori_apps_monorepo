import "dart:async";
import "dart:convert";
import "dart:io";

import "package:pi_plugin/pi_plugin.dart";
import "package:pi_plugin/src/api/models/pi_session_history_dto.dart";
import "package:pi_plugin/src/pi_identity.dart";
import "package:pi_plugin/src/repositories/mappers/pi_history_mapper.dart";
import "package:pi_plugin/src/repositories/mappers/pi_persisted_user_text_codec.dart";
import "package:pi_plugin/src/repositories/mappers/pi_quota_interruption_mapper.dart";
import "package:pi_plugin/src/repositories/pi_session_process_repository.dart";
import "package:pi_plugin/src/services/pi_event_dispatcher.dart";
import "package:pi_plugin/src/services/pi_extension_ui_service.dart";
import "package:pi_plugin/src/services/pi_session_service.dart";
import "package:pi_plugin/src/trackers/pi_extension_ui_tracker.dart";
import "package:pi_plugin/src/trackers/pi_message_identity_tracker.dart";
import "package:pi_plugin/src/trackers/pi_tool_tracker.dart";
import "package:pi_plugin/src/trackers/pi_turn_usage_tracker.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

import "support/fake_pi_process.dart";
import "support/fake_pi_session_storage_api.dart";
import "support/fake_sesori_mcp_access.dart";
import "support/pi_rpc_client_test_factory.dart";

void main() {
  for (final outcome in ["exhausted", "recovered", "cancelled"]) {
    test("quota waits for final native settlement after retries: $outcome", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      final events = <BridgeSseEvent>[];
      service.events.listen(events.add);
      await service.sendPrompt(
        sessionId: "session",
        promptId: "quota-prompt",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "prompt")],
        userVisibleText: "prompt",
        variant: null,
        model: null,
      );
      await _answerEntries(process);
      final prompt = await waitForCommand(process: process, type: "prompt");
      process.emitResponse(id: prompt.requestId, command: "prompt");
      process.emit(frame: {"type": "agent_start"});
      final errorTimestamp = DateTime.utc(2026, 9, 16, 19, 34, 27).millisecondsSinceEpoch;
      final error = <String, Object?>{
        "role": "assistant",
        "provider": "openai-codex",
        "stopReason": "error",
        "content": <Object?>[],
        "timestamp": errorTimestamp,
        "errorMessage": "You have hit your ChatGPT usage limit (pro plan). Try again in ~5918 min.",
      };
      process.emit(frame: {"type": "message_end", "message": error});
      process.emit(frame: {"type": "agent_end", "willRetry": true});
      process.emit(frame: {"type": "auto_retry_start", "attempt": 1, "delayMs": 10});
      await pump();
      expect(
        await service.getSessionReadiness(sessionId: "session"),
        PluginSessionReadiness.retrying,
      );
      expect(events.whereType<BridgeSseSessionQuotaBlocked>(), isEmpty);
      if (outcome != "cancelled") {
        process.emit(frame: {"type": "agent_start"});
        process.emit(
          frame: {
            "type": "message_end",
            "message": {
              ...error,
              "timestamp": errorTimestamp + 10,
              if (outcome == "recovered") "stopReason": "stop",
            },
          },
        );
      }
      process.emit(frame: {"type": "agent_end", "willRetry": false});
      process.emit(
        frame: {
          "type": "auto_retry_end",
          "success": outcome == "recovered",
          "finalError": outcome == "cancelled" ? "Retry cancelled" : error["errorMessage"],
        },
      );
      await pump();
      expect(events.whereType<BridgeSseSessionQuotaBlocked>(), isEmpty);
      process.emit(frame: {"type": "agent_settled"});
      await _waitForIdle(service: service, sessionId: "session");
      await pump();
      expect(await service.getSessionReadiness(sessionId: "session"), PluginSessionReadiness.idle);
      final reports = events.whereType<BridgeSseSessionQuotaBlocked>().toList();
      if (outcome == "exhausted") {
        final visibleError = events
            .whereType<BridgeSseMessageUpdated>()
            .map((event) => event.info)
            .whereType<PluginMessageError>()
            .last;
        expect(reports.single.interruption.errorMessageId, visibleError.id);
        expect(reports.single.sessionID, "session");
      } else {
        expect(reports, isEmpty);
      }
      process.emit(frame: {"type": "agent_settled"});
      await pump();
      expect(events.whereType<BridgeSseSessionQuotaBlocked>().length, reports.length);
    });
  }

  test("new session preparation generates a valid secure id and persists its marker", () async {
    final storage = _Storage(initialResolvedSession: null);
    final fixture = _Fixture(processes: const [], storageOverride: storage);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    final sessionId = await service.prepareNewSession(directory: "/project", parentSessionId: null);
    final secondSessionId = await service.prepareNewSession(directory: "/project", parentSessionId: null);

    expect(PiNewSession(sessionId: sessionId).sessionId, sessionId);
    expect(sessionId, matches(RegExp(r"^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")));
    expect(secondSessionId, isNot(sessionId));
    expect(storage.pending?.id, secondSessionId);
    expect(storage.pending?.cwd, "/project");
  });

  test("prepared sessions retain their marker directory until deletion", () async {
    final storage = _Storage(initialResolvedSession: null);
    final fixture = _Fixture(processes: const [], storageOverride: storage);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final sessionId = await service.prepareNewSession(directory: "/project", parentSessionId: null);

    await service.forgetSession(sessionId: sessionId);

    expect(storage.pending, isNull);
    expect(storage.clearedDirectories, contains("/project"));
  });

  test("a turn on a listed session resolves it without scanning storage", () async {
    final process = FakePiProcess();
    final storage = _Storage(initialResolvedSession: _resolved());
    final fixture = _Fixture(processes: [process], storageOverride: storage);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    await fixture.catalogRepository.listAllSessions(knownDirectories: const {"/project"});

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-1",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "persisted")],
      userVisibleText: "persisted",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    await pump();

    expect(storage.scanCalls, 1);
  });

  test("connect hydrates before exposing startup frames and shares one spawn", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final frames = <PiSessionProcessFrame>[];
    fixture.repository.frames.listen(frames.add);

    final first = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    final second = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    process.emit(frame: {"type": "agent_start"});
    await pump();
    expect(frames, isEmpty);

    await _answerEntries(process);
    expect((await first).generation, (await second).generation);
    await pump();
    expect(frames.where((frame) => frame.frame is PiEventFrame), hasLength(1));
    expect(fixture.spawned, hasLength(1));
  });

  test("resolved session clears stale marker before startup and cleanup failure remains best-effort", () async {
    final process = FakePiProcess();
    final storage = _Storage(
      initialResolvedSession: _resolved(),
      initialPendingNewSession: const PiPendingNewSession(id: "session", cwd: "/pending", parentSessionPath: null),
    );
    final fixture = _Fixture(processes: [process], storageOverride: storage);
    addTearDown(fixture.dispose);

    final resident = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    await waitForCommand(process: process, type: "get_entries");
    expect(storage.pending, isNull);
    expect(storage.clearedDirectories, containsAll({"/project"}));
    await _answerEntries(process);
    await resident;

    final failedCleanupProcess = FakePiProcess();
    final failedCleanupStorage = _Storage(
      initialResolvedSession: _resolved(id: "other"),
      clearError: StateError("marker cleanup failed"),
    );
    final failedCleanupFixture = _Fixture(
      processes: [failedCleanupProcess],
      storageOverride: failedCleanupStorage,
    );
    addTearDown(failedCleanupFixture.dispose);
    final warnings = await _captureWarnings(() async {
      final connection = failedCleanupFixture.repository.ensureResident(
        sessionId: "other",
        resolved: failedCleanupFixture.storage.resolved,
        knownDirectories: const {"/project"},
        model: null,
        variant: null,
      );
      await _answerEntries(failedCleanupProcess);
      await connection;
    });
    expect(warnings, contains("failed to clear stale pending marker"));
    expect(warnings, contains("marker cleanup failed"));
    expect(warnings, contains("pi_session_service_test.dart"));
  });

  test("quota readiness recognizes a persisted nonresident session without spawning Pi", () async {
    final fixture = _Fixture(processes: []);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    expect(await service.getSessionReadiness(sessionId: "session"), PluginSessionReadiness.idle);
    expect(await service.getSessionReadiness(sessionId: "missing"), PluginSessionReadiness.unknown);
    expect(fixture.spawned, isEmpty);
  });

  test("quota readiness does not treat a primed directory as a persisted session", () async {
    final storage = _Storage(initialResolvedSession: null);
    final fixture = _Fixture(processes: [], storageOverride: storage);
    addTearDown(fixture.dispose);
    fixture.catalogRepository.primeSessionDirectory(sessionId: "session", directory: "/project");
    final service = fixture.service();

    expect(await service.getSessionReadiness(sessionId: "session"), PluginSessionReadiness.unknown);
    storage.resolved = _resolved();
    expect(await service.getSessionReadiness(sessionId: "session"), PluginSessionReadiness.idle);
    expect(fixture.spawned, isEmpty);
  });

  test("persisted file wins over pending marker and marker resumes new when file is absent", () async {
    final resumed = FakePiProcess();
    final created = FakePiProcess();
    final storage = _Storage(
      initialResolvedSession: _resolved(),
      initialPendingNewSession: const PiPendingNewSession(id: "session", cwd: "/pending", parentSessionPath: null),
    );
    final fixture = _Fixture(processes: [resumed, created], storageOverride: storage);
    addTearDown(fixture.dispose);

    final resident = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    await _answerEntries(resumed);
    await resident;
    expect(fixture.spawned.single.launch, isA<PiResumedSession>());
    await fixture.repository.teardown(sessionId: "session");

    storage
      ..resolved = null
      ..pending = const PiPendingNewSession(id: "session", cwd: "/pending", parentSessionPath: null);
    final pending = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/pending"},
      model: null,
      variant: null,
    );
    await _answerEntries(created);
    await pending;
    expect(fixture.spawned.last.launch, isA<PiNewSession>());
  });

  test("new session clears its pending marker once persistence becomes observable", () async {
    final process = FakePiProcess();
    final storage = _Storage(initialResolvedSession: null);
    final fixture = _Fixture(processes: [process], storageOverride: storage);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final sessionId = await service.prepareNewSession(directory: "/project", parentSessionId: null);

    await service.sendPrompt(
      sessionId: sessionId,
      promptId: "prompt-2",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "persist")],
      userVisibleText: "persist",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    storage.resolved = _resolved(id: sessionId);
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: sessionId);
    await pump();

    expect(storage.pending, isNull);
    expect(storage.clearedDirectories, contains("/project"));
    expect(storage.scanCalls, 2);
  });

  test("fork preparation resolves a parent listed under its own project directory", () async {
    final storage = _Storage(
      initialResolvedSession: PiResolvedSession(
        metadata: PiSessionMetadata(
          id: "parent",
          cwd: "/parent-project",
          parentId: null,
          title: null,
          createdAt: null,
          updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
        ),
        path: "/sessions/parent.jsonl",
      ),
      requiredKnownDirectory: "/parent-project",
    );
    final fixture = _Fixture(processes: const [], storageOverride: storage);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    await fixture.catalogRepository.listAllSessions(knownDirectories: {"/parent-project"});
    final scans = storage.scanCalls;

    await service.prepareNewSession(directory: "/child-project", parentSessionId: "parent");

    expect(storage.pending?.parentSessionPath, "/sessions/parent.jsonl");
    expect(storage.scanCalls, scans);
  });

  test("teardown promptly disposes a connecting process waiting on history", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);

    final connecting = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    await waitForCommand(process: process, type: "get_entries");

    await fixture.repository.teardown(sessionId: "session");

    expect(process.killed, isTrue);
    await expectLater(connecting, throwsA(isA<PiRpcDisposedException>()));
  });

  test("teardown fences and reaps a process whose spawn completes late", () async {
    final process = FakePiProcess();
    final spawn = Completer<PiProcessHandle>();
    final storage = _Storage(initialResolvedSession: _resolved());
    final identities = PiMessageIdentityTracker(pluginId: "pi");
    final repository = PiSessionProcessRepository(
      storageApi: storage,
      historyStorageApi: _HistoryStorage(storageApi: storage),
      binaryPath: "/runtime/pi",
      environment: const {},
      processFactory: ({required spec}) => spawn.future,
      sesoriMcp: FakeSesoriMcpAccess(enabled: false),
      historyMapper: PiHistoryMapper(pluginId: "pi"),
      identityTracker: identities,
      startupExitTimeout: const Duration(milliseconds: 50),
      historyRpcTimeout: const Duration(seconds: 2),
      abortRpcTimeout: const Duration(seconds: 1),
      promptRpcTimeout: const Duration(minutes: 30),
    );
    addTearDown(repository.dispose);

    final connecting = repository.ensureResident(
      sessionId: "session",
      resolved: storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    await pump();
    await repository.teardown(sessionId: "session");
    spawn.complete(process);

    await expectLater(connecting, throwsStateError);
    expect(process.killed, isTrue);
  });

  test("forget removes per-session state without reusing a connection generation", () async {
    final first = FakePiProcess();
    final second = FakePiProcess();
    final fixture = _Fixture(processes: [first, second]);
    addTearDown(fixture.dispose);

    final firstConnection = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    await _answerEntries(first);
    final firstGeneration = (await firstConnection).generation;
    await fixture.repository.forgetSession(sessionId: "session", knownDirectories: const {"/project"});

    final secondConnection = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    await _answerEntries(second);
    expect((await secondConnection).generation, greaterThan(firstGeneration));
  });

  test("resident history and rename reuse process while transient rename disposes its lease", () async {
    final resident = FakePiProcess();
    final transient = FakePiProcess();
    final fixture = _Fixture(processes: [resident, transient]);
    addTearDown(fixture.dispose);

    final connecting = fixture.repository.ensureResident(
      sessionId: "session",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    final history = fixture.repository.loadHistory(sessionId: "session", resolved: fixture.storage.resolved);
    final rename = fixture.repository.renameSession(
      sessionId: "session",
      title: "Resident",
      resolved: fixture.storage.resolved,
    );
    await pump();
    expect(fixture.spawned, hasLength(1));
    await _answerEntries(resident);
    await connecting;
    await _answerNthEntries(resident, count: 2);
    final residentRename = await waitForCommand(process: resident, type: "set_session_name");
    resident.emitResponse(id: residentRename.requestId, command: "set_session_name");
    await history;
    await rename;
    expect(fixture.spawned, hasLength(1));

    await fixture.repository.teardown(sessionId: "session");
    final transientRename = fixture.repository.renameSession(
      sessionId: "session",
      title: "Transient",
      resolved: fixture.storage.resolved,
    );
    final transientCommand = await waitForCommand(process: transient, type: "set_session_name");
    transient.emitResponse(id: transientCommand.requestId, command: "set_session_name");
    await transientRename;
    expect(transient.killed, isTrue);
  });

  for (final operation in ["history", "rename"]) {
    test("$operation starting before residency never overlaps another process", () async {
      final transient = FakePiProcess();
      final resident = FakePiProcess();
      final fixture = _Fixture(processes: [transient, resident]);
      addTearDown(fixture.dispose);

      final Future<void> firstOperation;
      if (operation == "history") {
        firstOperation = fixture.repository
            .loadHistory(sessionId: "session", resolved: fixture.storage.resolved)
            .then<void>((_) {});
      } else {
        firstOperation = fixture.repository.renameSession(
          sessionId: "session",
          title: "Transient",
          resolved: fixture.storage.resolved,
        );
      }
      await pump();
      final connecting = fixture.repository.ensureResident(
        sessionId: "session",
        resolved: fixture.storage.resolved,
        knownDirectories: const {"/project"},
        model: null,
        variant: null,
      );

      if (operation == "history") {
        await _answerEntries(transient);
      } else {
        final rename = await waitForCommand(process: transient, type: "set_session_name");
        transient.emitResponse(id: rename.requestId, command: "set_session_name");
      }
      await firstOperation;
      expect(transient.killed, isTrue);
      expect(fixture.spawned, hasLength(1));

      await _answerEntries(resident);
      await connecting;
      expect(fixture.spawned, hasLength(2));
    });
  }

  test("selection is present at process startup and completes before prompt dispatch", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-3",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "selected")],
      userVisibleText: "selected",
      variant: const PluginSessionVariant(id: "high"),
      model: (providerID: "provider", modelID: "model"),
    );
    await _answerEntries(process);
    expect(fixture.spawned.single.arguments, [
      "--mode",
      "rpc",
      "--approve",
      "--session",
      "/sessions/session.jsonl",
      "--provider",
      "provider",
      "--model",
      "model",
      "--thinking",
      "high",
    ]);
    final model = await waitForCommand(process: process, type: "set_model");
    expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
    process.emitResponse(id: model.requestId, command: "set_model");
    final thinking = await waitForCommand(process: process, type: "set_thinking_level");
    expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
    process.emitResponse(id: thinking.requestId, command: "set_thinking_level");
    final prompt = await waitForCommand(process: process, type: "prompt");
    expect(prompt["message"], "selected");
  });

  test("accepted prompt stays queued until Pi echoes its user message", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "queued-visible",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "wait for echo")],
      userVisibleText: "wait for echo",
      variant: null,
      model: null,
    );
    expect(service.queuedPrompts(sessionId: "session").single.id, "queued-visible");

    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    expect(
      service.queuedPrompts(sessionId: "session").single.id,
      "queued-visible",
      reason: "dispatch alone must not blank the queued bubble before Pi's echo",
    );

    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "wait for echo"},
          ],
          "timestamp": 1,
        },
      },
    );
    await pump();

    expect(service.queuedPrompts(sessionId: "session"), isEmpty);
    expect(events.whereType<BridgeSseQueuedPromptsUpdated>().first.prompts.single.id, "queued-visible");
    expect(events.whereType<BridgeSseQueuedPromptsUpdated>().last.prompts, isEmpty);
    final message = events.whereType<BridgeSseMessageUpdated>().single;
    final emptyQueue = events.whereType<BridgeSseQueuedPromptsUpdated>().last;
    expect(events.indexOf(message), lessThan(events.indexOf(emptyQueue)));

    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("an active undispatched Pi prompt can be cancelled before a follow-up runs", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "cancel-queued",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "cancel me")],
      userVisibleText: "cancel me",
      variant: null,
      model: null,
    );
    expect(service.queuedPrompts(sessionId: "session"), hasLength(1));
    expect(
      service.cancelQueuedPrompt(sessionId: "session", promptId: "cancel-queued"),
      isTrue,
    );
    expect(service.queuedPrompts(sessionId: "session"), isEmpty);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "follow-up",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "follow up")],
      userVisibleText: "follow up",
      variant: null,
      model: null,
    );
    expect(service.queuedPrompts(sessionId: "session"), hasLength(1));

    await _answerEntries(process);
    final followUp = await waitForCommand(process: process, type: "prompt");
    expect(followUp["message"], "follow up");
    process.emitResponse(id: followUp.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
    expect(
      service.cancelQueuedPrompt(sessionId: "session", promptId: "cancel-queued"),
      isFalse,
    );
  });

  test("a cancelled bridge-pending Pi prompt never reaches native steering", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    for (final id in ["first", "cancelled"]) {
      await service.sendPrompt(
        sessionId: "session",
        promptId: id,
        directory: "/project",
        parts: [PluginPromptPart.text(text: id)],
        userVisibleText: id,
        variant: null,
        model: null,
      );
    }
    expect(service.queuedPrompts(sessionId: "session").last.dispatchState, PluginQueuedPromptDispatchState.queued);
    expect(service.cancelQueuedPrompt(sessionId: "session", promptId: "cancelled"), isTrue);
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    expect(process.written.where((frame) => frame["type"] == "prompt").map((frame) => frame["message"]), ["first"]);
  });

  test("a cancelled prompt settles when its selecting process exits", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "cancel-during-selection",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "cancel me")],
      userVisibleText: "cancel me",
      variant: null,
      model: (providerID: "provider", modelID: "model"),
    );
    await _answerEntries(process);
    final model = await waitForCommand(process: process, type: "set_model");

    expect(
      service.cancelQueuedPrompt(sessionId: "session", promptId: "cancel-during-selection"),
      isTrue,
    );
    expect(model["type"], "set_model");
    process.exit(code: 9);
    await _waitForIdle(service: service, sessionId: "session");

    expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
    expect(events.whereType<BridgeSseSessionError>(), isEmpty);
  });

  test("selection failure prevents prompt dispatch and settles the lane", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-4",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "selected")],
      userVisibleText: "selected",
      variant: null,
      model: (providerID: "provider", modelID: "model"),
    );
    await _answerEntries(process);
    final model = await waitForCommand(process: process, type: "set_model");
    process.emitFailure(id: model.requestId, command: "set_model", error: "unavailable");
    await _waitForIdle(service: service, sessionId: "session");

    expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
    expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
  });

  test("prompt emits busy before live frames and idle status before idle event", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-5",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "ordered")],
      userVisibleText: "ordered",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "agent_settled"});
    await _waitForEvent<BridgeSseSessionIdle>(events: events);

    final statuses = events.whereType<BridgeSseSessionStatus>().toList();
    final idleIndex = events.indexWhere((event) => event is BridgeSseSessionIdle);
    final userMessage = events.whereType<BridgeSseMessageUpdated>().singleWhere(
      (event) => switch (event.info) {
        PluginMessageUser(promptId: final id) => id == "prompt-5",
        _ => false,
      },
    );
    final emptyQueue = events.whereType<BridgeSseQueuedPromptsUpdated>().last;
    expect(statuses.first.status, const PluginSessionStatus.busy());
    expect(statuses.last.status, const PluginSessionStatus.idle());
    expect(userMessage.info, isA<PluginMessageUser>());
    expect(events.indexOf(userMessage), lessThan(events.indexOf(emptyQueue)));
    expect(events.indexOf(statuses.last), lessThan(idleIndex));
  });

  test("agent settlement waits for the correlated prompt response", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "prompt-6",
      directory: "/project",
      command: "name",
      arguments: "first",
      userVisibleArguments: "first",
      variant: null,
      model: null,
    );
    var completed = false;
    unawaited(accepted.then((_) => completed = true));
    expect(service.queuedPrompts(sessionId: "session"), isEmpty);
    expect(service.cancelQueuedPrompt(sessionId: "session", promptId: "prompt-6"), isFalse);
    await _answerEntries(process);
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "agent_settled"});
    await pump();
    expect(completed, isFalse);
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    await accepted;
    final settledState = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: settledState.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    final confirmedState = await _waitForNthCommand(process: process, type: "get_state", count: 2);
    process.emitResponse(
      id: confirmedState.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    await _waitForIdle(service: service, sessionId: "session");
    expect(events.whereType<BridgeSsePromptSettled>(), isEmpty);
    expect(
      events.whereType<BridgeSseMessageUpdated>().where(
        (event) => switch (event.info) {
          PluginMessageUser(promptId: "prompt-6") => true,
          _ => false,
        },
      ),
      hasLength(1),
    );

    final failed = service.sendCommand(
      sessionId: "session",
      promptId: "prompt-7",
      directory: "/project",
      command: "name",
      arguments: "second",
      userVisibleArguments: "second",
      variant: null,
      model: null,
    );
    final secondPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "agent_settled"});
    process.emitFailure(id: secondPrompt.requestId, command: "prompt", error: "rejected");

    await expectLater(failed, throwsA(isA<PiRpcCommandFailureException>()));
    await _waitForIdle(service: service, sessionId: "session");
    expect(events.whereType<BridgeSsePromptSettled>(), isEmpty);
  });

  test("prompt admission is immediate, busy follow-ups steer in FIFO, and sessions run concurrently", () async {
    final first = FakePiProcess();
    final other = FakePiProcess();
    final fixture = _Fixture(
      processes: [first, other],
      storageOverride: _Storage(
        initialResolvedSession: _resolved(id: "one"),
        otherSessionIds: {"two"},
      ),
    );
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "one",
      promptId: "prompt-8",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "one",
      promptId: "prompt-9",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "two",
      promptId: "prompt-10",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "other")],
      userVisibleText: "other",
      variant: null,
      model: null,
    );

    await Future.wait([_answerEntries(first), _answerEntries(other)]);
    final firstPrompt = await waitForCommand(process: first, type: "prompt");
    final otherPrompt = await waitForCommand(process: other, type: "prompt");
    expect(firstPrompt["message"], "first");
    expect(firstPrompt["streamingBehavior"], "steer");
    expect(otherPrompt["message"], "other");
    expect(otherPrompt["streamingBehavior"], "steer");
    expect(first.written.where((frame) => frame["type"] == "prompt"), hasLength(1));

    first.emit(frame: {"type": "agent_start"});
    first.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "first"},
          ],
          "timestamp": 1,
        },
      },
    );
    first.emitResponse(id: firstPrompt.requestId, command: "prompt");
    final secondPrompt = await _waitForNthCommand(process: first, type: "prompt", count: 2);
    expect(secondPrompt["message"], "second");
    expect(secondPrompt["streamingBehavior"], "steer");
    expect(service.queuedPrompts(sessionId: "one").single.dispatchState, PluginQueuedPromptDispatchState.dispatched);
    expect(service.cancelQueuedPrompt(sessionId: "one", promptId: "prompt-9"), isFalse);
    expect(service.queuedPrompts(sessionId: "one").single.id, "prompt-9");
    expect(
      events
          .whereType<BridgeSseQueuedPromptsUpdated>()
          .lastWhere((event) => event.sessionID == "one")
          .prompts
          .single
          .dispatchState,
      PluginQueuedPromptDispatchState.dispatched,
    );

    expect(
      service.sessionStatuses["one"],
      const PluginSessionStatus.busy(),
      reason: "the follow-up must dispatch before the active run settles",
    );

    first.emitResponse(id: secondPrompt.requestId, command: "prompt");
    await pump();
    expect(service.cancelQueuedPrompt(sessionId: "one", promptId: "prompt-9"), isFalse);
    expect(service.queuedPrompts(sessionId: "one").single.dispatchState, PluginQueuedPromptDispatchState.dispatched);

    first.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "second"},
          ],
          "timestamp": 2,
        },
      },
    );
    first.emit(frame: {"type": "agent_settled"});
    other.emitResponse(id: otherPrompt.requestId, command: "prompt");
    other.emit(frame: {"type": "agent_settled"});
    await Future.wait([
      _waitForIdle(service: service, sessionId: "one"),
      _waitForIdle(service: service, sessionId: "two"),
    ]);
    expect(
      events
          .whereType<BridgeSseMessageUpdated>()
          .map((event) => (event.info as PluginMessageUser).promptId)
          .where((promptId) => promptId == "prompt-8" || promptId == "prompt-9"),
      ["prompt-8", "prompt-9"],
    );
  });

  test("settlement before steering acceptance does not finish the new run", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "settling-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "settling-steer",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "steer")],
      userVisibleText: "steer",
      variant: null,
      model: null,
    );

    await _answerEntries(process);
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    final steeringPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);

    process.emit(frame: {"type": "agent_settled"});
    process.emitResponse(id: steeringPrompt.requestId, command: "prompt");
    final stateCommand = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: stateCommand.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: true),
    );
    await pump();

    expect(service.sessionStatuses["session"], const PluginSessionStatus.busy());
    expect(service.currentWorkState, PluginWorkState.busy);

    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("a new run first seen through get_state still shows its own failure on exit", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "settling-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "settling-steer",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "steer")],
      userVisibleText: "steer",
      variant: null,
      model: null,
    );

    await _answerEntries(process);
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    final steeringPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "assistant",
          "provider": "openai",
          "stopReason": "error",
          "content": <Object?>[],
          "timestamp": 5,
          "errorMessage": "Provider overloaded",
        },
      },
    );
    process.emit(frame: {"type": "agent_settled"});
    process.emitResponse(id: steeringPrompt.requestId, command: "prompt");
    final stateCommand = await waitForCommand(process: process, type: "get_state");
    // The new run is seen first through the state response, before its agent_start.
    process.emitResponse(
      id: stateCommand.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: true),
    );
    await pump();
    process.emit(frame: {"type": "agent_start"});
    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "steer"},
          ],
          "timestamp": 6,
        },
      },
    );
    await pump();
    process.exit(code: 9);
    await _waitForEventCount<BridgeSseSessionError>(events: events, count: 1);
    await _waitForIdle(service: service, sessionId: "session");

    expect(_failedRows(events).map((row) => row.errorMessage), ["Provider overloaded", "Pi could not run this turn."]);
  });

  test("a selection-changing follow-up waits for the active Pi run boundary", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "selection-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: (providerID: "provider", modelID: "first-model"),
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "selection-second",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: null,
      model: (providerID: "provider", modelID: "second-model"),
    );

    await _answerEntries(process);
    final firstModel = await waitForCommand(process: process, type: "set_model");
    process.emitResponse(id: firstModel.requestId, command: "set_model");
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    await pump();

    expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
    expect(process.written.where((frame) => frame["type"] == "set_model"), hasLength(1));

    process.emit(frame: {"type": "agent_settled"});
    final secondModel = await _waitForNthCommand(process: process, type: "set_model", count: 2);
    expect(secondModel["modelId"], "second-model");
    process.emitResponse(id: secondModel.requestId, command: "set_model");
    final secondState = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: secondState.requestId,
      command: "get_state",
      data: const {
        "model": {"provider": "provider", "id": "second-model"},
        "thinkingLevel": "high",
        "isStreaming": true,
        "pendingMessageCount": 0,
      },
    );
    final secondPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: secondPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("omitted selections inherit the active run and keep steering", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    const model = (providerID: "provider", modelID: "model");
    const variant = PluginSessionVariant(id: "high");

    await service.sendPrompt(
      sessionId: "session",
      promptId: "effective-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: variant,
      model: model,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "effective-inherited",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "inherit")],
      userVisibleText: "inherit",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "effective-explicit",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "explicit")],
      userVisibleText: "explicit",
      variant: variant,
      model: model,
    );

    await _answerEntries(process);
    final setModel = await waitForCommand(process: process, type: "set_model");
    process.emitResponse(id: setModel.requestId, command: "set_model");
    final setThinking = await waitForCommand(process: process, type: "set_thinking_level");
    process.emitResponse(id: setThinking.requestId, command: "set_thinking_level");
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");

    final inheritedPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: inheritedPrompt.requestId, command: "prompt");
    final explicitPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 3);
    expect(explicitPrompt["message"], "explicit");
    expect(process.written.where((frame) => frame["type"] == "set_model"), hasLength(1));
    expect(process.written.where((frame) => frame["type"] == "set_thinking_level"), hasLength(1));

    process.emitResponse(id: explicitPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("explicit matching selection steers a run that began with inherited selection", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    const model = (providerID: "provider", modelID: "model");
    const variant = PluginSessionVariant(id: "high");

    await service.sendPrompt(
      sessionId: "session",
      promptId: "inherited-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );

    await _answerEntries(process, answerInitialSelection: false);
    final initialState = await waitForCommand(process: process, type: "get_state");
    expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
    process.emitResponse(
      id: initialState.requestId,
      command: "get_state",
      data: const {
        "model": {"provider": "provider", "id": "model"},
        "thinkingLevel": "high",
        "isStreaming": false,
        "pendingMessageCount": 0,
      },
    );
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");

    await service.sendPrompt(
      sessionId: "session",
      promptId: "matching-explicit",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "steer")],
      userVisibleText: "steer",
      variant: variant,
      model: model,
    );

    final steeringPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    expect(steeringPrompt["message"], "steer");
    expect(steeringPrompt["streamingBehavior"], "steer");
    expect(process.written.where((frame) => frame["type"] == "set_model"), isEmpty);
    expect(process.written.where((frame) => frame["type"] == "set_thinking_level"), isEmpty);

    process.emitResponse(id: steeringPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("late selection changes requeue an admitted steering turn before setters", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    const model = (providerID: "provider", modelID: "model");
    const variant = PluginSessionVariant(id: "high");

    await service.sendPrompt(
      sessionId: "session",
      promptId: "race-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: variant,
      model: model,
    );
    await _answerEntries(process);
    final initialModel = await waitForCommand(process: process, type: "set_model");
    process.emitResponse(id: initialModel.requestId, command: "set_model");
    final initialThinking = await waitForCommand(process: process, type: "set_thinking_level");
    process.emitResponse(id: initialThinking.requestId, command: "set_thinking_level");
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");

    final history = fixture.repository.loadHistory(sessionId: "session", resolved: fixture.storage.resolved);
    final historyCommand = await _waitForNthCommand(process: process, type: "get_entries", count: 2);
    final admitted = service.sendPrompt(
      sessionId: "session",
      promptId: "race-second",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: variant,
      model: model,
    );
    process.emit(frame: {"type": "thinking_level_changed", "level": "low"});
    await pump();
    process.emitResponse(
      id: historyCommand.requestId,
      command: "get_entries",
      data: const {"entries": <Object?>[], "leafId": null},
    );
    await history;
    await admitted;
    await pump();

    expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
    expect(process.written.where((frame) => frame["type"] == "set_thinking_level"), hasLength(1));
    process.emit(frame: {"type": "agent_settled"});

    final restoredThinking = await _waitForNthCommand(process: process, type: "set_thinking_level", count: 2);
    process.emitResponse(id: restoredThinking.requestId, command: "set_thinking_level");
    final secondPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: secondPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  for (final runtimeState in [
    (name: "a missing model", model: null, thinkingLevel: "high"),
    (
      name: "an unknown thinking level",
      model: const <String, Object?>{"provider": "provider", "id": "model"},
      thinkingLevel: "future-level",
    ),
  ]) {
    test("an inherited prompt tolerates ${runtimeState.name} and keeps explicit selection at the boundary", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      const model = (providerID: "provider", modelID: "model");
      const variant = PluginSessionVariant(id: "high");

      await service.sendPrompt(
        sessionId: "session",
        promptId: "unknown-first",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "first")],
        userVisibleText: "first",
        variant: null,
        model: null,
      );

      await _answerEntries(process, answerInitialSelection: false);
      final initialState = await waitForCommand(process: process, type: "get_state");
      process.emitResponse(
        id: initialState.requestId,
        command: "get_state",
        data: {
          "model": runtimeState.model,
          "thinkingLevel": runtimeState.thinkingLevel,
          "isStreaming": false,
          "pendingMessageCount": 0,
        },
      );
      final firstPrompt = await waitForCommand(process: process, type: "prompt");
      process.emit(frame: {"type": "agent_start"});
      process.emitResponse(id: firstPrompt.requestId, command: "prompt");

      await service.sendPrompt(
        sessionId: "session",
        promptId: "known-second",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "second")],
        userVisibleText: "second",
        variant: variant,
        model: model,
      );
      await pump();

      expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
      expect(process.written.where((frame) => frame["type"] == "set_model"), isEmpty);
      process.emit(frame: {"type": "agent_settled"});

      final setModel = await waitForCommand(process: process, type: "set_model");
      process.emitResponse(id: setModel.requestId, command: "set_model");
      final setThinking = await waitForCommand(process: process, type: "set_thinking_level");
      process.emitResponse(id: setThinking.requestId, command: "set_thinking_level");
      final secondPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
      process.emitResponse(id: secondPrompt.requestId, command: "prompt");
      process.emit(frame: {"type": "agent_settled"});
      await _waitForIdle(service: service, sessionId: "session");
    });
  }

  test("runtime thinking changes update the active selection boundary", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    const model = (providerID: "provider", modelID: "model");
    const variant = PluginSessionVariant(id: "high");

    await service.sendPrompt(
      sessionId: "session",
      promptId: "runtime-change-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: variant,
      model: model,
    );

    await _answerEntries(process);
    final initialModel = await waitForCommand(process: process, type: "set_model");
    process.emitResponse(id: initialModel.requestId, command: "set_model");
    final initialThinking = await waitForCommand(process: process, type: "set_thinking_level");
    process.emitResponse(id: initialThinking.requestId, command: "set_thinking_level");
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "thinking_level_changed", "level": "low"});
    await pump();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "runtime-change-second",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: variant,
      model: model,
    );
    await pump();

    expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
    expect(process.written.where((frame) => frame["type"] == "set_thinking_level"), hasLength(1));
    process.emit(frame: {"type": "agent_settled"});

    final restoredThinking = await _waitForNthCommand(process: process, type: "set_thinking_level", count: 2);
    expect(restoredThinking["level"], "high");
    process.emitResponse(id: restoredThinking.requestId, command: "set_thinking_level");
    final secondPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: secondPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("unknown runtime thinking changes invalidate the active selection", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    const model = (providerID: "provider", modelID: "model");
    const variant = PluginSessionVariant(id: "high");

    await service.sendPrompt(
      sessionId: "session",
      promptId: "unknown-runtime-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: variant,
      model: model,
    );

    await _answerEntries(process);
    final initialModel = await waitForCommand(process: process, type: "set_model");
    process.emitResponse(id: initialModel.requestId, command: "set_model");
    final initialThinking = await waitForCommand(process: process, type: "set_thinking_level");
    process.emitResponse(id: initialThinking.requestId, command: "set_thinking_level");
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "thinking_level_changed", "level": "future-level"});
    await pump();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "unknown-runtime-second",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: variant,
      model: model,
    );
    await pump();

    expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
    expect(process.written.where((frame) => frame["type"] == "set_model"), hasLength(1));
    process.emit(frame: {"type": "agent_settled"});

    final restoredModel = await _waitForNthCommand(process: process, type: "set_model", count: 2);
    process.emitResponse(id: restoredModel.requestId, command: "set_model");
    final restoredThinking = await _waitForNthCommand(process: process, type: "set_thinking_level", count: 2);
    process.emitResponse(id: restoredThinking.requestId, command: "set_thinking_level");
    final secondPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: secondPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("setter thinking echoes keep a fresh resident's run steerable", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    const model = (providerID: "provider", modelID: "model");
    const variant = PluginSessionVariant(id: "max");

    // Pi writes a setter's thinking_level_changed immediately before its
    // response, so both usually arrive in one stdout read.
    void answerWithEcho({required Map<String, Object?> command, required String level}) {
      final echo = {"type": "thinking_level_changed", "level": level};
      final response = {"type": "response", "id": command["id"], "command": command["type"], "success": true};
      process.emitRaw(bytes: utf8.encode("${jsonEncode(echo)}\n${jsonEncode(response)}\n"));
    }

    await service.sendPrompt(
      sessionId: "session",
      promptId: "echo-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: variant,
      model: model,
    );
    await _answerEntries(process);
    answerWithEcho(
      command: await waitForCommand(process: process, type: "set_model"),
      level: "high",
    );
    answerWithEcho(
      command: await waitForCommand(process: process, type: "set_thinking_level"),
      level: "max",
    );
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    await pump();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "echo-second",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: variant,
      model: model,
    );

    final steeringPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    expect(steeringPrompt["message"], "second");
    expect(steeringPrompt["streamingBehavior"], "steer");

    process.emitResponse(id: steeringPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  for (final failModelUpdate in [true, false]) {
    test(
      "a failed ${failModelUpdate ? "model" : "post-model"} operation cannot leave stale cached selection",
      () async {
        final process = FakePiProcess();
        final fixture = _Fixture(processes: [process]);
        addTearDown(fixture.dispose);
        final service = fixture.service();
        const originalModel = (providerID: "provider", modelID: "original-model");
        const changedModel = (providerID: "provider", modelID: "changed-model");
        const variant = PluginSessionVariant(id: "high");

        await service.sendPrompt(
          sessionId: "session",
          promptId: "cache-first",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "first")],
          userVisibleText: "first",
          variant: variant,
          model: originalModel,
        );
        await _answerEntries(process);
        final initialModel = await waitForCommand(process: process, type: "set_model");
        process.emitResponse(id: initialModel.requestId, command: "set_model");
        final initialThinking = await waitForCommand(process: process, type: "set_thinking_level");
        process.emitResponse(id: initialThinking.requestId, command: "set_thinking_level");
        final firstPrompt = await waitForCommand(process: process, type: "prompt");
        process.emitResponse(id: firstPrompt.requestId, command: "prompt");
        process.emit(frame: {"type": "agent_settled"});
        await _waitForIdle(service: service, sessionId: "session");

        await service.sendPrompt(
          sessionId: "session",
          promptId: "cache-failing-change",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "change")],
          userVisibleText: "change",
          variant: variant,
          model: changedModel,
        );
        final changedModelCommand = await _waitForNthCommand(process: process, type: "set_model", count: 2);
        if (failModelUpdate) {
          process.emitFailure(id: changedModelCommand.requestId, command: "set_model", error: "rejected");
        } else {
          process.emitResponse(id: changedModelCommand.requestId, command: "set_model");
          final failedThinking = await _waitForNthCommand(process: process, type: "set_thinking_level", count: 2);
          process.emitFailure(id: failedThinking.requestId, command: "set_thinking_level", error: "rejected");
        }
        await _waitForIdle(service: service, sessionId: "session");

        await service.sendPrompt(
          sessionId: "session",
          promptId: "cache-restore",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "restore")],
          userVisibleText: "restore",
          variant: variant,
          model: originalModel,
        );

        final restoredModel = await _waitForNthCommand(process: process, type: "set_model", count: 3);
        expect(restoredModel["modelId"], "original-model");
        process.emitResponse(id: restoredModel.requestId, command: "set_model");
        final restoredThinking = await _waitForNthCommand(
          process: process,
          type: "set_thinking_level",
          count: failModelUpdate ? 2 : 3,
        );
        process.emitResponse(id: restoredThinking.requestId, command: "set_thinking_level");
        final restoredPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
        process.emitResponse(id: restoredPrompt.requestId, command: "prompt");
        process.emit(frame: {"type": "agent_settled"});
        await _waitForIdle(service: service, sessionId: "session");
      },
    );
  }

  for (final stateRefreshFails in [false, true]) {
    test(
      "post-command ${stateRefreshFails ? "refresh failures retain" : "model changes update"} the active selection boundary",
      () async {
        final process = FakePiProcess();
        final fixture = _Fixture(processes: [process]);
        addTearDown(fixture.dispose);
        final service = fixture.service();
        const originalModel = (providerID: "provider", modelID: "original-model");
        const variant = PluginSessionVariant(id: "high");

        final accepted = service.sendCommand(
          sessionId: "session",
          promptId: "model-command",
          directory: "/project",
          command: "change-model",
          arguments: "",
          userVisibleArguments: null,
          variant: variant,
          model: originalModel,
        );

        await _answerEntries(process);
        final initialModel = await waitForCommand(process: process, type: "set_model");
        process.emitResponse(id: initialModel.requestId, command: "set_model");
        final initialThinking = await waitForCommand(process: process, type: "set_thinking_level");
        process.emitResponse(id: initialThinking.requestId, command: "set_thinking_level");
        final commandPrompt = await waitForCommand(process: process, type: "prompt");
        process.emit(frame: {"type": "agent_start"});
        process.emitResponse(id: commandPrompt.requestId, command: "prompt");
        final commandState = await waitForCommand(process: process, type: "get_state");
        if (stateRefreshFails) {
          process.emitFailure(id: commandState.requestId, command: "get_state", error: "unavailable");
        } else {
          process.emitResponse(
            id: commandState.requestId,
            command: "get_state",
            data: const {
              "model": {"provider": "provider", "id": "changed-model"},
              "thinkingLevel": "high",
              "isStreaming": true,
              "pendingMessageCount": 0,
            },
          );
        }
        await accepted;
        await pump();

        await service.sendPrompt(
          sessionId: "session",
          promptId: "restore-original",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "second")],
          userVisibleText: "second",
          variant: variant,
          model: originalModel,
        );
        await pump();

        expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
        expect(process.written.where((frame) => frame["type"] == "set_model"), hasLength(1));
        process.emit(frame: {"type": "agent_settled"});

        final restoredModel = await _waitForNthCommand(process: process, type: "set_model", count: 2);
        expect(restoredModel["modelId"], "original-model");
        process.emitResponse(id: restoredModel.requestId, command: "set_model");
        final restoredThinking = await _waitForNthCommand(process: process, type: "set_thinking_level", count: 2);
        process.emitResponse(id: restoredThinking.requestId, command: "set_thinking_level");
        final secondPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
        process.emitResponse(id: secondPrompt.requestId, command: "prompt");
        process.emit(frame: {"type": "agent_settled"});
        await _waitForIdle(service: service, sessionId: "session");
      },
    );
  }

  for (final failSecondBarrier in [false, true]) {
    test(
      "pre-start command ${failSecondBarrier ? "second-barrier " : ""}refresh failures replace the resident",
      () async {
        final process = FakePiProcess();
        final replacement = FakePiProcess();
        final fixture = _Fixture(processes: [process, replacement]);
        addTearDown(fixture.dispose);
        final service = fixture.service();
        const model = (providerID: "provider", modelID: "model");
        const variant = PluginSessionVariant(id: "high");

        final accepted = service.sendCommand(
          sessionId: "session",
          promptId: "pre-start-command",
          directory: "/project",
          command: "maybe-start-agent",
          arguments: "",
          userVisibleArguments: null,
          variant: variant,
          model: model,
        );
        await _answerEntries(process);
        final initialModel = await waitForCommand(process: process, type: "set_model");
        process.emitResponse(id: initialModel.requestId, command: "set_model");
        final initialThinking = await waitForCommand(process: process, type: "set_thinking_level");
        process.emitResponse(id: initialThinking.requestId, command: "set_thinking_level");
        final commandPrompt = await waitForCommand(process: process, type: "prompt");
        process.emitResponse(id: commandPrompt.requestId, command: "prompt");
        final commandState = await waitForCommand(process: process, type: "get_state");
        var failedState = commandState;
        if (failSecondBarrier) {
          process.emitResponse(
            id: commandState.requestId,
            command: "get_state",
            data: _stateData(process: process, streaming: false),
          );
          failedState = await _waitForNthCommand(process: process, type: "get_state", count: 2);
        }
        await accepted;

        await service.sendPrompt(
          sessionId: "session",
          promptId: "after-pre-start-failure",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "next")],
          userVisibleText: "next",
          variant: variant,
          model: model,
        );
        process.emitFailure(id: failedState.requestId, command: "get_state", error: "unavailable");

        await _answerEntries(replacement);
        expect(process.killed, isTrue);
        expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
        final replacementModel = await waitForCommand(process: replacement, type: "set_model");
        replacement.emitResponse(id: replacementModel.requestId, command: "set_model");
        final replacementThinking = await waitForCommand(process: replacement, type: "set_thinking_level");
        replacement.emitResponse(id: replacementThinking.requestId, command: "set_thinking_level");
        final nextPrompt = await waitForCommand(process: replacement, type: "prompt");
        replacement.emitResponse(id: nextPrompt.requestId, command: "prompt");
        replacement.emit(frame: {"type": "agent_settled"});
        await _waitForIdle(service: service, sessionId: "session");
      },
    );
  }

  test("command refresh transport failures tear down instead of hanging in flight", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    const model = (providerID: "provider", modelID: "model");
    const variant = PluginSessionVariant(id: "high");

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "transport-command",
      directory: "/project",
      command: "start-agent",
      arguments: "",
      userVisibleArguments: null,
      variant: variant,
      model: model,
    );
    await _answerEntries(process);
    final initialModel = await waitForCommand(process: process, type: "set_model");
    process.emitResponse(id: initialModel.requestId, command: "set_model");
    final initialThinking = await waitForCommand(process: process, type: "set_thinking_level");
    process.emitResponse(id: initialThinking.requestId, command: "set_thinking_level");
    final commandPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: commandPrompt.requestId, command: "prompt");
    await waitForCommand(process: process, type: "get_state");
    await accepted;

    process.failStdout(error: const SocketException("broken stdout"));

    await _waitForIdle(service: service, sessionId: "session");
    expect(process.killed, isTrue);
  });

  test("pre-dispatch state transport failures tear down the resident", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "inherited-transport-failure",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process, answerInitialSelection: false);
    await waitForCommand(process: process, type: "get_state");

    process.failStdout(error: const SocketException("broken stdout"));

    await _waitForIdle(service: service, sessionId: "session");
    expect(process.killed, isTrue);
    expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
  });

  test("queued work resets a terminal retry status before dispatch", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "retry-first",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: (providerID: "provider", modelID: "first-model"),
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "retry-next",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "next")],
      userVisibleText: "next",
      variant: null,
      model: (providerID: "provider", modelID: "next-model"),
    );

    await _answerEntries(process);
    final firstModel = await waitForCommand(process: process, type: "set_model");
    process.emitResponse(id: firstModel.requestId, command: "set_model");
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "auto_retry_start", "attempt": 2, "delayMs": 500});
    process.emit(frame: {"type": "auto_retry_end", "success": false, "attempt": 2});
    await pump();
    expect(service.sessionStatuses["session"], isA<PluginSessionStatusRetry>());

    process.emit(frame: {"type": "agent_settled"});
    final nextModel = await _waitForNthCommand(process: process, type: "set_model", count: 2);
    expect(service.sessionStatuses["session"], const PluginSessionStatus.busy());
    expect(events.whereType<BridgeSseSessionStatus>().last.status, const PluginSessionStatus.busy());

    process.emitResponse(id: nextModel.requestId, command: "set_model");
    final nextState = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: nextState.requestId,
      command: "get_state",
      data: const {
        "model": {"provider": "provider", "id": "next-model"},
        "thinkingLevel": "high",
        "isStreaming": false,
        "pendingMessageCount": 0,
      },
    );
    final nextPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: nextPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("slash command keeps exact backend text and privacy-safe live presentation", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "prompt-11",
      directory: "/project",
      command: "deploy",
      arguments: "--token hidden public",
      userVisibleArguments: "public",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    expect(prompt["message"], "/deploy --token hidden public");
    expect(prompt["message"], isNot(startsWith(PiPersistedUserTextCodec.marker)));
    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "/deploy --token hidden public"},
          ],
          "timestamp": 1,
        },
      },
    );
    process.emitResponse(id: prompt.requestId, command: "prompt");
    final state = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: state.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    await accepted;
    await _waitForIdle(service: service, sessionId: "session");
    expect(
      events.whereType<BridgeSseMessagePartUpdated>().single.part.text,
      "/deploy public",
    );

    final noArguments = service.sendCommand(
      sessionId: "session",
      promptId: "prompt-12",
      directory: "/project",
      command: "status",
      arguments: "",
      userVisibleArguments: null,
      variant: null,
      model: null,
    );
    final noArgumentsPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    expect(noArgumentsPrompt["message"], "/status");
    process.emitFailure(id: noArgumentsPrompt.requestId, command: "prompt", error: "done");
    await expectLater(noArguments, throwsA(isA<PiRpcCommandFailureException>()));
  });

  for (final (name, command, expanded) in [
    ("prompt template", "fixture-cmd", "Greet the user warmly. Topic: hello"),
    (
      "skill",
      "skill:fixture-greeter",
      '<skill name="fixture-greeter" location="/project/.pi/skills/fixture-greeter/SKILL.md">\n'
          "References are relative to /project/.pi/skills/fixture-greeter.\n\n"
          "Greet the user.\n</skill>\n\nhello",
    ),
  ]) {
    test("a $name Pi expands keeps one user bubble showing what was typed", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      final events = <BridgeSseEvent>[];
      service.events.listen(events.add);

      final accepted = service.sendCommand(
        sessionId: "session",
        promptId: "prompt-expanded",
        directory: "/project",
        command: command,
        arguments: "hello",
        userVisibleArguments: "hello",
        variant: null,
        model: null,
      );
      await _answerEntries(process);
      final prompt = await waitForCommand(process: process, type: "prompt");
      expect(prompt["message"], "/$command hello");
      process.emit(
        frame: {
          "type": "message_end",
          "message": {
            "role": "user",
            "content": [
              {"type": "text", "text": expanded},
            ],
            "timestamp": 1,
          },
        },
      );
      process.emitResponse(id: prompt.requestId, command: "prompt");
      final state = await waitForCommand(process: process, type: "get_state");
      process.emitResponse(
        id: state.requestId,
        command: "get_state",
        data: _stateData(process: process, streaming: false),
      );
      await accepted;
      await _waitForIdle(service: service, sessionId: "session");

      final userMessages = events
          .whereType<BridgeSseMessageUpdated>()
          .where((event) => event.info is PluginMessageUser)
          .toList();
      expect(userMessages, hasLength(1));
      expect((userMessages.single.info as PluginMessageUser).promptId, "prompt-expanded");
      expect(events.whereType<BridgeSseMessagePartUpdated>().single.part.text, "/$command hello");
    });
  }

  test("manually typed slash prompt with an image keeps exact live presentation", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-13",
      directory: "/project",
      parts: [
        const PluginPromptPart.text(text: "/review src"),
        const PluginPromptPart.fileData(mime: "image/png", base64: "cG5n", filename: null),
      ],
      userVisibleText: "/review src",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "/review src"},
            {"type": "image", "data": "cG5n", "mimeType": "image/png"},
          ],
          "timestamp": 1,
        },
      },
    );
    process.emitFailure(id: prompt.requestId, command: "prompt", error: "done");
    await _waitForIdle(service: service, sessionId: "session");

    expect(
      events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text),
      contains("/review src"),
    );
  });

  test("an attachment-only echo correlates without a fallback duplicate", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "image-only",
      directory: "/project",
      parts: [
        const PluginPromptPart.fileData(mime: "image/png", base64: "cG5n", filename: null),
      ],
      userVisibleText: null,
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "image", "data": "cG5n", "mimeType": "image/png"},
          ],
          "timestamp": 1,
        },
      },
    );
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");

    final userMessages = events
        .whereType<BridgeSseMessageUpdated>()
        .where((event) => event.info is PluginMessageUser)
        .toList();
    expect(userMessages, hasLength(1));
    expect((userMessages.single.info as PluginMessageUser).promptId, "image-only");
  });

  test("command rejects busy, accepts dialog-first, and uses no-run state barrier", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-14",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "busy")],
      userVisibleText: "busy",
      variant: null,
      model: null,
    );
    await expectLater(
      service.sendCommand(
        sessionId: "session",
        promptId: "prompt-15",
        directory: "/project",
        command: "name",
        arguments: "x",
        userVisibleArguments: "x",
        variant: null,
        model: null,
      ),
      throwsA(isA<PiSessionBusyException>()),
    );
    await _answerEntries(process);
    final busyPrompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: busyPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "agent_settled"});
    await pump();

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "prompt-16",
      directory: "/project",
      command: "name",
      arguments: "private visible",
      userVisibleArguments: "visible",
      variant: null,
      model: null,
    );
    final commandPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    var commandAccepted = false;
    unawaited(accepted.then((_) => commandAccepted = true));
    process.emit(
      frame: {
        "type": "extension_ui_request",
        "id": "notify",
        "method": "notify",
        "message": "still running",
      },
    );
    await pump();
    expect(commandAccepted, isFalse);
    process.emit(
      frame: {
        "type": "extension_ui_request",
        "id": "dialog",
        "method": "input",
        "title": "Input",
      },
    );
    await accepted;
    process.emitResponse(id: commandPrompt.requestId, command: "prompt");
    final idle = service.events.firstWhere((event) => event is BridgeSseSessionIdle);
    final state = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: state.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    final confirmedState = await _waitForNthCommand(process: process, type: "get_state", count: 2);
    process.emitResponse(
      id: confirmedState.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    await idle;
    await _waitForIdle(service: service, sessionId: "session");
    expect(service.sessionStatuses["session"], const PluginSessionStatus.idle());
  });

  test("notification-only command settles without synthesizing a user message", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "silent-command",
      directory: "/project",
      command: "fast",
      arguments: "",
      userVisibleArguments: null,
      variant: null,
      model: null,
    );
    var commandAccepted = false;
    unawaited(accepted.then((_) => commandAccepted = true));
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emit(
      frame: {
        "type": "extension_ui_request",
        "id": "notify",
        "method": "notify",
        "message": "Fast mode enabled",
      },
    );
    await pump();
    expect(commandAccepted, isFalse, reason: "notification does not prove command acceptance");

    process.emitResponse(id: prompt.requestId, command: "prompt");
    await accepted;
    final state = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: state.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    final confirmedState = await _waitForNthCommand(process: process, type: "get_state", count: 2);
    process.emitResponse(
      id: confirmedState.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    await _waitForEvent<BridgeSsePromptSettled>(events: events);
    await _waitForIdle(service: service, sessionId: "session");

    final settlement = events.whereType<BridgeSsePromptSettled>().single;
    expect(settlement.sessionID, "session");
    expect(settlement.promptID, "silent-command");
    expect(
      events.whereType<BridgeSseMessageUpdated>().where(
        (event) => switch (event.info) {
          PluginMessageUser(promptId: "silent-command") => true,
          _ => false,
        },
      ),
      isEmpty,
    );
  });

  test("agent start delayed behind the first idle snapshot overrides pre-response settlement", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "delayed-command",
      directory: "/project",
      command: "ask",
      arguments: "question",
      userVisibleArguments: "question",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "agent_settled"});
    process.emitResponse(id: prompt.requestId, command: "prompt");
    await accepted;

    final firstState = await waitForCommand(process: process, type: "get_state");
    process.emitResponse(
      id: firstState.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    final confirmedState = await _waitForNthCommand(process: process, type: "get_state", count: 2);
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(
      id: confirmedState.requestId,
      command: "get_state",
      data: _stateData(process: process, streaming: false),
    );
    await pump();

    expect(events.whereType<BridgeSsePromptSettled>(), isEmpty);
    expect(service.sessionStatuses["session"], const PluginSessionStatus.busy());

    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "user",
          "content": [
            {"type": "text", "text": "question"},
          ],
          "timestamp": 1,
        },
      },
    );
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");

    expect(
      events.whereType<BridgeSseMessageUpdated>().where(
        (event) => switch (event.info) {
          PluginMessageUser(promptId: "delayed-command") => true,
          _ => false,
        },
      ),
      hasLength(1),
    );
    expect(events.whereType<BridgeSsePromptSettled>(), isEmpty);
  });

  test("startup no-model failure emits privacy-safe login guidance", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    final errors = <Object>[];
    service.events.listen(events.add, onError: errors.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-17",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await waitForCommand(process: process, type: "get_entries");
    process.emitStderrRaw(
      bytes: utf8.encode("${PiRpcClient.noModelsDiagnosticPrefix} /private/model/path\n"),
    );
    process.exit(code: 78);
    await _waitForEvent<BridgeSseTuiToastShow>(events: events);

    final toast = events.whereType<BridgeSseTuiToastShow>().single;
    expect(toast.message, contains("/login"));
    expect(toast.message, isNot(contains("/private")));
    expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
    expect(_failedRows(events).single.errorMessage, toast.message);
    _expectPromptAboveFailedRow(events: events, promptId: "prompt-17", text: "prompt");
    expect(errors, [
      isA<PluginAuthenticationRequiredException>()
          .having((error) => error.recovery, "recovery", PluginAuthenticationRecovery.login)
          .having((error) => error.actionHint, "actionHint", PiLoginGuidance.actionHint),
    ]);
  });

  test("logged-out prompt failure reports a missing login", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    final errors = <Object>[];
    service.events.listen(events.add, onError: errors.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-logged-out",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitFailure(
      id: prompt.requestId,
      command: "prompt",
      error:
          "No API key found for the selected model.\n\n"
          "Use /login to log into a provider via OAuth or API key. See:\n"
          "  /private/pi/docs/providers.md\n"
          "  /private/pi/docs/models.md",
    );
    await _waitForEvent<BridgeSseTuiToastShow>(events: events);
    await _waitForIdle(service: service, sessionId: "session");

    final toast = events.whereType<BridgeSseTuiToastShow>().single;
    expect(toast.message, "Pi has no model available. Run Pi locally and use /login, then try again.");
    expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
    expect(errors, [
      isA<PluginAuthenticationRequiredException>()
          .having((error) => error.recovery, "recovery", PluginAuthenticationRecovery.login)
          .having((error) => error.actionHint, "actionHint", PiLoginGuidance.actionHint)
          .having((error) => error.cause, "cause", isA<PiSessionAuthenticationException>()),
    ]);
  });

  test("a provider's own prompt failure stays a turn failure", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    final errors = <Object>[];
    service.events.listen(events.add, onError: errors.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-provider-failure",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitFailure(id: prompt.requestId, command: "prompt", error: "Provider request failed");
    await _waitForEvent<BridgeSseSessionError>(events: events);
    await _waitForIdle(service: service, sessionId: "session");

    expect(events.whereType<BridgeSseTuiToastShow>(), isEmpty);
    expect(errors, isEmpty);
    final failed = _failedRows(events).single;
    expect(failed.sessionID, "session");
    expect(failed.kind, PluginErrorKind.failure);
    expect(failed.errorMessage, "Pi could not run this turn.");
    _expectPromptAboveFailedRow(events: events, promptId: "prompt-provider-failure", text: "prompt");
  });

  test("a prompt whose Pi process exits mid-turn ends in one failed row", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-exit-mid-turn",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.exit(code: 9);
    await _waitForEvent<BridgeSseSessionError>(events: events);
    await _waitForIdle(service: service, sessionId: "session");

    final failed = _failedRows(events).single;
    expect(failed.sessionID, "session");
    expect(failed.kind, PluginErrorKind.failure);
    expect(failed.errorMessage, "Pi could not run this turn.");
    _expectPromptAboveFailedRow(events: events, promptId: "prompt-exit-mid-turn", text: "prompt");
  });

  group("a Pi run that already showed its failure", () {
    const providerError = <String, Object?>{
      "role": "assistant",
      "provider": "openai",
      "stopReason": "error",
      "content": <Object?>[],
      "timestamp": 5,
      "errorMessage": "Provider overloaded",
    };

    for (final after in const ["message_end", "agent_end", "auto_retry_start"]) {
      test("keeps it as the run's one row when Pi exits after $after", () async {
        final process = FakePiProcess();
        final fixture = _Fixture(processes: [process]);
        addTearDown(fixture.dispose);
        final service = fixture.service();
        final events = <BridgeSseEvent>[];
        service.events.listen(events.add);

        await service.sendPrompt(
          sessionId: "session",
          promptId: "prompt-provider-error",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "prompt")],
          userVisibleText: "prompt",
          variant: null,
          model: null,
        );
        await _answerEntries(process);
        final prompt = await waitForCommand(process: process, type: "prompt");
        process.emitResponse(id: prompt.requestId, command: "prompt");
        process.emit(frame: {"type": "agent_start"});
        process.emit(frame: {"type": "message_end", "message": providerError});
        if (after != "message_end") process.emit(frame: {"type": "agent_end", "willRetry": true});
        if (after == "auto_retry_start") {
          process.emit(frame: {"type": "auto_retry_start", "attempt": 1, "delayMs": 10});
        }
        await pump();
        process.exit(code: 9);
        await _waitForEvent<BridgeSseSessionError>(events: events);
        await _waitForIdle(service: service, sessionId: "session");

        expect(_failedRows(events).map((row) => row.errorMessage), ["Provider overloaded"]);
      });
    }

    test("keeps it as the one row when an extension-initiated run exits", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process])..idleTimeout = null;
      addTearDown(fixture.dispose);
      final service = fixture.service();
      final events = <BridgeSseEvent>[];
      service.events.listen(events.add);

      await service.sendPrompt(
        sessionId: "session",
        promptId: "prompt-before-extension-run",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "start")],
        userVisibleText: "start",
        variant: null,
        model: null,
      );
      await _answerEntries(process);
      final prompt = await waitForCommand(process: process, type: "prompt");
      process.emit(frame: {"type": "agent_start"});
      process.emitResponse(id: prompt.requestId, command: "prompt");
      process.emit(frame: {"type": "agent_settled"});
      await _waitForIdle(service: service, sessionId: "session");
      events.clear();

      process.emit(frame: {"type": "agent_start"});
      process.emit(frame: {"type": "message_end", "message": providerError});
      await _waitForEvent<BridgeSseMessageUpdated>(events: events);
      process.exit(code: 9);
      await _waitForEvent<BridgeSseSessionError>(events: events);

      expect(_failedRows(events).map((row) => row.errorMessage), ["Provider overloaded"]);
    });
  });

  group("one Pi run with two echoed prompts", () {
    for (final providerErrorFirst in const [false, true]) {
      test("ends in one failed row when Pi exits (provider error first: $providerErrorFirst)", () async {
        final process = FakePiProcess();
        final fixture = _Fixture(processes: [process]);
        addTearDown(fixture.dispose);
        final service = fixture.service();
        final events = <BridgeSseEvent>[];
        service.events.listen(events.add);

        await service.sendPrompt(
          sessionId: "session",
          promptId: "prompt-run-1",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "first")],
          userVisibleText: "first",
          variant: null,
          model: null,
        );
        await _answerEntries(process);
        final first = await waitForCommand(process: process, type: "prompt");
        process.emit(frame: {"type": "agent_start"});
        process.emit(
          frame: {
            "type": "message_end",
            "message": {
              "role": "user",
              "content": [
                {"type": "text", "text": "first"},
              ],
              "timestamp": 1,
            },
          },
        );
        process.emitResponse(id: first.requestId, command: "prompt");
        await service.sendPrompt(
          sessionId: "session",
          promptId: "prompt-run-2",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "second")],
          userVisibleText: "second",
          variant: null,
          model: null,
        );
        final second = await _waitForNthCommand(process: process, type: "prompt", count: 2);
        process.emit(
          frame: {
            "type": "message_end",
            "message": {
              "role": "user",
              "content": [
                {"type": "text", "text": "second"},
              ],
              "timestamp": 2,
            },
          },
        );
        process.emitResponse(id: second.requestId, command: "prompt");
        if (providerErrorFirst) {
          process.emit(
            frame: {
              "type": "message_end",
              "message": {
                "role": "assistant",
                "provider": "openai",
                "stopReason": "error",
                "content": <Object?>[],
                "timestamp": 3,
                "errorMessage": "Provider overloaded",
              },
            },
          );
        }
        await pump();
        process.exit(code: 9);
        await _waitForEventCount<BridgeSseSessionError>(events: events, count: 2);
        await _waitForIdle(service: service, sessionId: "session");

        expect(
          _failedRows(events).map((row) => row.errorMessage),
          [if (providerErrorFirst) "Provider overloaded" else "Pi could not run this turn."],
        );
      });
    }
  });

  test("a rejected follow-up keeps its own id when an identical one is still unechoed", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);
    Map<String, Object?> userEnd({required String text, required int timestamp}) => {
      "type": "message_end",
      "message": {
        "role": "user",
        "content": [
          {"type": "text", "text": text},
        ],
        "timestamp": timestamp,
      },
    };

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-start",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "start")],
      userVisibleText: "start",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final start = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: userEnd(text: "start", timestamp: 1));
    process.emitResponse(id: start.requestId, command: "prompt");
    for (final promptId in const ["prompt-again-1", "prompt-again-2"]) {
      await service.sendPrompt(
        sessionId: "session",
        promptId: promptId,
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "again")],
        userVisibleText: "again",
        variant: null,
        model: null,
      );
    }
    final first = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: first.requestId, command: "prompt");
    final second = await _waitForNthCommand(process: process, type: "prompt", count: 3);
    process.emitFailure(id: second.requestId, command: "prompt", error: "rejected");
    await _waitForEvent<BridgeSseSessionError>(events: events);
    process.emit(frame: userEnd(text: "again", timestamp: 2));
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");

    final infos = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).toList();
    final againRows = [
      for (final info in infos)
        if (info case PluginMessageUser(:final id) when _userText(events: events, messageId: id) == "again") info,
    ];
    expect(againRows.map((info) => info.promptId), unorderedEquals(["prompt-again-1", "prompt-again-2"]));
    final rejected = infos.indexWhere(
      (info) => info is PluginMessageUser && info.promptId == "prompt-again-2",
    );
    expect(rejected, lessThan(infos.indexWhere((info) => info is PluginMessageError)));
  });

  test("command exit before response or dialog fails acceptance", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "prompt-18",
      directory: "/project",
      command: "name",
      arguments: "value",
      userVisibleArguments: "value",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    await waitForCommand(process: process, type: "prompt");
    process.exit(code: 9);

    await expectLater(accepted, throwsA(isA<PiRpcProcessExitException>()));
    await _waitForIdle(service: service, sessionId: "session");
    expect(events.whereType<BridgeSsePromptSettled>(), isEmpty);
    expect(_failedRows(events), isEmpty);
  });

  test("post-acceptance process exit fails the active turn", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "prompt-19",
      directory: "/project",
      command: "name",
      arguments: "value",
      userVisibleArguments: "value",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    await waitForCommand(process: process, type: "prompt");
    process.emit(
      frame: {
        "type": "extension_ui_request",
        "id": "dialog",
        "method": "input",
        "title": "Input",
      },
    );
    await accepted;
    process.exit(code: 9);

    await _waitForIdle(service: service, sessionId: "session");
    expect(events.whereType<BridgeSseSessionError>(), hasLength(1));
    expect(_failedRows(events).single.errorMessage, "Pi could not run this turn.");
    final settlement = events.whereType<BridgeSsePromptSettled>().single;
    expect(settlement.promptID, "prompt-19");
  });

  test("process exit removes an active compaction card", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "compacting-prompt",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "after compaction")],
      userVisibleText: "after compaction",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "compaction_start", "reason": "threshold"});
    await _waitForEventCount<BridgeSseMessageUpdated>(events: events, count: 1);
    final messageId = events.whereType<BridgeSseMessageUpdated>().single.info.id;

    process.exit(code: 9);

    await _waitForIdle(service: service, sessionId: "session");
    expect(events.whereType<BridgeSseMessageRemoved>().single.messageID, messageId);
  });

  test("pre-prompt compaction stays visible beyond the ordinary RPC timeout", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process])
      ..historyRpcTimeout = const Duration(milliseconds: 20)
      ..promptRpcTimeout = const Duration(seconds: 1);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "compacting-prompt",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "after compaction")],
      userVisibleText: "after compaction",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "compaction_start", "reason": "threshold"});

    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(process.killed, isFalse);
    expect(service.queuedPrompts(sessionId: "session").single.id, "compacting-prompt");
    expect(service.sessionStatuses["session"], const PluginSessionStatus.busy());
    final runningMessage = events.whereType<BridgeSseMessageUpdated>().single;
    final runningPart = events.whereType<BridgeSseMessagePartUpdated>().single.part;
    expect(runningPart.messageID, runningMessage.info.id);
    expect(
      runningPart,
      isA<PluginMessagePartCompaction>().having(
        (part) => part.compactionState,
        "compactionState",
        const PluginCompactionState.running(summary: null),
      ),
    );

    process.emit(frame: {"type": "compaction_end", "aborted": false, "willRetry": false});
    await pump();

    expect(events.whereType<BridgeSseMessageUpdated>().last.info.id, runningMessage.info.id);
    final completedPart = events.whereType<BridgeSseMessagePartUpdated>().last.part;
    expect(completedPart.id, runningPart.id);
    expect(completedPart, isA<PluginMessagePartCompaction>());

    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: prompt.requestId, command: "prompt");
    await pump();
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("ambiguous prompt timeout tears down generation before queued work reconnects", () async {
    final timedOut = FakePiProcess();
    final replacement = FakePiProcess();
    final fixture = _Fixture(processes: [timedOut, replacement])..promptRpcTimeout = const Duration(milliseconds: 20);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-20",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-21",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "queued")],
      userVisibleText: "queued",
      variant: null,
      model: null,
    );
    await _answerEntries(timedOut);
    final oldPrompt = await waitForCommand(process: timedOut, type: "prompt");
    timedOut.emit(
      frame: {
        "type": "extension_ui_request",
        "id": "old-dialog",
        "method": "input",
        "title": "Input",
      },
    );
    await pump();
    expect(fixture.extensions.single.getPendingQuestions(sessionId: "session"), hasLength(1));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await _answerEntries(replacement);
    final queued = await waitForCommand(process: replacement, type: "prompt");

    expect(timedOut.killed, isTrue);
    expect(fixture.extensions.single.getPendingQuestions(sessionId: "session"), isEmpty);
    expect(queued["message"], "queued");
    timedOut.emitResponse(id: oldPrompt.requestId, command: "prompt");
    timedOut.emit(frame: {"type": "agent_settled"});
    await pump();
    expect(service.sessionStatuses["session"], const PluginSessionStatus.busy());
    replacement.emitFailure(id: queued.requestId, command: "prompt", error: "terminal");
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("failed prompt response and process exit settle queued work", () async {
    final failed = FakePiProcess();
    final replacement = FakePiProcess();
    final fixture = _Fixture(processes: [failed, replacement]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-22",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-23",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-24",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "third")],
      userVisibleText: "third",
      variant: null,
      model: null,
    );
    await _answerEntries(failed);
    final prompt = await waitForCommand(process: failed, type: "prompt");
    failed.emitFailure(id: prompt.requestId, command: "prompt", error: "private failure");
    final second = await _waitForNthCommand(process: failed, type: "prompt", count: 2);
    failed.emitStderrRaw(bytes: utf8.encode("${PiRpcClient.noModelsDiagnosticPrefix}\n"));
    failed.exit(code: 9);
    await _answerEntries(replacement);
    final queued = await waitForCommand(process: replacement, type: "prompt");
    replacement.emitFailure(id: queued.requestId, command: "prompt", error: "failed");
    await _waitForEvent<BridgeSseTuiToastShow>(events: events);
    await _waitForEventCount<BridgeSseSessionError>(events: events, count: 3);

    expect(second["message"], "second");
    expect(queued["message"], "third");
    expect(events.whereType<BridgeSseSessionError>(), hasLength(3));
    expect(
      events.whereType<BridgeSseTuiToastShow>(),
      contains(isA<BridgeSseTuiToastShow>().having((event) => event.message, "message", contains("/login"))),
    );
    expect(service.sessionStatuses["session"], const PluginSessionStatus.idle());
  });

  test("child retry and question state aggregate into its active root", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(
      processes: [process],
      storageOverride: _Storage(
        initialResolvedSession: _resolved(id: "child", parentId: "root"),
        otherSessionIds: {"root"},
      ),
    );
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);
    fixture.catalogRepository
      ..recordPendingSession(sessionId: "root", directory: "/project", parentSessionId: null)
      ..recordPendingSession(sessionId: "child", directory: "/project", parentSessionId: "root");
    await fixture.catalogRepository.listAllSessions(knownDirectories: const {"/project"});

    await service.sendPrompt(
      sessionId: "child",
      promptId: "prompt-25",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "auto_retry_start", "attempt": 2, "delayMs": 500});
    await _waitForEventCount<BridgeSseSessionStatus>(events: events, count: 2);
    process.emit(
      frame: {
        "type": "extension_ui_request",
        "id": "input",
        "method": "input",
        "title": "Value",
      },
    );
    for (
      var attempt = 0;
      attempt < 50 && fixture.extensions.single.getPendingQuestions(sessionId: "child").isEmpty;
      attempt++
    ) {
      await pump();
    }

    final retry = service.sessionStatuses["child"];
    if (retry is! PluginSessionStatusRetry) fail("expected the child to be retrying, got $retry");
    final active = service.getActiveSessionsSummary().single.activeSessions.single;
    expect(retry.attempt, 2);
    expect(active.id, "root");
    expect(active.childSessionIds, ["child"]);
    expect(active.isRetrying, isTrue);
    expect(active.awaitingInput, isTrue);
    expect(events.whereType<BridgeSseProjectUpdated>(), hasLength(2));

    process.emit(frame: {"type": "auto_retry_end", "success": true, "attempt": 2});
    await _waitForEventCount<BridgeSseSessionStatus>(events: events, count: 3);
    expect(service.sessionStatuses["child"], const PluginSessionStatus.busy());
    expect(service.getActiveSessionsSummary().single.activeSessions.single.isRetrying, isFalse);
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "child");
  });

  test("abort settles a command already accepted by an extension dialog", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    final accepted = service.sendCommand(
      sessionId: "session",
      promptId: "accepted-before-abort",
      directory: "/project",
      command: "configure",
      arguments: "",
      userVisibleArguments: null,
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    await waitForCommand(process: process, type: "prompt");
    process.emit(
      frame: {
        "type": "extension_ui_request",
        "id": "dialog",
        "method": "input",
        "title": "Input",
      },
    );
    await accepted;

    final abort = service.abort(sessionId: "session");
    final abortCommand = await waitForCommand(process: process, type: "abort");
    process.emitResponse(id: abortCommand.requestId, command: "abort");
    await abort;

    final settlement = events.whereType<BridgeSsePromptSettled>().single;
    expect(settlement.promptID, "accepted-before-abort");
  });

  test("abort invalidates queue, removes compaction, sends abort, and tears down process", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-26",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-27",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "queued")],
      userVisibleText: "queued",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emit(frame: {"type": "compaction_start", "reason": "threshold"});
    await _waitForEventCount<BridgeSseMessageUpdated>(events: events, count: 1);
    final compactionMessageId = events.whereType<BridgeSseMessageUpdated>().single.info.id;
    final steeringPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    expect(steeringPrompt["message"], "queued");
    expect(steeringPrompt["streamingBehavior"], "steer");
    process.emitResponse(id: steeringPrompt.requestId, command: "prompt");
    final abort = service.abort(sessionId: "session");
    final abortCommand = await waitForCommand(process: process, type: "abort");
    process.emitResponse(id: abortCommand.requestId, command: "abort");
    await abort;

    expect(process.killed, isTrue);
    expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(2));
    expect(events.whereType<BridgeSseMessageRemoved>().single.messageID, compactionMessageId);
  });

  for (final allows in [true, false]) {
    test("a prompt the bridge keeps is ${allows ? "sent once" : "dropped unless"} the bridge allows it", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      final hold = RecordingPromptHold(allows: allows);
      final gate = hold.gateHandOvers();
      service.takePromptHold(promptId: "prompt-1", hold: hold);
      await service.sendPrompt(
        sessionId: "session",
        promptId: "prompt-1",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "kept")],
        userVisibleText: "kept",
        variant: null,
        model: null,
      );
      final reached = service.sesoriPromptReachesAgent(sessionId: "session", promptId: "prompt-1");
      await _answerEntries(process);
      await pumpEventQueue();
      expect(hold.handOvers, 1);
      expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
      expect(service.queuedPrompts(sessionId: "session"), hasLength(1));

      gate.complete();
      if (allows) {
        final prompt = await waitForCommand(process: process, type: "prompt");
        expect(prompt["message"], "kept");
        process.emitResponse(id: prompt.requestId, command: "prompt");
      } else {
        expect(await reached, PluginSesoriPromptReach.dropped);
        await _waitForIdle(service: service, sessionId: "session");
        expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
        expect(service.queuedPrompts(sessionId: "session"), isEmpty);
      }
    });
  }

  group("a prompt the bridge keeps", () {
    late FakePiProcess process;
    late PiSessionService service;
    late List<BridgeSseEvent> events;

    setUp(() {
      process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      service = fixture.service();
      events = [];
      service.events.listen(events.add, onError: (Object _) {});
    });

    Future<({Future<PluginSesoriPromptReach>? reached})> send(String text) async {
      service.takePromptHold(promptId: "prompt-$text", hold: RecordingPromptHold());
      await service.sendPrompt(
        sessionId: "session",
        promptId: "prompt-$text",
        directory: "/project",
        parts: [PluginPromptPart.text(text: text)],
        userVisibleText: text,
        variant: null,
        model: null,
      );
      return (reached: service.sesoriPromptReachesAgent(sessionId: "session", promptId: "prompt-$text"));
    }

    Iterable<PluginMessageUser> userRows() =>
        events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).whereType<PluginMessageUser>();

    test("shows only why when Pi can't start", () async {
      final (:reached) = await send("kept");
      await pumpEventQueue();
      process.exit(code: 1);
      expect(await reached, PluginSesoriPromptReach.failed);
      await _waitForIdle(service: service, sessionId: "session");
      await pumpEventQueue();
      // The bridge lists it as not sent; a user row would say Pi has it.
      expect(userRows(), isEmpty);
      expect(events.whereType<BridgeSseSessionError>(), isNotEmpty);
    });

    for (final exits in [true, false]) {
      test("is uncertain when ${exits ? "Pi exits" : "a stop lands"} before Pi echoed the run's first one", () async {
        final (:reached) = await send("kept");
        await _answerEntries(process);
        await waitForCommand(process: process, type: "prompt");
        if (exits) {
          process.exit(code: 1);
        } else {
          unawaited(service.abort(sessionId: "session"));
        }
        expect(await reached, PluginSesoriPromptReach.uncertain);
        expect(userRows(), isEmpty);
      });
    }

    test("is dropped when a stop lands while it waits in Pi's queue behind the running turn", () async {
      await send("first");
      await _answerEntries(process);
      final prompt = await waitForCommand(process: process, type: "prompt");
      process.emitResponse(id: prompt.requestId, command: "prompt");
      process.emit(frame: {"type": "agent_start"});
      final (:reached) = await send("second");
      await _waitForNthCommand(process: process, type: "prompt", count: 2);
      unawaited(service.abort(sessionId: "session"));
      expect(await reached, PluginSesoriPromptReach.dropped);
    });
  });

  group("a Sesori prompt steered into a running turn", () {
    // Pi holds a steered prompt until the running turn's next step; its
    // abort leaves the prompt in that queue, and the teardown after it
    // discards it unread.
    Future<({PiSessionService service, FakePiProcess process, Future<PluginSesoriPromptReach>? reached})>
    steer() async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      Future<void> send(String text) => service.sendPrompt(
        sessionId: "session",
        promptId: "prompt-$text",
        directory: "/project",
        parts: [PluginPromptPart.text(text: text)],
        userVisibleText: text,
        variant: null,
        model: null,
      );
      await send("first");
      await _answerEntries(process);
      final prompt = await waitForCommand(process: process, type: "prompt");
      process.emitResponse(id: prompt.requestId, command: "prompt");
      process.emit(frame: {"type": "agent_start"});
      await send("notice");
      final reached = service.sesoriPromptReachesAgent(sessionId: "session", promptId: "prompt-notice");
      final steering = await _waitForNthCommand(process: process, type: "prompt", count: 2);
      expect(steering["streamingBehavior"], "steer");
      process.emitResponse(id: steering.requestId, command: "prompt");
      return (service: service, process: process, reached: reached);
    }

    Future<void> stop({required PiSessionService service, required FakePiProcess process}) async {
      final abort = service.abort(sessionId: "session");
      final abortCommand = await waitForCommand(process: process, type: "abort");
      process.emitResponse(id: abortCommand.requestId, command: "abort");
      await abort;
    }

    test("has not reached the agent when a Stop comes before Pi injected it", () async {
      final (:service, :process, :reached) = await steer();
      expect(reached, isNotNull);

      await stop(service: service, process: process);

      expect(await reached, PluginSesoriPromptReach.dropped);
    });

    test("reached the agent once Pi injected it, so a Stop does not send it twice", () async {
      final (:service, :process, :reached) = await steer();
      process.emit(
        frame: {
          "type": "message_end",
          "message": {
            "role": "user",
            "content": [
              {"type": "text", "text": "notice"},
            ],
            "timestamp": 2,
          },
        },
      );

      expect(await reached, PluginSesoriPromptReach.read);
      await stop(service: service, process: process);
    });

    test("has not reached the agent when a Stop comes while its process resumes", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      await service.sendPrompt(
        sessionId: "session",
        promptId: "prompt-notice",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "notice")],
        userVisibleText: "notice",
        variant: null,
        model: null,
      );
      final reached = service.sesoriPromptReachesAgent(sessionId: "session", promptId: "prompt-notice");
      await pumpEventQueue();

      await service.abort(sessionId: "session");
      await pumpEventQueue();

      expect(process.written.where((frame) => frame["type"] == "prompt"), isEmpty);
      expect(await reached, PluginSesoriPromptReach.dropped);
    });

    test("never reached the agent when its process exits before Pi injected it", () async {
      final (:service, :process, :reached) = await steer();
      final events = <BridgeSseEvent>[];
      service.events.listen(events.add);

      process.exit(code: 1);
      await _waitForIdle(service: service, sessionId: "session");

      expect(await reached, PluginSesoriPromptReach.failed);
      // The bridge resends it only after an idle no error came before.
      expect(events.whereType<BridgeSseSessionError>(), isNotEmpty);
    });

    test("never reaches the agent while Pi keeps rejecting it, and no turn ends cleanly meanwhile", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      final events = <BridgeSseEvent>[];
      service.events.listen(events.add, onError: (Object _) {});
      for (var attempt = 1; attempt <= 3; attempt++) {
        await service.sendPrompt(
          sessionId: "session",
          promptId: "prompt-notice-$attempt",
          directory: "/project",
          parts: [const PluginPromptPart.text(text: "notice")],
          userVisibleText: "notice",
          variant: null,
          model: null,
        );
        final reached = service.sesoriPromptReachesAgent(sessionId: "session", promptId: "prompt-notice-$attempt");
        if (attempt == 1) await _answerEntries(process);
        final prompt = await _waitForNthCommand(process: process, type: "prompt", count: attempt);
        process.emitFailure(id: prompt.requestId, command: "prompt", error: "Provider request failed");
        await _waitForIdle(service: service, sessionId: "session");

        expect(await reached, PluginSesoriPromptReach.failed);
        // A fast rejection: asked after it, Pi says nothing, which is why the
        // bridge takes the answer as soon as Pi accepts the prompt.
        expect(service.sesoriPromptReachesAgent(sessionId: "session", promptId: "prompt-notice-$attempt"), isNull);
      }
      // Every idle comes right after its turn's error, so none counts as clean.
      final ends = [
        for (final event in events)
          if (event is BridgeSseSessionError)
            "error"
          else if (event case BridgeSseSessionStatus(status: PluginSessionStatusIdle()))
            "idle",
      ];
      expect(ends, ["error", "idle", "error", "idle", "error", "idle"]);
    });

    test("that the user cancelled from the queue is not sent again", () async {
      final process = FakePiProcess();
      final fixture = _Fixture(processes: [process]);
      addTearDown(fixture.dispose);
      final service = fixture.service();
      await service.sendPrompt(
        sessionId: "session",
        promptId: "prompt-notice",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "notice")],
        userVisibleText: "notice",
        variant: null,
        model: null,
      );
      final reached = service.sesoriPromptReachesAgent(sessionId: "session", promptId: "prompt-notice");

      expect(service.cancelQueuedPrompt(sessionId: "session", promptId: "prompt-notice"), isTrue);
      expect(await reached, PluginSesoriPromptReach.read);
    });
  });

  test("a stop turns the streaming response into a stopped row live", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-stop",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "write")],
      userVisibleText: "write",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    final abort = service.abort(sessionId: "session");
    final abortCommand = await waitForCommand(process: process, type: "abort");
    final eventsBeforeStop = events.length;
    // The prompt's own end can land after the stop; its prompt is settled by
    // then, so forwarding it would add a user message without its prompt id.
    process.emit(
      frame: {
        "type": "message_end",
        "message": <String, Object?>{
          "role": "user",
          "content": "write",
          "timestamp": DateTime.utc(2026, 11, 15).millisecondsSinceEpoch,
        },
      },
    );
    process.emit(
      frame: {
        "type": "message_end",
        "message": <String, Object?>{
          "role": "assistant",
          "stopReason": "aborted",
          "content": <Object?>[],
          "timestamp": DateTime.utc(2026, 11, 15).millisecondsSinceEpoch,
          "errorMessage": "Request was aborted",
        },
      },
    );
    process.emit(frame: {"type": "agent_end"});
    process.emitResponse(id: abortCommand.requestId, command: "abort");
    await abort;

    final stopped = events
        .whereType<BridgeSseMessageUpdated>()
        .map((event) => event.info)
        .whereType<PluginMessageError>();
    expect(stopped.single.kind, PluginErrorKind.stopped);
    expect(
      events.skip(eventsBeforeStop).whereType<BridgeSseMessageUpdated>().map((event) => event.info),
      isNot(contains(isA<PluginMessageUser>())),
    );
  });

  test("a stopping session reads running in the list and the chat until the stop lands", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);
    bool listRunning() => service.getActiveSessionsSummary().any(
      (project) => project.activeSessions.any((session) => session.id == "session" && session.mainAgentRunning),
    );
    PluginSessionStatus? chatStatus() => events.whereType<BridgeSseSessionStatus>().lastOrNull?.status;

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-stopping",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "work")],
      userVisibleText: "work",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    final abort = service.abort(sessionId: "session");
    final abortCommand = await waitForCommand(process: process, type: "abort");

    expect(chatStatus(), const PluginSessionStatus.busy());
    expect(listRunning(), isTrue);

    process.emitResponse(id: abortCommand.requestId, command: "abort");
    await abort;
    await pump();

    expect(chatStatus(), const PluginSessionStatus.idle());
    expect(listRunning(), isFalse);
  });

  test("a prompt sent while a stop finishes runs on a fresh process and stays running", () async {
    final process = FakePiProcess();
    final replacement = FakePiProcess();
    final fixture = _Fixture(processes: [process, replacement]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);
    bool listRunning() => service.getActiveSessionsSummary().any(
      (project) => project.activeSessions.any((session) => session.id == "session" && session.mainAgentRunning),
    );
    PluginSessionStatus? chatStatus() => events.whereType<BridgeSseSessionStatus>().lastOrNull?.status;

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-before-stop",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "before")],
      userVisibleText: "before",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    final abort = service.abort(sessionId: "session");
    final abortCommand = await waitForCommand(process: process, type: "abort");
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-after-stop",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "after")],
      userVisibleText: "after",
      variant: null,
      model: null,
    );
    await pump();
    process.emitResponse(id: abortCommand.requestId, command: "abort");
    await abort;
    await pump();

    expect(chatStatus(), const PluginSessionStatus.busy());
    expect(listRunning(), isTrue);
    await _answerEntries(replacement);
    final next = await waitForCommand(process: replacement, type: "prompt");
    expect(next["message"], "after");
    replacement.emitResponse(id: next.requestId, command: "prompt");
    replacement.emit(frame: {"type": "agent_start"});
    await pump();

    expect(process.written.where((frame) => frame["type"] == "prompt"), hasLength(1));
    expect(events.whereType<BridgeSseSessionIdle>(), isEmpty);
    expect(chatStatus(), const PluginSessionStatus.busy());
    expect(listRunning(), isTrue);
  });

  test("a prompt sent after a second stop survives the first stop landing", () async {
    final process = FakePiProcess();
    final replacement = FakePiProcess();
    final fixture = _Fixture(processes: [process, replacement]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-before-stops",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "before")],
      userVisibleText: "before",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    final firstStop = service.abort(sessionId: "session");
    await waitForCommand(process: process, type: "abort");
    final secondStop = service.abort(sessionId: "session");
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-after-stops",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "after")],
      userVisibleText: "after",
      variant: null,
      model: null,
    );
    await _captureWarnings(() => Future.wait([firstStop, secondStop]));
    await _answerEntries(replacement);
    final next = await waitForCommand(process: replacement, type: "prompt");
    replacement.emitResponse(id: next.requestId, command: "prompt");
    replacement.emit(frame: {"type": "agent_start"});
    await pump();

    expect(next["message"], "after");
    expect(replacement.killed, isFalse);
    expect(events.whereType<BridgeSseSessionStatus>().last.status, const PluginSessionStatus.busy());
  });

  test("a prompt sent while an idle session stops reads running at once", () async {
    final process = FakePiProcess(stdinCloseCompletes: false);
    final replacement = FakePiProcess();
    final fixture = _Fixture(processes: [process, replacement]);
    addTearDown(fixture.dispose);
    final service = fixture.service();
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-finished",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "finished")],
      userVisibleText: "finished",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    final stop = service.abort(sessionId: "session");
    await pump();
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-during-stop",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "during")],
      userVisibleText: "during",
      variant: null,
      model: null,
    );
    await pump();

    expect(events.whereType<BridgeSseSessionStatus>().last.status, const PluginSessionStatus.busy());
    expect(service.sessionStatuses["session"], const PluginSessionStatus.busy());

    process.completeStdinClose();
    await stop;
    await _answerEntries(replacement);
    final next = await waitForCommand(process: replacement, type: "prompt");
    expect(next["message"], "during");
  });

  test("abort force-replaces Pi when its acknowledgement waits on hidden steering", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process])..abortRpcTimeout = const Duration(milliseconds: 10);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-active",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "active")],
      userVisibleText: "active",
      variant: null,
      model: null,
    );
    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-steering",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "steering")],
      userVisibleText: "steering",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});
    final steeringPrompt = await _waitForNthCommand(process: process, type: "prompt", count: 2);
    process.emitResponse(id: steeringPrompt.requestId, command: "prompt");

    final warnings = await _captureWarnings(() async {
      final abort = service.abort(sessionId: "session");
      await waitForCommand(process: process, type: "abort");
      await abort;
    });

    expect(warnings, contains("abort acknowledgement timed out; forcing process replacement"));
    expect(process.killed, isTrue);
    expect(service.sessionStatuses["session"], const PluginSessionStatus.idle());
  });

  test("shutdown interruption accepts process exit before abort response", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final service = fixture.service();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-shutdown",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "active work")],
      userVisibleText: "active work",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_start"});

    final warnings = await _captureWarnings(() async {
      final interruption = service.interruptActiveWork(budget: const Duration(seconds: 1));
      await waitForCommand(process: process, type: "abort");
      process.exit(code: -2);
      await interruption;
    });

    expect(warnings, isNot(contains("abort command failed")));
    expect(service.sessionStatuses["session"], const PluginSessionStatus.idle());
  });

  test("extension-initiated idle turns remain visible and reset resident idleness", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);
    final events = <BridgeSseEvent>[];
    service.events.listen(events.add);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-extension",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "start")],
      userVisibleText: "start",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emit(frame: {"type": "agent_start"});
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    await pump();
    expect(clock.delays, [const Duration(minutes: 5)]);
    events.clear();

    process.emit(frame: {"type": "agent_start"});
    await _waitForEvent<BridgeSseSessionStatus>(events: events);
    expect(service.sessionStatuses["session"], const PluginSessionStatus.busy());
    expect(service.currentWorkState, PluginWorkState.busy);

    clock.elapse();
    await pump();
    expect(process.killed, isFalse);

    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "custom",
          "content": "[PR Monitor] report",
          "display": true,
          "timestamp": 100,
        },
      },
    );
    process.emit(
      frame: {
        "type": "message_end",
        "message": {
          "role": "assistant",
          "content": [
            {"type": "text", "text": "Handled report"},
          ],
          "provider": "provider",
          "model": "model",
          "stopReason": "stop",
          "errorMessage": null,
          "timestamp": 101,
        },
      },
    );
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    await _waitForEventCount<BridgeSseMessageUpdated>(events: events, count: 2);

    final messageInfos = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).toList();
    expect(messageInfos.map((info) => info.runtimeType), [PluginMessageAssistant, PluginMessageAssistant]);
    expect(
      messageInfos.map((info) => (info as PluginMessageAssistant).sender),
      [PluginMessageSender.system, PluginMessageSender.agent],
    );
    expect(
      events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text),
      containsAllInOrder(["[PR Monitor] report", "Handled report"]),
    );
    expect(
      events.whereType<BridgeSseSessionStatus>().map((event) => event.status),
      [const PluginSessionStatus.busy(), const PluginSessionStatus.idle()],
    );
    expect(events.whereType<BridgeSseSessionIdle>(), hasLength(1));
    expect(service.currentWorkState, PluginWorkState.idle);
    expect(clock.delays, [const Duration(minutes: 5), const Duration(minutes: 5)]);

    clock.elapse();
    await pump();
    expect(process.killed, isTrue);
  });

  test("extension-initiated process exit reports failure and returns idle", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process])..idleTimeout = null;
    addTearDown(fixture.dispose);
    late PiSessionService service;
    final events = <BridgeSseEvent>[];
    final warnings = await _captureWarnings(() async {
      service = fixture.service();
      service.events.listen(events.add);

      await service.sendPrompt(
        sessionId: "session",
        promptId: "prompt-before-extension-exit",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "start")],
        userVisibleText: "start",
        variant: null,
        model: null,
      );
      await _answerEntries(process);
      final prompt = await waitForCommand(process: process, type: "prompt");
      process.emit(frame: {"type": "agent_start"});
      process.emitResponse(id: prompt.requestId, command: "prompt");
      process.emit(frame: {"type": "agent_settled"});
      await _waitForIdle(service: service, sessionId: "session");
      events.clear();

      process.emit(frame: {"type": "agent_start"});
      await _waitForEvent<BridgeSseSessionStatus>(events: events);
      process.exit(code: 9);
      await _waitForEvent<BridgeSseSessionError>(events: events);
    });

    expect(warnings, contains("extension-initiated turn for session id=session"));
    expect(warnings, contains("PiRpcProcessExitException(exitCode: 9)"));
    expect(service.sessionStatuses["session"], const PluginSessionStatus.idle());
    expect(service.currentWorkState, PluginWorkState.idle);
    expect(events.whereType<BridgeSseSessionIdle>(), hasLength(1));
    expect(_failedRows(events).single.errorMessage, "Pi could not run this turn.");
  });

  test("idle reap and disposal terminate residents", () async {
    final first = FakePiProcess();
    final second = FakePiProcess();
    final fixture = _Fixture(
      processes: [first, second],
      storageOverride: _Storage(
        initialResolvedSession: _resolved(id: "one"),
        otherSessionIds: {"two"},
      ),
    );
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);

    await service.sendPrompt(
      sessionId: "one",
      promptId: "prompt-28",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "one")],
      userVisibleText: "one",
      variant: null,
      model: null,
    );
    await _answerEntries(first);
    final prompt = await waitForCommand(process: first, type: "prompt");
    first.emitResponse(id: prompt.requestId, command: "prompt");
    first.emit(frame: {"type": "agent_settled"});
    await pump();
    clock.elapse();
    await pump();
    expect(first.killed, isTrue);

    final resident = fixture.repository.ensureResident(
      sessionId: "two",
      resolved: fixture.storage.resolved,
      knownDirectories: const {"/project"},
      model: null,
      variant: null,
    );
    await _answerEntries(second);
    await resident;
    await service.dispose();
    expect(second.killed, isTrue);
  });

  test("a release ends an idle resident at once but keeps one that runs a prompt", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(
      processes: [process],
      storageOverride: _Storage(initialResolvedSession: _resolved(id: "one")),
    );
    final service = fixture.service(clock: _ManualClock());

    await service.sendPrompt(
      sessionId: "one",
      promptId: "prompt-release",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "one")],
      userVisibleText: "one",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    expect(await service.releaseProcess(sessionId: "one"), PluginSessionRelease.kept);
    expect(process.killed, isFalse);

    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await pump();
    expect(await service.releaseProcess(sessionId: "one"), PluginSessionRelease.released);
    expect(process.killed, isTrue);
    expect(await service.releaseProcess(sessionId: "one"), PluginSessionRelease.notHeld);
    await service.dispose();
  });

  test("rearms the idle timeout immediately when settings change", () async {
    final process = FakePiProcess();
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-no-reap",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final firstPrompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: firstPrompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");

    expect(clock.delays, [const Duration(minutes: 5)]);

    fixture.idleTimeout = null;
    fixture.idleTimeoutChanges.add(null);
    await pump();
    clock.elapseAt(index: 0);
    await pump();
    expect(process.killed, isFalse);

    fixture.idleTimeout = const Duration(minutes: 1);
    fixture.idleTimeoutChanges.add(fixture.idleTimeout);
    await pump();
    expect(clock.delays, [
      const Duration(minutes: 5),
      const Duration(minutes: 1),
    ]);

    clock.elapseAt(index: 1);
    await pump();
    expect(process.killed, isTrue);
  });

  test("dispose awaits an active idle-reap teardown", () async {
    final process = FakePiProcess(stdinCloseCompletes: false);
    final fixture = _Fixture(processes: [process]);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-29",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    clock.elapse();
    await pump();

    var disposed = false;
    final disposal = service.dispose().then((_) => disposed = true);
    await pump();
    expect(disposed, isFalse);
    process.completeStdinClose();
    await disposal;
    expect(process.killed, isTrue);
    await fixture.dispose();
  });

  test("shutdown budget tightens an active idle-reap teardown", () async {
    final process = FakePiProcess(stdinCloseCompletes: false);
    final fixture = _Fixture(processes: [process]);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-35",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    clock.elapse();
    await pump();
    final stopwatch = Stopwatch()..start();

    await service.dispose(shutdownBudget: const Duration(milliseconds: 30));

    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
    expect(process.killed, isTrue);
    await fixture.dispose();
  });

  test("new turn waits for active idle-reap teardown before reconnecting", () async {
    final oldProcess = FakePiProcess(stdinCloseCompletes: false);
    final replacement = FakePiProcess();
    final fixture = _Fixture(processes: [oldProcess, replacement]);
    addTearDown(fixture.dispose);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-30",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "first")],
      userVisibleText: "first",
      variant: null,
      model: null,
    );
    await _answerEntries(oldProcess);
    final firstPrompt = await waitForCommand(process: oldProcess, type: "prompt");
    oldProcess.emitResponse(id: firstPrompt.requestId, command: "prompt");
    oldProcess.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    clock.elapse();
    await pump();

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-31",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "second")],
      userVisibleText: "second",
      variant: null,
      model: null,
    );
    await pump();
    expect(fixture.spawned, hasLength(1));

    oldProcess.completeStdinClose();
    await _answerEntries(replacement);
    final secondPrompt = await waitForCommand(process: replacement, type: "prompt");
    expect(secondPrompt["message"], "second");
    replacement.emitFailure(id: secondPrompt.requestId, command: "prompt", error: "done");
    await _waitForIdle(service: service, sessionId: "session");
  });

  test("abort waits for active idle-reap teardown", () async {
    final process = FakePiProcess(stdinCloseCompletes: false);
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-32",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    clock.elapse();
    await pump();

    var completed = false;
    final abort = service.abort(sessionId: "session").then((_) => completed = true);
    await pump();
    expect(completed, isFalse);

    process.completeStdinClose();
    await abort;
    expect(process.killed, isTrue);
  });

  test("forget waits for active idle-reap teardown", () async {
    final process = FakePiProcess(stdinCloseCompletes: false);
    final fixture = _Fixture(processes: [process]);
    addTearDown(fixture.dispose);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);

    await service.sendPrompt(
      sessionId: "session",
      promptId: "prompt-33",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: "session");
    clock.elapse();
    await pump();

    var completed = false;
    final forget = service.forgetSession(sessionId: "session").then((_) => completed = true);
    await pump();
    expect(completed, isFalse);

    process.completeStdinClose();
    await forget;
    expect(process.killed, isTrue);
  });

  test("idle reap preserves pending marker location for later deletion", () async {
    final process = FakePiProcess();
    final storage = _Storage(initialResolvedSession: null);
    final fixture = _Fixture(processes: [process], storageOverride: storage);
    final clock = _ManualClock();
    final service = fixture.service(clock: clock);
    final sessionId = await service.prepareNewSession(directory: "/project", parentSessionId: null);
    await service.sendPrompt(
      sessionId: sessionId,
      promptId: "prompt-34",
      directory: "/project",
      parts: [const PluginPromptPart.text(text: "prompt")],
      userVisibleText: "prompt",
      variant: null,
      model: null,
    );
    await _answerEntries(process);
    final prompt = await waitForCommand(process: process, type: "prompt");
    process.emitResponse(id: prompt.requestId, command: "prompt");
    process.emit(frame: {"type": "agent_settled"});
    await _waitForIdle(service: service, sessionId: sessionId);
    clock.elapse();
    await pump();

    await service.forgetSession(sessionId: sessionId);

    expect(storage.pending, isNull);
    expect(storage.clearedDirectories, contains("/project"));
    await fixture.dispose();
  });

  test("prompt mapper validates inline images and rejects every unsupported attachment", () {
    final fixture = _Fixture(processes: const []);
    addTearDown(fixture.dispose);

    final payload = fixture.repository.mapPrompt(
      parts: [
        const PluginPromptPart.text(text: "image"),
        PluginPromptPart.fileData(mime: "image/png", base64: base64Encode([1, 2, 3]), filename: "a.png"),
      ],
      userVisibleText: "image",
    );
    expect(payload.images.single["data"], "AQID");
    final context = fixture.repository.mapPrompt(
      parts: const [
        PluginPromptPart.text(text: "private context\n"),
        PluginPromptPart.text(text: "visible"),
      ],
      userVisibleText: "visible",
    );
    expect(context.message, startsWith(PiPersistedUserTextCodec.marker));
    // The bridge joins the visible texts of a create, including each saved
    // file's note, with a blank line, as Pi joins the text it executes.
    const visibleWithNotes = 'Read these\n\nAttached file "a.txt": `/u/a.txt`\n\nAttached file "b.txt": `/u/b.txt`';
    final withNotes = fixture.repository.mapPrompt(
      parts: const [
        PluginPromptPart.text(text: "private context\n"),
        PluginPromptPart.text(text: "Read these"),
        PluginPromptPart.text(text: 'Attached file "a.txt": `/u/a.txt`'),
        PluginPromptPart.text(text: "  "),
        PluginPromptPart.text(text: 'Attached file "b.txt": `/u/b.txt`'),
      ],
      userVisibleText: visibleWithNotes,
    );
    expect(withNotes.message, endsWith("private context\n\n\n$visibleWithNotes"));
    expect(
      const PiPersistedUserTextCodec().decodeVisibleText(persistedText: withNotes.message),
      visibleWithNotes,
    );
    // A later prompt shows all of its text, so the note stays a separate
    // paragraph and the message is sent as it is.
    const laterParts = [
      PluginPromptPart.text(text: "Read this"),
      PluginPromptPart.text(text: 'Attached file "a.txt": `/u/a.txt`'),
    ];
    final later = fixture.repository.mapPrompt(
      parts: laterParts,
      userVisibleText: PiSessionProcessRepository.promptText(parts: laterParts),
    );
    expect(later.message, 'Read this\n\nAttached file "a.txt": `/u/a.txt`');
    final imageOnly = fixture.repository.mapPrompt(
      parts: [
        PluginPromptPart.fileData(mime: "image/png", base64: base64Encode([1]), filename: "a.png"),
      ],
      userVisibleText: null,
    );
    expect(imageOnly.message, isEmpty);
    for (final attachment in <PluginPromptPart>[
      const PluginPromptPart.fileUrl(mime: "image/png", url: "https://private.invalid/a.png", filename: null),
      const PluginPromptPart.fileData(mime: "text/plain", base64: "YQ==", filename: null),
      const PluginPromptPart.fileData(mime: "image/png", base64: "not-base64", filename: null),
    ]) {
      expect(
        () => fixture.repository.mapPrompt(parts: [attachment], userVisibleText: null),
        throwsA(
          isA<PluginOperationException>()
              .having((error) => error.statusCode, "status", 400)
              .having((error) => error.toString(), "privacy", isNot(contains("private.invalid"))),
        ),
      );
    }
  });

  group("turn usage", () {
    late FakePiProcess process;
    late _Fixture fixture;
    late PiSessionService service;
    late List<BridgeSseEvent> events;

    void setUpService({required List<FakePiProcess> processes, Duration? promptTimeout}) {
      process = processes.first;
      fixture = _Fixture(processes: processes);
      if (promptTimeout != null) fixture.promptRpcTimeout = promptTimeout;
      addTearDown(fixture.dispose);
      service = fixture.service();
      events = [];
      service.events.listen(events.add);
    }

    Future<Map<String, Object?>> sendTurn({required FakePiProcess to, required int nth}) async {
      await service.sendPrompt(
        sessionId: "session",
        promptId: "usage-$nth",
        directory: "/project",
        parts: [const PluginPromptPart.text(text: "work")],
        userVisibleText: "work",
        variant: null,
        model: null,
      );
      if (nth == 1) await _answerEntries(to);
      return await _waitForNthCommand(process: to, type: "prompt", count: nth);
    }

    Future<void> startTurn({required FakePiProcess on, required int nth}) async {
      final prompt = await sendTurn(to: on, nth: nth);
      on
        ..emitResponse(id: prompt.requestId, command: "prompt")
        ..emit(frame: {"type": "agent_start"});
    }

    Future<void> settle({required FakePiProcess on}) async {
      on
        ..emit(frame: {"type": "agent_end", "willRetry": false})
        ..emit(frame: {"type": "agent_settled"});
      await _waitForIdle(service: service, sessionId: "session");
      await pumpEventQueue();
    }

    List<(int, int?, int?, int)> counted() => [
      for (final BridgeSseTurnUsage(:usage) in events.whereType<BridgeSseTurnUsage>())
        (usage.inputTokens, usage.cacheReadTokens, usage.cacheWriteTokens, usage.outputTokens),
    ];

    // The frames and counts Pi 1.10.0 sent for a scripted model.
    test("a turn counts each of its model calls once, and nothing else", () async {
      setUpService(processes: [FakePiProcess()]);
      await startTurn(on: process, nth: 1);
      process
        ..emit(frame: _assistantEnd(stopReason: "toolUse", input: 1002, read: 204, write: 56, output: 110))
        ..emit(
          frame: {
            "type": "message_end",
            "message": {
              "role": "toolResult",
              "toolCallId": "call",
              "toolName": "nested",
              "content": <Object?>[],
              "isError": false,
              "usage": _usage(input: 7001, read: 7003, write: 7004, output: 7002),
            },
          },
        )
        ..emit(frame: _assistantEnd(stopReason: "error", input: 0, read: 0, write: 0, output: 0))
        ..emit(frame: {"type": "agent_end", "willRetry": true})
        ..emit(frame: {"type": "auto_retry_start", "attempt": 1, "delayMs": 10})
        ..emit(frame: {"type": "agent_start"})
        ..emit(frame: _assistantEnd(stopReason: "stop", input: 1003, read: 206, write: 59, output: 115));
      await pumpEventQueue();
      expect(counted(), isEmpty);

      await settle(on: process);
      expect(counted(), [(2005, 410, 115, 225)]);

      await startTurn(on: process, nth: 2);
      process.emit(frame: _assistantEnd(stopReason: "stop", input: 1004, read: 0, write: 0, output: 120));
      await settle(on: process);
      expect(counted(), [(2005, 410, 115, 225), (1004, null, null, 120)]);
    });

    test("a turn Pi reports no tokens for counts nothing", () async {
      setUpService(processes: [FakePiProcess()]);
      await startTurn(on: process, nth: 1);
      process.emit(frame: _assistantEnd(stopReason: "error", input: 0, read: 0, write: 0, output: 0));
      await settle(on: process);
      expect(counted(), isEmpty);
    });

    test("a call from before the bridge saw a run start is never counted", () async {
      setUpService(processes: [FakePiProcess()]);
      final prompt = await sendTurn(to: process, nth: 1);
      process
        ..emit(frame: _assistantEnd(stopReason: "stop", input: 9000, read: 0, write: 0, output: 9000))
        ..emitResponse(id: prompt.requestId, command: "prompt")
        ..emit(frame: {"type": "agent_start"})
        ..emit(frame: _assistantEnd(stopReason: "stop", input: 10, read: 0, write: 0, output: 1));
      await settle(on: process);
      expect(counted(), [(10, null, null, 1)]);
    });

    for (final (:name, :usage) in <({String name, Object? usage})>[
      (name: "missing", usage: null),
      (name: "not an object", usage: "none"),
      (name: "without cache counts", usage: {"input": 500, "output": 50}),
      (name: "negative", usage: _usage(input: 500, read: -1, write: 0, output: 50)),
      (name: "of another type", usage: {..._usage(input: 500, read: 0, write: 0, output: 50), "input": "500"}),
    ]) {
      // The bridge may drop the first turn because sharing is off, so none of
      // its tokens may turn up in the next one.
      test("usage that is $name ends its turn uncounted and stays out of the next one", () async {
        setUpService(processes: [FakePiProcess()]);
        await startTurn(on: process, nth: 1);
        process.emit(
          frame: {
            "type": "message_end",
            "message": {
              "role": "assistant",
              "stopReason": "stop",
              "content": [
                {"type": "text", "text": "still shown"},
              ],
              "usage": usage,
            },
          },
        );
        await settle(on: process);
        expect(counted(), isEmpty);
        expect(events.whereType<BridgeSseSessionIdle>(), hasLength(1));
        expect(
          events.whereType<BridgeSseMessagePartUpdated>().map((event) => event.part.text),
          contains("still shown"),
        );

        await startTurn(on: process, nth: 2);
        process.emit(frame: _assistantEnd(stopReason: "stop", input: 10, read: 2, write: 3, output: 1));
        await settle(on: process);
        expect(counted(), [(10, 2, 3, 1)]);
      });
    }

    test("a stopped turn counts what its calls reported, the cut-off one included", () async {
      setUpService(processes: [FakePiProcess()]);
      await startTurn(on: process, nth: 1);
      process.emit(frame: _assistantEnd(stopReason: "toolUse", input: 1006, read: 212, write: 68, output: 130));
      await pumpEventQueue();
      final abort = service.abort(sessionId: "session");
      final command = await waitForCommand(process: process, type: "abort");
      process
        ..emit(frame: _assistantEnd(stopReason: "aborted", input: 1007, read: 214, write: 71, output: 1))
        ..emit(frame: {"type": "agent_settled"})
        ..emitResponse(id: command.requestId, command: "abort");
      await abort;
      await pumpEventQueue();
      expect(counted(), [(2013, 426, 139, 131)]);
    });

    test("a turn cut off by Pi's exit counts once, and the next process starts at 0", () async {
      final second = FakePiProcess();
      setUpService(processes: [FakePiProcess(), second]);
      await startTurn(on: process, nth: 1);
      process.emit(frame: _assistantEnd(stopReason: "toolUse", input: 1026, read: 252, write: 128, output: 230));
      await pumpEventQueue();
      process.exit(code: 9);
      await _waitForIdle(service: service, sessionId: "session");
      await pumpEventQueue();
      expect(counted(), [(1026, 252, 128, 230)]);

      await startTurn(on: second, nth: 1);
      second.emit(frame: _assistantEnd(stopReason: "stop", input: 10, read: 2, write: 3, output: 1));
      await settle(on: second);
      expect(counted(), [(1026, 252, 128, 230), (10, 2, 3, 1)]);
    });

    test("a turn that ends because its connection failed counts its calls", () async {
      setUpService(processes: [FakePiProcess()], promptTimeout: const Duration(milliseconds: 50));
      await sendTurn(to: process, nth: 1);
      process
        ..emit(frame: {"type": "agent_start"})
        ..emit(frame: _assistantEnd(stopReason: "toolUse", input: 10, read: 2, write: 3, output: 1));
      await service.events.firstWhere((event) => event is BridgeSseSessionError);
      await pumpEventQueue();
      expect(counted(), [(10, 2, 3, 1)]);
    });

    test("a forgotten session's tokens are dropped", () async {
      setUpService(processes: [FakePiProcess()]);
      await startTurn(on: process, nth: 1);
      process.emit(frame: _assistantEnd(stopReason: "toolUse", input: 10, read: 2, write: 3, output: 1));
      await pumpEventQueue();
      await service.forgetSession(sessionId: "session");
      expect(fixture.turnUsage.take(sessionId: "session"), isNull);
      expect(counted(), isEmpty);
    });
  });

  test("a count says from when its tokens stem, also across a retry", () {
    final tracker = PiTurnUsageTracker();
    final start = DateTime.utc(2026);
    const usage = PiUsageDto(input: 1, output: 1, cacheRead: 0, cacheWrite: 0);
    tracker
      ..start(sessionId: "session", now: start)
      ..add(sessionId: "session", usage: usage)
      ..start(sessionId: "session", now: start.add(const Duration(minutes: 1)))
      ..add(sessionId: "session", usage: usage);
    final first = tracker.take(sessionId: "session");
    expect(first?.collectedFrom, start);
    expect(first?.usage.inputTokens, 2);

    tracker
      ..start(sessionId: "session", now: start.add(const Duration(minutes: 2)))
      ..add(sessionId: "session", usage: usage);
    final second = tracker.take(sessionId: "session");
    expect(second?.collectedFrom, start.add(const Duration(minutes: 2)));
    expect(second?.usage.inputTokens, 1);
  });
}

Map<String, Object?> _usage({required int input, required int read, required int write, required int output}) => {
  "input": input,
  "output": output,
  "cacheRead": read,
  "cacheWrite": write,
  "reasoning": 0,
  "totalTokens": input + read + write + output,
};

Map<String, Object?> _assistantEnd({
  required String stopReason,
  required int input,
  required int read,
  required int write,
  required int output,
}) => {
  "type": "message_end",
  "message": {
    "role": "assistant",
    "stopReason": stopReason,
    "content": <Object?>[],
    "usage": _usage(input: input, read: read, write: write, output: output),
  },
};

Future<String> _captureWarnings(Future<void> Function() action) async {
  final previousLevel = Log.level;
  final stderr = _BufferingStdout();
  try {
    Log.level = LogLevel.warning;
    await IOOverrides.runZoned(action, stderr: () => stderr);
  } finally {
    Log.level = previousLevel;
  }
  return stderr.text;
}

final class _BufferingStdout() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  String get text => _buffer.toString();

  @override
  void writeln([Object? object = ""]) => _buffer.writeln(object);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

String? _userText({required List<BridgeSseEvent> events, required String messageId}) => events
    .whereType<BridgeSseMessagePartUpdated>()
    .map((event) => event.part)
    .whereType<PluginMessagePartText>()
    .where((part) => part.messageID == messageId)
    .map((part) => part.text)
    .lastOrNull;

/// The failed turn's prompt stays in the chat, once, right above its row.
void _expectPromptAboveFailedRow({
  required List<BridgeSseEvent> events,
  required String promptId,
  required String text,
}) {
  final infos = events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).toList();
  final prompts = [
    for (final (index, info) in infos.indexed)
      if (info case PluginMessageUser(promptId: final id) when id == promptId) index,
  ];
  expect(prompts, hasLength(1));
  final failedIndex = infos.indexWhere((info) => info is PluginMessageError);
  expect(prompts.single, lessThan(failedIndex));
  final userId = infos[prompts.single].id;
  final texts = events
      .whereType<BridgeSseMessagePartUpdated>()
      .map((event) => event.part)
      .whereType<PluginMessagePartText>()
      .where((part) => part.messageID == userId)
      .map((part) => part.text);
  expect(texts, [text]);
}

Iterable<PluginMessageError> _failedRows(List<BridgeSseEvent> events) =>
    events.whereType<BridgeSseMessageUpdated>().map((event) => event.info).whereType<PluginMessageError>();

Future<void> _answerEntries(FakePiProcess process, {bool answerInitialSelection = true}) async {
  await _answerNthEntries(process, count: 1);
  if (answerInitialSelection) unawaited(_answerInitialSelectionState(process));
}

Future<void> _answerInitialSelectionState(FakePiProcess process) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (process.written.any((frame) => frame["type"] == "prompt")) return;
    final state = process.written.where((frame) => frame["type"] == "get_state").firstOrNull;
    if (state != null) {
      process.emitResponse(
        id: state.requestId,
        command: "get_state",
        data: _stateData(process: process, streaming: false),
      );
      process.written.remove(state);
      return;
    }
    await pump();
  }
}

Map<String, Object?> _stateData({
  required FakePiProcess process,
  required bool streaming,
  int pendingMessageCount = 0,
}) {
  final selectedModel = process.written.where((frame) => frame["type"] == "set_model").lastOrNull;
  final selectedVariant = process.written.where((frame) => frame["type"] == "set_thinking_level").lastOrNull;
  return {
    "model": {
      "provider": selectedModel?["provider"] ?? "provider",
      "id": selectedModel?["modelId"] ?? "model",
    },
    "thinkingLevel": selectedVariant?["level"] ?? "high",
    "isStreaming": streaming,
    "pendingMessageCount": pendingMessageCount,
  };
}

Future<void> _answerNthEntries(FakePiProcess process, {required int count}) async {
  final command = await _waitForNthCommand(process: process, type: "get_entries", count: count);
  process.emitResponse(
    id: command.requestId,
    command: "get_entries",
    data: const {"entries": <Object?>[], "leafId": null},
  );
}

Future<void> _waitForEventCount<T>({required List<BridgeSseEvent> events, required int count}) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (events.whereType<T>().length >= count) return;
    await pump();
  }
  throw StateError("event $T count=$count did not arrive");
}

Future<void> _waitForEvent<T>({required List<BridgeSseEvent> events}) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (events.whereType<T>().isNotEmpty) return;
    await pump();
  }
  throw StateError("event $T did not arrive");
}

Future<void> _waitForIdle({required PiSessionService service, required String sessionId}) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (service.sessionStatuses[sessionId] == const PluginSessionStatus.idle()) return;
    await pump();
  }
  throw StateError("session did not become idle");
}

Future<Map<String, Object?>> _waitForNthCommand({
  required FakePiProcess process,
  required String type,
  required int count,
}) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    final matches = process.written.where((frame) => frame["type"] == type).toList();
    if (matches.length >= count) return matches[count - 1];
    await pump();
  }
  throw StateError("no command type=$type count=$count");
}

PiResolvedSession _resolved({String id = "session", String? parentId}) => PiResolvedSession(
  metadata: PiSessionMetadata(
    id: id,
    cwd: "/project",
    parentId: parentId,
    title: null,
    createdAt: null,
    updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
  ),
  path: "/sessions/$id.jsonl",
);

final class _Fixture({
  required List<FakePiProcess> processes,
  final _Storage? storageOverride,
}) {
  final List<FakePiProcess> _processes = List.of(processes);
  Duration? idleTimeout = const Duration(minutes: 5);
  final StreamController<Duration?> idleTimeoutChanges = StreamController<Duration?>.broadcast(sync: true);
  Duration historyRpcTimeout = const Duration(seconds: 2);
  Duration abortRpcTimeout = const Duration(seconds: 1);
  Duration promptRpcTimeout = const Duration(seconds: 2);
  late final _Storage storage = storageOverride ?? _Storage(initialResolvedSession: _resolved());
  final List<PiLaunchSpec> spawned = [];
  late final PiMessageIdentityTracker identities = PiMessageIdentityTracker(pluginId: "pi");
  late final PiHistoryMapper historyMapper = PiHistoryMapper(pluginId: "pi");
  final List<PiSessionService> _services = [];
  final List<PiExtensionUiService> extensions = [];
  final PiTurnUsageTracker turnUsage = PiTurnUsageTracker();
  late final PiSessionCatalogRepository catalogRepository = PiSessionCatalogRepository(
    storageApi: storage,
    pathAccess: const AllPathsReadable(),
  );
  late final PiSessionProcessRepository repository = PiSessionProcessRepository(
    storageApi: storage,
    historyStorageApi: _HistoryStorage(storageApi: storage),
    binaryPath: "/runtime/pi",
    environment: const {},
    processFactory: ({required spec}) async {
      spawned.add(spec);
      return _processes.removeAt(0);
    },
    sesoriMcp: FakeSesoriMcpAccess(enabled: false),
    historyMapper: historyMapper,
    identityTracker: identities,
    startupExitTimeout: const Duration(milliseconds: 50),
    historyRpcTimeout: historyRpcTimeout,
    abortRpcTimeout: abortRpcTimeout,
    promptRpcTimeout: promptRpcTimeout,
  );

  PiSessionService service({ServerClock clock = const ServerClock()}) {
    late final PiExtensionUiService extension;
    extension = PiExtensionUiService(
      catalogRepository: catalogRepository,
      processRepository: repository,
      tracker: PiExtensionUiTracker(),
      editorTimeout: const Duration(minutes: 1),
    );
    final service = PiSessionService(
      quotaMapper: const PiQuotaInterruptionMapper(),
      turnUsage: turnUsage,
      processRepository: repository,
      catalogRepository: catalogRepository,
      eventDispatcher: PiEventDispatcher(
        historyMapper: historyMapper,
        identityTracker: identities,
        toolTracker: PiToolTracker(),
      ),
      extensionUiService: extension,
      clock: clock,
      resolveIdleTimeout: () => idleTimeout,
      idleTimeoutChanges: idleTimeoutChanges.stream,
    );
    extensions.add(extension);
    _services.add(service);
    return service;
  }

  Future<void> dispose() async {
    for (final service in _services) {
      await service.dispose();
    }
    await idleTimeoutChanges.close();
    await repository.dispose();
    for (final process in _processes) {
      await process.close();
    }
  }
}

final class _Storage({
  required super.initialResolvedSession,
  super.initialPendingNewSession,
  super.clearError,
  final String? requiredKnownDirectory,
  final Set<String> otherSessionIds = const {},
}) extends FakePiServiceSessionStorageApi {
  PiResolvedSession? get resolved => resolvedSession;
  set resolved(PiResolvedSession? value) => resolvedSession = value;
  PiPendingNewSession? get pending => pendingNewSession;
  set pending(PiPendingNewSession? value) => pendingNewSession = value;
  Set<String>? get clearedDirectories => clearedKnownDirectories;

  @override
  Future<void> clearPendingNewSession({required String sessionId, required Set<String> knownDirectories}) async {
    if (clearError case final error?) throw error;
    await super.clearPendingNewSession(sessionId: sessionId, knownDirectories: knownDirectories);
  }

  @override
  Future<List<PiResolvedSession>> scannedSessions({required Set<String> knownDirectories}) async {
    if (requiredKnownDirectory case final required? when !knownDirectories.contains(required)) return const [];
    return [?resolved, for (final id in otherSessionIds) _resolved(id: id)];
  }
}

final class _HistoryStorage({required super.storageApi}) extends PiSessionHistoryStorageApi {
  @override
  Future<PiSessionEntriesDto> readSessionHistory({required String path}) =>
      Future.error(StateError("file fallback not expected"));
}

final class _ManualClock() implements ServerClock {
  Completer<void>? _delay;
  final List<Duration> delays = [];
  final List<Completer<void>> _allDelays = [];

  @override
  Future<void> delay({required Duration duration}) {
    delays.add(duration);
    final completer = Completer<void>();
    _allDelays.add(completer);
    _delay = completer;
    return completer.future;
  }

  void elapse() => _delay?.complete();

  void elapseAt({required int index}) {
    final delay = _allDelays[index];
    if (!delay.isCompleted) delay.complete();
  }

  @override
  DateTime now() => DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}
