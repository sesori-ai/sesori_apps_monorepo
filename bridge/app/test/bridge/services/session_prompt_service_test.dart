import "dart:async";
import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/harness_account_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/foundation/session_archived_read_only_exception.dart";
import "package:sesori_bridge/src/models/session_stop_source.dart";
import "package:sesori_bridge/src/repositories/accepted_prompts_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_bridge/src/server/models/left_behind_harness_exception.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_options_service.dart";
import "package:sesori_bridge/src/services/session_prompt_refused_exception.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/stale_session_prompt_options_exception.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        PluginAgentModel,
        PluginPromptOrigin,
        PluginPromptPart,
        PluginPromptPartFileData,
        PluginPromptPartText,
        PluginRefusalException,
        PluginSesoriPromptReach,
        PluginSessionSelection,
        PluginStaleOptionsException;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/fake_session_options_service.dart";
import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  test("bridge-generated prompt ids use 16 random bytes", () {
    final promptId = SessionPromptService.generatePromptId();

    expect(promptId, matches(RegExp(r"^prm_[0-9a-f]{32}$")));
  });

  group("SessionPromptService command dispatch", () {
    late FakeBridgePlugin plugin;
    late AppDatabase db;
    late SessionRepository sessionRepository;
    late SessionOperationDispatcher dispatcher;
    late FakeSessionOptionsService optionsService;
    late SessionPromptService service;
    late RecordingSessionContinuations continuations;
    late Map<String, SesoriAgentRole> agentRoles;
    late FakeLeftBehindProcesses leftBehind;

    setUp(() async {
      db = createTestDatabase();
      agentRoles = {};
      plugin = FakeBridgePlugin();
      sessionRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      dispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      optionsService = FakeSessionOptionsService();
      service = SessionPromptService(
        waitingPrompts: createTestWaitingPromptService(sessions: sessionRepository),
        leftBehindProcesses: leftBehind = FakeLeftBehindProcesses(),
        sesoriAgents: FakeSesoriAgents(roles: agentRoles),
        continuations: continuations = RecordingSessionContinuations(),
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        sessionRepository: sessionRepository,
        acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: db)),
        dispatcher: dispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
        sessionOptionsService: optionsService,
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        chatHistory: createTestChatHistory().service,
        scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: db)),
      );
      await insertTestSession(
        db: db,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        pluginId: "fake",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
    });

    tearDown(() async {
      await service.dispose();
      await dispatcher.dispose();
      await plugin.close();
      await db.close();
    });

    Future<void> sendCommand({String command = "review"}) {
      return service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "extra args")],
        variant: null,
        agent: null,
        model: null,
        command: command,
        mark: null,
      );
    }

    test("sends the command and records normalized arguments", () async {
      await sendCommand();

      expect(plugin.lastSendCommandSessionId, equals("backend-s1"));
      expect(plugin.lastSendCommand, equals("review"));
      expect(plugin.lastSendCommandArguments, equals("extra args"));
      expect(plugin.lastSendCommandUserVisibleArguments, equals("extra args"));
    });

    test("sends nothing while the process of an earlier bridge still runs", () async {
      leftBehind.refusal = LeftBehindHarnessException(userFacingReason: "Still running.", ended: Future.value(false));

      await expectLater(
        sendCommand(),
        throwsA(
          isA<SessionPromptRefusedException>().having(
            (error) => error.cause,
            "cause",
            isA<LeftBehindHarnessException>(),
          ),
        ),
      );
      expect(plugin.lastSendCommand, isNull);

      leftBehind.refusal = null;
      await sendCommand();
      expect(plugin.lastSendCommand, "review", reason: "a retry with the same prompt id is not a duplicate");
      expect(leftBehind.checked, [
        (pluginId: "fake", directory: "/repo"),
        (pluginId: "fake", directory: "/repo"),
      ]);
    });

    test("compacts nothing while the process of an earlier bridge still runs", () async {
      leftBehind.refusal = LeftBehindHarnessException(userFacingReason: "Still running.", ended: Future.value(false));

      await expectLater(service.compactSession(sessionId: "s1"), throwsA(isA<LeftBehindHarnessException>()));
      expect(plugin.compactSessionCalls, isEmpty);

      leftBehind.refusal = null;
      await service.compactSession(sessionId: "s1");
      expect(plugin.compactSessionCalls.single.sessionId, "backend-s1");
    });

    test("records and publishes a repeated backend report once", () async {
      final published = <SessionPromptDefaultsChange>[];
      final subscription = service.promptDefaultsChanges.listen(published.add);
      addTearDown(subscription.cancel);
      const first = AgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: null);
      const second = AgentModel(providerID: "deepseek", modelID: "deepseek-pro", variant: null);

      for (final model in const [first, first, second]) {
        await service.recordBackendPromptDefaults(
          sessionId: "s1",
          agent: "Build",
          agentModel: model,
          isCurrentSource: () => true,
        );
      }
      await pumpEventQueue();

      expect(published.map((change) => change.promptDefaults.model), [first, second]);
    });

    test("a selection says whether it is another model than the one before", () async {
      final changes = <bool>[];
      final subscription = service.promptDefaultsChanges.listen((change) => changes.add(change.isOtherModel));
      addTearDown(subscription.cancel);
      AgentModel model({required String id, required String? variant}) =>
          AgentModel(providerID: "anthropic", modelID: id, variant: variant);

      await service.recordBackendPromptDefaults(
        sessionId: "s1",
        agent: "Build",
        agentModel: model(id: "opus", variant: null),
        isCurrentSource: () => true,
      );
      await service.selectModel(
        sessionId: "s1",
        model: model(id: "opus", variant: "high"),
      );
      await service.selectModel(
        sessionId: "s1",
        model: model(id: "sonnet", variant: null),
      );
      for (final id in ["sonnet", "opus"]) {
        await service.sendPrompt(
          sessionId: "s1",
          promptId: null,
          parts: const [PromptPart.text(text: "Hello")],
          agent: null,
          model: PromptModel(providerID: "anthropic", modelID: id),
          variant: null,
          fastMode: false,
          command: null,
          commandSource: null,
          mark: null,
        );
      }

      expect(changes, [false, false, true, false, true]);
    });

    group("reconcileBackendPromptDefaults", () {
      const harnessModel = AgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: "max");

      test("takes up and publishes a selection changed in the harness", () async {
        plugin.sessionSelection = const PluginSessionSelection(
          agent: "Build",
          model: PluginAgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: "max"),
        );
        final published = <SessionPromptDefaultsChange>[];
        final subscription = service.promptDefaultsChanges.listen(published.add);
        addTearDown(subscription.cancel);

        final reconciled = await service.reconcileBackendPromptDefaults(sessionId: "s1");

        expect(reconciled?.model, harnessModel);
        expect(plugin.sessionSelectionReads, ["backend-s1"]);
        final stored = (await sessionRepository.getCatalogSession(sessionId: "s1"))?.promptDefaults;
        expect(stored?.agent, "Build");
        expect(stored?.model, harnessModel);
        expect(published.single.promptDefaults.model, harnessModel);
      });

      test("publishes nothing when the harness matches the stored selection", () async {
        await sessionRepository.updatePromptDefaults(sessionId: "s1", agent: "Build", agentModel: harnessModel);
        plugin.sessionSelection = const PluginSessionSelection(
          agent: "Build",
          model: PluginAgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: "max"),
        );
        final published = <SessionPromptDefaultsChange>[];
        final subscription = service.promptDefaultsChanges.listen(published.add);
        addTearDown(subscription.cancel);

        expect(await service.reconcileBackendPromptDefaults(sessionId: "s1"), isNull);

        expect(published, isEmpty);
      });

      test("keeps the stored selection when the harness records no model", () async {
        await sessionRepository.updatePromptDefaults(sessionId: "s1", agent: "Plan", agentModel: harnessModel);
        plugin.sessionSelection = const PluginSessionSelection(agent: "Build", model: null);

        await service.reconcileBackendPromptDefaults(sessionId: "s1");

        final stored = (await sessionRepository.getCatalogSession(sessionId: "s1"))?.promptDefaults;
        expect(stored?.agent, "Plan");
        expect(stored?.model, harnessModel);
      });
    });

    // A harness that fails fast (a CLI that cannot start or resume, or exits
    // before it read the prompt) settles its answer and forgets it while the
    // bridge still records the send; asked after that, it says nothing.
    test("a Sesori prompt's answer on reaching its agent is taken at acceptance, before a fast failure", () async {
      plugin.sesoriReachAfterAcceptance = PluginSesoriPromptReach.failed;

      final accepted = await service.sendPromptAlreadyReserved(
        sessionId: "s1",
        promptId: "notice-1",
        parts: const [PromptPart.text(text: "A notice.")],
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
        command: null,
        commandSource: null,
        mark: const PromptStampNotice(detail: null),
        runContext: null,
      );
      await pumpEventQueue();

      expect(plugin.sesoriPromptReachesAgent(sessionId: "backend-s1", promptId: "notice-1"), isNull);
      expect(await accepted.reachesAgent, PluginSesoriPromptReach.failed);
    });

    group("selectModel", () {
      const chosen = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "high");

      Future<void> sendBridgeTurn() async {
        // As a notice, duty, wake-up or message does: the stored defaults, read at send time.
        final stored = (await sessionRepository.getCatalogSession(sessionId: "s1"))?.promptDefaults;
        await service.sendWithDefaults(
          sessionId: "s1",
          defaults: stored,
          send: (settings) => service.sendPromptAlreadyReserved(
            sessionId: "s1",
            promptId: SessionPromptService.generatePromptId(),
            parts: const [PromptPart.text(text: "Your duty is due.")],
            variant: settings.variant,
            fastMode: settings.fastMode,
            agent: settings.agent,
            model: settings.model,
            command: null,
            commandSource: null,
            mark: null,
            runContext: null,
          ),
        );
      }

      test("stores and publishes the model, keeping the agent and fast mode, for the next bridge turn", () async {
        await sessionRepository.updateRequestedPromptDefaults(
          sessionId: "s1",
          agent: "Build",
          agentModel: const AgentModel(providerID: "openai", modelID: "gpt-5", variant: "low"),
          fastMode: true,
        );
        final published = <SessionPromptDefaultsChange>[];
        final subscription = service.promptDefaultsChanges.listen(published.add);
        addTearDown(subscription.cancel);

        final defaults = await service.selectModel(sessionId: "s1", model: chosen);

        const expected = SessionPromptDefaults(agent: "Build", model: chosen, fastMode: true);
        expect(defaults, expected);
        expect((await sessionRepository.getCatalogSession(sessionId: "s1"))?.promptDefaults, expected);
        expect(published.single.promptDefaults, expected);

        await sendBridgeTurn();

        expect(plugin.lastSendPromptModel, (providerID: "openai", modelID: "gpt-6.3-astra"));
        expect(plugin.lastSendPromptVariant, "high");
        expect(plugin.lastSendPromptAgent, "Build");
        expect(plugin.lastSendPromptFastMode, isTrue);
      });

      test("and a pick sent from the composer replace each other, the later one winning", () async {
        await service.selectModel(sessionId: "s1", model: chosen);
        await service.sendPrompt(
          sessionId: "s1",
          promptId: "user-1",
          parts: const [PromptPart.text(text: "hi")],
          variant: const SessionVariant(id: "low"),
          fastMode: false,
          agent: null,
          model: const PromptModel(providerID: "openai", modelID: "gpt-5"),
          command: null,
          commandSource: null,
          mark: null,
        );

        await sendBridgeTurn();
        expect(plugin.lastSendPromptModel, (providerID: "openai", modelID: "gpt-5"));
        expect(plugin.lastSendPromptVariant, "low");

        await service.selectModel(sessionId: "s1", model: chosen);
        await sendBridgeTurn();
        expect(plugin.lastSendPromptModel, (providerID: "openai", modelID: "gpt-6.3-astra"));
        expect(plugin.lastSendPromptVariant, "high");
      });
    });

    group("on a Sesori agent's session", () {
      const storedModel = AgentModel(providerID: "openai", modelID: "gpt-6.3-astra", variant: "high");
      const reportedModel = AgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: null);

      setUp(() async {
        agentRoles["s1"] = SesoriAgentRole.agent;
        await sessionRepository.updatePromptDefaults(sessionId: "s1", agent: "Build", agentModel: storedModel);
      });

      test("a model the harness reports during a turn does not replace the stored one", () async {
        await service.recordBackendPromptDefaults(
          sessionId: "s1",
          agent: "Build",
          agentModel: reportedModel,
          isCurrentSource: () => true,
        );

        final stored = (await sessionRepository.getCatalogSession(sessionId: "s1"))?.promptDefaults;
        expect(stored?.model, storedModel);
      });

      test("a model the harness selected does not replace the stored one when its chat opens", () async {
        plugin.sessionSelection = const PluginSessionSelection(
          agent: "Build",
          model: PluginAgentModel(providerID: "deepseek", modelID: "deepseek-flash", variant: null),
        );

        expect(await service.reconcileBackendPromptDefaults(sessionId: "s1"), isNull);

        final stored = (await sessionRepository.getCatalogSession(sessionId: "s1"))?.promptDefaults;
        expect(stored?.model, storedModel);
      });

      test("a plain session still takes the model the harness reports", () async {
        agentRoles.clear();

        await service.recordBackendPromptDefaults(
          sessionId: "s1",
          agent: "Build",
          agentModel: reportedModel,
          isCurrentSource: () => true,
        );

        final stored = (await sessionRepository.getCatalogSession(sessionId: "s1"))?.promptDefaults;
        expect(stored?.model, reportedModel);
      });
    });

    group("scheduled runs", () {
      late ScheduledTaskRepository tasks;
      late String taskId;

      /// Whether the run in session s1 has a prompt of the user's own.
      Future<bool> userPrompted() async {
        final runs = await ScheduledTaskDao(database: db).listRunsForTasks(taskIds: {taskId});
        return runs.single.run.userPromptedAt != null;
      }

      setUp(() async {
        tasks = ScheduledTaskRepository(dao: ScheduledTaskDao(database: db));
        final task = await tasks.create(
          definition: const ScheduledTaskDefinition(
            name: "Morning summary",
            prompt: ScheduledTaskPrompt.text(text: "Summarize yesterday"),
            projectId: "/repo",
            pluginId: "fake",
            agent: null,
            model: null,
            variant: null,
            fastMode: false,
            dedicatedWorktree: false,
            schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
            timeZone: "UTC",
            missedRunPolicy: TaskMissedRunPolicy.runWhenBack,
            runMode: TaskRunMode.newSession(),
            approvalMode: TaskApprovalMode.ask,
          ),
          nextDueAt: null,
          now: DateTime.utc(2026, 11, 15),
          command: null,
        );
        final run = await tasks.recordRun(
          taskId: task.id,
          scheduledFor: const ScheduledTaskInstant(at: 0, offsetMinutes: 0),
          outcome: const ScheduledTaskRunOutcome.started(session: null, late: false),
          firedAt: DateTime.utc(2026, 11, 15, 9),
        );
        await tasks.setRunSession(runId: run.id, sessionId: "s1");
        taskId = task.id;
      });

      Future<void> send({required bool byUser}) {
        const parts = [PromptPart.text(text: "Also check the tests")];
        return byUser
            ? service.sendPrompt(
                sessionId: "s1",
                promptId: "prompt-user",
                parts: parts,
                variant: null,
                fastMode: false,
                agent: null,
                model: null,
                command: null,
                commandSource: null,
                mark: null,
              )
            : service.sendPromptAlreadyReserved(
                sessionId: "s1",
                promptId: "prompt-bridge",
                parts: parts,
                variant: null,
                fastMode: false,
                agent: null,
                model: null,
                command: null,
                commandSource: null,
                mark: null,
                runContext: null,
              );
      }

      test("the user's own prompt hands a scheduled run back to the user", () async {
        await send(byUser: true);

        expect(await userPrompted(), isTrue);
        expect(plugin.lastSendPromptOrigin, PluginPromptOrigin.user);
      });

      test("the bridge's own send leaves the run unattended", () async {
        await send(byUser: false);

        expect(await userPrompted(), isFalse);
        expect(plugin.lastSendPromptOrigin, PluginPromptOrigin.sesori);
      });

      test("a marked prompt is Sesori's even when a person's action sent it", () async {
        await service.sendPrompt(
          sessionId: "s1",
          promptId: "prompt-marked",
          parts: const [PromptPart.text(text: "Bridge-written text")],
          variant: null,
          fastMode: false,
          agent: null,
          model: null,
          command: null,
          commandSource: null,
          mark: const PromptStampNotice(detail: null),
        );

        expect(plugin.lastSendPromptOrigin, PluginPromptOrigin.sesori);
      });

      test("a run note leads the bridge's text prompt for the harness only", () async {
        await service.sendPromptAlreadyReserved(
          sessionId: "s1",
          promptId: "prompt-bridge",
          parts: const [PromptPart.text(text: "Also check the tests")],
          variant: null,
          fastMode: false,
          agent: null,
          model: null,
          command: null,
          commandSource: null,
          mark: null,
          runContext: "run note",
        );

        expect(plugin.lastSendPromptParts, [
          const PluginPromptPart.text(text: "run note"),
          const PluginPromptPart.text(text: "Also check the tests"),
        ]);
      });
    });

    test("failed durable cancellation blocks a manual prompt; a projection failure does not", () async {
      Future<void> send() => service.sendPrompt(
        commandSource: null,
        sessionId: "s1",
        promptId: "manual",
        parts: const [PromptPart.text(text: "resume")],
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
        command: null,
        mark: null,
      );
      continuations.cancellationError = StateError("fixture persistence failure");
      await expectLater(send(), throwsStateError);
      expect(plugin.lastSendPromptSessionId, isNull);
      continuations
        ..cancellationError = null
        ..changed = true;
      await send();
      expect(continuations.cancellations, ["s1"]);
      expect(plugin.lastSendPromptSessionId, "backend-s1");
    });

    test("refuses a prompt to an archived session without reaching the plugin", () async {
      await db.sessionDao.setArchived(sessionId: "s1", archivedAt: 5, updatedAt: 5, projectionUpdatedAt: 5);

      await expectLater(
        service.sendPrompt(
          commandSource: null,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "s1",
          parts: const [PromptPart.text(text: "hello")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          mark: null,
        ),
        throwsA(
          isA<SessionArchivedReadOnlyException>().having(
            (e) => e.rejection,
            "rejection",
            const SessionArchivedRejection(sessionId: "s1", reason: SessionArchivedReason.archivedReadOnly),
          ),
        ),
      );
      expect(plugin.lastSendPromptSessionId, isNull);
    });

    test("refuses a command to an archived session without reaching the plugin", () async {
      await db.sessionDao.setArchived(sessionId: "s1", archivedAt: 5, updatedAt: 5, projectionUpdatedAt: 5);

      await expectLater(sendCommand(), throwsA(isA<SessionArchivedReadOnlyException>()));
      expect(plugin.lastSendCommandSessionId, isNull);
    });

    test("propagates a command dispatch failure", () async {
      // The fast-fail dispatch window lives inside the OpenCode plugin (see
      // OpenCodeService) — the bridge stays plugin-agnostic and simply
      // surfaces whatever the plugin throws.
      final completer = Completer<void>();
      plugin.sendCommandCompleter = completer;

      // Attach the expectation first, then wait until the plugin has reached
      // and started awaiting its injected future before failing it.
      final pending = expectLater(sendCommand(), throwsA(isA<StateError>()));
      while (plugin.lastSendCommandSessionId == null) {
        await Future<void>.delayed(Duration.zero);
      }
      completer.completeError(StateError("unknown command"));
      await pending;
    });

    test("updates prompt defaults after the command is dispatched", () async {
      await insertTestSession(
        db: db,
        sessionId: "s-defaults-command",
        backendSessionId: "backend-defaults-command",
        pluginId: "fake",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: "old-agent",
        agentModel: null,
      );
      await service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-defaults-command",
        parts: const [PromptPart.text(text: "")],
        variant: const SessionVariant(id: "low"),
        agent: "planner",
        model: const PromptModel(providerID: "openai", modelID: "gpt-4o"),
        command: "review",
        mark: null,
      );

      final dbSession =
          await db.sessionDao.getSession(sessionId: "s-defaults-command") ?? fail("missing stored session");
      expect(dbSession.lastAgent, equals("planner"));
      expect(dbSession.lastAgentModel?.providerID, equals("openai"));
      expect(dbSession.lastAgentModel?.modelID, equals("gpt-4o"));
      expect(dbSession.lastAgentModel?.variant, equals("low"));
    });

    test("emits committed prompt default changes", () async {
      await insertTestSession(
        db: db,
        sessionId: "s-defaults-event",
        backendSessionId: "backend-defaults-event",
        pluginId: "fake",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      final changeFuture = service.promptDefaultsChanges.first;

      await service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s-defaults-event",
        parts: const [PromptPart.text(text: "Hello")],
        variant: const SessionVariant(id: "high"),
        agent: "planner",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5"),
        command: null,
        mark: null,
      );

      final change = await changeFuture;
      expect(change.sessionId, "s-defaults-event");
      expect(change.promptDefaults.agent, "planner");
      expect(change.promptDefaults.model?.providerID, "openai");
      expect(change.promptDefaults.model?.modelID, "gpt-5");
      expect(change.promptDefaults.model?.variant, "high");
    });

    test("runs prompts and commands on the session's account", () async {
      await HarnessAccountDao(database: db).insertAccount(
        account: const HarnessAccountDto(id: "work", pluginId: "fake", label: "Work", createdAt: 1),
      );
      await db.sessionDao.setAccount(sessionId: "s1", accountId: "work");

      await service.sendPrompt(
        commandSource: null,
        promptId: "prompt-account",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "Hello")],
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
        command: null,
        mark: null,
      );

      expect(plugin.lastSendPromptAccountId, "work");
    });

    test("forwards fast mode to the plugin and stores it as the session's choice", () async {
      final changeFuture = service.promptDefaultsChanges.first;

      await service.sendPrompt(
        commandSource: null,
        promptId: "prompt-fast",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "Hello")],
        variant: null,
        fastMode: true,
        agent: "planner",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5"),
        command: null,
        mark: null,
      );
      await service.sendPrompt(
        commandSource: null,
        promptId: "prompt-fast-command",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "args")],
        variant: null,
        fastMode: true,
        agent: "planner",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5"),
        command: "review",
        mark: null,
      );

      expect(plugin.lastSendPromptFastMode, isTrue);
      expect(plugin.lastSendCommandFastMode, isTrue);
      expect((await changeFuture).promptDefaults.fastMode, isTrue);
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.fastMode, isTrue);
    });

    test("backend-reported prompt defaults keep the stored fast mode", () async {
      await service.sendPrompt(
        commandSource: null,
        promptId: "prompt-fast",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "Hello")],
        variant: null,
        fastMode: true,
        agent: "planner",
        model: const PromptModel(providerID: "openai", modelID: "gpt-5"),
        command: null,
        mark: null,
      );

      // Backend prompt-default events and history replay persist through this path.
      await sessionRepository.updatePromptDefaults(
        sessionId: "s1",
        agent: "builder",
        agentModel: const AgentModel(providerID: "openai", modelID: "gpt-5-mini", variant: null),
      );

      final session = await sessionRepository.getCatalogSession(sessionId: "s1");
      expect(session?.promptDefaults?.agent, "builder");
      expect(session?.promptDefaults?.model?.modelID, "gpt-5-mini");
      expect(session?.promptDefaults?.fastMode, isTrue);
    });

    test("suppresses completion immediately while backend actions retain arrival order", () async {
      final abortService = SessionAbortService(
        waitingPrompts: createTestWaitingPromptService(sessions: sessionRepository),
        continuations: const EmptySessionContinuations(),
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        sessionRepository: sessionRepository,
        dispatcher: dispatcher,
      );
      addTearDown(abortService.dispose);
      final events = <String>[];
      final defaultsSubscription = service.promptDefaultsChanges.listen(
        (change) => events.add("defaults:${change.promptDefaults.agent}"),
      );
      final abortSubscription = abortService.abortStartedSessions.listen(
        (_) => events.add("abort"),
      );
      addTearDown(defaultsSubscription.cancel);
      addTearDown(abortSubscription.cancel);
      final commandGate = Completer<void>();
      plugin.sendCommandCompleter = commandGate;

      final command = service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "arguments")],
        variant: null,
        agent: "first",
        model: null,
        command: "review",
        mark: null,
      );
      while (plugin.lastSendCommandSessionId == null) {
        await Future<void>.delayed(Duration.zero);
      }
      final abort = abortService.abortSession(
        sessionId: "s1",
        subAgents: SessionAbortSubAgentPolicy.stop,
        useAtomicStop: false,
        source: SessionStopSource.clientRequest,
      );
      final prompt = service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "later")],
        variant: null,
        agent: "second",
        model: null,
        command: null,
        mark: null,
      );
      await Future<void>.delayed(Duration.zero);
      expect(events, ["abort"]);
      expect(plugin.lastAbortSessionId, isNull);
      expect(plugin.lastSendPromptSessionId, isNull);

      commandGate.complete();
      await Future.wait([command, abort, prompt]);
      expect(events, ["abort", "defaults:first", "defaults:second"]);
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.lastAgent, "second");
    });

    test("plain prompts are unaffected and delegate to sendPrompt", () async {
      await service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "Hello")],
        variant: null,
        agent: null,
        model: null,
        command: null,
        mark: null,
      );

      expect(plugin.lastSendPromptSessionId, equals("backend-s1"));
      expect(plugin.lastSendCommand, isNull);
    });

    test("a repeated prompt or command id succeeds without reaching the plugin again", () async {
      Future<void> sendHello() => service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-2",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "Hello")],
        variant: null,
        agent: null,
        model: null,
        command: null,
        mark: null,
      );
      await sendCommand();
      await sendHello();
      // Reaching the plugin again would now fail the send.
      plugin
        ..sendCommandError = StateError("command sent twice")
        ..sendPromptError = StateError("prompt sent twice");

      await sendCommand();
      await sendHello();
    });

    test("an accepted send acknowledges the session's interruption; a rejected one does not", () async {
      final mutations = RecordingInterruptionMutations();
      final acknowledging = SessionPromptService(
        waitingPrompts: createTestWaitingPromptService(sessions: sessionRepository),
        leftBehindProcesses: FakeLeftBehindProcesses(),
        sesoriAgents: const FakeSesoriAgents(),
        continuations: RecordingSessionContinuations(),
        mutations: mutations,
        views: const PassThroughSessionViews(),
        sessionRepository: sessionRepository,
        acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: db)),
        dispatcher: dispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
        sessionOptionsService: optionsService,
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        chatHistory: createTestChatHistory().service,
        scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: db)),
      );
      addTearDown(acknowledging.dispose);
      Future<void> sendHello() => acknowledging.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "Hello")],
        variant: null,
        agent: null,
        model: null,
        command: null,
        mark: null,
      );

      plugin.sendPromptError = StateError("backend unavailable");
      await expectLater(sendHello(), throwsA(isA<StateError>()));
      expect(mutations.acknowledged, isEmpty);

      plugin.sendPromptError = null;
      await sendHello();
      expect(mutations.acknowledged, ["s1"]);
    });

    test("a send the plugin rejects stays retryable with the same prompt id", () async {
      Future<void> sendHello() => service.sendPrompt(
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "s1",
        parts: const [PromptPart.text(text: "Hello")],
        variant: null,
        agent: null,
        model: null,
        command: null,
        mark: null,
      );
      plugin.sendPromptError = StateError("backend unavailable");
      await expectLater(sendHello(), throwsA(isA<StateError>()));

      plugin.sendPromptError = null;
      await sendHello();
      expect(plugin.lastSendPromptSessionId, equals("backend-s1"));
    });

    test("invalidates the options cache when a command leaves the plugin catalog", () async {
      plugin.sendCommandError = const PluginStaleOptionsException(
        operation: "sendCommand",
        message: "command unavailable",
      );

      await expectLater(
        sendCommand(command: "removed-command"),
        throwsA(
          isA<StaleSessionPromptOptionsException>().having(
            (error) => error.cause,
            "cause",
            isA<PluginStaleOptionsException>(),
          ),
        ),
      );

      expect(optionsService.explicitInvalidations.single, (pluginId: "fake", projectId: "/repo"));
    });

    test("names the sent catalog ids and the plugin's reason in the stale refusal's log text", () async {
      plugin.sendPromptError = const PluginStaleOptionsException(operation: "sendPrompt", message: "unsupported agent");

      await expectLater(
        service.sendPrompt(
          commandSource: null,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "s1",
          parts: const [PromptPart.text(text: "Hello")],
          variant: const SessionVariant(id: "high"),
          agent: "removed-agent",
          model: const PromptModel(providerID: "anthropic", modelID: "claude-x"),
          command: null,
          mark: null,
        ),
        throwsA(
          isA<StaleSessionPromptOptionsException>().having(
            (error) => error.toString(),
            "toString",
            allOf(
              contains("agent removed-agent, model anthropic/claude-x, variant high"),
              contains("unsupported agent"),
            ),
          ),
        ),
      );
    });

    test("invalidates the options cache and rethrows when the plugin reports stale options", () async {
      plugin.sendPromptError = const PluginStaleOptionsException(operation: "sendPrompt", message: "unsupported agent");

      await expectLater(
        service.sendPrompt(
          commandSource: null,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "s1",
          parts: const [PromptPart.text(text: "Hello")],
          variant: null,
          agent: "removed-agent",
          model: null,
          command: null,
          mark: null,
        ),
        throwsA(
          isA<StaleSessionPromptOptionsException>().having(
            (error) => error.cause,
            "cause",
            isA<PluginStaleOptionsException>(),
          ),
        ),
      );

      expect(optionsService.explicitInvalidations.single, (pluginId: "fake", projectId: "/repo"));
      // The rejected selection is not persisted as the session's defaults.
      expect((await db.sessionDao.getSession(sessionId: "s1") ?? fail("missing stored session")).lastAgent, isNull);
    });

    group("a bridge prompt refused for stale options", () {
      const staleDefaults = SessionPromptDefaults(
        agent: "removed-agent",
        model: AgentModel(providerID: "p", modelID: "m", variant: "removed"),
        fastMode: false,
      );
      const staleRefusal = StaleSessionPromptOptionsException(
        cause: PluginStaleOptionsException(operation: "sendPrompt", message: "unsupported agent"),
        causeStackTrace: StackTrace.empty,
        agent: null,
        model: null,
        variant: null,
      );

      Future<List<PromptSettings>> sendRefusingFirst({required SessionPromptDefaults defaults}) async {
        final sent = <PromptSettings>[];
        await service.sendWithDefaults(
          sessionId: "s1",
          defaults: defaults,
          send: (settings) async {
            sent.add(settings);
            if (sent.length == 1) throw staleRefusal;
          },
        );
        return sent;
      }

      test("is resent once with the agent and variant corrected against the rediscovered catalog", () async {
        optionsService.refreshOutcome = SessionOptionsAvailable(response: _catalog(modelAvailable: true));

        final sent = await sendRefusingFirst(defaults: staleDefaults);

        expect(optionsService.explicitRefreshes.single, (pluginId: "fake", projectId: "/repo"));
        expect(sent, hasLength(2));
        expect(sent.last.agent, "build");
        expect(sent.last.model, const PromptModel(providerID: "p", modelID: "m"));
        expect(sent.last.variant, const SessionVariant(id: "high"));
      });

      test("is rethrown when the catalog no longer offers the model", () async {
        optionsService.refreshOutcome = SessionOptionsAvailable(response: _catalog(modelAvailable: false));

        await expectLater(sendRefusingFirst(defaults: staleDefaults), throwsA(same(staleRefusal)));
      });

      test("is rethrown when the catalog already offers every option", () async {
        optionsService.refreshOutcome = SessionOptionsAvailable(response: _catalog(modelAvailable: true));
        const current = SessionPromptDefaults(
          agent: "build",
          model: AgentModel(providerID: "p", modelID: "m", variant: "high"),
          fastMode: false,
        );

        await expectLater(sendRefusingFirst(defaults: current), throwsA(same(staleRefusal)));
      });

      test("still starting, not stale, is rethrown without correcting the default effort or resending", () async {
        optionsService.refreshOutcome = SessionOptionsAvailable(response: _catalog(modelAvailable: true));
        const stillStarting = SessionPromptRefusedException(
          cause: PluginRefusalException(
            operation: "loadFolder",
            userFacingReason: "OpenCode is still starting. Try again in a moment.",
            cause: null,
          ),
          causeStackTrace: StackTrace.empty,
        );
        final sent = <PromptSettings>[];

        await expectLater(
          service.sendWithDefaults<void>(
            sessionId: "s1",
            defaults: const SessionPromptDefaults(
              agent: "build",
              model: AgentModel(providerID: "p", modelID: "m", variant: null),
              fastMode: false,
            ),
            send: (settings) async {
              sent.add(settings);
              throw stillStarting;
            },
          ),
          throwsA(same(stillStarting)),
        );

        expect(sent, hasLength(1));
        expect(optionsService.explicitRefreshes, isEmpty);
      });

      test("is rethrown when the catalog can't be read", () async {
        optionsService.refreshOutcome = const SessionOptionsCacheUnavailable();

        await expectLater(sendRefusingFirst(defaults: staleDefaults), throwsA(same(staleRefusal)));
      });

      group("for a scheduled run's own settings", () {
        const staleSettings = (
          variant: SessionVariant(id: "removed"),
          fastMode: false,
          agent: "removed-agent",
          model: PromptModel(providerID: "p", modelID: "m"),
        );

        Future<List<PromptSettings>> sendInScopeRefusingFirst() async {
          final sent = <PromptSettings>[];
          final result = await service.sendWithSettingsIn(
            pluginId: "fake",
            projectId: "/repo",
            settings: staleSettings,
            send: (settings) async {
              sent.add(settings);
              if (sent.length == 1) throw staleRefusal;
              return "sent";
            },
          );
          expect(result, "sent");
          return sent;
        }

        test("are resent once corrected against that harness's rediscovered catalog", () async {
          optionsService.refreshOutcome = SessionOptionsAvailable(response: _catalog(modelAvailable: true));

          final sent = await sendInScopeRefusingFirst();

          expect(optionsService.explicitRefreshes.single, (pluginId: "fake", projectId: "/repo"));
          expect(sent.first, staleSettings);
          expect(sent.last, (
            variant: const SessionVariant(id: "high"),
            fastMode: false,
            agent: "build",
            model: const PromptModel(providerID: "p", modelID: "m"),
          ));
        });

        test("are rethrown when the catalog no longer offers the model", () async {
          optionsService.refreshOutcome = SessionOptionsAvailable(response: _catalog(modelAvailable: false));

          await expectLater(sendInScopeRefusingFirst(), throwsA(same(staleRefusal)));
        });
      });
    });
  });

  group("SessionPromptService.correctedDefaults", () {
    test("keeps an unset agent unset and turns off a fast mode the model doesn't offer", () {
      final corrected = SessionPromptService.correctedDefaults(
        defaults: const SessionPromptDefaults(
          agent: null,
          model: AgentModel(providerID: "p", modelID: "m", variant: "low"),
          fastMode: true,
        ),
        catalog: _catalog(modelAvailable: true),
      );

      expect(
        corrected,
        const SessionPromptDefaults(
          agent: null,
          model: AgentModel(providerID: "p", modelID: "m", variant: "low"),
          fastMode: false,
        ),
      );
    });
  });

  group("SessionPromptService file delivery", () {
    late FakeBridgePlugin plugin;
    late AppDatabase db;
    late TestPluginRuntime runtime;
    late SessionOperationDispatcher dispatcher;
    late SessionPromptService service;
    late Directory uploadsParent;
    late String uploadsRoot;

    setUp(() async {
      db = createTestDatabase();
      plugin = FakeBridgePlugin();
      runtime = createTestPluginRuntime(plugins: [plugin]);
      uploadsParent = await Directory.systemTemp.createTemp("session-prompt-uploads-");
      uploadsRoot = p.join(uploadsParent.path, "uploads");
      final sessionRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
        runtime: runtime,
      );
      dispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      service = SessionPromptService(
        waitingPrompts: createTestWaitingPromptService(sessions: sessionRepository),
        leftBehindProcesses: FakeLeftBehindProcesses(),
        sesoriAgents: const FakeSesoriAgents(),
        continuations: RecordingSessionContinuations(),
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        sessionRepository: sessionRepository,
        acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: db)),
        dispatcher: dispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
        sessionOptionsService: FakeSessionOptionsService(),
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: uploadsRoot),
        chatHistory: createTestChatHistory().service,
        scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: db)),
      );
      await insertTestSession(
        db: db,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        pluginId: "fake",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
    });

    tearDown(() async {
      await service.dispose();
      await dispatcher.dispose();
      await plugin.close();
      await db.close();
      await uploadsParent.delete(recursive: true);
    });

    Future<void> send({
      required List<PromptPart> parts,
      String promptId = "prompt-1",
      String? command,
    }) {
      return service.sendPrompt(
        commandSource: null,
        sessionId: "s1",
        promptId: promptId,
        parts: parts,
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
        command: command,
        mark: null,
      );
    }

    List<FileSystemEntity> savedFolders() {
      final sessionFolder = Directory(p.join(uploadsRoot, "s1"));
      return sessionFolder.existsSync() ? sessionFolder.listSync() : const [];
    }

    const file = PromptPart.fileData(mime: "application/octet-stream", base64: "bm90ZXM=", filename: "notes.txt");
    const image = PromptPart.fileData(mime: "image/png", base64: "iVBORw0KGgo=", filename: "shot.png");

    test("saves a file under the session and sends the agent its note in place", () async {
      await send(
        parts: const [
          PromptPart.text(text: "Read"),
          file,
          PromptPart.text(text: "please"),
        ],
      );

      final savedPath = p.join(savedFolders().single.path, "notes.txt");
      expect(File(savedPath).readAsStringSync(), "notes");
      expect(plugin.lastSendPromptParts, [
        _pluginText("Read"),
        _pluginText('Attached file "notes.txt": `$savedPath`'),
        _pluginText("please"),
      ]);
    });

    test("does not save the files of a repeated accepted prompt again", () async {
      await send(parts: const [file]);
      await send(parts: const [file]);

      expect(savedFolders(), hasLength(1));
    });

    test("passes an image inline when the session's plugin takes images", () async {
      await send(parts: const [image]);

      expect(plugin.lastSendPromptParts, [isA<PluginPromptPartFileData>()]);
      expect(savedFolders(), isEmpty);
    });

    test("saves an image when the session's plugin doesn't take images", () async {
      runtime.promptAttachmentPluginIds.remove("fake");

      await send(parts: const [image]);

      expect(plugin.lastSendPromptParts, [_pluginText(startsWith('Attached file "shot.png": `'))]);
      expect(savedFolders(), hasLength(1));
    });

    test("saves nothing for a command", () async {
      await send(
        parts: const [
          PromptPart.text(text: "args"),
          file,
        ],
        command: "review",
      );

      expect(plugin.lastSendCommand, "review");
      expect(Directory(uploadsRoot).existsSync(), isFalse);
    });
  });
}

Matcher _pluginText(Object? text) => isA<PluginPromptPartText>().having((part) => part.text, "text", text);

SessionOptionsResponse _catalog({required bool modelAvailable}) => SessionOptionsResponse(
  agents: const Agents(
    agents: [
      AgentInfo(name: "explore", description: null, model: null, mode: AgentMode.subagent),
      AgentInfo(name: "build", description: null, model: null, mode: AgentMode.primary),
    ],
  ),
  providers: ProviderListResponse(
    items: [
      ProviderInfo(
        id: "p",
        name: "Provider",
        defaultModelID: "m",
        models: {
          "m": ProviderModel(
            id: "m",
            providerID: "p",
            name: "Model",
            variants: const ["low", "high"],
            defaultVariant: "high",
            family: null,
            isAvailable: modelAvailable,
            fastMode: null,
            releaseDate: null,
          ),
        },
      ),
    ],
    connectedOnly: false,
  ),
  commands: const CommandListResponse(items: []),
  lastUsedPromptDefaults: null,
  lastUsedAccountId: null,
);
