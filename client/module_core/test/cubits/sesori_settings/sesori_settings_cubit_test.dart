import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart";

const _hourly = CheckInSettings(
  cadenceMinutes: 60,
  quietHours: CheckInQuietHours(startMinute: 22 * 60, endMinute: 7 * 60),
  dailyCheckInCap: 24,
);

BridgeSettingsLoadResult _settingsWith({required CheckInSettings checkIns}) => BridgeSettingsLoadSupported(
  response: BridgeSettingsResponse(
    pullRequestRefresh: null,
    yolo: const YoloSettingsResponse(enabled: false),
    warmUpPluginsOnSessionOpen: null,
    agentToolsEnabled: null,
    releaseTrack: null,
    preventSleep: null,
    checkIns: checkIns,
  ),
);

SesoriSkill _skill({required String id, required SesoriSkillAudience audience, required int createdAt}) => SesoriSkill(
  id: id,
  name: id,
  description: "",
  audience: audience,
  learnedByAgentId: null,
  createdAt: createdAt,
  text: "",
);

class _MockBridgeSettingsRepository() extends Mock implements BridgeSettingsRepository;

final _seo = agentSummary(id: "seo", pause: null);
final _dev = agentSummary(id: "dev", pause: null);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late MockSesoriProfileService profileService;
  late _MockBridgeSettingsRepository settingsRepository;
  late BridgeSettingsService bridgeSettings;
  late MockAgentsRepository agentsRepository;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late MockConnectionService connectionService;
  late MockSessionRepository sessionRepository;
  late PublishSubject<SseEvent> events;
  late MockSseEventTracker sseEventTracker;

  SesoriSettingsCubit createCubit() {
    final cubit = SesoriSettingsCubit(
      profileService: profileService,
      bridgeSettings: bridgeSettings,
      agentsService: SesoriAgentsService(
        agentsRepository: agentsRepository,
        calendarRepository: MockCalendarRepository(),
        pullRequestWatchRepository: MockPullRequestWatchRepository(),
        sessionRepository: sessionRepository,
        pluginManagementService: stubbedPluginManagementService(),
        profileService: profileService,
        connectionService: MockConnectionService(),
      ),
      connectionService: connectionService,
      sseEventTracker: sseEventTracker,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUpAll(() => registerFallbackValue(CheckInSettings.defaults));

  setUp(() {
    profileService = MockSesoriProfileService();
    settingsRepository = _MockBridgeSettingsRepository();
    connectionService = MockConnectionService();
    status = BehaviorSubject.seeded(const ConnectionStatus.disconnected());
    when(() => connectionService.status).thenAnswer((_) => status);
    events = PublishSubject();
    addTearDown(events.close);
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    sessionRepository = MockSessionRepository();
    sseEventTracker = MockSseEventTracker();
    bridgeSettings = BridgeSettingsService(repository: settingsRepository, connectionService: connectionService);
    addTearDown(bridgeSettings.onDispose);
    agentsRepository = MockAgentsRepository();
    computer = BehaviorSubject.seeded(readyComputer(profile: mainProfile));
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => settingsRepository.load()).thenAnswer((_) async => _settingsWith(checkIns: CheckInSettings.defaults));
    when(() => agentsRepository.listAgents(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success([_seo, _dev]),
    );
    when(() => agentsRepository.listProfileSkills(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success([
        _skill(
          id: "business",
          audience: const SesoriSkillAudience.everyone(returnToAgentIds: []),
          createdAt: 1,
        ),
        _skill(
          id: "updates",
          audience: const SesoriSkillAudience.everyone(returnToAgentIds: []),
          createdAt: 3,
        ),
        _skill(id: "handing-out", audience: const SesoriSkillAudience.sesori(), createdAt: 2),
        _skill(
          id: "console",
          audience: const SesoriSkillAudience.agents(agentIds: ["seo"]),
          createdAt: 4,
        ),
        _skill(
          id: "release",
          audience: const SesoriSkillAudience.agents(agentIds: ["seo", "dev"]),
          createdAt: 5,
        ),
        _skill(id: "newer-bridge", audience: const SesoriSkillAudience.unknown(), createdAt: 6),
      ]),
    );
  });

  tearDown(() async {
    await computer.close();
    await status.close();
  });

  test("shows the open profile's harness at once, then its check-ins, agents and skills", () async {
    final cubit = createCubit();
    expect(
      cubit.state,
      const SesoriSettingsState.open(
        profileName: "Main",
        pluginId: "claude",
        // The fixture's bridge predates moving Sesori.
        ai: SesoriSettingsAi.olderBridge(),
        checkIns: SesoriCheckIns.loading(),
        agents: SesoriSettingsAgents.loading(),
        supportsAddedMcpServers: false,
      ),
    );

    await pumpEventQueue();

    final state = cubit.state as SesoriSettingsOpen;
    expect(state.checkIns, const SesoriCheckIns.loaded(settings: CheckInSettings.defaults, problem: null));
    final agents = (state.agents as SesoriSettingsAgentsLoaded).skills;
    expect(agents.agents, [_seo, _dev]);
    expect(agents.everyone.map((skill) => skill.id), ["updates", "business"]);
    expect(agents.sesoriOnly.map((skill) => skill.id), ["handing-out"]);
    expect(agents.byAgent.map((id, skills) => MapEntry(id, skills.map((skill) => skill.id).toList())), {
      "seo": ["release", "console"],
      "dev": ["release"],
    });
  });

  group("Sesori's AI", () {
    const opus = AgentModel(providerID: "anthropic", modelID: "opus-5.5", variant: "high");
    const sonnet = AgentModel(providerID: "anthropic", modelID: "sonnet-5", variant: null);
    const haiku = AgentModel(providerID: "anthropic", modelID: "haiku-5", variant: null);
    const harnesses = [
      SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
      SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
    ];

    SesoriComputerState movable({required SesoriProfileSummary profile}) => SesoriComputerState.ready(
      bridgeId: "computer-a",
      sesori: SesoriState(
        profiles: [profile, workProfile],
        eligibleHarnesses: harnesses,
        supportsOrchestratorHarness: true,
        supportsAddedMcpServers: true,
      ),
      openProfile: profile,
    );

    Session sesoriSession({
      required String id,
      required String pluginId,
      required AgentModel? model,
      String? accountId,
    }) => testSession(id: id, pluginId: pluginId).copyWith(
      accountId: accountId,
      promptDefaults: SessionPromptDefaults(agent: null, model: model, fastMode: false),
    );

    late SesoriAgentsService agentsService;

    /// Sesori's AI state and queue, as the app's one [SesoriAiWriteService]
    /// holds them over [agentsService].
    SesoriAiWriteService createService() {
      agentsService = SesoriAgentsService(
        agentsRepository: agentsRepository,
        calendarRepository: MockCalendarRepository(),
        pullRequestWatchRepository: MockPullRequestWatchRepository(),
        sessionRepository: sessionRepository,
        pluginManagementService: stubbedPluginManagementService(),
        profileService: profileService,
        connectionService: MockConnectionService(),
      );
      final service = SesoriAiWriteService(agentsService: agentsService, connectionService: connectionService);
      addTearDown(service.dispose);
      addTearDown(agentsService.dispose);
      return service;
    }

    setUp(() {
      computer.add(movable(profile: mainProfile));
      when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer(
        (_) async => ApiResponse.success(sesoriSession(id: "sesori-session", pluginId: "claude", model: opus)),
      );
    });

    test("opens the sheet for Sesori's agent and project; without its chat or on an older bridge it cannot", () async {
      final cubit = createCubit();
      expect(
        (cubit.state as SesoriSettingsOpen).ai,
        const SesoriSettingsAi.ready(agentId: "sesori", projectId: "scratch", harnesses: harnesses),
      );
      expect((cubit.state as SesoriSettingsOpen).supportsAddedMcpServers, isTrue);
      expect(await cubit.loadAccounts(), {"claude": <HarnessAccountSummary>[], "codex": <HarnessAccountSummary>[]});

      computer.add(movable(profile: workProfile));
      await pumpEventQueue();
      expect((cubit.state as SesoriSettingsOpen).ai, const SesoriSettingsAi.missing());

      computer.add(readyComputer(profile: mainProfile));
      await pumpEventQueue();
      expect((cubit.state as SesoriSettingsOpen).ai, const SesoriSettingsAi.olderBridge());
    });

    test("Settings and Sesori's agent page share one AI state and queue: a pick on either shows on both", () async {
      final service = createService();
      for (final model in [sonnet, haiku]) {
        when(
          () => agentsRepository.setModel(
            computer: any(named: "computer"),
            agentId: "sesori",
            model: model,
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(SessionPromptDefaults(agent: null, model: model, fastMode: false)),
        );
      }
      final cubit = createCubit();
      final ready = (cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiReady;

      // As the shells build them: Settings from its ready state, the agent
      // page's cubit from its agent id.
      final settings = service.of(target: ready.agentId);
      final agentPage = service.of(target: "sesori");
      expect(identical(settings, agentPage), isTrue);

      // Sesori is not on the roster; its profile names its chat.
      await settings.reload();
      expect(agentPage.shown?.current, (pluginId: "claude", model: opus, accountId: null));

      expect(await settings.writeModel(pluginId: "claude", model: sonnet), isTrue);
      expect(agentPage.shown?.current.model, sonnet);
      expect(await agentPage.writeModel(pluginId: "claude", model: haiku), isTrue);
      expect(settings.shown?.current.model, haiku);
    });

    test(
      "r4977679642: once Sesori moves on another device, a pick from the sheet left on its old chat writes nothing",
      () async {
        when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer(
          (_) async => ApiResponse.success(
            sesoriSession(id: "sesori-session", pluginId: "claude", model: opus, accountId: "work"),
          ),
        );
        when(() => sessionRepository.getSession(sessionId: "codex-session")).thenAnswer(
          (_) async => ApiResponse.success(sesoriSession(id: "codex-session", pluginId: "codex", model: null)),
        );
        final writes = createService().of(target: "sesori");
        await writes.reload();
        expect(writes.shown?.current, (pluginId: "claude", model: opus, accountId: "work"));

        // Another device moved Sesori to Codex; its profile arrives first.
        computer.add(
          movable(
            profile: mainProfile.copyWith(
              pluginId: "codex",
              orchestrator: const SesoriOrchestratorSummary(
                agentId: "sesori",
                projectId: "scratch",
                sessionNumber: 2,
                sessionId: "codex-session",
              ),
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        // The sheet still shows Claude on Work; the computer's login is tapped.
        expect(await writes.writeAccount(pluginId: "claude", accountId: null), isNull);
        verifyNever(
          () => agentsRepository.setAccount(
            computer: any(named: "computer"),
            agentId: any(named: "agentId"),
            accountId: any(named: "accountId"),
          ),
        );

        await pumpEventQueue();
        expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: null));
      },
    );

    SesoriComputerState movedTo({required String sessionId, required int sessionNumber}) => movable(
      profile: mainProfile.copyWith(
        pluginId: "codex",
        orchestrator: SesoriOrchestratorSummary(
          agentId: "sesori",
          projectId: "scratch",
          sessionNumber: sessionNumber,
          sessionId: sessionId,
        ),
      ),
    );

    test("r4977824432: a read of the chat Sesori left before its profile caught up reads the new chat", () async {
      Completer<ApiResponse<Session>>? held;
      final claudeWork = sesoriSession(id: "sesori-session", pluginId: "claude", model: opus, accountId: "work");
      when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer(
        (_) => held?.future ?? Future.value(ApiResponse.success(claudeWork)),
      );
      when(() => sessionRepository.getSession(sessionId: "codex-session")).thenAnswer(
        (_) async => ApiResponse.success(
          sesoriSession(id: "codex-session", pluginId: "codex", model: null, accountId: "personal"),
        ),
      );
      when(
        () => agentsRepository.setHarness(
          computer: any(named: "computer"),
          agentId: "sesori",
          pluginId: "codex",
          model: null,
          accountId: "personal",
        ),
      ).thenAnswer(
        (_) async => const AgentHarnessSwitched(
          agent: SesoriAgentSummary(
            id: "sesori",
            name: "Sesori",
            label: null,
            pluginId: "codex",
            sessionNumber: 2,
            sessionId: "codex-session",
            pause: null,
            retiredAt: null,
            outage: null,
          ),
        ),
      );
      final writes = createService().of(target: "sesori");
      await writes.reload();

      // A read of the Claude chat is held while Sesori moves to Codex here;
      // its profile still names the Claude chat.
      final hold = held = Completer();
      final stale = writes.reload();
      await pumpEventQueue();
      expect(
        await writes.writeMove(pluginId: "claude", to: (pluginId: "codex", model: null, accountId: "personal")),
        AgentHarnessSwitchOutcome.done,
      );
      hold.complete(ApiResponse.success(claudeWork));
      await stale;

      expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: "personal"));
      expect(await writes.writeAccount(pluginId: "claude", accountId: null), isNull);
      verifyNever(
        () => agentsRepository.setAccount(
          computer: any(named: "computer"),
          agentId: any(named: "agentId"),
          accountId: any(named: "accountId"),
        ),
      );
      // The late profile still naming the Claude chat changes nothing.
      computer.add(movable(profile: mainProfile));
      await pumpEventQueue();
      expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: "personal"));
    });

    test(
      "r4977824443: a write answered after Sesori moved on another device changes nothing on its new chat",
      () async {
        when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer(
          (_) async => ApiResponse.success(
            sesoriSession(id: "sesori-session", pluginId: "claude", model: opus, accountId: "work"),
          ),
        );
        when(() => sessionRepository.getSession(sessionId: "codex-session")).thenAnswer(
          (_) async => ApiResponse.success(
            sesoriSession(id: "codex-session", pluginId: "codex", model: null, accountId: "personal"),
          ),
        );
        final reset = Completer<AgentAccountSwitch>();
        when(
          () => agentsRepository.setAccount(
            computer: any(named: "computer"),
            agentId: "sesori",
            accountId: null,
          ),
        ).thenAnswer((_) => reset.future);
        final writes = createService().of(target: "sesori");
        await writes.reload();

        final written = writes.writeAccount(pluginId: "claude", accountId: null);
        await pumpEventQueue();
        computer.add(movedTo(sessionId: "codex-session", sessionNumber: 2));
        await pumpEventQueue();
        expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: "personal"));

        reset.complete(
          AgentAccountSwitched(
            session: sesoriSession(id: "sesori-session", pluginId: "claude", model: opus),
          ),
        );
        expect(await written, AgentAccountSwitchOutcome.done);
        expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: "personal"));
      },
    );

    test("r4977782588: a reconnect reads Sesori again, since changes made meanwhile are not replayed", () async {
      final writes = createService().of(target: "sesori");
      await writes.reload();
      expect(writes.shown?.current.model, opus);

      when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer(
        (_) async => ApiResponse.success(sesoriSession(id: "sesori-session", pluginId: "claude", model: sonnet)),
      );
      status.add(connectedStatus());
      await pumpEventQueue();
      expect(writes.shown?.current.model, sonnet);
    });

    test("r4977782602: the sheet's busy state follows Sesori's chat as it moves", () async {
      final cubit = createCubit();
      final busy = cubit.orchestratorBusy();
      // As the sheet listens.
      addTearDown(busy.listen((_) {}).cancel);
      sseEventTracker.emitSessionActivity(runningSessions(["codex-session"]));
      await pumpEventQueue();
      expect(busy.value, isFalse);

      computer.add(movedTo(sessionId: "codex-session", sessionNumber: 2));
      await pumpEventQueue();
      expect(busy.value, isTrue);
    });

    SesoriAgentSummary moved({required String id, required String sessionId, required int sessionNumber}) =>
        SesoriAgentSummary(
          id: id,
          name: id,
          label: null,
          pluginId: "codex",
          sessionId: sessionId,
          sessionNumber: sessionNumber,
          pause: null,
          retiredAt: null,
          outage: null,
        );

    test(
      "r4977968594: an agent's move on another device, seen in a roster refresh, drops its old chat's picks",
      () async {
        when(() => sessionRepository.getSession(sessionId: "seo-session")).thenAnswer(
          (_) async =>
              ApiResponse.success(sesoriSession(id: "seo-session", pluginId: "claude", model: opus, accountId: "work")),
        );
        when(() => sessionRepository.getSession(sessionId: "seo-codex")).thenAnswer(
          (_) async => ApiResponse.success(sesoriSession(id: "seo-codex", pluginId: "codex", model: null)),
        );
        when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
          (_) async =>
              ApiResponse.success(SesoriAgentList(agents: [_seo], supportsSetModel: true, orchestratorOutage: null)),
        );
        final writes = createService().of(target: "seo");
        await writes.reload();
        expect(writes.shown?.current, (pluginId: "claude", model: opus, accountId: "work"));

        // Another device moved it to Codex; the agents list shows its new chat.
        when(() => agentsRepository.listAgents(profileId: "main")).thenAnswer(
          (_) async => ApiResponse.success([moved(id: "seo", sessionId: "seo-codex", sessionNumber: 2)]),
        );
        await agentsService.loadProfileSkills(profileId: "main");
        await Future<void>.delayed(Duration.zero);
        expect(await writes.writeAccount(pluginId: "claude", accountId: null), isNull);
        verifyNever(
          () => agentsRepository.setAccount(
            computer: any(named: "computer"),
            agentId: any(named: "agentId"),
            accountId: any(named: "accountId"),
          ),
        );
        await pumpEventQueue();
        expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: null));
      },
    );

    test(
      "r4977968617: a profile that names the new chat before the move answers still lets later reads land",
      () async {
        when(() => sessionRepository.getSession(sessionId: "codex-session")).thenAnswer(
          (_) async => ApiResponse.success(
            sesoriSession(id: "codex-session", pluginId: "codex", model: null, accountId: "personal"),
          ),
        );
        final move = Completer<AgentHarnessSwitch>();
        when(
          () => agentsRepository.setHarness(
            computer: any(named: "computer"),
            agentId: "sesori",
            pluginId: "codex",
            model: null,
            accountId: "personal",
          ),
        ).thenAnswer((_) => move.future);
        final writes = createService().of(target: "sesori");
        await writes.reload();

        final moving = writes.writeMove(
          pluginId: "claude",
          to: (pluginId: "codex", model: null, accountId: "personal"),
        );
        await pumpEventQueue();
        computer.add(movedTo(sessionId: "codex-session", sessionNumber: 2));
        await pumpEventQueue();
        move.complete(
          AgentHarnessSwitched(
            agent: moved(id: "sesori", sessionId: "codex-session", sessionNumber: 2),
          ),
        );
        expect(await moving, AgentHarnessSwitchOutcome.done);
        expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: "personal"));

        // A reconnect's read of the new chat lands.
        when(() => sessionRepository.getSession(sessionId: "codex-session")).thenAnswer(
          (_) async => ApiResponse.success(
            sesoriSession(id: "codex-session", pluginId: "codex", model: sonnet, accountId: "personal"),
          ),
        );
        status.add(connectedStatus());
        await pumpEventQueue();
        expect(writes.shown?.current, (pluginId: "codex", model: sonnet, accountId: "personal"));
      },
    );

    test("r4977968617: a first move answered after a second move changes nothing", () async {
      when(() => sessionRepository.getSession(sessionId: "claude-again")).thenAnswer(
        (_) async => ApiResponse.success(sesoriSession(id: "claude-again", pluginId: "claude", model: haiku)),
      );
      final move = Completer<AgentHarnessSwitch>();
      when(
        () => agentsRepository.setHarness(
          computer: any(named: "computer"),
          agentId: "sesori",
          pluginId: "codex",
          model: null,
          accountId: null,
        ),
      ).thenAnswer((_) => move.future);
      final writes = createService().of(target: "sesori");
      await writes.reload();

      final first = writes.writeMove(pluginId: "claude", to: (pluginId: "codex", model: null, accountId: null));
      await pumpEventQueue();
      // Another device moved Sesori on again, back to Claude, before this move answered.
      computer.add(movedTo(sessionId: "claude-again", sessionNumber: 3));
      await pumpEventQueue();
      move.complete(
        AgentHarnessSwitched(
          agent: moved(id: "sesori", sessionId: "codex-session", sessionNumber: 2),
        ),
      );
      expect(await first, AgentHarnessSwitchOutcome.done);
      await pumpEventQueue();

      expect(writes.shown?.current, (pluginId: "claude", model: haiku, accountId: null));
    });

    test("r4978209208: a move answered after its new chat loaded and changed keeps the change", () async {
      when(() => sessionRepository.getSession(sessionId: "codex-session")).thenAnswer(
        (_) async => ApiResponse.success(
          sesoriSession(id: "codex-session", pluginId: "codex", model: null, accountId: "personal"),
        ),
      );
      final move = Completer<AgentHarnessSwitch>();
      when(
        () => agentsRepository.setHarness(
          computer: any(named: "computer"),
          agentId: "sesori",
          pluginId: "codex",
          model: null,
          accountId: "personal",
        ),
      ).thenAnswer((_) => move.future);
      final writes = createService().of(target: "sesori");
      await writes.reload();

      final moving = writes.writeMove(pluginId: "claude", to: (pluginId: "codex", model: null, accountId: "personal"));
      await pumpEventQueue();
      computer.add(movedTo(sessionId: "codex-session", sessionNumber: 2));
      await pumpEventQueue();
      // The computer's login is set on the new chat, from elsewhere.
      events.add(
        SseEvent(
          data: SesoriSseEvent.sessionUpdated(
            info: sesoriSession(id: "codex-session", pluginId: "codex", model: null),
          ),
        ),
      );
      await pumpEventQueue();
      expect(writes.shown?.current.accountId, isNull);

      move.complete(
        AgentHarnessSwitched(
          agent: moved(id: "sesori", sessionId: "codex-session", sessionNumber: 2),
        ),
      );
      expect(await moving, AgentHarnessSwitchOutcome.done);
      expect(writes.shown?.current, (pluginId: "codex", model: null, accountId: null));
    });

    test("r4978209217: a move answered after a newer chat was reported says nothing moved the agent", () async {
      when(() => sessionRepository.getSession(sessionId: "claude-again")).thenAnswer(
        (_) async => ApiResponse.success(sesoriSession(id: "claude-again", pluginId: "claude", model: haiku)),
      );
      final move = Completer<AgentHarnessSwitch>();
      when(
        () => agentsRepository.setHarness(
          computer: any(named: "computer"),
          agentId: "sesori",
          pluginId: "codex",
          model: null,
          accountId: null,
        ),
      ).thenAnswer((_) => move.future);
      final writes = createService().of(target: "sesori");
      await writes.reload();
      final announced = <SesoriAgentSummary>[];
      addTearDown(writes.moved.listen(announced.add).cancel);

      final first = writes.writeMove(pluginId: "claude", to: (pluginId: "codex", model: null, accountId: null));
      await pumpEventQueue();
      computer.add(movedTo(sessionId: "claude-again", sessionNumber: 3));
      await pumpEventQueue();
      move.complete(
        AgentHarnessSwitched(
          agent: moved(id: "sesori", sessionId: "codex-session", sessionNumber: 2),
        ),
      );
      expect(await first, AgentHarnessSwitchOutcome.done);
      await pumpEventQueue();

      expect(announced, isEmpty);
    });

    test("r4977679653: a model change while the first read is out shows once the read lands", () async {
      final held = Completer<ApiResponse<Session>>();
      var reads = 0;
      when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer((_) {
        reads++;
        return reads == 1
            ? held.future
            : Future.value(ApiResponse.success(sesoriSession(id: "sesori-session", pluginId: "claude", model: sonnet)));
      });
      final writes = createService().of(target: "sesori");
      final read = writes.reload();
      await pumpEventQueue();

      events.add(
        SseEvent(
          data: const SesoriSseEvent.sessionPromptDefaultsChanged(
            sessionID: "sesori-session",
            promptDefaults: SessionPromptDefaults(agent: null, model: sonnet, fastMode: false),
          ),
        ),
      );
      held.complete(ApiResponse.success(sesoriSession(id: "sesori-session", pluginId: "claude", model: opus)));
      await read;

      expect(reads, 2);
      expect(writes.shown?.current.model, sonnet);
    });

    test("r4977679661: an account switch made outside the queue shows, and a sheet opened next shows it", () async {
      final writes = createService().of(target: "sesori");
      when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer(
        (_) async => ApiResponse.success(
          sesoriSession(id: "sesori-session", pluginId: "claude", model: opus, accountId: "work"),
        ),
      );
      await writes.reload();
      expect(writes.shown?.current.accountId, "work");

      // The composer, or another device, set the computer's login.
      events.add(
        SseEvent(
          data: SesoriSseEvent.sessionUpdated(
            info: sesoriSession(id: "sesori-session", pluginId: "claude", model: opus),
          ),
        ),
      );
      await pumpEventQueue();

      expect(writes.shown?.current, (pluginId: "claude", model: opus, accountId: null));
      // Another chat's change is not Sesori's.
      events.add(
        SseEvent(
          data: SesoriSseEvent.sessionUpdated(
            info: sesoriSession(id: "other", pluginId: "claude", model: opus, accountId: "work"),
          ),
        ),
      );
      await pumpEventQueue();
      expect(writes.shown?.current.accountId, isNull);
    });
  });

  test("is closed while no profile is open, and loads the next profile's agents", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    computer.add(const SesoriComputerState.pending());
    await pumpEventQueue();
    expect(cubit.state, const SesoriSettingsState.closed());

    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();
    expect((cubit.state as SesoriSettingsOpen).profileName, "Work");
    verify(() => agentsRepository.listAgents(profileId: "work")).called(1);
  });

  test("loads again after a reconnect, which retries what failed", () async {
    when(() => settingsRepository.load()).thenAnswer(
      (_) async => BridgeSettingsLoadFailure(error: ApiError.generic()),
    );
    when(() => agentsRepository.listAgents(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.error(ApiError.generic()),
    );
    final cubit = createCubit();
    await pumpEventQueue();
    expect((cubit.state as SesoriSettingsOpen).checkIns, const SesoriCheckIns.loadFailed());
    expect((cubit.state as SesoriSettingsOpen).agents, const SesoriSettingsAgents.loadFailed());

    when(() => settingsRepository.load()).thenAnswer((_) async => _settingsWith(checkIns: _hourly));
    when(() => agentsRepository.listAgents(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success([_seo]),
    );
    // The profile snapshot stays the same across the reconnect.
    status.add(
      const ConnectionStatus.connected(
        config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
        health: HealthResponse(
          healthy: true,
          version: "2.0.0",
          filesystemAccessDegraded: false,
          bridgeKind: BridgeKind.cli,
        ),
      ),
    );
    await pumpEventQueue();

    final state = cubit.state as SesoriSettingsOpen;
    expect(state.checkIns, const SesoriCheckIns.loaded(settings: _hourly, problem: null));
    expect((state.agents as SesoriSettingsAgentsLoaded).skills.agents, [_seo]);
  });

  test("shows an edit at once and saves only the last of quick edits", () {
    fakeAsync((async) {
      when(
        () => settingsRepository.updateCheckIns(
          settings: any(named: "settings"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (invocation) async => CheckInsSettingsMutationCommitted(
          settings: invocation.namedArguments[#settings] as CheckInSettings,
        ),
      );
      final cubit = createCubit();
      async.flushMicrotasks();

      cubit.editCheckIns(settings: CheckInSettings.defaults.copyWith(cadenceMinutes: 240));
      async.elapse(const Duration(milliseconds: 300));
      cubit.editCheckIns(settings: _hourly);
      expect(
        (cubit.state as SesoriSettingsOpen).checkIns,
        const SesoriCheckIns.loaded(settings: _hourly, problem: null),
      );
      verifyNever(
        () => settingsRepository.updateCheckIns(
          settings: any(named: "settings"),
          computer: any(named: "computer"),
        ),
      );

      async.elapse(SesoriSettingsCubit.checkInsSaveDelay);
      verify(
        () => settingsRepository.updateCheckIns(
          settings: _hourly,
          computer: any(named: "computer"),
        ),
      ).called(1);
      verifyNever(
        () => settingsRepository.updateCheckIns(
          settings: any(named: "settings"),
          computer: any(named: "computer"),
        ),
      );
    });
  });

  test("an older save's answer does not replace a newer edit", () {
    fakeAsync((async) {
      final saves = <Completer<CheckInsSettingsMutationResult>>[];
      when(
        () => settingsRepository.updateCheckIns(
          settings: any(named: "settings"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) {
        saves.add(Completer());
        return saves.last.future;
      });
      final cubit = createCubit();
      async.flushMicrotasks();
      final slower = CheckInSettings.defaults.copyWith(cadenceMinutes: 240);

      cubit.editCheckIns(settings: slower);
      async.elapse(SesoriSettingsCubit.checkInsSaveDelay);
      cubit.editCheckIns(settings: _hourly);
      async.elapse(SesoriSettingsCubit.checkInsSaveDelay);
      expect(saves, hasLength(2));

      saves.first.complete(CheckInsSettingsMutationCommitted(settings: slower));
      async.flushMicrotasks();
      expect(
        (cubit.state as SesoriSettingsOpen).checkIns,
        const SesoriCheckIns.loaded(settings: _hourly, problem: null),
      );

      saves.last.complete(CheckInsSettingsMutationFailure(error: ApiError.generic()));
      async.flushMicrotasks();
      // The failed newer edit falls back to what the bridge confirmed last.
      expect(
        (cubit.state as SesoriSettingsOpen).checkIns,
        SesoriCheckIns.loaded(settings: slower, problem: SesoriCheckInsProblem.saveFailed),
      );
    });
  });

  test("puts the saved settings back when a save fails", () {
    fakeAsync((async) {
      when(
        () => settingsRepository.updateCheckIns(
          settings: any(named: "settings"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => CheckInsSettingsMutationFailure(error: ApiError.generic()),
      );
      final cubit = createCubit();
      async.flushMicrotasks();

      cubit.editCheckIns(settings: _hourly);
      async.elapse(SesoriSettingsCubit.checkInsSaveDelay);

      expect(
        (cubit.state as SesoriSettingsOpen).checkIns,
        const SesoriCheckIns.loaded(settings: CheckInSettings.defaults, problem: SesoriCheckInsProblem.saveFailed),
      );
    });
  });

  test("does not save quiet hours that start when they end", () {
    fakeAsync((async) {
      final cubit = createCubit();
      async.flushMicrotasks();
      const empty = CheckInSettings(
        cadenceMinutes: 120,
        quietHours: CheckInQuietHours(startMinute: 8 * 60, endMinute: 8 * 60),
        dailyCheckInCap: 24,
      );

      cubit.editCheckIns(settings: empty);
      async.elapse(SesoriSettingsCubit.checkInsSaveDelay * 2);

      expect(
        (cubit.state as SesoriSettingsOpen).checkIns,
        const SesoriCheckIns.loaded(settings: empty, problem: SesoriCheckInsProblem.emptyWindow),
      );
      verifyNever(
        () => settingsRepository.updateCheckIns(
          settings: any(named: "settings"),
          computer: any(named: "computer"),
        ),
      );
    });
  });

  test("saves an edit still waiting when the page closes", () async {
    final saved = Completer<CheckInSettings>();
    when(
      () => settingsRepository.updateCheckIns(
        settings: any(named: "settings"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      final settings = invocation.namedArguments[#settings] as CheckInSettings;
      saved.complete(settings);
      return CheckInsSettingsMutationCommitted(settings: settings);
    });
    final cubit = createCubit();
    await pumpEventQueue();

    cubit.editCheckIns(settings: _hourly);
    await cubit.close();

    expect(await saved.future, _hourly);
  });

  group("a check-in change the app moves away from", () {
    late List<void> dropped;
    late CheckInsSettingsMutationResult answer;

    setUp(() {
      dropped = [];
      answer = const CheckInsSettingsMutationCommitted(settings: _hourly);
      final subscription = bridgeSettings.droppedCheckIns.listen(dropped.add);
      addTearDown(subscription.cancel);
      when(
        () => settingsRepository.updateCheckIns(
          settings: any(named: "settings"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => answer);
    });

    for (final (name, next) in [
      (
        "another computer",
        const SesoriComputerState.ready(
          bridgeId: "computer-b",
          sesori: SesoriState(profiles: [mainProfile], eligibleHarnesses: []),
          openProfile: mainProfile,
        ),
      ),
      ("a computer still loading", const SesoriComputerState.pending()),
    ]) {
      test("before it saved, to $name, is announced once", () {
        fakeAsync((async) {
          final cubit = createCubit();
          async.flushMicrotasks();

          cubit.editCheckIns(settings: _hourly);
          computer.add(next);
          async.elapse(SesoriSettingsCubit.checkInsSaveDelay);

          expect(dropped, hasLength(1));
          verifyNever(
            () => settingsRepository.updateCheckIns(
              settings: any(named: "settings"),
              computer: any(named: "computer"),
            ),
          );
        });
      });
    }

    test("after it saved is not announced", () {
      fakeAsync((async) {
        final cubit = createCubit();
        async.flushMicrotasks();

        cubit.editCheckIns(settings: _hourly);
        async.elapse(SesoriSettingsCubit.checkInsSaveDelay);
        computer.add(const SesoriComputerState.pending());
        async.flushMicrotasks();

        expect(dropped, isEmpty);
      });
    });

    test("without a change, or with one taken back, is not announced", () {
      fakeAsync((async) {
        final cubit = createCubit();
        async.flushMicrotasks();
        computer.add(const SesoriComputerState.pending());
        async.flushMicrotasks();
        computer.add(readyComputer(profile: mainProfile));
        async.flushMicrotasks();

        cubit
          ..editCheckIns(settings: _hourly)
          ..editCheckIns(settings: CheckInSettings.defaults);
        computer.add(const SesoriComputerState.pending());
        async.flushMicrotasks();

        expect(dropped, isEmpty);
      });
    });

    for (final (name, result, announced) in [
      ("saved", const CheckInsSettingsMutationCommitted(settings: _hourly), 0),
      ("refused", CheckInsSettingsMutationFailure(error: ApiError.generic()), 1),
    ]) {
      test("as its page closes is announced $announced times once $name", () async {
        answer = result;
        final cubit = createCubit();
        await pumpEventQueue();

        cubit.editCheckIns(settings: _hourly);
        await cubit.close();
        await pumpEventQueue();

        expect(dropped, hasLength(announced));
      });
    }
  });

  test("a Settings page under the one edited shows the edit when it closes", () async {
    when(
      () => settingsRepository.updateCheckIns(
        settings: any(named: "settings"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (invocation) async => CheckInsSettingsMutationCommitted(
        settings: invocation.namedArguments[#settings] as CheckInSettings,
      ),
    );
    final landing = createCubit();
    final checkInsPage = createCubit();
    await pumpEventQueue();

    checkInsPage.editCheckIns(settings: _hourly);
    await checkInsPage.close();
    await pumpEventQueue();

    expect(
      (landing.state as SesoriSettingsOpen).checkIns,
      const SesoriCheckIns.loaded(settings: _hourly, problem: null),
    );
  });
}
