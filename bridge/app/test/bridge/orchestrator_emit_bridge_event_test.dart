import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";

import "package:clock/clock.dart";
import "package:cryptography/cryptography.dart";
import "package:drift/native.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_continuation_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/foundation/relay_client.dart";
import "package:sesori_bridge/src/foundation/sesori_mcp_server.dart";
import "package:sesori_bridge/src/models/bridge_config.dart";
import "package:sesori_bridge/src/orchestrator.dart";
import "package:sesori_bridge/src/repositories/mappers/session_continuation_mapper.dart";
import "package:sesori_bridge/src/repositories/models/sesori_tool_group_ids.dart";
import "package:sesori_bridge/src/repositories/models/session_continuation_record.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_mcp_grant_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/routing/routed_request_dispatcher.dart";
import "package:sesori_bridge/src/runtime/bridge_runtime.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart" as runtime show PluginRuntimeDegraded;
import "package:sesori_bridge/src/services/bridge_startup_retry_service.dart";
import "package:sesori_bridge/src/services/desktop_update_restart_service.dart";
import "package:sesori_bridge/src/services/host_update_service.dart";
import "package:sesori_bridge/src/services/permission_approval_retry_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/added_mcp_test_support.dart";
import "../helpers/fake_control_channel_client.dart";
import "../helpers/fake_host_update_check_service.dart";
import "../helpers/fake_left_behind_processes.dart";
import "../helpers/fake_process_runner.dart";
import "../helpers/plugin_lifecycle_test_support.dart";
import "../helpers/plugin_runtime_test_support.dart";
import "../helpers/secret_test_support.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/skill_bundle_test_support.dart";
import "../helpers/sleep_prevention_test_support.dart";
import "../helpers/test_chat_history.dart";
import "../helpers/test_database.dart";
import "../helpers/test_helpers.dart";
import "routing/routing_test_helpers.dart";

