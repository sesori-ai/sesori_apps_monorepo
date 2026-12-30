import "dart:async";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart";
import "package:sesori_bridge/src/repositories/accepted_prompts_repository.dart";
import "package:sesori_bridge/src/repositories/mappers/session_event_mapper.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/trackers/session_event_tracker.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_event_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/turn_usage_analytics_service.dart";
import "package:sesori_bridge/src/sse/bridge_event_mapper.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/fake_session_options_service.dart";
import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_helpers.dart";

void main() {
  group("SessionEventService", () {
    late AppDatabase database;
    late _TransactionGatedSessionDao sessionDao;
    late _EventPlugin plugin;
    late TestPluginRuntime pluginRuntime;
    late SessionRepository repository;
    late SessionEventTracker eventTracker;
    late SessionEventService service;
    late SessionOperationDispatcher promptDispatcher;
    late SessionPromptService promptService;
    late CapturingFailureReporter failureReporter;
    late _RecordingTurnUsageAnalytics turnUsageAnalytics;

    setUp(() {
      database = createTestDatabase();
      sessionDao = _TransactionGatedSessionDao(database);
      plugin = _EventPlugin();
      pluginRuntime = createTestPluginRuntime(plugins: [plugin]);
      repository = SessionRepository(
        runtime: pluginRuntime,
        sessionDao: sessionDao,
        projectsDao: database.projectsDao,
        acceptedPromptsDao: AcceptedPromptsDao(database: database),
        unseenCalculator: const SessionUnseenCalculator(),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        aggregateSourceDeadline: const Duration(seconds: 5),
      );
      eventTracker = SessionEventTracker(maxPendingEntriesPerPlugin: 1024);
      failureReporter = CapturingFailureReporter();
      turnUsageAnalytics = _RecordingTurnUsageAnalytics();
      promptDispatcher = SessionOperationDispatcher(sessionRepository: repository);
      promptService = SessionPromptService(
        waitingPrompts: createTestWaitingPromptService(sessions: repository),
        leftBehindProcesses: FakeLeftBehindProcesses(),
        sesoriAgents: const FakeSesoriAgents(),
        continuations: const EmptySessionContinuations(),
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        sessionRepository: repository,
        acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: database)),
        dispatcher: promptDispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: repository),
        sessionOptionsService: FakeSessionOptionsService(),
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        chatHistory: createTestChatHistory().service,
        scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: database)),
      );
      service = SessionEventService(
        waitingPrompts: createTestWaitingPromptService(sessions: repository),
        sessionViews: const PassThroughSessionViews(),
        sessionRepository: repository,
        sessionPromptService: promptService,
        pluginRuntime: pluginRuntime,
        eventMapper: const SessionEventMapper(),
        eventTracker: eventTracker,
        failureReporter: failureReporter,
        turnUsageAnalytics: turnUsageAnalytics,
      );
    });

    tearDown(() async {
      await promptService.dispose();
      await promptDispatcher.dispose();
      await database.close();
    });

    test("a turn's usage is counted without delaying the turn, and clients never see it", () async {
      const usage = PluginTurnUsage(inputTokens: 1830, cacheReadTokens: 90, cacheWriteTokens: null, outputTokens: 12);

      final events = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: pluginRuntime.currentGeneration,
          projectionUpdatedAt: 1700,
          event: const BridgeSseTurnUsage(usage: usage),
        ),
      );

      expect(events, isEmpty);
      expect(turnUsageAnalytics.recorded, [
        (pluginId: plugin.id, usage: usage, endedAt: DateTime.fromMillisecondsSinceEpoch(1700)),
      ]);
    });

    test("delivered statuses carry when the session went busy, through terminal handoffs too", () {
      SessionStatus deliveredAt({required int now, required BridgeSseEvent event}) {
        final normalized = withClock(
          Clock.fixed(DateTime.fromMillisecondsSinceEpoch(now)),
          () => service.toNormalized(event: event),
        );
        return switch (normalized) {
          NormalizedStatusEvent(:final status) ||
          NormalizedTerminalHandoff(payload: NormalizedStatusEvent(:final status)) => status,
          _ => throw StateError("expected a status, got $normalized"),
        };
      }

      const busy = BridgeSseSessionStatus(sessionID: "s1", status: PluginSessionStatus.busy());
      deliveredAt(
        now: 100,
        event: const BridgeSseSessionStatus(sessionID: "s1", status: PluginSessionStatus.idle()),
      );

      expect(deliveredAt(now: 200, event: busy), const SessionStatus.busy(since: 200));
      expect(deliveredAt(now: 300, event: busy), const SessionStatus.busy(since: 200));

      // A forced stop's synthesized idle ends the run, so the next one is timed afresh.
      service.toNormalized(
        event: const BridgeSseTerminalHandoff(event: BridgeSseSessionIdle(sessionID: "s1")),
      );
      expect(
        deliveredAt(now: 400, event: const BridgeSseTerminalHandoff(event: busy)),
        const SessionStatus.busy(since: 400),
      );
    });

    test("names a sent command on its user turn and queued prompt, through terminal handoffs too", () async {
      await _insertRoot(database: database, pluginId: plugin.id, sessionId: "s1", backendSessionId: "backend-s1");
      await repository.sendCommand(
        hold: null,
        origin: PluginPromptOrigin.user,
        sessionId: "s1",
        promptId: "p1",
        command: "review",
        commandSource: CommandSource.skill,
        arguments: "src",
        userVisibleArguments: "src",
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
      );
      const invocation = CommandInvocation(name: "review", source: CommandSource.skill, arguments: "src");
      BridgeSseMessageUpdated userTurn({required String? promptId}) => BridgeSseMessageUpdated(
        info: PluginMessage.user(
          promptId: promptId,
          invocation: null,
          id: "m1",
          sessionID: "s1",
          agent: null,
          time: null,
        ),
      );
      CommandInvocation? invocationOf(NormalizedBridgeEvent event) => switch (event) {
        NormalizedMessageEvent(message: MessageUser(:final invocation)) ||
        NormalizedTerminalHandoff(
          payload: NormalizedMessageEvent(message: MessageUser(:final invocation)),
        ) => invocation,
        _ => throw StateError("expected a user message, got $event"),
      };

      expect(invocationOf(service.toNormalized(event: userTurn(promptId: "p1"))), invocation);
      expect(
        invocationOf(
          service.toNormalized(
            event: BridgeSseTerminalHandoff(event: userTurn(promptId: "p1")),
          ),
        ),
        invocation,
      );
      expect(invocationOf(service.toNormalized(event: userTurn(promptId: "other"))), isNull);
      expect(invocationOf(service.toNormalized(event: userTurn(promptId: null))), isNull);

      PluginQueuedPrompt queued({required String id, required String? command}) => PluginQueuedPrompt(
        id: id,
        dispatchState: PluginQueuedPromptDispatchState.queued,
        text: "src",
        command: command,
        attachmentCount: 0,
        createdAt: 1,
      );
      final normalized = service.toNormalized(
        event: BridgeSseQueuedPromptsUpdated(
          sessionID: "s1",
          prompts: [
            queued(id: "p1", command: "review"),
            queued(id: "p2", command: "review"),
            queued(id: "p3", command: null),
          ],
        ),
      );
      expect(
        switch (normalized) {
          NormalizedQueuedPromptsEvent(:final prompts) => [for (final prompt in prompts) prompt.commandSource],
          _ => throw StateError("expected queued prompts, got $normalized"),
        },
        [CommandSource.skill, null, null],
      );
    });

    test("settled turns publish durable recency before idle and older backend updates cannot undo it", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      await database.sessionDao.setUserMessageAt(sessionId: "stable-root", userMessageAt: 20);
      const completedAt = 20 + 30 * 60 * 1000;

      // Both normal completion and Stop end in this backend-neutral event,
      // even for plugins that never publish a timestamp-bearing session update.
      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: completedAt,
          event: const BridgeSseSessionIdle(sessionID: "backend-root"),
        ),
      );

      expect(output, hasLength(2));
      final updated = output.first as BridgeSseSessionUpdated;
      final session = Session.fromJson(updated.info);
      expect(session.id, "stable-root");
      expect(session.pluginId, plugin.id);
      expect(session.time?.created, 1);
      expect(session.time?.updated, completedAt);
      expect(session.lastUserActivityAt, 20);
      expect(updated.titleChanged, isFalse);
      expect((output.last as BridgeSseSessionIdle).sessionID, "stable-root");
      expect((await repository.getCatalogSession(sessionId: "stable-root"))?.time?.updated, completedAt);
      final row = await database.sessionDao.getSession(sessionId: "stable-root");
      expect(row?.lastActivityAt, isNull, reason: "recency must not change unseen bookkeeping");

      final laterUpdate = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: completedAt + 1,
          event: BridgeSseSessionUpdated(
            info: _sessionInfo(
              sessionId: "backend-root",
              parentId: null,
              projectId: "project",
              directory: "/project",
            ),
            titleChanged: true,
          ),
        ),
      );
      final renamed = Session.fromJson((laterUpdate.single as BridgeSseSessionUpdated).info);
      expect(renamed.title, "title-backend-root");
      expect(renamed.time?.updated, completedAt);
      expect((await repository.getCatalogSession(sessionId: "stable-root"))?.time?.updated, completedAt);
    });

    test("still publishes idle when completion recency cannot be persisted", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      sessionDao.failNextCompletionUpdate = true;
      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 100,
          event: const BridgeSseSessionIdle(sessionID: "backend-root"),
        ),
      );
      expect((output.single as BridgeSseSessionIdle).sessionID, "stable-root");
      expect((await repository.getCatalogSession(sessionId: "stable-root"))?.time?.updated, 1);
    });

    test("retired-generation and unknown-session idle events cannot update recency", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      pluginRuntime.currentGeneration = 2;
      for (final source in [
        (generation: 1, backendId: "backend-root"),
        (generation: 2, backendId: "unknown-root"),
      ]) {
        expect(
          await service.normalize(
            allowDuringStop: false,
            source: (
              pluginId: plugin.id,
              generation: source.generation,
              projectionUpdatedAt: 100,
              event: BridgeSseSessionIdle(sessionID: source.backendId),
            ),
          ),
          isEmpty,
        );
      }
      expect((await repository.getCatalogSession(sessionId: "stable-root"))?.time?.updated, 1);
    });

    test("an idle status snapshot does not fabricate turn completion activity", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 100,
          event: const BridgeSseSessionStatus(sessionID: "backend-root", status: PluginSessionStatus.idle()),
        ),
      );
      expect(output.single, isA<BridgeSseSessionStatus>());
      expect((await repository.getCatalogSession(sessionId: "stable-root"))?.time?.updated, 1);
    });

    test("drops unknown roots without discovering projects and preserves backend-deleted history", () async {
      final unknown = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 1,
          event: BridgeSseSessionCreated(
            info: _sessionInfo(
              sessionId: "unknown-root",
              parentId: null,
              projectId: "unknown-project",
              directory: "/unknown/project",
            ),
          ),
        ),
      );

      expect(unknown, isEmpty);
      expect(await database.projectsDao.getProject(projectId: "unknown-project"), isNull);
      expect(
        await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "unknown-root",
        ),
        isNull,
      );

      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final deleted = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 2,
          event: BridgeSseSessionDeleted(
            info: _sessionInfo(
              sessionId: "backend-root",
              parentId: null,
              projectId: "project",
              directory: "/repo",
            ),
          ),
        ),
      );

      expect(deleted, isEmpty);
      expect(await database.sessionDao.getSession(sessionId: "stable-root"), isNotNull);
      expect(
        await database.sessionDao.isSessionTombstoned(
          backendSessionId: "backend-root",
          pluginId: plugin.id,
        ),
        isFalse,
      );
    });

    test("persists backend-originated prompt defaults and publishes them with the stored fast mode", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      await database.sessionDao.updateRequestedPromptDefaults(
        sessionId: "stable-root",
        agent: null,
        agentModel: null,
        fastMode: true,
      );
      final published = <SessionPromptDefaultsChange>[];
      final subscription = promptService.promptDefaultsChanges.listen(published.add);
      addTearDown(subscription.cancel);

      final normalized = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 1,
          event: const BridgeSseSessionPromptDefaultsChanged(
            sessionID: "backend-root",
            agent: "Default",
            model: null,
          ),
        ),
      );

      expect(normalized.single, isA<BridgeSseSessionPromptDefaultsChanged>());
      expect(
        BridgeEventMapper(failureReporter: failureReporter).map(event: normalized.single, pluginId: plugin.id),
        isNull,
        reason: "native activity reaches cancellation internally; only the prompt service publishes defaults",
      );
      expect(published.map((change) => change.sessionId), ["stable-root"]);
      expect(
        published.single.promptDefaults,
        const SessionPromptDefaults(agent: "Default", model: null, fastMode: true),
      );
      final stored = await database.sessionDao.getSession(sessionId: "stable-root");
      expect(stored?.lastAgent, "Default");
      expect(stored?.lastAgentModel, isNull);
      expect(stored?.fastMode, isTrue);
    });

    test("publishes nothing when the plugin generation retires during the prompt-defaults write", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      sessionDao.duringNextPromptDefaultsUpdate = () => pluginRuntime.currentGeneration = 2;
      final published = <SessionPromptDefaultsChange>[];
      final subscription = promptService.promptDefaultsChanges.listen(published.add);
      addTearDown(subscription.cancel);

      await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 1,
          event: const BridgeSseSessionPromptDefaultsChanged(
            sessionID: "backend-root",
            agent: "Default",
            model: null,
          ),
        ),
      );

      expect(published, isEmpty, reason: "a retired generation must not update clients");
    });

    test("publishes nothing when backend-originated prompt defaults fail to persist", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      sessionDao.failNextPromptDefaultsUpdate();
      final published = <SessionPromptDefaultsChange>[];
      final subscription = promptService.promptDefaultsChanges.listen(published.add);
      addTearDown(subscription.cancel);

      final normalized = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 1,
          event: const BridgeSseSessionPromptDefaultsChanged(
            sessionID: "backend-root",
            agent: "Default",
            model: null,
          ),
        ),
      );

      expect(normalized.single, isA<BridgeSseSessionPromptDefaultsChanged>());
      expect(
        BridgeEventMapper(failureReporter: failureReporter).map(event: normalized.single, pluginId: plugin.id),
        isNull,
      );
      expect(published, isEmpty, reason: "a report without the stored fast mode would switch it off on the client");
      expect(failureReporter.recordedIdentifiers, isEmpty);
    });

    test("only runtime-authorized terminal provenance passes a stopped generation fence", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      pluginRuntime.generationCurrent = false;

      final spoofed = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 1,
          event: const BridgeSseTerminalHandoff(
            event: BridgeSseSessionIdle(sessionID: "backend-root"),
          ),
        ),
      );

      expect(spoofed, isEmpty);
      final output = await service.normalize(
        allowDuringStop: true,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 2,
          event: const BridgeSseTerminalHandoff(
            event: BridgeSseSessionIdle(sessionID: "backend-root"),
          ),
        ),
      );
      expect(output, hasLength(1));
      expect(output.single, isA<BridgeSseTerminalHandoff>());
      expect(
        ((output.single as BridgeSseTerminalHandoff).event as BridgeSseSessionIdle).sessionID,
        "stable-root",
      );
      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (
            pluginId: plugin.id,
            generation: 1,
            projectionUpdatedAt: 3,
            event: const BridgeSsePermissionAsked(
              requestID: "stale",
              sessionID: "backend-root",
              displaySessionId: "backend-root",
              tool: "shell",
              description: "stale permission",
              allowAlways: true,
            ),
          ),
        ),
        isEmpty,
      );

      final resolution = await service.normalize(
        allowDuringStop: true,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 4,
          event: const BridgeSsePermissionReplied(
            requestID: "cancelled",
            sessionID: "backend-root",
            displaySessionId: "backend-root",
            reply: "reject",
          ),
        ),
      );
      final replied = resolution.single as BridgeSsePermissionReplied;
      expect(replied.sessionID, "stable-root");
      expect(replied.displaySessionId, "stable-root");

      pluginRuntime.eventGenerationCurrent = false;
      expect(
        await service.normalize(
          allowDuringStop: true,
          source: (
            pluginId: plugin.id,
            generation: 1,
            projectionUpdatedAt: 5,
            event: const BridgeSseTerminalHandoff(
              event: BridgeSseSessionIdle(sessionID: "backend-root"),
            ),
          ),
        ),
        isEmpty,
      );
    });

    test("malformed current-generation session payload fails soft and reports once", () async {
      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 1,
          event: const BridgeSseSessionUpdated(
            info: {"id": 1},
            titleChanged: false,
          ),
        ),
      );

      expect(output, isEmpty);
      expect(failureReporter.recordedIdentifiers, ["bridge.sse.session_event"]);
    });

    test("recursively drains out-of-order descendants under a durable same-plugin parent", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );

      final grandchildOutput = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 3,
          event: BridgeSseSessionCreated(
            info: _sessionInfo(
              sessionId: "backend-grandchild",
              parentId: "backend-child",
              projectId: "backend-project",
              directory: "/repo/child/grandchild",
            ),
          ),
        ),
      );
      expect(grandchildOutput, isEmpty);
      expect(eventTracker.length, 1);

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 4,
          event: BridgeSseSessionCreated(
            info: _sessionInfo(
              sessionId: "backend-child",
              parentId: "backend-root",
              projectId: "backend-project",
              directory: "/repo/child",
            ),
          ),
        ),
      );

      expect(output, hasLength(2));
      final child = Session.fromJson((output[0] as BridgeSseSessionCreated).info);
      final grandchild = Session.fromJson((output[1] as BridgeSseSessionCreated).info);
      expect(child.id, matches(RegExp(r"^ses_[0-9a-f]{32}$")));
      expect(child.id, isNot("backend-child"));
      expect(child.parentID, "stable-root");
      expect(grandchild.id, matches(RegExp(r"^ses_[0-9a-f]{32}$")));
      expect(grandchild.id, isNot("backend-grandchild"));
      expect(grandchild.parentID, child.id);
      expect(eventTracker.length, 0);

      final childRow = await database.sessionDao.getSession(sessionId: child.id);
      final grandchildRow = await database.sessionDao.getSession(sessionId: grandchild.id);
      expect(childRow?.projectId, "project-stable-root");
      expect(childRow?.directory, "/repo/child");
      expect(grandchildRow?.projectId, "project-stable-root");
      expect(grandchildRow?.directory, "/repo/child/grandchild");
    });

    test("persists the archive state of a child when it is first observed", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 5,
          event: BridgeSseSessionCreated(
            info: Session(
              approvalOverride: null,
              autoContinuation: null,
              id: "backend-child",
              pluginId: plugin.id,
              projectID: "backend-project",
              directory: "/repo/child",
              parentID: "backend-root",
              title: "archived child",
              time: const SessionTime(created: 10, updated: 20, archived: 30),
              promptDefaults: null,
              lastUserActivityAt: null,
              branchName: null,
              pinOrder: null,
              scheduledTask: null,
              interruption: null,
              forkedFrom: null,
              accountId: null,
            ).toJson(),
          ),
        ),
      );

      final child = Session.fromJson((output.single as BridgeSseSessionCreated).info);
      expect(child.time?.archived, 30);
      expect((await database.sessionDao.getSession(sessionId: child.id))?.archivedAt, 30);
      expect((await repository.getChildSessions(sessionId: "stable-root")).single.time?.archived, 30);
    });

    test("announces a child created by its first full update event", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 6,
          event: BridgeSseSessionUpdated(
            info: _sessionInfo(
              sessionId: "backend-child",
              parentId: "backend-root",
              projectId: "backend-project",
              directory: "/repo/child",
            ),
            titleChanged: true,
          ),
        ),
      );

      expect(output, hasLength(2));
      expect(output.first, isA<BridgeSseSessionCreated>());
      expect(output.last, isA<BridgeSseSessionUpdated>());
      final child = Session.fromJson((output.first as BridgeSseSessionCreated).info);
      expect(child.id, matches(RegExp(r"^ses_[0-9a-f]{32}$")));
      expect(child.parentID, "stable-root");
    });

    test("plugin title updates the catalog fallback without replacing the Sesori title", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      await database.sessionDao.setTitle(
        sessionId: "stable-root",
        title: "Sesori title",
        updatedAt: 2,
        projectionUpdatedAt: 2,
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 3,
          event: BridgeSseSessionUpdated(
            info: _sessionInfo(
              sessionId: "backend-root",
              parentId: null,
              projectId: "backend-project",
              directory: "/repo",
            ),
            titleChanged: true,
          ),
        ),
      );

      final row = await database.sessionDao.getSession(sessionId: "stable-root");
      expect(row?.title, "Sesori title");
      expect(row?.catalogTitle, "title-backend-root");
      final updated = output.single as BridgeSseSessionUpdated;
      expect(Session.fromJson(updated.info).title, "Sesori title");
    });

    test("does not attach a child to a parent owned by another plugin", () async {
      await _insertRoot(
        database: database,
        pluginId: "other-plugin",
        sessionId: "other-root",
        backendSessionId: "shared-backend-parent",
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: BridgeSseSessionCreated(
            info: _sessionInfo(
              sessionId: "backend-child",
              parentId: "shared-backend-parent",
              projectId: "backend-project",
              directory: "/repo/child",
            ),
          ),
        ),
      );

      expect(output, isEmpty);
      expect(eventTracker.length, 1);
      expect(
        await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "backend-child",
        ),
        isNull,
      );
    });

    test("rejects a root-shaped update for a durable child", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final created = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: BridgeSseSessionCreated(
            info: _sessionInfo(
              sessionId: "backend-child",
              parentId: "backend-root",
              projectId: "backend-project",
              directory: "/repo/child",
            ),
          ),
        ),
      );
      final child = Session.fromJson((created.single as BridgeSseSessionCreated).info);

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 8,
          event: BridgeSseSessionUpdated(
            info: Session.fromJson(
              _sessionInfo(
                sessionId: "backend-child",
                parentId: null,
                projectId: "backend-project",
                directory: "/wrong",
              ),
            ).copyWith(title: "wrong").toJson(),
            titleChanged: true,
          ),
        ),
      );

      expect(output, isEmpty);
      final row = await database.sessionDao.getSession(sessionId: child.id);
      expect(row?.parentSessionId, "stable-root");
      expect(row?.directory, "/repo/child");
      expect(row?.catalogTitle, "title-backend-child");
      expect(row?.projectionUpdatedAt, 7);
    });

    test("drops multi-session events unless every reference has a durable binding", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: const BridgeSsePermissionAsked(
            requestID: "permission",
            sessionID: "backend-root",
            displaySessionId: "unknown-display",
            tool: "bash",
            description: "run",
            allowAlways: true,
          ),
        ),
      );

      expect(output, isEmpty);
    });

    // #879: a sub-agent's permission or question names its child session. A
    // child the bridge never bound must not hide a request that blocks the
    // turn, so it is delivered under its bound display root.
    test("delivers a child permission whose child is unbound under its bound display root (#879)", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: const BridgeSsePermissionAsked(
            requestID: "permission",
            sessionID: "backend-unbound-child",
            displaySessionId: "backend-root",
            tool: "bash",
            description: "run",
            allowAlways: true,
          ),
        ),
      );

      final permission = output.single as BridgeSsePermissionAsked;
      expect(permission.requestID, "permission");
      expect(permission.sessionID, "stable-root");
      expect(permission.displaySessionId, "stable-root");
    });

    test("drops a permission of a deleted child instead of delivering it under its root (#879)", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      await database.sessionDao.insertSessionTombstone(
        backendSessionId: "backend-deleted-child",
        pluginId: plugin.id,
        deletedAt: 1,
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: const BridgeSsePermissionAsked(
            requestID: "permission",
            sessionID: "backend-deleted-child",
            displaySessionId: "backend-root",
            tool: "bash",
            description: "run",
            allowAlways: true,
          ),
        ),
      );

      expect(output, isEmpty);
    });

    test("delivers a child question whose child is unbound under its bound display root (#879)", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: const BridgeSseQuestionRejected(
            requestID: "question",
            sessionID: "backend-unbound-child",
            displaySessionId: "backend-root",
          ),
        ),
      );

      final rejected = output.single as BridgeSseQuestionRejected;
      expect(rejected.sessionID, "stable-root");
      expect(rejected.displaySessionId, "stable-root");
    });

    test("drops a permission whose session and display root are both unbound", () async {
      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: const BridgeSsePermissionAsked(
            requestID: "permission",
            sessionID: "backend-unbound-child",
            displaySessionId: "backend-unbound-root",
            tool: "bash",
            description: "run",
            allowAlways: true,
          ),
        ),
      );

      expect(output, isEmpty);
    });

    test("delivers a subtask part whose child reference is not bound yet, without it", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 7,
          event: const BridgeSseMessagePartUpdated(
            part: PluginMessagePart.subtask(
              id: "backend-part",
              sessionID: "backend-root",
              messageID: "backend-message",
              prompt: "explore",
              description: "Explore",
              agent: "explore",
              taskState: null,
              childSessionID: "backend-unpublished-child",
            ),
          ),
        ),
      );

      final part = (output.single as BridgeSseMessagePartUpdated).part as PluginMessagePartSubtask;
      expect(part.sessionID, equals("stable-root"));
      expect(part.description, equals("Explore"));
      expect(part.childSessionID, isNull);
    });

    test("releases a pending root and descendants after its durable binding commits", () async {
      final rootEvent = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-root",
          parentId: null,
          projectId: "backend-project",
          directory: "/repo",
        ),
      );
      final childEvent = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-child",
          parentId: "backend-root",
          projectId: "backend-project",
          directory: "/repo/child",
        ),
      );

      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 10, event: rootEvent),
        ),
        isEmpty,
      );
      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 11, event: childEvent),
        ),
        isEmpty,
      );
      expect(eventTracker.length, 2);

      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project",
          generation: 1,
          kind: SessionBindingCommitKind.catalogSync,
          backendSessionIds: const ["backend-root"],
        ),
      );

      expect(output, hasLength(2));
      expect(output.map((item) => item.event), isNot(contains(isA<BridgeSseProjectUpdated>())));
      final root = Session.fromJson((output[0].event as BridgeSseSessionCreated).info);
      final child = Session.fromJson((output[1].event as BridgeSseSessionCreated).info);
      expect(output.map((item) => item.generation), everyElement(1));
      expect(root.id, "stable-root");
      expect(child.parentID, "stable-root");
      expect(eventTracker.length, 0);
    });

    test("releases a new root's initial message and status after its binding commits", () async {
      final created = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-root",
          parentId: null,
          projectId: "backend-project",
          directory: "/repo",
        ),
      );
      const message = BridgeSseMessageUpdated(
        info: PluginMessage.user(
          promptId: null,
          invocation: null,
          id: "backend-message",
          sessionID: "backend-root",
          agent: null,
          time: null,
        ),
      );
      const part = BridgeSseMessagePartUpdated(
        part: PluginMessagePart.text(
          id: "backend-part",
          sessionID: "backend-root",
          messageID: "backend-message",
          text: "visible prompt",
        ),
      );
      const status = BridgeSseSessionStatus(
        sessionID: "backend-root",
        status: PluginSessionStatus.busy(),
      );

      for (final (index, event) in [created, message, part, status].indexed) {
        expect(
          await service.normalize(
            allowDuringStop: false,
            source: (
              pluginId: plugin.id,
              generation: 1,
              projectionUpdatedAt: 20 + index,
              event: event,
            ),
          ),
          isEmpty,
        );
      }
      expect(eventTracker.length, 4);

      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project",
          generation: 1,
          kind: SessionBindingCommitKind.sessionCreation,
          backendSessionIds: const ["backend-root"],
        ),
      );

      expect(output, hasLength(5));
      expect(output.map((item) => item.generation), everyElement(1));
      expect(Session.fromJson((output[0].event as BridgeSseSessionCreated).info).id, "stable-root");
      expect((output[1].event as BridgeSseMessageUpdated).info.sessionID, "stable-root");
      expect((output[2].event as BridgeSseMessagePartUpdated).part.sessionID, "stable-root");
      expect((output[3].event as BridgeSseSessionStatus).sessionID, "stable-root");
      expect(output[4].event, isA<BridgeSseProjectUpdated>());
      expect(eventTracker.length, 0);
    });

    test("releases a replacement harness session's events onto the existing session id", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-old",
      );
      Future<List<BridgeSseEvent>> observe(BridgeSseEvent event) => service.normalize(
        allowDuringStop: false,
        source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 20, event: event),
      );
      const newMessage = BridgeSseMessageUpdated(
        info: PluginMessage.user(
          promptId: null,
          invocation: null,
          id: "new-message",
          sessionID: "backend-new",
          agent: null,
          time: null,
        ),
      );
      const newStatus = BridgeSseSessionStatus(sessionID: "backend-new", status: PluginSessionStatus.busy());
      for (final event in [
        BridgeSseSessionCreated(
          info: _sessionInfo(
            sessionId: "backend-new",
            parentId: null,
            projectId: "backend-project",
            directory: "/repo",
          ),
        ),
        newMessage,
        newStatus,
      ]) {
        expect(await observe(event), isEmpty);
      }

      // What `SessionRepository.replaceBackendSession` commits.
      await database.sessionDao.rebindBackendSession(sessionId: "stable-root", backendSessionId: "backend-new");
      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project-stable-root",
          generation: 1,
          kind: SessionBindingCommitKind.sessionReplacement,
          backendSessionIds: const ["backend-new"],
        ),
      );

      // The session already exists for clients: no `session.created`, no
      // project refresh.
      expect(output, hasLength(2));
      expect((output[0].event as BridgeSseMessageUpdated).info.sessionID, "stable-root");
      expect((output[1].event as BridgeSseSessionStatus).sessionID, "stable-root");
      expect(eventTracker.length, 0);

      // The old harness session's late events name a backend id no row binds.
      final oldInfo = _sessionInfo(
        sessionId: "backend-old",
        parentId: null,
        projectId: "backend-project",
        directory: "/repo",
      );
      expect(await observe(BridgeSseSessionUpdated(info: oldInfo, titleChanged: true)), isEmpty);
      expect(await observe(BridgeSseSessionDeleted(info: oldInfo)), isEmpty);
      expect(
        await observe(const BridgeSseSessionStatus(sessionID: "backend-old", status: PluginSessionStatus.idle())),
        isEmpty,
      );
      expect(
        (await database.sessionDao.getSession(sessionId: "stable-root"))?.backendSessionId,
        "backend-new",
      );
    });

    test("does not refresh project activity for a stale creation commit", () async {
      pluginRuntime.currentGeneration = 2;

      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project",
          generation: 1,
          kind: SessionBindingCommitKind.sessionCreation,
          backendSessionIds: const ["backend-root"],
        ),
      );

      expect(output, isEmpty);
    });

    test("replays an update that follows a pending root creation", () async {
      final created = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-root",
          parentId: null,
          projectId: "backend-project",
          directory: "/repo",
        ),
      );
      final updated = BridgeSseSessionUpdated(
        info: Session.fromJson(
          _sessionInfo(
            sessionId: "backend-root",
            parentId: null,
            projectId: "backend-project",
            directory: "/repo",
          ),
        ).copyWith(title: "Updated title").toJson(),
        titleChanged: true,
      );

      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 12, event: created),
        ),
        isEmpty,
      );
      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 13, event: updated),
        ),
        isEmpty,
      );

      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project",
          generation: 1,
          kind: SessionBindingCommitKind.catalogSync,
          backendSessionIds: const ["backend-root"],
        ),
      );

      expect(output, hasLength(2));
      expect(output.first.event, isA<BridgeSseSessionCreated>());
      final normalizedUpdate = output.last.event as BridgeSseSessionUpdated;
      expect(output.map((item) => item.generation), everyElement(1));
      final session = Session.fromJson(normalizedUpdate.info);
      expect(session.id, "stable-root");
      expect(session.title, "Updated title");
      expect(eventTracker.length, 0);
    });

    test("replaces a stale pending root when its successor observes an update", () async {
      final created = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-root",
          parentId: null,
          projectId: "backend-project",
          directory: "/repo",
        ),
      );
      final updated = BridgeSseSessionUpdated(
        info: Session.fromJson(created.info).copyWith(title: "Successor title").toJson(),
        titleChanged: true,
      );

      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 12, event: created),
        ),
        isEmpty,
      );
      pluginRuntime.currentGeneration = 2;
      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 2, projectionUpdatedAt: 13, event: updated),
        ),
        isEmpty,
      );

      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project",
          generation: 2,
          kind: SessionBindingCommitKind.catalogSync,
          backendSessionIds: const ["backend-root"],
        ),
      );

      expect(output, hasLength(2));
      expect(output.map((item) => item.generation), everyElement(2));
      expect(output.first.event, isA<BridgeSseSessionCreated>());
      final normalizedUpdate = output.last.event as BridgeSseSessionUpdated;
      expect(Session.fromJson(normalizedUpdate.info).title, "Successor title");
      expect(eventTracker.length, 0);
    });

    test("replays child input after its pending ancestry commits", () async {
      final rootEvent = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-root",
          parentId: null,
          projectId: "backend-project",
          directory: "/repo",
        ),
      );
      final childEvent = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-child",
          parentId: "backend-root",
          projectId: "backend-project",
          directory: "/repo/child",
        ),
      );
      const rootPermissionEvent = BridgeSsePermissionAsked(
        requestID: "root-permission",
        sessionID: "backend-root",
        displaySessionId: "backend-root",
        tool: "bash",
        description: "continue root",
        allowAlways: true,
      );
      const childPermissionEvent = BridgeSsePermissionAsked(
        requestID: "child-permission",
        sessionID: "backend-child",
        displaySessionId: "backend-root",
        tool: "bash",
        description: "continue child",
        allowAlways: true,
      );

      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 20, event: rootEvent),
        ),
        isEmpty,
      );
      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 21, event: childEvent),
        ),
        isEmpty,
      );
      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 22, event: rootPermissionEvent),
        ),
        isEmpty,
      );
      expect(
        await service.normalize(
          allowDuringStop: false,
          source: (pluginId: plugin.id, generation: 1, projectionUpdatedAt: 23, event: childPermissionEvent),
        ),
        isEmpty,
      );
      expect(eventTracker.length, 4);

      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project",
          generation: 1,
          kind: SessionBindingCommitKind.catalogSync,
          backendSessionIds: const ["backend-root"],
        ),
      );

      expect(output, hasLength(4));
      final root = Session.fromJson((output[0].event as BridgeSseSessionCreated).info);
      final child = Session.fromJson((output[1].event as BridgeSseSessionCreated).info);
      final rootPermission = output[2].event as BridgeSsePermissionAsked;
      final childPermission = output[3].event as BridgeSsePermissionAsked;
      expect(output.map((item) => item.generation), everyElement(1));
      expect(root.id, "stable-root");
      expect(child.parentID, root.id);
      expect(rootPermission.requestID, "root-permission");
      expect(rootPermission.sessionID, root.id);
      expect(childPermission.requestID, "child-permission");
      expect(childPermission.sessionID, child.id);
      expect(childPermission.displaySessionId, root.id);
      expect(eventTracker.length, 0);
    });

    test("replays child input before a later pending child update", () async {
      final rootEvent = BridgeSseSessionCreated(
        info: _sessionInfo(
          sessionId: "backend-root",
          parentId: null,
          projectId: "backend-project",
          directory: "/repo",
        ),
      );
      final childInfo = _sessionInfo(
        sessionId: "backend-child",
        parentId: "backend-root",
        projectId: "backend-project",
        directory: "/repo/child",
      );
      final events = <BridgeSseEvent>[
        rootEvent,
        BridgeSseSessionCreated(info: childInfo),
        const BridgeSsePermissionAsked(
          requestID: "child-permission",
          sessionID: "backend-child",
          displaySessionId: "backend-root",
          tool: "bash",
          description: "continue child",
          allowAlways: true,
        ),
        BridgeSseSessionUpdated(info: childInfo, titleChanged: false),
      ];
      for (var index = 0; index < events.length; index++) {
        expect(
          await service.normalize(
            allowDuringStop: false,
            source: (
              pluginId: plugin.id,
              generation: 1,
              projectionUpdatedAt: 30 + index,
              event: events[index],
            ),
          ),
          isEmpty,
        );
      }

      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final output = await service.handleBindingsCommitted(
        commit: (
          pluginId: plugin.id,
          projectId: "project",
          generation: 1,
          kind: SessionBindingCommitKind.catalogSync,
          backendSessionIds: const ["backend-root"],
        ),
      );

      expect(output, hasLength(4));
      expect(output[0].event, isA<BridgeSseSessionCreated>());
      expect(output[1].event, isA<BridgeSseSessionCreated>());
      expect(output[2].event, isA<BridgeSsePermissionAsked>());
      expect(output[3].event, isA<BridgeSseSessionUpdated>());
      expect((output[2].event as BridgeSsePermissionAsked).requestID, "child-permission");
      expect(output.map((item) => item.generation), everyElement(1));
      expect(eventTracker.length, 0);
    });

    test("rejects a queued event older than the current catalog projection", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      await database.sessionDao.updateObservedSessionProjection(
        sessionId: "stable-root",
        directory: "/newer",
        catalogTitle: "newer title",
        updateCatalogTitle: true,
        updatedAt: 200,
        projectionUpdatedAt: 200,
      );

      final output = await service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 100,
          event: BridgeSseSessionUpdated(
            info: Session(
              approvalOverride: null,
              autoContinuation: null,
              id: "backend-root",
              pluginId: plugin.id,
              projectID: "backend-project",
              directory: "/older",
              parentID: null,
              title: "older title",
              time: const SessionTime(created: 1, updated: 100, archived: null),
              promptDefaults: null,
              lastUserActivityAt: null,
              branchName: null,
              pinOrder: null,
              scheduledTask: null,
              interruption: null,
              forkedFrom: null,
              accountId: null,
            ).toJson(),
            titleChanged: false,
          ),
        ),
      );

      expect(output, isEmpty);
      final row = await database.sessionDao.getSession(sessionId: "stable-root");
      expect(row?.directory, "/newer");
      expect(row?.catalogTitle, "newer title");
      expect(row?.projectionUpdatedAt, 200);
    });

    test("does not commit a retired-generation session projection after transaction entry", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final before = await database.sessionDao.getSession(sessionId: "stable-root");
      sessionDao.gateNextProjectionTransaction();

      final normalization = service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 100,
          event: BridgeSseSessionUpdated(
            info: Session.fromJson(
              _sessionInfo(
                sessionId: "backend-root",
                parentId: null,
                projectId: "backend-project",
                directory: "/retired",
              ),
            ).copyWith(title: "Retired title").toJson(),
            titleChanged: true,
          ),
        ),
      );
      await sessionDao.projectionTransactionEntered;
      pluginRuntime.generationCurrent = false;
      sessionDao.releaseProjectionTransaction();

      expect(await normalization, isEmpty);
      final after = await database.sessionDao.getSession(sessionId: "stable-root");
      expect(after?.directory, before?.directory);
      expect(after?.catalogTitle, before?.catalogTitle);
      expect(after?.updatedAt, before?.updatedAt);
      expect(after?.projectionUpdatedAt, before?.projectionUpdatedAt);
      expect(failureReporter.recordedIdentifiers, isEmpty);
    });

    test("does not commit a retired-generation child after transaction entry", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      sessionDao.gateNextProjectionTransaction();

      final normalization = service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 100,
          event: BridgeSseSessionCreated(
            info: _sessionInfo(
              sessionId: "backend-child",
              parentId: "backend-root",
              projectId: "backend-project",
              directory: "/retired-child",
            ),
          ),
        ),
      );
      await sessionDao.projectionTransactionEntered;
      pluginRuntime.generationCurrent = false;
      sessionDao.releaseProjectionTransaction();

      expect(await normalization, isEmpty);
      expect(
        await database.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "backend-child",
        ),
        isNull,
      );
      expect(failureReporter.recordedIdentifiers, isEmpty);
    });

    test("commits same-generation projection writes after transaction entry", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      sessionDao.gateNextProjectionTransaction();

      final update = service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 100,
          event: BridgeSseSessionUpdated(
            info: Session.fromJson(
              _sessionInfo(
                sessionId: "backend-root",
                parentId: null,
                projectId: "backend-project",
                directory: "/current",
              ),
            ).copyWith(title: "Current title").toJson(),
            titleChanged: true,
          ),
        ),
      );
      await sessionDao.projectionTransactionEntered;
      sessionDao.releaseProjectionTransaction();

      expect(await update, hasLength(1));
      final updated = await database.sessionDao.getSession(sessionId: "stable-root");
      expect(updated?.directory, "/current");
      expect(updated?.catalogTitle, "Current title");
      expect(updated?.projectionUpdatedAt, greaterThanOrEqualTo(100));

      sessionDao.gateNextProjectionTransaction();
      final childCreation = service.normalize(
        allowDuringStop: false,
        source: (
          pluginId: plugin.id,
          generation: 1,
          projectionUpdatedAt: 101,
          event: BridgeSseSessionCreated(
            info: _sessionInfo(
              sessionId: "backend-child",
              parentId: "backend-root",
              projectId: "backend-project",
              directory: "/current-child",
            ),
          ),
        ),
      );
      await sessionDao.projectionTransactionEntered;
      sessionDao.releaseProjectionTransaction();

      expect(await childCreation, hasLength(1));
      final child = await database.sessionDao.getSessionByBinding(
        pluginId: plugin.id,
        backendSessionId: "backend-child",
      );
      expect(child?.parentSessionId, "stable-root");
      expect(child?.directory, "/current-child");
      expect(child?.projectionUpdatedAt, greaterThanOrEqualTo(101));
    });

    test("does not publish a created event after its durable row is removed", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      await database.sessionDao.deleteSession(sessionId: "stable-root");

      expect(
        await service.canPublish(
          event: BridgeSseSessionCreated(
            info: Session(
              approvalOverride: null,
              autoContinuation: null,
              id: "stable-root",
              pluginId: plugin.id,
              projectID: "project-stable-root",
              directory: "/repo",
              parentID: null,
              title: "stale",
              time: null,
              promptDefaults: null,
              lastUserActivityAt: null,
              branchName: null,
              pinOrder: null,
              scheduledTask: null,
              interruption: null,
              forkedFrom: null,
              accountId: null,
            ).toJson(),
          ),
        ),
        isFalse,
      );
    });

    test("does not publish an updated event after its durable row is removed", () async {
      await _insertRoot(
        database: database,
        pluginId: plugin.id,
        sessionId: "stable-root",
        backendSessionId: "backend-root",
      );
      final event = BridgeSseSessionUpdated(
        info: Session(
          approvalOverride: null,
          autoContinuation: null,
          id: "stable-root",
          pluginId: plugin.id,
          projectID: "project-stable-root",
          directory: "/repo",
          parentID: null,
          title: "stale",
          time: null,
          promptDefaults: null,
          lastUserActivityAt: null,
          branchName: null,
          pinOrder: null,
          scheduledTask: null,
          interruption: null,
          forkedFrom: null,
          accountId: null,
        ).toJson(),
        titleChanged: false,
      );
      expect(await service.canPublish(event: event), isTrue);

      await database.sessionDao.deleteSession(sessionId: "stable-root");

      expect(await service.canPublish(event: event), isFalse);
    });
  });
}

