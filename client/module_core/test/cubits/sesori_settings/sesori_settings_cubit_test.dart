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

  SesoriSettingsCubit createCubit() {
    final cubit = SesoriSettingsCubit(
      profileService: profileService,
      bridgeSettings: bridgeSettings,
      agentsService: SesoriAgentsService(
        agentsRepository: agentsRepository,
        calendarRepository: MockCalendarRepository(),
      ),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUpAll(() => registerFallbackValue(CheckInSettings.defaults));

  setUp(() {
    profileService = MockSesoriProfileService();
    settingsRepository = _MockBridgeSettingsRepository();
    final connectionService = MockConnectionService();
    when(() => connectionService.status)
        .thenAnswer((_) => BehaviorSubject<ConnectionStatus>.seeded(const ConnectionStatus.disconnected()));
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

  tearDown(() => computer.close());

  test("shows the open profile's harness at once, then its check-ins, agents and skills", () async {
    final cubit = createCubit();
    expect(
      cubit.state,
      const SesoriSettingsState.open(
        profileName: "Main",
        pluginId: "claude",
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

  test("retries a failed load when the profile is published again after a reconnect", () async {
    when(() => settingsRepository.load()).thenAnswer(
      (_) async => BridgeSettingsLoadFailure(error: ApiError.generic()),
    );
    final cubit = createCubit();
    await pumpEventQueue();
    expect((cubit.state as SesoriSettingsOpen).checkIns, const SesoriCheckIns.loadFailed());

    when(() => settingsRepository.load()).thenAnswer((_) async => _settingsWith(checkIns: _hourly));
    computer.add(readyComputer(profile: mainProfile.copyWith(openCount: 1)));
    await pumpEventQueue();

    expect(
      (cubit.state as SesoriSettingsOpen).checkIns,
      const SesoriCheckIns.loaded(settings: _hourly, problem: null),
    );
    // The agents had loaded, so they are not asked for again.
    verify(() => agentsRepository.listAgents(profileId: "main")).called(1);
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