void main() {
  test("orchestrator composes plugin discovery from one ordered lifecycle view", () async {
    final harness = await _OrchestratorHarness.create(pluginIds: const ["one", "two"]);
    addTearDown(harness.close);

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest("GET", "/plugin"),
    );
    final plugins = PluginListResponse.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))).plugins;

    expect(response.status, 200);
    expect(plugins.map((plugin) => plugin.id), ["one", "two"]);
    expect(plugins.map((plugin) => plugin.isDefault), [true, false]);
    expect(plugins.map((plugin) => plugin.state), everyElement(PluginLifecycleState.ready));
  });

  test("orchestrator emits management invalidation after a runtime change", () async {
    final harness = await _OrchestratorHarness.create(pluginIds: const ["one"]);
    addTearDown(harness.close);
    final eventFuture = harness.composition.session.localWireEvents
        .where((event) => event is SesoriPluginManagementChanged)
        .cast<SesoriPluginManagementChanged>()
        .first;

    final pluginRuntime = runtimeForLifecycleService(service: harness.lifecycleService) as TestPluginRuntime;
    pluginRuntime.emitRuntimeState(pluginId: "one", state: const runtime.PluginRuntimeDegraded(actionHint: null));

    final event = await eventFuture.timeout(const Duration(seconds: 2));
    expect(event.snapshotToken, hasLength(22));
    expect(harness.lifecycleService.managementSnapshot.snapshotToken, event.snapshotToken);
  });

  test("a snooze that ends sends the new counts and no push", () async {
    final database = createTestDatabase();
    final profile = await (await loadTestSesoriProfiles(database: database)).createProfile(
      name: "Work",
      orchestratorPluginId: "one",
      orchestratorAccountId: null,
    );
    final todos = TodoRepository(
      dao: SesoriTodoDao(database: database),
      clock: const Clock(),
    );
    final todo = await todos.add(
      id: null,
      profileId: profile.id,
      title: "Renew the domain",
      details: "",
      summary: null,
      priority: SesoriInboxPriority.urgent,
      forAgentId: null,
      kind: const TodoOrdinary(),
    );
    await todos.snooze(id: todo.id, until: DateTime.utc(2026));
    final pushed = <String>[];
    final harness = await _OrchestratorHarness.createWithDatabase(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:1",
      database: database,
      client: MockClient((request) async {
        if (request.url.path == "/notifications/send") pushed.add(request.body);
        return http.Response("{}", 200);
      }),
    );
    addTearDown(harness.close);
    final session = harness.composition.session;
    final counts = session.localWireEvents
        .where((event) => event is SesoriInboxCounts)
        .cast<SesoriInboxCounts>()
        .firstWhere((event) => event.unread == 1);

    session.start().ignore();
    expect((await counts.timeout(const Duration(seconds: 5))).todos, 1);
    await Future<void>.delayed(const Duration(milliseconds: 200));

    expect((await todos.find(id: todo.id))?.returnedAt, isNotNull);
    expect(pushed, isEmpty);
  });

  test("orchestrator routes live plugin idle timeout updates", () async {
    final harness = await _OrchestratorHarness.create(pluginIds: const ["one"]);
    addTearDown(harness.close);

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "PATCH",
        "/plugin/idle-timeout",
        body: jsonEncode(
          const PluginIdleTimeoutUpdateRequest.setOverride(pluginId: "one", idleTimeoutMins: 25).toJson(),
        ),
      ),
    );
    final management = PluginManagementResponse.fromJson(jsonDecodeMap(response.body ?? fail("missing body")));

    expect(response.status, 200);
    expect(management.plugins.single.idleTimeoutMins, 25);
    expect(management.plugins.single.hasIdleTimeoutOverride, isTrue);
  });

  test("orchestrator registers the plugin lifecycle command route", () async {
    final harness = await _OrchestratorHarness.create(pluginIds: const ["one"]);
    addTearDown(harness.close);

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "POST",
        "/plugin/missing/command",
        body: jsonEncode(const PluginLifecycleCommandRequest.disable(mode: PluginStopMode.safe).toJson()),
      ),
    );

    expect(response.status, 404);
    expect(response.body, "plugin not found");
  });

  test("the command route decodes install and maps a missing capability to a typed conflict", () async {
    final harness = await _OrchestratorHarness.create(pluginIds: const ["one"]);
    addTearDown(harness.close);

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "POST",
        "/plugin/one/command",
        body: jsonEncode(const PluginLifecycleCommandRequest.install().toJson()),
      ),
    );

    expect(response.status, 409);
    final conflict = PluginLifecycleConflict.fromJson(jsonDecodeMap(response.body ?? fail("missing body")));
    expect(conflict.reasons, [PluginLifecycleConflictReason.unsupported]);
  });

  test("an unsupervised bridge has no desktop update routes", () async {
    final harness = await _OrchestratorHarness.create(pluginIds: const ["one"]);
    addTearDown(harness.close);

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest("GET", "/desktop-update"),
    );

    expect(response.status, 404);
  });

  test("a supervised bridge serves the desktop update offer and announces its changes", () async {
    const update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: null);
    final desktopUpdates = DesktopUpdateRestartService(client: FakeControlChannelClient());
    addTearDown(desktopUpdates.dispose);
    desktopUpdates.handleUpdateAvailability(ready: update);
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      desktopUpdateRestartService: desktopUpdates,
    );
    addTearDown(harness.close);
    final changed = harness.composition.session.localWireEvents
        .where((event) => event is SesoriDesktopUpdateChanged)
        .cast<SesoriDesktopUpdateChanged>()
        .first;

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "POST",
        "/desktop-update/restart",
        body: jsonEncode(const RestartToUpdateRequest(timing: DesktopRestartTiming.whenIdle).toJson()),
      ),
    );

    expect(response.status, 200);
    expect(
      (await changed.timeout(const Duration(seconds: 2))).offer,
      const DesktopUpdateOffer.restartWhenIdle(update: update, waitingFor: null),
    );
  });

  test("every bridge serves the host update status and announces a check's progress", () async {
    final hostUpdates = HostUpdateService(checkService: FakeHostUpdateCheckService());
    addTearDown(hostUpdates.dispose);
    final harness = await _OrchestratorHarness.create(pluginIds: const ["one"], hostUpdateService: hostUpdates);
    addTearDown(harness.close);
    final changes = harness.composition.session.localWireEvents
        .where((event) => event is SesoriHostUpdateChanged)
        .cast<SesoriHostUpdateChanged>()
        .map((event) => event.status)
        .take(2)
        .toList();

    final status = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest("GET", "/host-update"),
    );
    expect(status.status, 200);
    expect(
      HostUpdateStatus.fromJson(jsonDecodeMap(status.body ?? fail("missing body"))),
      const HostUpdateStatus.idle(),
    );

    final check = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest("POST", "/host-update/check"),
    );

    expect(check.status, 202);
    expect(await changes.timeout(const Duration(seconds: 2)), const [
      HostUpdateStatus.checking(),
      HostUpdateStatus.upToDate(),
    ]);
  });

  test("committed user activity emits its durable marker in the unseen patch", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    await harness.database.projectsDao.insertProjectsIfMissing(projectIds: ["project"]);
    await harness.database.sessionDao.insertSession(
      fastMode: false,
      sessionId: "session",
      backendSessionId: "session",
      projectId: "project",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      lastAgent: null,
      lastAgentModel: null,
      pluginId: "one",
    );
    final patch = harness.composition.session.localWireEvents
        .where((event) => event is SesoriSessionUnseenChanged)
        .cast<SesoriSessionUnseenChanged>()
        .first;

    harness.plugins.single.emitEvent(
      const BridgeSseMessageUpdated(
        info: PluginMessage.user(
          promptId: null,
          invocation: null,
          id: "message",
          sessionID: "session",
          agent: null,
          time: PluginMessageTime(created: 1234, completed: null),
        ),
      ),
    );

    final event = await patch.timeout(const Duration(seconds: 2));
    expect(event.sessionId, "session");
    expect(event.lastUserActivityAt, 1234);
    expect((await harness.database.sessionDao.getSession(sessionId: "session"))?.lastUserMessageAt, 1234);

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  test("a sourced reconnect reconciles its active plugin and local events are already mapped", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one", "two"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });

    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    final before = [for (final plugin in harness.plugins) plugin.getProjectsCallCount];

    harness.plugins.first.emitEvent(const BridgeSseServerConnected());
    await _waitFor(
      () => harness.plugins.first.getProjectsCallCount > before.first,
      reason: "source reconnect reconciliation",
    );
    expect(harness.plugins.last.getProjectsCallCount, before.last);

    final localEvent = harness.composition.session.localWireEvents.firstWhere(
      (event) => event is SesoriVcsBranchUpdated,
    );
    harness.plugins.first.emitEvent(const BridgeSseVcsBranchUpdated());
    expect(await localEvent.timeout(const Duration(seconds: 2)), isA<SesoriVcsBranchUpdated>());

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  test("a plugin wrapper cannot spoof the stop fence and runtime handoff is consumed after delivery", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    final pluginRuntime = runtimeForLifecycleService(service: harness.lifecycleService) as TestPluginRuntime;
    final events = <SesoriSseEvent>[];
    final subscription = harness.composition.session.localWireEvents.listen(events.add);
    addTearDown(subscription.cancel);
    pluginRuntime.generationCurrent = false;
    final terminalHandoffConsumed = Completer<void>();

    harness.plugins.single.emitEvent(const BridgeSseVcsBranchUpdated());
    harness.plugins.single.emitEvent(
      const BridgeSseTerminalHandoff(event: BridgeSseProjectUpdated()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(events.whereType<SesoriProjectsSummary>(), isEmpty);
    expect(events.whereType<SesoriVcsBranchUpdated>(), isEmpty);

    pluginRuntime.emitRuntimeEvent(
      pluginId: "one",
      event: const BridgeSseTerminalHandoff(event: BridgeSseProjectUpdated()),
      allowDuringStop: true,
      terminalHandoffConsumed: terminalHandoffConsumed,
    );

    await terminalHandoffConsumed.future.timeout(const Duration(seconds: 2));
    expect(events.whereType<SesoriProjectsSummary>(), hasLength(1));

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  test("quota projection commits before handoff and native activity cancels it in source order", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    await relayServer.nextClient();
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    final pluginRuntime = runtimeForLifecycleService(service: harness.lifecycleService) as TestPluginRuntime;
    pluginRuntime.quotaReportingSupportByPlugin["one"] = PluginQuotaReportingSupport.conditional;
    final updates = harness.composition.session.localWireEvents
        .where((event) => event is SesoriSessionUpdated)
        .cast<SesoriSessionUpdated>();
    final reported = updates.firstWhere(
      (event) => event.info.autoContinuation?.status is SessionAutoContinuationResetKnown,
    );
    final observed = DateTime.now().toUtc();
    final reset = observed.add(const Duration(hours: 1));

    Future<void> handoff() {
      final consumed = Completer<void>();
      pluginRuntime.emitRuntimeEvent(
        pluginId: "one",
        event: const BridgeSseTerminalHandoff(event: BridgeSseVcsBranchUpdated()),
        allowDuringStop: true,
        terminalHandoffConsumed: consumed,
      );
      return consumed.future.timeout(const Duration(seconds: 2));
    }

    pluginRuntime.emitRuntimeEvent(
      pluginId: "one",
      allowDuringStop: false,
      terminalHandoffConsumed: null,
      event: BridgeSseSessionQuotaBlocked(
        sessionID: "backend-session",
        interruption: PluginQuotaInterruption(
          errorMessageId: "quota-error",
          observedAt: observed,
          reset: PluginQuotaResetKnown(resetAt: reset),
          limitedModel: null,
        ),
      ),
    );
    await handoff();

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "PATCH",
        "/session/auto-continuation",
        body: jsonEncode(
          const SetSessionAutoContinuationRequest(sessionId: "stable-session", enabled: false).toJson(),
        ),
      ),
    );
    expect(response.status, 200);
    final responseStatus = _responseContinuation(response: response).status;
    expect(responseStatus, isA<SessionAutoContinuationResetKnown>());
    final projected = await reported.timeout(const Duration(seconds: 2));
    expect(projected.info.id, "stable-session");
    expect(
      responseStatus,
      (projected.info.autoContinuation ?? fail("the projected session has no auto-continuation")).status,
    );

    final cancelled = updates.firstWhere((event) => event.info.autoContinuation?.status is SessionAutoContinuationIdle);
    pluginRuntime.emitRuntimeEvent(
      pluginId: "one",
      allowDuringStop: false,
      terminalHandoffConsumed: null,
      event: const BridgeSseSessionPromptDefaultsChanged(sessionID: "backend-session", agent: "Default", model: null),
    );
    await handoff();
    expect((await cancelled.timeout(const Duration(seconds: 2))).info.autoContinuation?.enabled, isFalse);
    await harness.composition.session.cancel();
    await running.stopped.timeout(const Duration(seconds: 5));
  });

  test("quota continuation shares relay state and sends through the ordinary prompt service without clients", () async {
    final relayServer = await TestRelayServer.start();
    final observed = DateTime.utc(2026, 9, 24, 9);
    final reset = observed.add(const Duration(hours: 3));
    var now = observed;
    final harness = await withClock(
      Clock(() => now),
      () => _OrchestratorHarness.create(
        pluginIds: const ["one"],
        relayUrl: "ws://127.0.0.1:${relayServer.port}",
      ),
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final pluginRuntime = runtimeForLifecycleService(service: harness.lifecycleService) as TestPluginRuntime;
    pluginRuntime.quotaReportingSupportByPlugin["one"] = PluginQuotaReportingSupport.conditional;
    final plugin = harness.plugins.single..quotaReadiness = PluginSessionReadiness.idle;
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final socket = await relayServer.nextClient();
    final messages = StreamIterator<dynamic>(socket);
    addTearDown(messages.cancel);
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    await harness.database.sessionDao.updateRequestedPromptDefaults(
      sessionId: "stable-session",
      agent: "fixture-agent",
      agentModel: const AgentModel(providerID: "fixture-provider", modelID: "fixture-model", variant: "high"),
      fastMode: true,
    );
    final roomKey = await _exchangeRoomKey(socket: socket, messages: messages, connID: 101);
    await _resumePhone(socket: socket, messages: messages, connID: 202, roomKey: roomKey);
    for (final connId in [101, 202]) {
      await _sendEncryptedRelayMessage(
        socket: socket,
        connID: connId,
        roomKey: roomKey,
        message: const RelayMessage.sseSubscribe(path: "/events"),
      );
      // Viewing a session that is not stored has no side effect; the tracker shows when the relay handled the frames.
      await _sendEncryptedRelayMessage(
        socket: socket,
        connID: connId,
        roomKey: roomKey,
        message: const RelayMessage.sessionView(sessionId: "unstored-session"),
      );
    }
    await _waitFor(
      () => harness.composition.sessionViewTracker.isViewed(sessionId: "unstored-session"),
      reason: "relay clients subscribed",
    );
    final updates = harness.composition.session.localWireEvents
        .where((event) => event is SesoriSessionUpdated)
        .cast<SesoriSessionUpdated>();
    Future<void> observe({required String errorId}) async {
      final reported = updates.firstWhere(
        (event) => event.info.autoContinuation?.status is SessionAutoContinuationResetKnown,
      );
      plugin.messagesResult = [
        PluginMessageWithParts(
          info: PluginMessage.error(
            id: errorId,
            sessionID: "backend-session",
            agent: null,
            modelID: null,
            providerID: null,
            variant: null,
            kind: PluginErrorKind.failure,
            errorName: "quota_exhausted",
            errorMessage: "Fixture quota interruption",
            time: null,
          ),
          parts: const [],
        ),
      ];
      pluginRuntime.emitRuntimeEvent(
        pluginId: "one",
        allowDuringStop: false,
        terminalHandoffConsumed: null,
        event: BridgeSseSessionQuotaBlocked(
          sessionID: "backend-session",
          interruption: PluginQuotaInterruption(
            errorMessageId: errorId,
            observedAt: observed,
            reset: PluginQuotaResetKnown(resetAt: reset),
            limitedModel: null,
          ),
        ),
      );
      await reported.timeout(const Duration(seconds: 2));
    }

    await observe(errorId: "first-quota");
    final dao = SessionContinuationDao(database: harness.database);
    expect((await dao.read(sessionId: "stable-session"))?.enabled, isFalse);
    final enabled = await _setContinuationOverRelay(
      socket: socket,
      messages: messages,
      roomKey: roomKey,
      connId: 101,
      enabled: true,
      requestId: "enable",
    );
    expect(
      enabled.status,
      SessionAutoContinuationStatus.resetKnown(
        resetAt: reset.millisecondsSinceEpoch,
        continueAt: reset.add(const Duration(minutes: 2)).millisecondsSinceEpoch,
      ),
    );
    expect(plugin.sentPromptIds, isEmpty);

    await _setContinuationOverRelay(
      socket: socket,
      messages: messages,
      roomKey: roomKey,
      connId: 202,
      enabled: false,
      requestId: "disable",
    );
    final disabledRow = await dao.read(sessionId: "stable-session") ?? fail("the continuation row is missing");
    expect(disabledRow.enabled, isFalse);
    expect(
      SessionContinuationOutcome.fromJson(jsonDecodeMap(disabledRow.outcomeJson)),
      SessionContinuationOutcome.resetKnown(
        errorMessageId: "first-quota",
        observedAt: observed,
        resetAt: reset,
        heldUntil: null,
      ),
    );

    await observe(errorId: "second-quota");
    await _setContinuationOverRelay(
      socket: socket,
      messages: messages,
      roomKey: roomKey,
      connId: 101,
      enabled: true,
      requestId: "reenable",
    );
    socket.add(jsonEncode({"type": "phone_disconnected", "connId": 101}));
    socket.add(jsonEncode({"type": "phone_disconnected", "connId": 202}));
    await _waitFor(
      () => harness.composition.sessionViewTracker.activeSessionIds.isEmpty,
      reason: "both clients disconnected before quota reset",
    );
    final submitted = updates.firstWhere(
      (event) => event.info.autoContinuation?.status is SessionAutoContinuationSubmitted,
    );
    // The production timer stays real; only the reset-policy clock advances.
    now = reset.add(const Duration(minutes: 2));
    final finalView =
        (await submitted.timeout(const Duration(seconds: 35))).info.autoContinuation ??
        fail("the submitted session has no auto-continuation");
    expect(finalView.enabled, isTrue);
    expect(plugin.sentPromptIds, hasLength(1));
    expect(plugin.lastSendPromptSessionId, "backend-session");
    expect(plugin.lastSendPromptParts, const [PluginPromptPart.text(text: "Continue.")]);
    expect(plugin.lastSendPromptAgent, "fixture-agent");
    expect(plugin.lastSendPromptModel, (providerID: "fixture-provider", modelID: "fixture-model"));
    expect(plugin.lastSendPromptVariant, "high");
    expect(plugin.lastSendPromptFastMode, isTrue);
    expect(
      await AcceptedPromptsDao(database: harness.database).hasRow(
        sessionId: "stable-session",
        promptId: plugin.sentPromptIds.single,
      ),
      isTrue,
    );
    final outcome = SessionContinuationOutcome.fromJson(
      jsonDecodeMap(
        (await dao.read(sessionId: "stable-session") ?? fail("the continuation row is missing")).outcomeJson,
      ),
    ) as SessionContinuationSubmitted;
    expect(outcome.errorMessageId, "second-quota");
    expect(outcome.promptId, plugin.sentPromptIds.single);
    expect(outcome.acceptedAt, now);

    await harness.composition.session.cancel();
    await running.stopped.timeout(const Duration(seconds: 5));
  }, timeout: const Timeout(Duration(seconds: 45)));

  test("quota startup resumes persisted work and does not replay it after another restart", () async {
    final directory = await Directory.systemTemp.createTemp("sesori-quota-restart-");
    final databaseFile = File("${directory.path}/bridge.db");
    final relayServer = await TestRelayServer.start();
    addTearDown(() async {
      await relayServer.close();
      await directory.delete(recursive: true);
    });
    final observed = DateTime.utc(2026, 9, 24, 9);
    final reset = observed.add(const Duration(hours: 3));
    Future<_OrchestratorHarness> open({required DateTime now}) async {
      final harness = await withClock(
        Clock.fixed(now),
        () => _OrchestratorHarness.createWithDatabase(
          pluginIds: const ["one"],
          relayUrl: "ws://127.0.0.1:${relayServer.port}",
          database: AppDatabase(NativeDatabase(databaseFile)),
        ),
      );
      final runtime = runtimeForLifecycleService(service: harness.lifecycleService) as TestPluginRuntime;
      runtime.quotaReportingSupportByPlugin["one"] = PluginQuotaReportingSupport.conditional;
      harness.plugins.single
        ..quotaReadiness = PluginSessionReadiness.idle
        ..messagesResult = [
          const PluginMessageWithParts(
            info: PluginMessage.error(
              id: "persisted-quota",
              sessionID: "backend-session",
              agent: null,
              modelID: null,
              providerID: null,
              variant: null,
              kind: PluginErrorKind.failure,
              errorName: "quota_exhausted",
              errorMessage: "Fixture quota interruption",
              time: null,
            ),
            parts: [],
          ),
        ];
      return harness;
    }

    final beforeRestart = await open(now: observed);
    try {
      await _insertEventSession(database: beforeRestart.database, pluginId: "one");
      // Seed the same durable outcome produced by a terminal live event. The
      // preceding relay test exercises that event-to-DAO boundary directly.
      await SessionContinuationDao(database: beforeRestart.database).upsert(
        row: const SessionContinuationMapper().toDto(
          record: SessionContinuationRecord(
            sessionId: "stable-session",
            enabled: false,
            outcome: SessionContinuationOutcome.resetKnown(
              errorMessageId: "persisted-quota",
              observedAt: observed,
              resetAt: reset,
              heldUntil: null,
            ),
          ),
        ),
      );
      final response = await _dispatch(
        dispatcher: beforeRestart.composition.routedRequestDispatcher,
        request: makeRequest(
          "PATCH",
          "/session/auto-continuation",
          body: jsonEncode(
            const SetSessionAutoContinuationRequest(sessionId: "stable-session", enabled: true).toJson(),
          ),
        ),
      );
      expect(response.status, 200);
      expect(_responseContinuation(response: response).enabled, isTrue);
    } finally {
      await beforeRestart.close();
    }

    String? acceptedPromptId;
    for (final restart in [1, 2]) {
      final harness = await open(now: reset.add(Duration(minutes: restart * 2)));
      final plugin = harness.plugins.single;
      try {
        final submitted = restart == 1
            ? harness.composition.session.localWireEvents
                  .where(
                    (event) =>
                        event is SesoriSessionUpdated &&
                        event.info.autoContinuation?.status is SessionAutoContinuationSubmitted,
                  )
                  .first
            : null;
        final running = await startTestOrchestratorSession(session: harness.composition.session);
        await relayServer.nextClient();
        if (submitted != null) await submitted.timeout(const Duration(seconds: 5));
        // Disposal drains the actual startup tick, including on the restart
        // where a persisted accepted outcome must not schedule another send.
        await harness.composition.session.cancel();
        await running.stopped.timeout(const Duration(seconds: 5));
        final row =
            await SessionContinuationDao(database: harness.database).read(sessionId: "stable-session") ??
            fail("the continuation row is missing");
        expect(row.enabled, isTrue);
        final outcome =
            SessionContinuationOutcome.fromJson(jsonDecodeMap(row.outcomeJson)) as SessionContinuationSubmitted;
        if (restart == 1) {
          expect(plugin.sentPromptIds, hasLength(1));
          acceptedPromptId = plugin.sentPromptIds.single;
        } else {
          expect(plugin.sentPromptIds, isEmpty);
        }
        expect(outcome.promptId, acceptedPromptId);
        expect(outcome.acceptedAt, reset.add(const Duration(minutes: 2)));
        expect(
          await AcceptedPromptsDao(database: harness.database).hasRow(
            sessionId: "stable-session",
            promptId: acceptedPromptId ?? fail("the first restart did not accept a prompt"),
          ),
          isTrue,
        );
      } finally {
        await harness.close();
      }
    }
  });

  test("post-normalization work is concurrent across plugins and ordered within each plugin", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one", "two"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });

    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();

    final firstPlugin = harness.plugins.first;
    final projectReadStarted = Completer<void>();
    final projectReadGate = Completer<void>();
    _configureBlockingProjectSummary(
      plugin: firstPlugin,
      started: projectReadStarted,
      gate: projectReadGate,
    );
    final branchEvents = <SesoriVcsBranchUpdated>[];
    final branchSubscription = harness.composition.session.localWireEvents
        .where((event) => event is SesoriVcsBranchUpdated)
        .cast<SesoriVcsBranchUpdated>()
        .listen(branchEvents.add);
    addTearDown(branchSubscription.cancel);

    firstPlugin.emitEvent(const BridgeSseProjectUpdated());
    await projectReadStarted.future.timeout(const Duration(seconds: 2));
    firstPlugin.emitEvent(const BridgeSseVcsBranchUpdated());
    harness.plugins.last.emitEvent(const BridgeSseVcsBranchUpdated());

    try {
      await _waitFor(
        () => branchEvents.isNotEmpty,
        reason: "second plugin event while first plugin is reconciling",
        timeout: const Duration(milliseconds: 500),
      );
      expect(
        branchEvents,
        hasLength(1),
        reason: "the following event from the first plugin must remain ordered behind reconciliation",
      );
    } finally {
      projectReadGate.complete();
    }

    await _waitFor(
      () => branchEvents.length == 2,
      reason: "first plugin event after reconciliation",
    );
    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  test("a summary request marked not sent while its update waits is delivered stamped", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    final plugin = harness.plugins.single;
    await harness.database.projectsDao.insertProjectsIfMissing(projectIds: ["project"]);
    await harness.database.sessionDao.insertSession(
      fastMode: false,
      sessionId: "session",
      backendSessionId: "session",
      projectId: "project",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      lastAgent: null,
      lastAgentModel: null,
      pluginId: "one",
    );
    final started = Completer<void>();
    final gate = Completer<void>();
    // Another, not yet stored session's project read holds the plugin's
    // events behind it.
    const directory = "/projects/blocked";
    plugin
      ..activitySummaries = const [
        PluginProjectActivitySummary(
          id: directory,
          activeSessions: [PluginActiveSession(id: "blocker", awaitingInput: false)],
        ),
      ]
      ..currentProjectResult = const PluginProject(id: directory, directory: directory)
      ..getProjectStarted = started
      ..getProjectGate = gate;
    final delivered = harness.composition.session.localWireEvents
        .where((event) => event is SesoriMessageUpdated && event.info.id == "request")
        .cast<SesoriMessageUpdated>()
        .first;

    // The harness reports the request, naming no prompt, while earlier work
    // holds the plugin's events; the send marks it before the update leaves.
    plugin.emitEvent(const BridgeSseProjectUpdated());
    await started.future.timeout(const Duration(seconds: 2));
    plugin.emitEvent(
      const BridgeSseMessageUpdated(
        info: PluginMessage.user(
          promptId: null,
          invocation: null,
          id: "request",
          sessionID: "session",
          agent: null,
          time: PluginMessageTime(created: 1234, completed: null),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 200));
    const notSent = MessageHandoffNotSent(targetSessionId: "target", targetTitle: "Target");
    harness.composition.sessionRepository.markRequestNotSent(
      sessionId: "session",
      messageId: "request",
      notSent: notSent,
    );
    gate.complete();

    final event = await delivered.timeout(const Duration(seconds: 2));
    expect(switch (event.info) {
      MessageUser(:final handoff) => handoff,
      MessageAssistant() || MessageError() => fail("expected the user message"),
    }, notSent);

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  test("session upserts emitted during backend deletion stay suppressed", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    final plugin = harness.plugins.single;
    final deletionStarted = Completer<void>();
    final deletionGate = Completer<void>();
    plugin
      ..deleteSessionStarted = deletionStarted
      ..deleteSessionGate = deletionGate;
    final updates = <SesoriSessionUpdated>[];
    final updateSubscription = harness.composition.session.localWireEvents
        .where((event) => event is SesoriSessionUpdated)
        .cast<SesoriSessionUpdated>()
        .listen(updates.add);
    final laterEventDelivered = harness.composition.session.localWireEvents
        .where((event) => event is SesoriVcsBranchUpdated)
        .first;
    final deletion = _deleteEventSession(
      dispatcher: harness.composition.routedRequestDispatcher,
    );

    try {
      await deletionStarted.future.timeout(const Duration(seconds: 2));
      plugin.emitEvent(_lateSessionUpdate(pluginId: plugin.id));
      plugin.emitEvent(const BridgeSseVcsBranchUpdated());
      await _waitForCatalogTitle(database: harness.database, title: "Late title");
      await laterEventDelivered.timeout(const Duration(seconds: 2));

      expect(updates, isEmpty);
    } finally {
      if (!deletionGate.isCompleted) deletionGate.complete();
      expect((await deletion).status, 200);
      await updateSubscription.cancel();
      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
    }
  });

  test("queued session upserts are rechecked after deletion", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    final plugin = harness.plugins.single;
    final projectReadStarted = Completer<void>();
    final projectReadGate = Completer<void>();
    _configureBlockingProjectSummary(
      plugin: plugin,
      started: projectReadStarted,
      gate: projectReadGate,
    );
    final updates = <SesoriSessionUpdated>[];
    final updateSubscription = harness.composition.session.localWireEvents
        .where((event) => event is SesoriSessionUpdated)
        .cast<SesoriSessionUpdated>()
        .listen(updates.add);
    final laterEventDelivered = harness.composition.session.localWireEvents
        .where((event) => event is SesoriVcsBranchUpdated)
        .first;

    try {
      plugin.emitEvent(const BridgeSseProjectUpdated());
      await projectReadStarted.future.timeout(const Duration(seconds: 2));
      plugin.emitEvent(_lateSessionUpdate(pluginId: plugin.id));
      plugin.emitEvent(const BridgeSseVcsBranchUpdated());
      await _waitForCatalogTitle(database: harness.database, title: "Late title");
      expect(
        (await _deleteEventSession(dispatcher: harness.composition.routedRequestDispatcher)).status,
        200,
      );

      projectReadGate.complete();
      await laterEventDelivered.timeout(const Duration(seconds: 2));

      expect(updates, isEmpty);
    } finally {
      if (!projectReadGate.isCompleted) projectReadGate.complete();
      await updateSubscription.cancel();
      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
    }
  });

  test("a pin is announced as session.updated and survives a later backend update", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    final updates = harness.composition.session.localWireEvents
        .where((event) => event is SesoriSessionUpdated)
        .cast<SesoriSessionUpdated>();
    final pinnedUpdate = updates.first;

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "PATCH",
        "/session/pinned",
        body: jsonEncode(const SetSessionPinnedRequest(sessionId: "stable-session", pinned: true).toJson()),
      ),
    );
    expect(response.status, 200);
    final pinned = await pinnedUpdate.timeout(const Duration(seconds: 2));
    expect((pinned.info.id, pinned.info.pinned), ("stable-session", true));

    final backendUpdate = updates.firstWhere((event) => event.info.title == "Late title");
    harness.plugins.single.emitEvent(_lateSessionUpdate(pluginId: "one"));
    expect((await backendUpdate.timeout(const Duration(seconds: 2))).info.pinned, isTrue);

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  test("archiving a session publishes it as updated and a fresh projects summary without it", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    // A backend that keeps reporting the session waiting, as OpenCode does for
    // a request still pending in its own server.
    final plugin = harness.plugins.single
      ..activitySummaries = const [
        PluginProjectActivitySummary(
          id: "/repo",
          activeSessions: [PluginActiveSession(id: "backend-session", awaitingInput: true)],
        ),
      ];
    final summaries = <SesoriProjectsSummary>[];
    final summarySubscription = harness.composition.session.localWireEvents
        .where((event) => event is SesoriProjectsSummary)
        .cast<SesoriProjectsSummary>()
        .listen(summaries.add);
    addTearDown(summarySubscription.cancel);
    // Other devices' open lists and session pages learn the archive from it.
    final archivedUpdate = harness.composition.session.localWireEvents
        .where((event) => event is SesoriSessionUpdated)
        .cast<SesoriSessionUpdated>()
        .firstWhere((event) => event.info.id == "stable-session" && event.info.time?.archived != null);

    plugin.emitEvent(const BridgeSseProjectUpdated());
    await _waitFor(() => summaries.length == 1, reason: "the live summary");
    expect(summaries.single.projects.single.activeSessions.single.awaitingInput, isTrue);

    final response = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "PATCH",
        "/session/update/archive",
        body: jsonEncode(
          const UpdateSessionArchiveRequest(
            sessionId: "stable-session",
            archived: true,
            deleteWorktree: false,
            deleteBranch: false,
            force: false,
          ).toJson(),
        ),
      ),
    );
    expect(response.status, 200);
    await archivedUpdate.timeout(const Duration(seconds: 2));
    await _waitFor(() => summaries.length == 2, reason: "the post-archive summary");
    expect(summaries.last.projects.expand((project) => project.activeSessions), isEmpty);

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  group("a permission asked in a YOLO session (#879)", () {
    const ask = BridgeSsePermissionAsked(
      requestID: "ask",
      sessionID: "backend-session",
      displaySessionId: "backend-session",
      tool: "bash",
      description: "make build",
      allowAlways: true,
    );
    const replied = BridgeSsePermissionReplied(
      requestID: "ask",
      sessionID: "backend-session",
      displaySessionId: "backend-session",
      reply: "once",
    );

    Future<({_OrchestratorHarness harness, List<SesoriSseEvent> events, Future<void> runFuture})> start({
      required List<Duration> retryDelays,
    }) async {
      final relayServer = await TestRelayServer.start();
      final harness = await _OrchestratorHarness.create(
        pluginIds: const ["one"],
        relayUrl: "ws://127.0.0.1:${relayServer.port}",
        permissionRetryDelays: retryDelays,
      );
      addTearDown(() async {
        await harness.close();
        await relayServer.close();
      });
      final running = await startTestOrchestratorSession(session: harness.composition.session);
      await relayServer.nextClient();
      await harness.activatePlugins();
      await _insertEventSession(database: harness.database, pluginId: "one");
      final yolo = await _dispatch(
        dispatcher: harness.composition.routedRequestDispatcher,
        request: makeRequest(
          "PATCH",
          "/settings",
          body: jsonEncode(const BridgeSettingUpdate.yolo(enabled: true).toJson()),
        ),
      );
      expect(yolo.status, 200);
      final events = <SesoriSseEvent>[];
      final subscription = harness.composition.session.localWireEvents.listen(events.add);
      addTearDown(subscription.cancel);
      return (harness: harness, events: events, runFuture: running.stopped);
    }

    test("is approved once without being shown when the reply succeeds", () async {
      // Codex 0.176.0 sends every exec, file-change and permissions approval to
      // the client by default; a YOLO session must answer them without a prompt.
      final (:harness, :events, :runFuture) = await start(retryDelays: const [Duration.zero]);
      final plugin = harness.plugins.single;

      plugin.emitEvent(ask);
      await _waitFor(() => plugin.permissionReplies == 1, reason: "the approval");
      plugin.emitEvent(replied);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(plugin.permissionReplyValues, [PluginPermissionReply.once]);
      expect(events.whereType<SesoriPermissionAsked>(), isEmpty);
      expect(events.whereType<SesoriPermissionReplied>(), isEmpty);

      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
    });

    test("is retried, then shown, and its reply still reaches the clients", () async {
      final (:harness, :events, :runFuture) = await start(retryDelays: const [Duration.zero, Duration.zero]);
      final plugin = harness.plugins.single;
      plugin.permissionReplyFailures = 100;

      plugin.emitEvent(ask);
      await _waitFor(() => events.whereType<SesoriPermissionAsked>().isNotEmpty, reason: "the shown request");
      expect(plugin.permissionReplies, 3);
      final shown = events.whereType<SesoriPermissionAsked>().single;
      expect(shown.requestID, "ask");
      expect(shown.sessionID, "stable-session");

      // Asked again, YOLO now approves it; the clients that listed it still
      // need its reply.
      plugin.permissionReplyFailures = 0;
      plugin.emitEvent(ask);
      await _waitFor(() => plugin.permissionReplies == 4, reason: "the second approval");
      plugin.emitEvent(replied);
      await _waitFor(() => events.whereType<SesoriPermissionReplied>().isNotEmpty, reason: "the reply");

      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
    });

    test("asked while another approval is in flight, it is retried and shown when that approval fails", () async {
      final (:harness, :events, :runFuture) = await start(
        retryDelays: const [Duration(milliseconds: 300), Duration(milliseconds: 300)],
      );
      final plugin = harness.plugins.single;
      plugin
        ..permissionReplyFailures = 100
        ..pendingPermissionsResult = [
          const PluginPendingPermission(
            id: "ask",
            sessionID: "backend-session",
            displaySessionId: null,
            tool: "bash",
            description: "make build",
            allowAlways: true,
          ),
        ]
        ..permissionReplyStarted = Completer<void>()
        ..permissionReplyGate = Completer<void>();
      final snapshotApproving = plugin.permissionReplyStarted?.future;
      final gate = plugin.permissionReplyGate;

      // A client's pending read approves it first; its failure is not retried.
      final snapshot = _dispatch(
        dispatcher: harness.composition.routedRequestDispatcher,
        request: makeRequest(
          "POST",
          "/session/permissions",
          body: jsonEncode(const SessionIdRequest(sessionId: "stable-session").toJson()),
        ),
      );
      await snapshotApproving;
      plugin.emitEvent(ask);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      gate?.complete();
      expect((await snapshot).status, 200);

      await _waitFor(() => events.whereType<SesoriPermissionAsked>().isNotEmpty, reason: "the shown request");
      expect(plugin.permissionReplies, 3);

      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
    });

    test("listed to a client while YOLO is approving it, its reply reaches the client", () async {
      final (:harness, :events, :runFuture) = await start(retryDelays: const [Duration.zero]);
      final plugin = harness.plugins.single;
      plugin
        ..pendingPermissionsResult = [
          const PluginPendingPermission(
            id: "ask",
            sessionID: "backend-session",
            displaySessionId: null,
            tool: "bash",
            description: "make build",
            allowAlways: true,
          ),
        ]
        ..permissionReplyStarted = Completer<void>()
        ..permissionReplyGate = Completer<void>();
      final approving = plugin.permissionReplyStarted?.future;
      final gate = plugin.permissionReplyGate;

      plugin.emitEvent(ask);
      await approving;
      final snapshot = await _dispatch(
        dispatcher: harness.composition.routedRequestDispatcher,
        request: makeRequest(
          "POST",
          "/session/permissions",
          body: jsonEncode(const SessionIdRequest(sessionId: "stable-session").toJson()),
        ),
      );
      expect(snapshot.body, contains("ask"));
      gate?.complete();
      await _waitFor(() => plugin.lastReplyToPermissionRequestId == "ask", reason: "the approval");
      plugin.emitEvent(replied);

      await _waitFor(() => events.whereType<SesoriPermissionReplied>().isNotEmpty, reason: "the settlement");
      expect(plugin.permissionReplies, 1);

      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
    });

    test("answered during the retries, it is never shown", () async {
      final (:harness, :events, :runFuture) = await start(
        retryDelays: const [Duration(milliseconds: 200), Duration(milliseconds: 200)],
      );
      final plugin = harness.plugins.single;
      plugin.permissionReplyFailures = 100;

      plugin.emitEvent(ask);
      await _waitFor(() => plugin.permissionReplies == 1, reason: "the first approval");
      plugin.emitEvent(replied);
      await _waitFor(() => events.whereType<SesoriPermissionReplied>().isNotEmpty, reason: "the reply");
      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(plugin.permissionReplies, 1);
      expect(events.whereType<SesoriPermissionAsked>(), isEmpty);

      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
    });

    test("shutting down during the retries stops them", () async {
      final (:harness, :events, :runFuture) = await start(
        retryDelays: const [Duration(milliseconds: 200), Duration(milliseconds: 200)],
      );
      final plugin = harness.plugins.single;
      plugin.permissionReplyFailures = 100;

      plugin.emitEvent(ask);
      await _waitFor(() => plugin.permissionReplies == 1, reason: "the first approval");
      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(plugin.permissionReplies, 1);
      expect(events.whereType<SesoriPermissionAsked>(), isEmpty);
    });
  });

  test("an agent approval keeps a finished run awaiting input across a reconnect, and YOLO never answers it", () async {
    final relayServer = await TestRelayServer.start();
    final mcpServer = await SesoriMcpServer.bindLoopback();
    final grants = SesoriMcpGrantRepository(random: Random());
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
      sesoriMcpRequests: mcpServer.requests,
      sesoriMcpGrants: grants,
    );
    addTearDown(() async {
      await harness.close();
      await mcpServer.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    final socket = await relayServer.nextClient();
    final messages = StreamIterator<dynamic>(socket);
    final roomKey = await _exchangeRoomKey(socket: socket, messages: messages, connID: 405);
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    final tasks = ScheduledTaskRepository(dao: ScheduledTaskDao(database: harness.database));
    final task = await tasks.create(
      definition: const ScheduledTaskDefinition(
        name: "Nightly",
        prompt: ScheduledTaskPrompt.text(text: "Check the build"),
        projectId: "project",
        pluginId: "one",
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        dedicatedWorktree: false,
        schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 2, minute: 0)),
        timeZone: "UTC",
        missedRunPolicy: TaskMissedRunPolicy.runWhenBack,
        runMode: TaskRunMode.newSession(),
        approvalMode: TaskApprovalMode.ask,
      ),
      nextDueAt: DateTime.utc(2099),
      now: DateTime.utc(2026),
      command: null,
    );
    final yolo = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "PATCH",
        "/settings",
        body: jsonEncode(const BridgeSettingUpdate.yolo(enabled: true).toJson()),
      ),
    );
    expect(yolo.status, 200);
    final events = <SesoriSseEvent>[];
    final subscription = harness.composition.session.localWireEvents.listen(events.add);
    addTearDown(subscription.cancel);
    bool awaiting(SesoriProjectsSummary summary) => summary.projects
        .expand((project) => project.activeSessions)
        .any((session) => session.id == "stable-session" && session.awaitingInput);

    // The run has finished: the harness reports no active session.
    final token = grants.mint(pluginId: "one", groups: SesoriToolGroupIds.all.toSet());
    grants.bind(token: token, backendSessionId: "backend-session");
    final proposal = await http.post(
      mcpServer.url,
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $token"},
      body: jsonEncode({
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {
          "name": "pause_task",
          "arguments": {"task_id": task.id},
        },
      }),
    );
    expect(proposal.body, contains("Sent to the user for approval"));
    await _waitFor(
      () => events.whereType<SesoriProjectsSummary>().any(awaiting),
      reason: "the summary marking the session awaiting",
    );
    final asked = events.whereType<SesoriPermissionAsked>().single;
    expect(asked.sessionID, "stable-session");
    expect(asked.tool, "Sesori: pause task");
    expect(asked.allowAlways, isFalse);

    // The session screen lists it beside the harness's own requests.
    final pending = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "POST",
        "/session/permissions",
        body: jsonEncode(const SessionIdRequest(sessionId: "stable-session").toJson()),
      ),
    );
    expect(pending.body, contains(asked.requestID));

    // A reconnecting phone's first summary still lists it.
    final summariesBefore = events.whereType<SesoriProjectsSummary>().length;
    await _sendEncryptedRelayMessage(
      socket: socket,
      connID: 405,
      roomKey: roomKey,
      message: const RelayMessage.sseSubscribe(path: "/events"),
    );
    await _waitFor(
      () => events.whereType<SesoriProjectsSummary>().length > summariesBefore,
      reason: "the reconnect summary",
    );
    expect(awaiting(events.whereType<SesoriProjectsSummary>().last), isTrue);

    // YOLO is on, yet nothing answered the request.
    expect(events.whereType<SesoriPermissionReplied>(), isEmpty);
    expect((await tasks.get(taskId: task.id))?.enabled, isTrue);

    final reply = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "POST",
        "/permission/reply",
        body: jsonEncode(
          ReplyToPermissionRequest(
            requestId: asked.requestID,
            sessionId: "stable-session",
            reply: PermissionReply.once,
          ).toJson(),
        ),
      ),
    );
    expect(reply.status, 200);
    expect((await tasks.get(taskId: task.id))?.enabled, isFalse);
    await _waitFor(
      () =>
          events.whereType<SesoriPermissionReplied>().isNotEmpty &&
          !awaiting(events.whereType<SesoriProjectsSummary>().last),
      reason: "the reply and a summary without the request",
    );

    // Sesori tells the quiet session the answer, as a notice the user did not send.
    final plugin = harness.plugins.single;
    await _waitFor(() => plugin.sentPromptIds.isNotEmpty, reason: "the outcome notice");
    final noticeText = [
      for (final part in plugin.lastSendPromptParts ?? const <PluginPromptPart>[])
        if (part case PluginPromptPartText(:final text)) text,
    ].join();
    expect(noticeText, contains("[SESORI NOTICE]"));
    expect(noticeText, contains("You allowed pausing “Nightly”."));
    final lastUserMessageAt = (await harness.database.sessionDao.getSession(
      sessionId: "stable-session",
    ))?.lastUserMessageAt;
    plugin.emitEvent(
      BridgeSseMessageUpdated(
        info: PluginMessage.user(
          promptId: plugin.sentPromptIds.single,
          invocation: null,
          id: "notice-echo",
          sessionID: "backend-session",
          agent: null,
          time: const PluginMessageTime(created: 4102444800000, completed: null),
        ),
      ),
    );
    await _waitFor(
      () => events.any(
        (event) => switch (event) {
          SesoriMessageUpdated(info: MessageAssistant(id: "notice-echo", sender: MessageSender.sesori)) => true,
          _ => false,
        },
      ),
      reason: "the notice echo as a Sesori row",
    );
    expect(
      (await harness.database.sessionDao.getSession(sessionId: "stable-session"))?.lastUserMessageAt,
      lastUserMessageAt,
    );

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
    await messages.cancel();
  });

  test("a page an agent sends asks the user as a question, and closing it tells the session", () async {
    final relayServer = await TestRelayServer.start();
    final mcpServer = await SesoriMcpServer.bindLoopback();
    final grants = SesoriMcpGrantRepository(random: Random());
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
      sesoriMcpRequests: mcpServer.requests,
      sesoriMcpGrants: grants,
    );
    addTearDown(() async {
      await harness.close();
      await mcpServer.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    final socket = await relayServer.nextClient();
    final messages = StreamIterator<dynamic>(socket);
    await _exchangeRoomKey(socket: socket, messages: messages, connID: 406);
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    final events = <SesoriSseEvent>[];
    final subscription = harness.composition.session.localWireEvents.listen(events.add);
    addTearDown(subscription.cancel);
    bool awaiting(SesoriProjectsSummary summary) => summary.projects
        .expand((project) => project.activeSessions)
        .any((session) => session.id == "stable-session" && session.awaitingInput);

    final token = grants.mint(pluginId: "one", groups: SesoriToolGroupIds.all.toSet());
    grants.bind(token: token, backendSessionId: "backend-session");
    final sent = await http.post(
      mcpServer.url,
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $token"},
      body: jsonEncode({
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {
          "name": "send_page",
          "arguments": {
            "title": "Release plan",
            "sections": [
              {
                "questions": [
                  {"id": "q1", "title": "Anything else?", "kind": "text"},
                ],
              },
            ],
          },
        },
      }),
    );
    expect(sent.body, contains("Sent “Release plan” to the user."));
    await _waitFor(
      () => events.whereType<SesoriProjectsSummary>().any(awaiting),
      reason: "the summary marking the session awaiting",
    );
    final asked = events.whereType<SesoriQuestionAsked>().single;
    expect(asked.sessionID, "stable-session");
    expect(asked.interactionKind, QuestionInteractionKind.page);

    final dismissed = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "POST",
        "/question/reject",
        body: jsonEncode(RejectQuestionRequest(requestId: asked.id, sessionId: "stable-session").toJson()),
      ),
    );
    expect(dismissed.status, 200);
    await _waitFor(
      () =>
          events.whereType<SesoriQuestionRejected>().any((event) => event.requestID == asked.id) &&
          !awaiting(events.whereType<SesoriProjectsSummary>().last),
      reason: "the rejection and a summary without the page",
    );
    final plugin = harness.plugins.single;
    await _waitFor(() => plugin.sentPromptIds.isNotEmpty, reason: "the dismissal notice");
    final noticeText = [
      for (final part in plugin.lastSendPromptParts ?? const <PluginPromptPart>[])
        if (part case PluginPromptPartText(:final text)) text,
    ].join();
    expect(noticeText, contains("You closed “Release plan” without answering."));

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
    await messages.cancel();
  });

  test("a submitted page tells the session, and its notice line links back to the page", () async {
    final relayServer = await TestRelayServer.start();
    final mcpServer = await SesoriMcpServer.bindLoopback();
    final grants = SesoriMcpGrantRepository(random: Random());
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
      sesoriMcpRequests: mcpServer.requests,
      sesoriMcpGrants: grants,
    );
    addTearDown(() async {
      await harness.close();
      await mcpServer.close();
      await relayServer.close();
    });
    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    final socket = await relayServer.nextClient();
    final messages = StreamIterator<dynamic>(socket);
    await _exchangeRoomKey(socket: socket, messages: messages, connID: 407);
    await harness.activatePlugins();
    await _insertEventSession(database: harness.database, pluginId: "one");
    final events = <SesoriSseEvent>[];
    final subscription = harness.composition.session.localWireEvents.listen(events.add);
    addTearDown(subscription.cancel);

    final token = grants.mint(pluginId: "one", groups: SesoriToolGroupIds.all.toSet());
    grants.bind(token: token, backendSessionId: "backend-session");
    await http.post(
      mcpServer.url,
      headers: {"Content-Type": "application/json", "Authorization": "Bearer $token"},
      body: jsonEncode({
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {
          "name": "send_page",
          "arguments": {
            "title": "Release plan",
            "sections": [
              {
                "questions": [
                  {"id": "q1", "title": "Ship date?", "kind": "text", "required": true},
                ],
              },
            ],
          },
        },
      }),
    );
    await _waitFor(() => events.whereType<SesoriQuestionAsked>().isNotEmpty, reason: "the page marker");
    final asked = events.whereType<SesoriQuestionAsked>().single;

    final submitted = await _dispatch(
      dispatcher: harness.composition.routedRequestDispatcher,
      request: makeRequest(
        "POST",
        "/page/submit",
        body: jsonEncode(
          SubmitPageRequest(
            requestId: asked.id,
            sessionId: "stable-session",
            answers: const [
              PageAnswer(
                questionId: "q1",
                value: PageAnswerValue.text(text: "Friday"),
                note: null,
              ),
            ],
            note: null,
          ).toJson(),
        ),
      ),
    );
    expect(submitted.status, 200);
    expect(
      PageSubmitResult.fromJson(jsonDecodeMap(submitted.body ?? fail("missing body"))),
      const PageSubmitResult.accepted(),
    );

    final plugin = harness.plugins.single;
    await _waitFor(() => plugin.sentPromptIds.isNotEmpty, reason: "the answer notice");
    final noticeText = [
      for (final part in plugin.lastSendPromptParts ?? const <PluginPromptPart>[])
        if (part case PluginPromptPartText(:final text)) text,
    ].join();
    expect(noticeText, contains("[SESORI PAGE] ${asked.id}"));
    expect(noticeText, contains("“Friday”"));

    // The harness echoes the notice back; the wire shows its summary and the page.
    plugin.emitEvent(
      BridgeSseMessagePartUpdated(
        part: PluginMessagePart.text(
          id: "notice-part",
          sessionID: "backend-session",
          messageID: "notice-echo",
          text: noticeText,
        ),
      ),
    );
    await _waitFor(
      () => events.any((event) => event is SesoriMessagePartUpdated && event.part.id == "notice-part"),
      reason: "the echoed notice part",
    );
    final echoed = events.whereType<SesoriMessagePartUpdated>().singleWhere((event) => event.part.id == "notice-part");
    expect(
      echoed.part,
      isA<MessagePartText>()
          .having((part) => part.text, "text", "You wrote “Friday”.")
          .having((part) => part.noticePageRequestId, "noticePageRequestId", asked.id),
    );

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
    await messages.cancel();
  });

  test("aggregate project summaries are built and delivered in trigger order across plugins", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one", "two"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });

    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();
    final subscribed = harness.composition.session.localWireEvents.firstWhere(
      (event) => event is SesoriVcsBranchUpdated,
    );
    harness.plugins.last.emitEvent(const BridgeSseVcsBranchUpdated());
    await subscribed.timeout(const Duration(seconds: 2));

    const directory = "/projects/one";
    const oldSession = PluginSession(
      id: "old-session",
      projectID: directory,
      directory: directory,
      parentID: null,
      title: "Old session",
      time: PluginSessionTime(created: 1, updated: 1, archived: null),
    );
    const newSession = PluginSession(
      id: "new-session",
      projectID: directory,
      directory: directory,
      parentID: null,
      title: "New session",
      time: PluginSessionTime(created: 2, updated: 2, archived: null),
    );
    final firstPlugin = harness.plugins.first;
    final firstReadBlocked = Completer<void>();
    final releaseFirstRead = Completer<void>();
    firstPlugin
      ..activitySummaries = const [
        PluginProjectActivitySummary(
          id: directory,
          activeSessions: [PluginActiveSession(id: "old-session", awaitingInput: false)],
        ),
      ]
      ..currentProjectResult = const PluginProject(id: directory, directory: directory)
      ..sessionsResult = const [oldSession, newSession]
      ..getProjectStarted = firstReadBlocked
      ..getProjectGate = releaseFirstRead;
    final summaries = <SesoriProjectsSummary>[];
    final summarySubscription = harness.composition.session.localWireEvents
        .where((event) => event is SesoriProjectsSummary)
        .cast<SesoriProjectsSummary>()
        .listen(summaries.add);
    addTearDown(summarySubscription.cancel);

    firstPlugin.emitEvent(const BridgeSseProjectUpdated());
    await firstReadBlocked.future.timeout(const Duration(seconds: 2));

    final secondReadStarted = Completer<void>();
    firstPlugin
      ..activitySummaries = const [
        PluginProjectActivitySummary(
          id: directory,
          activeSessions: [PluginActiveSession(id: "new-session", awaitingInput: true)],
        ),
      ]
      ..activeSummaryReadStarted = secondReadStarted;
    harness.plugins.last.emitEvent(const BridgeSseProjectUpdated());

    var secondReadStartedWhileFirstWasBlocked = false;
    unawaited(
      secondReadStarted.future.then((_) {
        secondReadStartedWhileFirstWasBlocked = !releaseFirstRead.isCompleted;
        if (!releaseFirstRead.isCompleted) releaseFirstRead.complete();
      }),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!releaseFirstRead.isCompleted) releaseFirstRead.complete();

    await _waitFor(() => summaries.length == 2, reason: "both project summaries");
    expect(secondReadStartedWhileFirstWasBlocked, isFalse);
    expect(
      summaries.map((summary) => summary.projects.single.activeSessions.single.awaitingInput),
      [false, true],
    );

    await harness.composition.session.cancel();
    await runFuture.timeout(const Duration(seconds: 5));
  });

  test("initial SSE summary is detached and reserves summary delivery order", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });

    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    final socket = await relayServer.nextClient();
    final messages = StreamIterator<dynamic>(socket);
    final roomKey = await _exchangeRoomKey(
      socket: socket,
      messages: messages,
      connID: 404,
    );
    await harness.activatePlugins();

    const directory = "/projects/subscription-order";
    const oldSession = PluginSession(
      id: "initial-session",
      projectID: directory,
      directory: directory,
      parentID: null,
      title: "Initial session",
      time: PluginSessionTime(created: 1, updated: 1, archived: null),
    );
    const newSession = PluginSession(
      id: "later-session",
      projectID: directory,
      directory: directory,
      parentID: null,
      title: "Later session",
      time: PluginSessionTime(created: 2, updated: 2, archived: null),
    );
    final plugin = harness.plugins.single;
    final initialReadStarted = Completer<void>();
    final releaseInitialRead = Completer<void>();
    plugin
      ..activitySummaries = const [
        PluginProjectActivitySummary(
          id: directory,
          activeSessions: [PluginActiveSession(id: "initial-session", awaitingInput: false)],
        ),
      ]
      ..currentProjectResult = const PluginProject(id: directory, directory: directory)
      ..sessionsResult = const [oldSession, newSession]
      ..getProjectStarted = initialReadStarted
      ..getProjectGate = releaseInitialRead;
    final summaries = <SesoriProjectsSummary>[];
    final summarySubscription = harness.composition.session.localWireEvents
        .where((event) => event is SesoriProjectsSummary)
        .cast<SesoriProjectsSummary>()
        .listen(summaries.add);

    try {
      await _sendEncryptedRelayMessage(
        socket: socket,
        connID: 404,
        roomKey: roomKey,
        message: const RelayMessage.sseSubscribe(path: "/events"),
      );
      await initialReadStarted.future.timeout(const Duration(seconds: 2));

      final laterReadStarted = Completer<void>();
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: directory,
            activeSessions: [PluginActiveSession(id: "later-session", awaitingInput: true)],
          ),
        ]
        ..activeSummaryReadStarted = laterReadStarted;
      plugin.emitEvent(const BridgeSseProjectUpdated());
      await _sendEncryptedRelayMessage(
        socket: socket,
        connID: 404,
        roomKey: roomKey,
        message: const RelayMessage.sessionView(sessionId: "relay-remains-responsive"),
      );

      try {
        await _waitFor(
          () => harness.composition.sessionViewTracker.isViewed(sessionId: "relay-remains-responsive"),
          reason: "relay control while initial summary is blocked",
          timeout: const Duration(milliseconds: 500),
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(
          laterReadStarted.isCompleted,
          isFalse,
          reason: "the later summary must wait behind the already-enqueued initial build",
        );
      } finally {
        if (!releaseInitialRead.isCompleted) releaseInitialRead.complete();
      }

      await laterReadStarted.future.timeout(const Duration(seconds: 2));
      await _waitFor(() => summaries.length == 2, reason: "initial and later summaries");
      expect(
        summaries.map((summary) => summary.projects.single.activeSessions.single.awaitingInput),
        [false, true],
      );
    } finally {
      if (!releaseInitialRead.isCompleted) releaseInitialRead.complete();
      await summarySubscription.cancel();
      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
      await messages.cancel();
    }
  });

  test("shutdown drains a detached initial summary without broadcasting it late", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });

    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    final socket = await relayServer.nextClient();
    final messages = StreamIterator<dynamic>(socket);
    final roomKey = await _exchangeRoomKey(
      socket: socket,
      messages: messages,
      connID: 405,
    );
    await harness.activatePlugins();
    final summaryStarted = Completer<void>();
    final summaryGate = Completer<void>();
    _configureBlockingProjectSummary(
      plugin: harness.plugins.single,
      started: summaryStarted,
      gate: summaryGate,
    );
    final summaries = <SesoriProjectsSummary>[];
    final summarySubscription = harness.composition.session.localWireEvents
        .where((event) => event is SesoriProjectsSummary)
        .cast<SesoriProjectsSummary>()
        .listen(summaries.add);
    var stopped = false;
    runFuture.then((_) => stopped = true).ignore();

    try {
      await _sendEncryptedRelayMessage(
        socket: socket,
        connID: 405,
        roomKey: roomKey,
        message: const RelayMessage.sseSubscribe(path: "/events"),
      );
      await summaryStarted.future.timeout(const Duration(seconds: 2));

      await harness.composition.session.cancel();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(stopped, isFalse);

      summaryGate.complete();
      await runFuture.timeout(const Duration(seconds: 5));
      expect(summaries, isEmpty);
    } finally {
      if (!summaryGate.isCompleted) summaryGate.complete();
      await summarySubscription.cancel();
      await harness.composition.session.cancel();
      await runFuture.timeout(const Duration(seconds: 5));
      await messages.cancel();
    }
  });

  test("shutdown drains in-flight post-normalization work", () async {
    final relayServer = await TestRelayServer.start();
    final harness = await _OrchestratorHarness.create(
      pluginIds: const ["one", "two"],
      relayUrl: "ws://127.0.0.1:${relayServer.port}",
    );
    addTearDown(() async {
      await harness.close();
      await relayServer.close();
    });

    final running = await startTestOrchestratorSession(session: harness.composition.session);
    final runFuture = running.stopped;
    await relayServer.nextClient();
    await harness.activatePlugins();

    final projectReadStarted = Completer<void>();
    final projectReadGate = Completer<void>();
    _configureBlockingProjectSummary(
      plugin: harness.plugins.first,
      started: projectReadStarted,
      gate: projectReadGate,
    );
    harness.plugins.first.emitEvent(const BridgeSseProjectUpdated());
    await projectReadStarted.future.timeout(const Duration(seconds: 2));

    var runCompleted = false;
    unawaited(runFuture.whenComplete(() => runCompleted = true));
    try {
      await harness.composition.session.cancel();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(runCompleted, isFalse);
    } finally {
      projectReadGate.complete();
    }
    await runFuture.timeout(const Duration(seconds: 5));
  });
}