class _TransactionGatedSessionDao(super.attachedDatabase) extends SessionDao {
  Completer<void>? _transactionEntered;
  Completer<void>? _releaseTransaction;
  bool _failPromptDefaultsUpdate = false;
  bool failNextCompletionUpdate = false;

  @override
  Future<void> advanceUpdatedAt({required String sessionId, required int updatedAt}) {
    if (failNextCompletionUpdate) {
      failNextCompletionUpdate = false;
      return Future<void>.error(StateError("completion write failed"));
    }
    return super.advanceUpdatedAt(sessionId: sessionId, updatedAt: updatedAt);
  }

  Future<void> get projectionTransactionEntered =>
      (_transactionEntered ?? fail("the next projection transaction is not gated")).future;

  void gateNextProjectionTransaction() {
    _transactionEntered = Completer<void>();
    _releaseTransaction = Completer<void>();
  }

  void releaseProjectionTransaction() {
    (_releaseTransaction ?? fail("the next projection transaction is not gated")).complete();
  }

  void failNextPromptDefaultsUpdate() {
    _failPromptDefaultsUpdate = true;
  }

  /// Runs while the next prompt-defaults write is in flight.
  void Function()? duringNextPromptDefaultsUpdate;

  @override
  Future<SessionDto?> updatePromptDefaults({
    required String sessionId,
    required String? agent,
    required AgentModel? agentModel,
  }) {
    if (_failPromptDefaultsUpdate) {
      _failPromptDefaultsUpdate = false;
      return Future<SessionDto?>.error(StateError("prompt defaults write failed"));
    }
    final during = duringNextPromptDefaultsUpdate;
    duringNextPromptDefaultsUpdate = null;
    during?.call();
    return super.updatePromptDefaults(sessionId: sessionId, agent: agent, agentModel: agentModel);
  }

