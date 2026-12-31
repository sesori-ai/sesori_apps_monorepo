import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart";

SesoriWorkItem _item({required String id, required SesoriWorkItemState state}) => SesoriWorkItem(
  id: id,
  name: id,
  summary: null,
  details: null,
  subtasks: const [],
  createdAt: 1,
  updatedAt: 1,
  state: state,
);

final _open = _item(id: "open", state: const SesoriWorkItemState.open());
final _blocked = _item(
  id: "blocked",
  state: const SesoriWorkItemState.blocked(
    reason: "Waits on the user",
    blockedAt: 2,
    until: SesoriWorkUnblock.sesoriDecides(),
    waitsOnSesori: true,
  ),
);
final _done = _item(id: "done", state: const SesoriWorkItemState.completed(completedAt: 5, note: null));

void main() {
  late MockSesoriProfileService profileService;
  late MockAgentsRepository agentsRepository;
  late MockSseEventTracker sseEventTracker;
  late MockConnectionService connectionService;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late PublishSubject<SseEvent> events;

  SesoriWorkCubit createCubit() {
    final cubit = SesoriWorkCubit(
      profileService: profileService,
      agentsRepository: agentsRepository,
      sseEventTracker: sseEventTracker,
      connectionService: connectionService,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  setUp(() {
    profileService = MockSesoriProfileService();
    agentsRepository = MockAgentsRepository();
    sseEventTracker = MockSseEventTracker();
    connectionService = MockConnectionService();
    computer = BehaviorSubject.seeded(readyComputer(profile: mainProfile));
    status = BehaviorSubject.seeded(connectedStatus());
    events = PublishSubject();
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_open, _blocked, _done]));
  });

  tearDown(() async {
    await computer.close();
    await status.close();
    await events.close();
    await sseEventTracker.onDispose();
  });

  test("loads Sesori's own list by its roster id, split into open, blocked and done", () async {
    final cubit = createCubit();
    expect(cubit.state, const SesoriWorkState.loading());
    await pumpEventQueue();

    expect(cubit.state, SesoriWorkState.loaded(openItems: [_open], blockedItems: [_blocked], doneItems: [_done]));
    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).called(1);
  });

  test("loads again when a turn of Sesori ends, and on every connect", () async {
    createCubit();
    await pumpEventQueue();
    clearInteractions(agentsRepository);

    sseEventTracker.emitSessionActivity(runningSessions(["seo-session"]));
    sseEventTracker.emitSessionActivity(const {});
    await pumpEventQueue();
    verifyNever(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    );

    sseEventTracker.emitSessionActivity(runningSessions(["sesori-session"]));
    sseEventTracker.emitSessionActivity(const {});
    await pumpEventQueue();
    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).called(1);

    status.add(connectedStatus());
    await pumpEventQueue();
    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).called(1);
  });

  test("loads again when the bridge says Sesori's list changed, and not for another member's", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    clearInteractions(agentsRepository);

    events.add(SseEvent(data: const SesoriSseEvent.workListChanged(agentId: "seo")));
    await pumpEventQueue();
    verifyNever(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: any(named: "agentId"),
      ),
    );

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_done]));
    events.add(SseEvent(data: const SesoriSseEvent.workListChanged(agentId: "sesori")));
    await pumpEventQueue();
    verify(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).called(1);
    expect(cubit.state, SesoriWorkState.loaded(openItems: const [], blockedItems: const [], doneItems: [_done]));
  });

  test("says Sesori is restarting for a profile without one, and loads the new Sesori once it is back", () async {
    final cubit = createCubit();
    await pumpEventQueue();

    computer.add(readyComputer(profile: workProfile));
    await pumpEventQueue();
    expect(cubit.state, const SesoriWorkState.restarting());

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "new-sesori",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_open]));
    computer.add(
      readyComputer(
        profile: workProfile.copyWith(
          orchestrator: const SesoriOrchestratorSummary(
            agentId: "new-sesori",
            projectId: "scratch",
            sessionNumber: 1,
            sessionId: "new-session",
          ),
        ),
      ),
    );
    await pumpEventQueue();
    expect(cubit.state, SesoriWorkState.loaded(openItems: [_open], blockedItems: const [], doneItems: const []));
  });

  test("a failed first load shows as failed; a later failure keeps the list and reports false", () async {
    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    final cubit = createCubit();
    await pumpEventQueue();
    expect(cubit.state, const SesoriWorkState.loadFailed());

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).thenAnswer((_) async => ApiResponse.success([_open]));
    expect(await cubit.refresh(), isTrue);
    expect(cubit.state, isA<SesoriWorkLoaded>());

    when(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    ).thenAnswer((_) async => ApiResponse.error(GenericError()));
    expect(await cubit.refresh(), isFalse);
    expect((cubit.state as SesoriWorkLoaded).openItems, [_open]);
  });

  test("a failed Sesori state lookup shows as failed, and Try again reloads it", () async {
    computer.add(const SesoriComputerState.loadFailed(bridgeId: "bridge"));
    when(() => profileService.refresh()).thenAnswer((_) async => computer.add(readyComputer(profile: mainProfile)));
    final cubit = createCubit();
    await pumpEventQueue();
    expect(cubit.state, const SesoriWorkState.loadFailed());
    verifyNever(
      () => agentsRepository.loadWork(
        computer: any(named: "computer"),
        agentId: "sesori",
      ),
    );

    await cubit.refresh();
    await pumpEventQueue();
    verify(() => profileService.refresh()).called(1);
    expect(cubit.state, SesoriWorkState.loaded(openItems: [_open], blockedItems: [_blocked], doneItems: [_done]));
  });
}