Future<RelayResponse> _dispatch({
  required RoutedRequestDispatcher dispatcher,
  required RelayRequest request,
}) async {
  final result = dispatcher.dispatch(request: request);
  if (result case final RoutedRequestAccepted accepted) {
    return await accepted.pendingRequest.completion;
  }
  throw StateError("route was rejected during test setup");
}

SessionAutoContinuationView _responseContinuation({required RelayResponse response}) =>
    Session.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))).autoContinuation ??
    fail("the session response has no auto-continuation");

Future<SessionAutoContinuationView> _setContinuationOverRelay({
  required WebSocket socket,
  required StreamIterator<dynamic> messages,
  required List<int> roomKey,
  required int connId,
  required bool enabled,
  required String requestId,
}) async {
  await _sendEncryptedRelayMessage(
    socket: socket,
    connID: connId,
    roomKey: roomKey,
    message: RelayMessage.request(
      id: requestId,
      method: "PATCH",
      path: "/session/auto-continuation",
      headers: const {},
      body: jsonEncode(SetSessionAutoContinuationRequest(sessionId: "stable-session", enabled: enabled).toJson()),
    ),
  );
  SessionAutoContinuationView? responseView;
  final clientViews = <int, SessionAutoContinuationView>{};
  while (responseView == null || clientViews.length < 2) {
    if (!await messages.moveNext().timeout(const Duration(seconds: 5))) {
      fail("Relay closed before both clients received the continuation update");
    }
    final frame = messages.current;
    if (frame is! List<int> || frame.length < 2) continue;
    final recipient = frame[0] << 8 | frame[1];
    final message = await _decryptRelayMessage(payload: frame.sublist(2), key: SecretKey(roomKey));
    if (message is RelayResponse && message.id == requestId) {
      expect(recipient, connId);
      expect(message.status, 200);
      responseView = _responseContinuation(response: message);
    } else if (message is RelaySseEvent) {
      final payload = jsonDecodeMap(message.data)["payload"] as Map<String, dynamic>;
      final event = SesoriSseEvent.fromJson({
        ...payload["properties"] as Map<String, dynamic>,
        "type": payload["type"],
      });
      if (event is SesoriSessionUpdated && event.info.id == "stable-session") {
        final view = event.info.autoContinuation ?? fail("the session update has no auto-continuation");
        if (view.enabled == enabled) clientViews[recipient] = view;
      }
    }
  }
  expect(responseView.enabled, enabled);
  expect(clientViews.keys.toSet(), {101, 202});
  expect(clientViews.values, everyElement(responseView));
  return responseView;
}

