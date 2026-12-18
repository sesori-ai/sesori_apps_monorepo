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
      ),
      openProfile: profile,
    );

    void stubSession({required String sessionId, required String pluginId, required AgentModel? model}) {
      when(() => sessionRepository.getSession(sessionId: sessionId)).thenAnswer(
        (_) async => ApiResponse.success(
          testSession(id: sessionId, pluginId: pluginId).copyWith(
            accountId: null,
            promptDefaults: SessionPromptDefaults(agent: null, model: model, fastMode: false),
          ),
        ),
      );
    }

    setUp(() {
      computer.add(movable(profile: mainProfile));
      stubSession(sessionId: "sesori-session", pluginId: "claude", model: opus);
    });

    test("loads what Sesori's session runs on, and follows a model set in its chat", () async {
      final cubit = createCubit();
      expect((cubit.state as SesoriSettingsOpen).ai, const SesoriSettingsAi.loading());
      await pumpEventQueue();

      expect(
        (cubit.state as SesoriSettingsOpen).ai,
        const SesoriSettingsAi.loaded(
          ai: SesoriOrchestratorAi(
            sessionId: "sesori-session",
            pluginId: "claude",
            model: opus,
            accountId: null,
            accounts: {"claude": [], "codex": []},
          ),
          harnesses: harnesses,
        ),
      );

      events.add(
        SseEvent(
          data: const SesoriSseEvent.sessionPromptDefaultsChanged(
            sessionID: "sesori-session",
            promptDefaults: SessionPromptDefaults(agent: null, model: sonnet, fastMode: false),
          ),
        ),
      );
      await pumpEventQueue();
      expect(((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai.model, sonnet);
    });

    test("a profile without Sesori fails to load, and an older bridge says so", () async {
      computer.add(movable(profile: workProfile));
      final cubit = createCubit();
      await pumpEventQueue();
      expect((cubit.state as SesoriSettingsOpen).ai, const SesoriSettingsAi.loadFailed());

      computer.add(readyComputer(profile: mainProfile));
      await pumpEventQueue();
      expect((cubit.state as SesoriSettingsOpen).ai, const SesoriSettingsAi.olderBridge());
    });

    test("sets the model on Sesori's roster id", () async {
      when(() => agentsRepository.setModel(agentId: "sesori", model: sonnet)).thenAnswer(
        (_) async => ApiResponse.success(const SessionPromptDefaults(agent: null, model: sonnet, fastMode: false)),
      );
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.setModel(sessionId: "sesori-session", model: sonnet), isTrue);
      expect(((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai.model, sonnet);
    });

    test("a harness switch reloads Sesori and then shows its new chat", () async {
      when(
        () => agentsRepository.setHarness(agentId: "sesori", pluginId: "codex", model: null, accountId: null),
      ).thenAnswer((_) async => AgentHarnessSwitched(agent: agentSummary(id: "sesori", pause: null)));
      when(() => profileService.refresh()).thenAnswer((_) async {
        computer.add(
          movable(
            profile: mainProfile.copyWith(
              pluginId: "codex",
              orchestrator: const SesoriOrchestratorSummary(
                agentId: "sesori",
                projectId: "scratch",
                sessionId: "sesori-moved",
              ),
            ),
          ),
        );
      });
      stubSession(sessionId: "sesori-moved", pluginId: "codex", model: null);
      final cubit = createCubit();
      await pumpEventQueue();

      expect(
        await cubit.setHarness(sessionId: "sesori-session", pluginId: "codex", model: null, accountId: null),
        AgentHarnessSwitchOutcome.done,
      );
      await pumpEventQueue();
      final ai = ((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai;
      expect((ai.pluginId, ai.model), ("codex", null));
    });

    SesoriComputerState moved() => movable(
      profile: mainProfile.copyWith(
        pluginId: "codex",
        orchestrator: const SesoriOrchestratorSummary(
          agentId: "sesori",
          projectId: "scratch",
          sessionId: "sesori-moved",
        ),
      ),
    );

    test("a model set in Sesori's chat while its session is read still shows", () async {
      final read = Completer<ApiResponse<Session>>();
      when(() => sessionRepository.getSession(sessionId: "sesori-session")).thenAnswer((_) => read.future);
      final cubit = createCubit();
      await pumpEventQueue();

      events.add(
        SseEvent(
          data: const SesoriSseEvent.sessionPromptDefaultsChanged(
            sessionID: "sesori-session",
            promptDefaults: SessionPromptDefaults(agent: null, model: sonnet, fastMode: false),
          ),
        ),
      );
      // Another chat's change, which arrives last, is not Sesori's.
      events.add(
        SseEvent(
          data: const SesoriSseEvent.sessionPromptDefaultsChanged(
            sessionID: "other-chat",
            promptDefaults: SessionPromptDefaults(agent: null, model: opus, fastMode: false),
          ),
        ),
      );
      await pumpEventQueue();
      read.complete(
        ApiResponse.success(
          testSession(id: "sesori-session", pluginId: "claude").copyWith(
            accountId: null,
            promptDefaults: const SessionPromptDefaults(agent: null, model: opus, fastMode: false),
          ),
        ),
      );
      await pumpEventQueue();

      expect(((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai.model, sonnet);
    });

    test("follows an account set for Sesori's chat elsewhere, and not another chat's", () async {
      final cubit = createCubit();
      await pumpEventQueue();

      events.add(
        SseEvent(
          data: SesoriSseEvent.sessionUpdated(
            info: testSession(id: "other-chat", pluginId: "claude").copyWith(accountId: "personal"),
          ),
        ),
      );
      await pumpEventQueue();
      expect(((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai.accountId, isNull);

      events.add(
        SseEvent(
          data: SesoriSseEvent.sessionUpdated(
            info: testSession(id: "sesori-session", pluginId: "claude").copyWith(accountId: "work"),
          ),
        ),
      );
      await pumpEventQueue();
      expect(((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai.accountId, "work");
    });

    test("a save that answers after Sesori moved leaves its new chat alone", () async {
      final saved = Completer<ApiResponse<SessionPromptDefaults>>();
      when(() => agentsRepository.setModel(agentId: "sesori", model: sonnet)).thenAnswer((_) => saved.future);
      stubSession(sessionId: "sesori-moved", pluginId: "codex", model: null);
      final cubit = createCubit();
      await pumpEventQueue();

      final save = cubit.setModel(sessionId: "sesori-session", model: sonnet);
      computer.add(moved());
      await pumpEventQueue();
      saved.complete(ApiResponse.success(const SessionPromptDefaults(agent: null, model: sonnet, fastMode: false)));
      expect(await save, isTrue);
      await pumpEventQueue();

      final ai = ((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai;
      expect((ai.sessionId, ai.pluginId, ai.model), ("sesori-moved", "codex", null));
    });

    test("a sheet left open on Sesori's earlier chat changes nothing", () async {
      stubSession(sessionId: "sesori-moved", pluginId: "codex", model: null);
      final cubit = createCubit();
      await pumpEventQueue();
      computer.add(moved());
      await pumpEventQueue();

      expect(await cubit.setModel(sessionId: "sesori-session", model: sonnet), isFalse);
      expect(
        await cubit.setAccount(sessionId: "sesori-session", accountId: null),
        AgentAccountSwitchOutcome.notFound,
      );
      expect(
        await cubit.setHarness(sessionId: "sesori-session", pluginId: "claude", model: null, accountId: null),
        AgentHarnessSwitchOutcome.notFound,
      );
      verifyNever(() => agentsRepository.setModel(agentId: "sesori", model: sonnet));
      verifyNever(
        () => agentsRepository.setAccount(
          agentId: any(named: "agentId"),
          accountId: any(named: "accountId"),
        ),
      );
    });

    test("a refused switch says why and changes nothing", () async {
      when(
        () => agentsRepository.setHarness(agentId: "sesori", pluginId: "codex", model: null, accountId: null),
      ).thenAnswer((_) async => const AgentHarnessSwitchNotDone(outcome: AgentHarnessSwitchOutcome.refused));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(
        await cubit.setHarness(sessionId: "sesori-session", pluginId: "codex", model: null, accountId: null),
        AgentHarnessSwitchOutcome.refused,
      );
      verifyNever(() => profileService.refresh());
      expect(((cubit.state as SesoriSettingsOpen).ai as SesoriSettingsAiLoaded).ai.pluginId, "claude");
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
      when(() => settingsRepository.updateCheckIns(settings: any(named: "settings"))).thenAnswer(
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
      verifyNever(() => settingsRepository.updateCheckIns(settings: any(named: "settings")));

      async.elapse(SesoriSettingsCubit.checkInsSaveDelay);
      verify(() => settingsRepository.updateCheckIns(settings: _hourly)).called(1);
      verifyNever(() => settingsRepository.updateCheckIns(settings: any(named: "settings")));
    });
  });

  test("an older save's answer does not replace a newer edit", () {
    fakeAsync((async) {
      final saves = <Completer<CheckInsSettingsMutationResult>>[];
      when(() => settingsRepository.updateCheckIns(settings: any(named: "settings"))).thenAnswer((_) {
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
      when(() => settingsRepository.updateCheckIns(settings: any(named: "settings"))).thenAnswer(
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
      verifyNever(() => settingsRepository.updateCheckIns(settings: any(named: "settings")));
    });
  });

  test("saves an edit still waiting when the page closes", () async {
    final saved = Completer<CheckInSettings>();
    when(() => settingsRepository.updateCheckIns(settings: any(named: "settings"))).thenAnswer((invocation) async {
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

  test("a Settings page under the one edited shows the edit when it closes", () async {
    when(() => settingsRepository.updateCheckIns(settings: any(named: "settings"))).thenAnswer(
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
