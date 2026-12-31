import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "sesori_agents_fixtures.dart";

final _seo = agentSummary(id: "seo", pause: null);
final _billing = agentSummary(
  id: "billing",
  pause: const SesoriAgentPauseSummary(pausedAt: 1, reason: "waiting on your to-do"),
);

SesoriAgentList _list(List<SesoriAgentSummary> agents) => SesoriAgentList(agents: agents, orchestratorOutage: null);

void main() {
  late MockSesoriProfileService profileService;
  late MockAgentsRepository agentsRepository;
  late MockCalendarRepository calendarRepository;
  late MockSseEventTracker sseEventTracker;
  late MockConnectionService connectionService;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late StreamController<SseEvent> events;

  AgentsCubit createCubit() {
    final cubit = AgentsCubit(
      profileService: profileService,
      agentsService: SesoriAgentsService(
        agentsRepository: agentsRepository,
        calendarRepository: calendarRepository,
        pullRequestWatchRepository: MockPullRequestWatchRepository(),
        sessionRepository: MockSessionRepository(),
        pluginManagementService: stubbedPluginManagementService(),
        profileService: profileService,
        connectionService: MockConnectionService(),
      ),
      sseEventTracker: sseEventTracker,
      connectionService: connectionService,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    profileService = MockSesoriProfileService();
    agentsRepository = MockAgentsRepository();
    calendarRepository = MockCalendarRepository();
    sseEventTracker = MockSseEventTracker();
    connectionService = MockConnectionService();
    computer = BehaviorSubject.seeded(readyComputer(profile: mainProfile));
    status = BehaviorSubject.seeded(connectedStatus());
    events = StreamController.broadcast();
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success(_list([_seo, _billing])),
    );
    when(() => agentsRepository.loadAgentList(profileId: "work"))
        .thenAnswer((_) async => ApiResponse.success(_list([])));
    when(() => calendarRepository.loadCalendar(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriCalendar(
          from: 0,
          until: 100,
          duties: [
            calendarDuty(id: "later", owner: "seo", nextDueAt: 50, label: null),
            calendarDuty(id: "sooner", owner: "seo", nextDueAt: 20, label: null),
            calendarDuty(id: "off", owner: "seo", nextDueAt: 5, label: null, enabled: false),
            calendarDuty(
              id: "script",
              owner: "billing",
              nextDueAt: 3,
              label: null,
              cadence: const SesoriDutyCadence.script(everyMinutes: 5),
            ),
            calendarDuty(id: "sesori", owner: null, nextDueAt: 1, label: null),
          ],
          occurrences: const [],
        ),
      ),
    );
  });

  tearDown(() async {
    await computer.close();
    await status.close();
    await events.close();
    await sseEventTracker.onDispose();
  });

  test("lists the agents with what they do and their next scheduled fire", () async {
    sseEventTracker.emitSessionActivity(runningSessions(["sesori-session", "seo-session"], backgroundTasks: 2));
    final cubit = createCubit();
    expect(cubit.state, const AgentsState.loading());
    await pumpEventQueue();

    expect(
      cubit.state,
      AgentsState.loaded(
        sesori: const SesoriAgentActivity.working(backgroundTasks: 2),
        sesoriOutage: null,
        agents: [
          AgentsRow(agent: _seo, activity: const SesoriAgentActivity.working(backgroundTasks: 2), nextDueAt: 20),
          AgentsRow(agent: _billing, activity: const SesoriAgentActivity.idle(), nextDueAt: null),
        ],
        retired: [],
      ),
    );
  });

  test("lists retired agents apart, without an activity or duties", () async {
    final retired = _billing.copyWith(retiredAt: 7);
    when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success(_list([_seo, retired])),
    );
    final cubit = createCubit();
    await pumpEventQueue();

    final loaded = cubit.state as AgentsLoaded;
    expect([for (final row in loaded.agents) row.agent], [_seo]);
    expect(loaded.retired, [retired]);
  });

  test("follows each session's activity live", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    sseEventTracker.emitSessionActivity(runningSessions(["billing-session"]));
    await pumpEventQueue();

    final loaded = cubit.state as AgentsLoaded;
    expect(loaded.sesori, const SesoriAgentActivity.idle());
    expect(
      [for (final row in loaded.agents) row.activity],
      const [
        SesoriAgentActivity.idle(),
        SesoriAgentActivity.working(backgroundTasks: 0),
      ],
    );
  });

  test("loads the agents again when a turn of Sesori or an agent ends", () async {
    createCubit();
    await pumpEventQueue();
    clearInteractions(agentsRepository);

    sseEventTracker.emitSessionActivity(runningSessions(["sesori-session"]));
    await pumpEventQueue();
    verifyNever(() => agentsRepository.loadAgentList(profileId: "main"));

    sseEventTracker.emitSessionActivity(runningSessions(["billing-session"]));
    await pumpEventQueue();
    verify(() => agentsRepository.loadAgentList(profileId: "main")).called(1);

    sseEventTracker.emitSessionActivity(const {});
    await pumpEventQueue();
    verify(() => agentsRepository.loadAgentList(profileId: "main")).called(1);
  });

  test("shows an agent's new name and label once the Sesori turn that changed them ends", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    sseEventTracker.emitSessionActivity(runningSessions(["sesori-session"]));
    await pumpEventQueue();

    final renamed = _seo.copyWith(name: "Search", label: "growth");
    when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success(_list([renamed, _billing])),
    );
    sseEventTracker.emitSessionActivity(const {});
    await pumpEventQueue();

    expect([for (final row in (cubit.state as AgentsLoaded).agents) row.agent], [renamed, _billing]);
  });

  test("lists an agent created while the Sesori turn that created it still runs", () async {
    sseEventTracker.emitSessionActivity(runningSessions(["sesori-session"]));
    when(() => agentsRepository.loadAgentList(profileId: "main"))
        .thenAnswer((_) async => ApiResponse.success(_list([_seo])));
    final cubit = createCubit();
    await pumpEventQueue();

    when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success(_list([_seo, _billing])),
    );
    events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
    await pumpEventQueue();

    expect([for (final row in (cubit.state as AgentsLoaded).agents) row.agent], [_seo, _billing]);
  });

  test("shows why Sesori and an agent can't work, until the bridge says that changed", () async {
    const usedUp = SesoriAgentOutage.usedUp(resetAt: 5, limitedModel: null);
    final cubit = createCubit();
    await pumpEventQueue();
    (SesoriAgentOutage?, SesoriAgentOutage?) shown() => switch (cubit.state) {
      AgentsLoaded(:final sesoriOutage, :final agents) => (sesoriOutage, agents.first.agent.outage),
      AgentsLoading() || AgentsLoadFailed() => fail("the list is loaded"),
    };
    expect(shown(), (null, null));

    for (final (sesori, agent) in [(usedUp, const SesoriAgentOutage.failed()), (null, null)]) {
      when(() => agentsRepository.loadAgentList(profileId: "main")).thenAnswer(
        (_) async => ApiResponse.success(
          SesoriAgentList(
            agents: [_seo.copyWith(outage: agent)],
            orchestratorOutage: sesori,
          ),
        ),
      );
      events.add(SseEvent(data: const SesoriSseEvent.sesoriProfilesChanged()));
      await pumpEventQueue();
      expect(shown(), (sesori, agent));
    }
  });

  test("lists the agents without next fires when the calendar fails", () async {
    when(
      () => calendarRepository.loadCalendar(profileId: any(named: "profileId")),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();

    expect([for (final row in (cubit.state as AgentsLoaded).agents) row.nextDueAt], [null, null]);
  });

  test("shows a failed first load until a refresh succeeds, then keeps the list through failures", () async {
    when(() => agentsRepository.loadAgentList(profileId: "main"))
        .thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();
    expect(cubit.state, const AgentsState.loadFailed());

    when(() => agentsRepository.loadAgentList(profileId: "main"))
        .thenAnswer((_) async => ApiResponse.success(_list([_seo])));
    expect(await cubit.refresh(), isTrue);
    expect(cubit.state, isA<AgentsLoaded>());

    when(() => agentsRepository.loadAgentList(profileId: "main"))
        .thenAnswer((_) async => ApiResponse.error(GenericError()));
    status.add(connectedStatus());
    await pumpEventQueue();
    expect((cubit.state as AgentsLoaded).agents.single.agent, _seo);

    // A pull to refresh that fails while the list shows says so.
    expect(await cubit.refresh(), isFalse);
    expect((cubit.state as AgentsLoaded).agents.single.agent, _seo);
  });

  test("loads another profile when it opens, and shows Sesori restarting while it has no orchestrator", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    final states = <AgentsState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);
    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();

    expect(states, [
      const AgentsState.loading(),
      const AgentsState.loaded(sesori: null, sesoriOutage: null, agents: [], retired: []),
    ]);
  });
}