  @override
  Future<bool> isSessionTombstoned({required String backendSessionId, required String pluginId}) async {
    final transactionEntered = _transactionEntered;
    final releaseTransaction = _releaseTransaction;
    if (transactionEntered != null && releaseTransaction != null) {
      transactionEntered.complete();
      await releaseTransaction.future;
      _transactionEntered = null;
      _releaseTransaction = null;
    }
    return await super.isSessionTombstoned(
      backendSessionId: backendSessionId,
      pluginId: pluginId,
    );
  }
}

Future<void> _insertRoot({
  required AppDatabase database,
  required String pluginId,
  required String sessionId,
  required String backendSessionId,
}) async {
  final projectId = "project-$sessionId";
  await database.projectsDao.insertProjectsIfMissing(projectIds: [projectId]);
  await database.sessionDao.insertSession(
    fastMode: false,
    sessionId: sessionId,
    backendSessionId: backendSessionId,
    projectId: projectId,
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    lastAgent: null,
    lastAgentModel: null,
    pluginId: pluginId,
  );
}

Map<String, dynamic> _sessionInfo({
  required String sessionId,
  required String? parentId,
  required String projectId,
  required String directory,
}) {
  return Session(
    approvalOverride: null,
    autoContinuation: null,
    id: sessionId,
    pluginId: "backend",
    projectID: projectId,
    directory: directory,
    parentID: parentId,
    title: "title-$sessionId",
    time: const SessionTime(created: 10, updated: 20, archived: null),
    promptDefaults: null,
    lastUserActivityAt: null,
    branchName: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  ).toJson();
}

class _EventPlugin() implements NativeProjectsPluginApi {
  @override
  String get id => "event-plugin";

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async => const [];

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) => throw UnimplementedError();

  @override
  Future<void> sendCommand({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) async {}

  @override
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records what it is asked to count. The returned future never completes, as
/// a hung send would, so an event that waited for it would hang its test.
class _RecordingTurnUsageAnalytics() implements TurnUsageAnalyticsService {
  final List<({String pluginId, PluginTurnUsage usage, DateTime endedAt})> recorded = [];

  @override
  Future<void> record({required String pluginId, required PluginTurnUsage usage, required DateTime endedAt}) {
    recorded.add((pluginId: pluginId, usage: usage, endedAt: endedAt));
    return Completer<void>().future;
  }

  @override
  void dispose() {}
}
