import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart";

final _seoCheck = calendarDuty(
  id: "seo-check",
  owner: "seo",
  nextDueAt: null,
  label: "Website",
  projects: const ["/work/sesori"],
);
final _payments = calendarDuty(
  id: "payments",
  owner: "billing",
  nextDueAt: null,
  label: "Shop",
  projects: const ["/work/shop"],
);
final _deps = calendarDuty(id: "deps", owner: null, nextDueAt: null, label: null);
final _watch = calendarDuty(
  id: "watch",
  owner: "seo",
  nextDueAt: null,
  label: "Website",
  projects: const ["/work/shop", "/work/vespr"],
  cadence: const SesoriDutyCadence.script(everyMinutes: 5),
);
final _watchOff = calendarDuty(
  id: "watch-off",
  owner: "seo",
  nextDueAt: null,
  label: null,
  enabled: false,
  cadence: const SesoriDutyCadence.script(everyMinutes: 5),
);

// Local wall-clock times, so the days do not depend on the machine's zone.
final _mon9 = DateTime(2026, 12, 7, 9);
final _mon14 = DateTime(2026, 12, 7, 14);
final _tue14 = DateTime(2026, 12, 8, 14);
final _sun3 = DateTime(2026, 12, 13, 3);

SesoriDutyOccurrence _fire({required SesoriCalendarDuty duty, required DateTime at}) =>
    SesoriDutyOccurrence(dutyId: duty.id, at: at.millisecondsSinceEpoch);

void main() {
  late MockSesoriProfileService profileService;
  late MockAgentsRepository agentsRepository;
  late MockCalendarRepository calendarRepository;
  late MockConnectionService connectionService;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;

  CalendarCubit createCubit() {
    final cubit = CalendarCubit(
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
      connectionService: connectionService,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    profileService = MockSesoriProfileService();
    agentsRepository = MockAgentsRepository();
    calendarRepository = MockCalendarRepository();
    connectionService = MockConnectionService();
    computer = BehaviorSubject.seeded(readyComputer(profile: mainProfile));
    status = BehaviorSubject.seeded(connectedStatus());
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => agentsRepository.listAgents(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success([
        agentSummary(id: "seo", pause: null),
        agentSummary(id: "billing", pause: null),
      ]),
    );
    when(() => calendarRepository.loadCalendar(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriCalendar(
          from: 0,
          until: 100,
          duties: [_seoCheck, _payments, _deps, _watch, _watchOff],
          occurrences: [
            _fire(duty: _seoCheck, at: _mon9),
            _fire(duty: _payments, at: _mon14),
            _fire(duty: _payments, at: _tue14),
            _fire(duty: _deps, at: _sun3),
          ],
        ),
      ),
    );
  });

  tearDown(() async {
    await computer.close();
    await status.close();
  });

  test("groups the fires by local day and lists the script duties that are on", () async {
    final cubit = createCubit();
    expect(cubit.state, const CalendarState.loading());
    await pumpEventQueue();

    expect(
      cubit.state,
      CalendarState.loaded(
        days: [
          CalendarDay(
            date: DateTime(2026, 12, 7),
            fires: [
              CalendarFire(duty: _seoCheck, at: _mon9),
              CalendarFire(duty: _payments, at: _mon14),
            ],
          ),
          CalendarDay(
            date: DateTime(2026, 12, 8),
            fires: [CalendarFire(duty: _payments, at: _tue14)],
          ),
          CalendarDay(
            date: DateTime(2026, 12, 13),
            fires: [CalendarFire(duty: _deps, at: _sun3)],
          ),
        ],
        checks: [_watch],
        agentNames: const {"seo": "SEO", "billing": "BILLING"},
        categories: const ["Website", "Shop"],
        category: null,
        projects: const ["/work/sesori", "/work/shop", "/work/vespr"],
        project: null,
      ),
    );
  });

  test(
    "shows only the chosen category's duties, and everything again once that category is gone, even if it returns",
    () async {
      final cubit = createCubit();
      await pumpEventQueue();

      cubit.selectCategory(category: "Website");
      final filtered = cubit.state as CalendarLoaded;
      expect(filtered.category, "Website");
      expect(filtered.days, [
        CalendarDay(
          date: DateTime(2026, 12, 7),
          fires: [CalendarFire(duty: _seoCheck, at: _mon9)],
        ),
      ]);
      expect(filtered.checks, [_watch]);

      when(() => calendarRepository.loadCalendar(profileId: any(named: "profileId"))).thenAnswer(
        (_) async => ApiResponse.success(SesoriCalendar(from: 0, until: 100, duties: [_deps], occurrences: const [])),
      );
      status.add(connectedStatus());
      await pumpEventQueue();
      expect((cubit.state as CalendarLoaded).category, isNull);

      // The category coming back does not choose it again.
      when(() => calendarRepository.loadCalendar(profileId: any(named: "profileId"))).thenAnswer(
        (_) async =>
            ApiResponse.success(SesoriCalendar(from: 0, until: 100, duties: [_seoCheck], occurrences: const [])),
      );
      status.add(connectedStatus());
      await pumpEventQueue();
      expect((cubit.state as CalendarLoaded).category, isNull);
    },
  );

  test("shows only the duties that target the chosen project, and narrows a chosen category too", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    cubit.selectProject(project: "/work/shop");
    final byProject = cubit.state as CalendarLoaded;
    expect(byProject.project, "/work/shop");
    expect(byProject.days, [
      CalendarDay(
        date: DateTime(2026, 12, 7),
        fires: [CalendarFire(duty: _payments, at: _mon14)],
      ),
      CalendarDay(
        date: DateTime(2026, 12, 8),
        fires: [CalendarFire(duty: _payments, at: _tue14)],
      ),
    ]);
    expect(byProject.checks, [_watch]);

    cubit.selectCategory(category: "Website");
    final both = cubit.state as CalendarLoaded;
    expect(both.days, isEmpty);
    expect(both.checks, [_watch]);

    cubit.showAll();
    final all = cubit.state as CalendarLoaded;
    expect((all.category, all.project), (null, null));
    expect(all.days, hasLength(3));

    // A project that went away clears its filter.
    cubit.selectProject(project: "/work/vespr");
    when(() => calendarRepository.loadCalendar(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success(SesoriCalendar(from: 0, until: 100, duties: [_seoCheck], occurrences: const [])),
    );
    status.add(connectedStatus());
    await pumpEventQueue();
    expect((cubit.state as CalendarLoaded).project, isNull);
  });

  test("shows a failed first load until a refresh succeeds", () async {
    when(
      () => agentsRepository.listAgents(profileId: any(named: "profileId")),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();
    expect(cubit.state, const CalendarState.loadFailed());

    when(
      () => agentsRepository.listAgents(profileId: any(named: "profileId")),
    ).thenAnswer((_) async => ApiResponse.success([]));
    expect(await cubit.refresh(), isTrue);
    expect(cubit.state, isA<CalendarLoaded>());

    // A pull to refresh that fails while the calendar shows says so, and keeps it.
    when(
      () => agentsRepository.listAgents(profileId: any(named: "profileId")),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    expect(await cubit.refresh(), isFalse);
    expect(cubit.state, isA<CalendarLoaded>());
  });

  test("starts over with every duty when another profile opens", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    cubit.selectCategory(category: "Shop");
    cubit.selectProject(project: "/work/shop");

    final states = <CalendarState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);
    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();

    expect(states.first, const CalendarState.loading());
    final loaded = cubit.state as CalendarLoaded;
    expect((loaded.category, loaded.project), (null, null));
    verify(() => calendarRepository.loadCalendar(profileId: "work")).called(1);
  });
}
