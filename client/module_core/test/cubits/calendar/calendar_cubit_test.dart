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

/// A 1.16 task the takeover switched off, whose next time a 2.0.0 bridge kept.
final _cleanupOff = calendarDuty(id: "cleanup", owner: null, nextDueAt: 5, label: null, enabled: false);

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
          duties: [_seoCheck, _payments, _deps, _watch, _watchOff, _cleanupOff],
          occurrences: [
            _fire(duty: _seoCheck, at: _mon9),
            _fire(duty: _cleanupOff, at: _mon9),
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

  test("opens on Sesori's duties", () async {
    final cubit = createCubit();
    expect(cubit.state, const CalendarState.loading());
    await pumpEventQueue();

    expect(
      cubit.state,
      CalendarState.loaded(
        days: [
          CalendarDay(
            date: DateTime(2026, 12, 13),
            fires: [CalendarFire(duty: _deps, at: _sun3)],
          ),
        ],
        checks: const [],
        off: [_cleanupOff],
        agentNames: const {"seo": "SEO", "billing": "BILLING"},
        owner: const CalendarOwner.sesori(),
      ),
    );
  });

  test("groups everyone's fires by local day and lists checks and duties that are off apart", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    cubit.selectOwner(owner: null);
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
        off: [_watchOff, _cleanupOff],
        agentNames: const {"seo": "SEO", "billing": "BILLING"},
        owner: null,
      ),
    );
  });

  test("shows only the chosen agent's duties, and everyone's again", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "seo"));
    final seo = cubit.state as CalendarLoaded;
    expect(seo.owner, const CalendarOwner.agent(agentId: "seo"));
    expect(seo.days, [
      CalendarDay(
        date: DateTime(2026, 12, 7),
        fires: [CalendarFire(duty: _seoCheck, at: _mon9)],
      ),
    ]);
    expect(seo.checks, [_watch]);
    expect(seo.off, [_watchOff]);

    cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "billing"));
    final billing = cubit.state as CalendarLoaded;
    expect(billing.days.expand((day) => day.fires).map((fire) => fire.duty), [_payments, _payments]);
    expect(billing.checks, isEmpty);
    expect(billing.off, isEmpty);

    cubit.selectOwner(owner: null);
    final all = cubit.state as CalendarLoaded;
    expect(all.owner, isNull);
    expect(all.days, hasLength(3));
    expect(all.checks, [_watch]);
  });

  test("shows Sesori's duties, counting a duty whose owner is not a current agent as Sesori's", () async {
    final orphan = calendarDuty(id: "orphan", owner: "retired", nextDueAt: null, label: null);
    when(() => calendarRepository.loadCalendar(profileId: any(named: "profileId"))).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriCalendar(
          from: 0,
          until: 100,
          duties: [_seoCheck, _deps, orphan],
          occurrences: [
            _fire(duty: _seoCheck, at: _mon9),
            _fire(duty: orphan, at: _mon14),
            _fire(duty: _deps, at: _sun3),
          ],
        ),
      ),
    );
    final cubit = createCubit();
    await pumpEventQueue();

    final sesori = cubit.state as CalendarLoaded;
    expect(sesori.owner, const CalendarOwner.sesori());
    expect(sesori.days.expand((day) => day.fires).map((fire) => fire.duty), [orphan, _deps]);
    expect(sesori.checks, isEmpty);
  });

  test("shows Sesori's duties again once the chosen agent is gone, even if it returns", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "billing"));

    when(
      () => agentsRepository.listAgents(profileId: any(named: "profileId")),
    ).thenAnswer((_) async => ApiResponse.success([agentSummary(id: "seo", pause: null)]));
    status.add(connectedStatus());
    await pumpEventQueue();
    final gone = cubit.state as CalendarLoaded;
    expect(gone.owner, const CalendarOwner.sesori());
    // The gone agent's duties count as Sesori's now.
    expect(gone.days.expand((day) => day.fires).map((fire) => fire.duty), [_payments, _payments, _deps]);

    // The agent coming back does not choose it again.
    when(() => agentsRepository.listAgents(profileId: any(named: "profileId"))).thenAnswer(
      (_) async =>
          ApiResponse.success([agentSummary(id: "seo", pause: null), agentSummary(id: "billing", pause: null)]),
    );
    status.add(connectedStatus());
    await pumpEventQueue();
    expect((cubit.state as CalendarLoaded).owner, const CalendarOwner.sesori());
  });

  test(
    "leaves retired agents out, shows Sesori's duties once the chosen one retires, and keeps it on a rename",
    () async {
      final cubit = createCubit();
      await pumpEventQueue();
      cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "billing"));

      // A rename keeps the agent chosen.
      when(() => agentsRepository.listAgents(profileId: any(named: "profileId"))).thenAnswer(
        (_) async => ApiResponse.success([
          agentSummary(id: "seo", pause: null),
          agentSummary(id: "billing", pause: null).copyWith(name: "Payments"),
        ]),
      );
      status.add(connectedStatus());
      await pumpEventQueue();
      final renamed = cubit.state as CalendarLoaded;
      expect(renamed.owner, const CalendarOwner.agent(agentId: "billing"));
      expect(renamed.agentNames, const {"seo": "SEO", "billing": "Payments"});

      // The bridge keeps a retired agent's row, with retiredAt set.
      when(() => agentsRepository.listAgents(profileId: any(named: "profileId"))).thenAnswer(
        (_) async => ApiResponse.success([
          agentSummary(id: "seo", pause: null),
          agentSummary(id: "billing", pause: null).copyWith(retiredAt: 1),
        ]),
      );
      status.add(connectedStatus());
      await pumpEventQueue();
      final retired = cubit.state as CalendarLoaded;
      expect(retired.owner, const CalendarOwner.sesori());
      expect(retired.agentNames, const {"seo": "SEO"});
    },
  );

  test("keeps everyone's duties chosen through reloads", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    cubit.selectOwner(owner: null);

    status.add(connectedStatus());
    await pumpEventQueue();
    final reloaded = cubit.state as CalendarLoaded;
    expect(reloaded.owner, isNull);
    expect(reloaded.days, hasLength(3));
    verify(() => calendarRepository.loadCalendar(profileId: "main")).called(2);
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

  test("starts over on Sesori's duties when another profile opens", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    cubit.selectOwner(owner: const CalendarOwner.agent(agentId: "billing"));

    final states = <CalendarState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);
    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();

    expect(states.first, const CalendarState.loading());
    final loaded = cubit.state as CalendarLoaded;
    expect(loaded.owner, const CalendarOwner.sesori());
    verify(() => calendarRepository.loadCalendar(profileId: "work")).called(1);
  });
}