Future<RelayResponse> _deleteEventSession({required RoutedRequestDispatcher dispatcher}) {
  return _dispatch(
    dispatcher: dispatcher,
    request: makeRequest(
      "DELETE",
      "/session/delete",
      body: jsonEncode(
        const DeleteSessionRequest(
          sessionId: "stable-session",
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ).toJson(),
      ),
    ),
  );
}

Future<void> _insertEventSession({required AppDatabase database, required String pluginId}) async {
  await database.projectsDao.insertProjectsIfMissing(projectIds: ["project"]);
  await database.sessionDao.insertSession(
    fastMode: false,
    pluginId: pluginId,
    sessionId: "stable-session",
    backendSessionId: "backend-session",
    projectId: "project",
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    lastAgent: null,
    lastAgentModel: null,
  );
}

BridgeSseSessionUpdated _lateSessionUpdate({required String pluginId}) {
  return BridgeSseSessionUpdated(
    info: Session(
      approvalOverride: null,
      autoContinuation: null,
      id: "backend-session",
      pluginId: pluginId,
      projectID: "project",
      directory: "/repo",
      parentID: null,
      title: "Late title",
      time: const SessionTime(created: 1, updated: 2, archived: null),
      promptDefaults: null,
      lastUserActivityAt: null,
      branchName: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    ).toJson(),
    titleChanged: true,
  );
}

Future<void> _waitForCatalogTitle({required AppDatabase database, required String title}) async {
  final timeoutAt = DateTime.now().add(const Duration(seconds: 2));
  while ((await database.sessionDao.getSession(sessionId: "stable-session"))?.catalogTitle != title) {
    if (DateTime.now().isAfter(timeoutAt)) fail("Timed out waiting for the session projection");
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

void _configureBlockingProjectSummary({
  required _SourcedPlugin plugin,
  required Completer<void> started,
  required Completer<void> gate,
}) {
  const directory = "/projects/blocked";
  plugin
    ..activitySummaries = const [
      PluginProjectActivitySummary(
        id: directory,
        activeSessions: [PluginActiveSession(id: "session", awaitingInput: false)],
      ),
    ]
    ..currentProjectResult = const PluginProject(id: directory, directory: directory)
    ..sessionsResult = const [
      PluginSession(
        id: "session",
        projectID: directory,
        directory: directory,
        parentID: null,
        title: "Session",
        time: PluginSessionTime(created: 1, updated: 1, archived: null),
      ),
    ]
    ..getProjectStarted = started
    ..getProjectGate = gate;
}

Future<void> _waitFor(
  bool Function() condition, {
  required String reason,
  Duration timeout = const Duration(seconds: 5),
}) async {
  final timeoutAt = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(timeoutAt)) {
      fail("Timed out waiting for $reason");
    }
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}

Future<List<int>> _exchangeRoomKey({
  required WebSocket socket,
  required StreamIterator<dynamic> messages,
  required int connID,
}) async {
  final crypto = RelayCryptoService();
  final phoneKeyPair = await crypto.generateKeyPair();
  final phonePublicKey = await phoneKeyPair.extractPublicKey();
  _sendRelayPayload(
    socket: socket,
    connID: connID,
    payload: utf8.encode(
      jsonEncode(
        RelayMessage.keyExchange(
          publicKey: base64Url.encode(phonePublicKey.bytes).replaceAll("=", ""),
          deviceKey: null,
          signature: null,
        ).toJson(),
      ),
    ),
  );

  final response = await _nextRelayPayload(messages: messages, connID: connID);
  expect(response, hasLength(greaterThan(32)));
  final bridgePublicKey = SimplePublicKey(
    response.sublist(0, 32),
    type: KeyPairType.x25519,
  );
  final sharedSecret = await crypto.deriveSharedSecret(
    phoneKeyPair,
    peerPublicKey: bridgePublicKey,
  );
  final ephemeralKey = await crypto.deriveEncryptionKey(sharedSecret);
  final ready = await _decryptRelayMessage(
    payload: response.sublist(32),
    key: ephemeralKey,
  );
  expect(ready, isA<RelayReady>());
  return base64Url.decode(base64Url.normalize((ready as RelayReady).roomKey));
}

Future<void> _resumePhone({
  required WebSocket socket,
  required StreamIterator<dynamic> messages,
  required int connID,
  required List<int> roomKey,
}) async {
  await _sendEncryptedRelayMessage(
    socket: socket,
    connID: connID,
    roomKey: roomKey,
    message: const RelayMessage.resume(),
  );
  final response = await _nextRelayPayload(messages: messages, connID: connID);
  final acknowledgement = await _decryptRelayMessage(
    payload: response,
    key: SecretKey(List<int>.from(roomKey)),
  );
  expect(acknowledgement, isA<RelayResumeAck>());
}

Future<void> _sendEncryptedRelayMessage({
  required WebSocket socket,
  required int connID,
  required List<int> roomKey,
  required RelayMessage message,
}) async {
  final encryptor = RelayCryptoService().createSessionEncryptor(
    SecretKey(List<int>.from(roomKey)),
  );
  final payload = await frame(
    utf8.encode(jsonEncode(message.toJson())),
    encryptor: encryptor,
  );
  _sendRelayPayload(socket: socket, connID: connID, payload: payload);
}

Future<RelayMessage> _decryptRelayMessage({
  required List<int> payload,
  required SecretKey key,
}) async {
  final decryptor = RelayCryptoService().createSessionEncryptor(key);
  final decrypted = await unframe(payload, encryptor: decryptor);
  return RelayMessage.fromJson(jsonDecodeMap(utf8.decode(decrypted)));
}

void _sendRelayPayload({
  required WebSocket socket,
  required int connID,
  required List<int> payload,
}) {
  socket.add(<int>[connID >> 8, connID & 0xFF, ...payload]);
}

Future<List<int>> _nextRelayPayload({
  required StreamIterator<dynamic> messages,
  required int connID,
}) async {
  while (await messages.moveNext().timeout(const Duration(seconds: 5))) {
    final message = messages.current;
    if (message is! List<int> || message.length < 2) continue;
    final messageConnID = message[0] << 8 | message[1];
    if (messageConnID == connID) return message.sublist(2);
  }
  throw StateError("Relay socket closed before the expected bridge payload");
}

class const _OrchestratorHarness({
  required final List<_SourcedPlugin> plugins,
  required final PluginLifecycleService lifecycleService,
  required final OrchestratorComposition composition,
  required final BridgeRuntime runtime,
  required final AppDatabase database,
  required final http.Client httpClient,
}) {
  static Future<_OrchestratorHarness> create({
    required List<String> pluginIds,
    String relayUrl = "ws://127.0.0.1:1",
    Stream<SesoriMcpInboundRequest> sesoriMcpRequests = const Stream.empty(),
    SesoriMcpGrantRepository? sesoriMcpGrants,
    DesktopUpdateRestartService? desktopUpdateRestartService,
    HostUpdateService? hostUpdateService,
    List<Duration> permissionRetryDelays = PermissionApprovalRetryService.defaultRetryDelays,
  }) => createWithDatabase(
    pluginIds: pluginIds,
    relayUrl: relayUrl,
    database: createTestDatabase(),
    sesoriMcpRequests: sesoriMcpRequests,
    sesoriMcpGrants: sesoriMcpGrants,
    desktopUpdateRestartService: desktopUpdateRestartService,
    hostUpdateService: hostUpdateService,
    permissionRetryDelays: permissionRetryDelays,
  );

  static Future<_OrchestratorHarness> createWithDatabase({
    required List<String> pluginIds,
    required String relayUrl,
    required AppDatabase database,
    http.Client? client,
    Stream<SesoriMcpInboundRequest> sesoriMcpRequests = const Stream.empty(),
    SesoriMcpGrantRepository? sesoriMcpGrants,
    DesktopUpdateRestartService? desktopUpdateRestartService,
    HostUpdateService? hostUpdateService,
    List<Duration> permissionRetryDelays = PermissionApprovalRetryService.defaultRetryDelays,
  }) async {
    final plugins = [for (final id in pluginIds) _SourcedPlugin(id)];
    final lifecycleService = await createPluginLifecycleService(plugins: plugins);
    final httpClient = client ?? http.Client();
    final failureReporter = FakeFailureReporter();
    final testChatHistory = createTestChatHistory();
    final composition = Orchestrator(
      leftBehindProcesses: FakeLeftBehindProcesses(),
      sleepPreventionService: createTestSleepPreventionService(
        bridgeSettingsRepository: null,
        wakeLockRepository: null,
      ),
      connectionNotificationPolicies: const Stream.empty(),
      config: BridgeConfig(
        relayURL: relayUrl,
        authBackendURL: "https://api.sesori.test",
        sseReplayWindow: const Duration(minutes: 1),
        yolo: false,
        updatesItself: false,
        isOfficialInstall: false,
      ),
      client: RelayClient(
        relayURL: relayUrl,
        accessTokenProvider: FakeAccessTokenProvider(),
        bridgeIdProvider: FakeBridgeIdProvider(),
      ),
      pluginLifecycleRepository: lifecycleRepositoryForLifecycleService(service: lifecycleService),
      pluginLifecycleService: lifecycleService,
      pluginRuntime: runtimeForLifecycleService(service: lifecycleService),
      bridgeSettingsRepository: settingsRepositoryForLifecycleService(service: lifecycleService),
      clock: const ServerClock(),
      database: database,
      chatHistoryDatabase: testChatHistory.database,
      attachmentSpillStorage: testChatHistory.spillStorage,
      archivedSessionStorage: testChatHistory.archivedStorage,
      httpClient: httpClient,
      processRunner: NoopProcessRunner(),
      prMonitorProcessRunner: NoopProcessRunner(),
      accessTokenProvider: FakeAccessTokenProvider(),
      tokenRefresher: FakeTokenRefresher(token: "token"),
      bridgeRegistrationService: createFakeBridgeRegistrationService(),
      identityKeyPair: await RelayCryptoService().generateIdentityKeyPair(),
      deviceKeyDirectory: FakeDeviceKeyDirectoryRepository(),
      failureReporter: failureReporter,
      filesystemAccessOk: true,
      bridgeKind: BridgeKind.cli,
      statusNotifier: null,
      desktopUpdateRestartService: desktopUpdateRestartService,
      hostUpdateService: hostUpdateService ?? idleHostUpdateService(),
      startupRetryService: BridgeStartupRetryService(),
      sesoriMcpRequests: sesoriMcpRequests,
      sesoriMcpGrants: sesoriMcpGrants ?? SesoriMcpGrantRepository(random: Random()),
      skillBundles: temporarySkillBundles(),
      sesoriProfiles: await loadTestSesoriProfiles(database: database),
      sesoriAgents: await loadTestSesoriAgents(database: database),
      persistentSecrets: await loadTestPersistentSecrets(database: database),
      addedMcpServers: await loadTestAddedMcpServers(database: database),
      reconnectBackoff: ReconnectBackoffPolicy.standard,
      permissionRetryDelays: permissionRetryDelays,
    ).create();
    final runtime = BridgeRuntime(
      database: database,
      chatHistoryDatabase: testChatHistory.database,
      failureReporter: failureReporter,
      composition: composition,
    );
    return _OrchestratorHarness(
      plugins: plugins,
      lifecycleService: lifecycleService,
      composition: composition,
      runtime: runtime,
      database: database,
      httpClient: httpClient,
    );
  }

  Future<void> close() async {
    await composition.session.cancel();
    await runtime.close();
    await lifecycleService.dispose();
    httpClient.close();
    for (final plugin in plugins) {
      await plugin.closeEvents();
    }
  }

  Future<void> activatePlugins() async {
    for (final plugin in plugins) {
      await activateTestPlugin(service: lifecycleService, pluginId: plugin.id);
    }

    final ready = Completer<void>();
    final subscription = composition.session.localWireEvents.where((event) => event is SesoriVcsBranchUpdated).listen((
      _,
    ) {
      if (!ready.isCompleted) ready.complete();
    });
    try {
      for (var attempt = 0; attempt < 200 && !ready.isCompleted; attempt++) {
        plugins.first.emitEvent(const BridgeSseVcsBranchUpdated());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      if (!ready.isCompleted) throw TimeoutException("Plugin event subscription did not start");
    } finally {
      await subscription.cancel();
    }
  }
}

class _SourcedPlugin(final String pluginId) extends FakeBridgePlugin {
  Completer<void>? getProjectStarted;
  Completer<void>? getProjectGate;
  Completer<void>? activeSummaryReadStarted;
  Completer<void>? deleteSessionStarted;
  Completer<void>? deleteSessionGate;
  List<PluginProjectActivitySummary> activitySummaries = const [];
  PluginSessionReadiness quotaReadiness = PluginSessionReadiness.unavailable;
  final List<String> sentPromptIds = [];
  int permissionReplyFailures = 0;
  int permissionReplies = 0;
  final List<PluginPermissionReply> permissionReplyValues = [];
  Completer<void>? permissionReplyStarted;
  Completer<void>? permissionReplyGate;

  @override
  String get id => pluginId;

  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) async {
    permissionReplies++;
    permissionReplyValues.add(reply);
    permissionReplyStarted?.complete();
    permissionReplyStarted = null;
    final gate = permissionReplyGate;
    permissionReplyGate = null;
    if (gate != null) await gate.future;
    if (permissionReplyFailures > 0) {
      permissionReplyFailures--;
      throw StateError("backend unreachable");
    }
    await super.replyToPermission(requestId: requestId, sessionId: sessionId, reply: reply);
  }

  @override
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async => quotaReadiness;

  @override
  Future<void> sendPrompt({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {
    await super.sendPrompt(
      accountId: null,
      origin: PluginPromptOrigin.user,
      promptId: promptId,
      sessionId: sessionId,
      parts: parts,
      variant: variant,
      fastMode: fastMode,
      agent: agent,
      model: model,
    );
    sentPromptIds.add(promptId);
  }

  @override
  Future<PluginProject> getProject(String projectId) async {
    if (getProjectStarted case final started?) {
      getProjectStarted = null;
      final gate = getProjectGate;
      getProjectGate = null;
      started.complete();
      if (gate != null) await gate.future;
    }
    return await super.getProject(projectId);
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    deleteSessionStarted?.complete();
    if (deleteSessionGate case final gate?) await gate.future;
    await super.deleteSession(sessionId);
  }

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() {
    activeSummaryReadStarted?.complete();
    activeSummaryReadStarted = null;
    return activitySummaries;
  }
}
