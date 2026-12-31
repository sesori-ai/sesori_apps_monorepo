import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockInboxRepository() extends Mock implements InboxRepository;

class _StoredBools({required final Map<String, bool> stored}) extends Fake implements PersisterRepository {
  @override
  Future<bool?> readBool({required BoolPersistenceKey key}) async => stored[key.storageKey];
}

class _MockSesoriSetupStore() extends Mock implements SesoriSetupStore;

const _harness = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);
const _main = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
  openCount: 2,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "scratch",
    sessionNumber: 1,
    sessionId: "orchestrator",
  ),
);
const _work = SesoriProfileSummary(
  id: "work",
  name: "Work",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);
const _sesori = SesoriState(profiles: [_main, _work], eligibleHarnesses: [_harness]);
const _notSetUp = SesoriComputerState.notSetUp(bridgeId: "computer-a", eligibleHarnesses: [_harness]);

SesoriComputerState _ready({required SesoriProfileSummary profile}) =>
    SesoriComputerState.ready(bridgeId: "computer-a", sesori: _sesori, openProfile: profile);

ConnectionStatus _connected() => const ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
  health: HealthResponse(
    healthy: true,
    version: "2.0.0",
    filesystemAccessDegraded: false,
    bridgeKind: BridgeKind.cli,
  ),
);

void main() {
  late _MockSesoriProfileService profileService;
  late _MockInboxRepository inboxRepository;
  late MockConnectionService connectionService;
  late SesoriSetupStore setupStore;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late StreamController<InboxCounts> countChanges;
  late Map<String, InboxCounts> storedCounts;

  SesoriHomeCubit createCubit() {
    final cubit = SesoriHomeCubit(
      profileService: profileService,
      inboxRepository: inboxRepository,
      connectionService: connectionService,
      setupStore: setupStore,
      chatService: SesoriChatService(profileService: profileService, routeSource: MockRouteSource()),
      inboxItemOpenService: InboxItemOpenService(profileService: profileService),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    profileService = _MockSesoriProfileService();
    inboxRepository = _MockInboxRepository();
    connectionService = MockConnectionService();
    setupStore = _MockSesoriSetupStore();
    when(() => setupStore.hasChatOpened).thenReturn(true);
    when(setupStore.markChatOpened).thenAnswer((_) async {});
    computer = BehaviorSubject.seeded(const SesoriComputerState.pending());
    status = BehaviorSubject.seeded(_connected());
    countChanges = StreamController<InboxCounts>.broadcast();
    storedCounts = {
      "main": const InboxCounts(
        profileId: "main",
        questions: 2,
        todos: 1,
        unread: null,
      ),
      "work": const InboxCounts(
        profileId: "work",
        questions: 0,
        todos: 4,
        unread: null,
      ),
    };
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => profileService.refresh()).thenAnswer((_) async {});
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => inboxRepository.countChanges).thenAnswer((_) => countChanges.stream);
    when(() => inboxRepository.loadCounts(profileId: any(named: "profileId"))).thenAnswer(
      (invocation) async => ApiResponse.success(
        storedCounts[invocation.namedArguments[#profileId]] ?? fail("No counts stored for this profile"),
      ),
    );
  });

  tearDown(() async {
    await computer.close();
    await status.close();
    await countChanges.close();
  });

  test("starts from the service's current state and loads the open profile's counts", () async {
    computer.add(_ready(profile: _work));

    final cubit = createCubit();
    expect(cubit.state, const SesoriHomeState.chat(profile: _work, counts: null));
    await pumpEventQueue();

    expect(cubit.state, SesoriHomeState.chat(profile: _work, counts: storedCounts["work"]));
  });

  test("follows the computer through the version gate, the first run and profile switches", () async {
    final cubit = createCubit();
    final states = <SesoriHomeState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);

    computer.add(
      const SesoriComputerState.bridgeOutdated(
        bridgeId: "computer-a",
        bridgeVersion: "1.17.0",
        bridgeKind: BridgeKind.desktop,
      ),
    );
    await pumpEventQueue();
    computer.add(_notSetUp);
    await pumpEventQueue();
    computer.add(_ready(profile: _main));
    await pumpEventQueue();
    computer.add(_ready(profile: _work));
    await pumpEventQueue();
    computer
      ..add(const SesoriComputerState.pending())
      ..add(const SesoriComputerState.loadFailed(bridgeId: "computer-b"));
    await pumpEventQueue();

    expect(states, [
      const SesoriHomeState.bridgeUpdateRequired(bridgeVersion: "1.17.0", bridgeKind: BridgeKind.desktop),
      const SesoriHomeState.firstRun(eligibleHarnesses: [_harness], setup: SesoriFirstRunSetup.idle()),
      const SesoriHomeState.chat(profile: _main, counts: null),
      SesoriHomeState.chat(profile: _main, counts: storedCounts["main"]),
      const SesoriHomeState.chat(profile: _work, counts: null),
      SesoriHomeState.chat(profile: _work, counts: storedCounts["work"]),
      const SesoriHomeState.loading(setupUnconfirmed: false),
      const SesoriHomeState.loadFailed(),
    ]);
  });

  test("says the setup is unconfirmed until Sesori's chat first opens", () async {
    var opened = false;
    when(() => setupStore.hasChatOpened).thenAnswer((_) => opened);
    when(setupStore.markChatOpened).thenAnswer((_) async => opened = true);
    final cubit = createCubit();
    expect(cubit.state, const SesoriHomeState.loading(setupUnconfirmed: true));

    computer.add(_notSetUp);
    await pumpEventQueue();
    verifyNever(setupStore.markChatOpened);

    computer.add(_ready(profile: _main));
    await pumpEventQueue();
    verify(setupStore.markChatOpened).called(1);

    // Another computer, still loading, opens on the chat's placeholder.
    computer.add(const SesoriComputerState.pending());
    await pumpEventQueue();
    expect(cubit.state, const SesoriHomeState.loading(setupUnconfirmed: false));
  });

  for (final (install, stored, opened) in [
    ("a fresh install", <String, bool>{}, false),
    ("a signed-in install updated from 1.x", {BoolPreferenceKey.hasRegisteredBridges.storageKey: true}, false),
    ("an install whose chat opened before", {BoolPreferenceKey.sesoriChatOpened.storageKey: true}, true),
  ]) {
    test("$install ${opened ? "opens on the chat's placeholder" : "waits on the neutral page"}", () async {
      setupStore = SesoriSetupStore(persister: _StoredBools(stored: stored));
      await setupStore.load();

      expect(
        SesoriHomeSurface.of(home: createCubit().state, projects: const ProjectListState.loading()),
        opened
            ? const SesoriHomeSurface.pendingChat(reason: SesoriChatPendingReason.connecting)
            : const SesoriHomeSurface.checkingSetup(),
      );
    });
  }

  test("takes the open profile's count changes and ignores other profiles'", () async {
    computer.add(_ready(profile: _main));
    final cubit = createCubit();
    await pumpEventQueue();

    countChanges
      ..add(
        const InboxCounts(
          profileId: "work",
          questions: 9,
          todos: 9,
          unread: null,
        ),
      )
      ..add(
        const InboxCounts(
          profileId: "main",
          questions: 3,
          todos: 0,
          unread: null,
        ),
      );
    await pumpEventQueue();

    expect(
      cubit.state,
      const SesoriHomeState.chat(
        profile: _main,
        counts: InboxCounts(
          profileId: "main",
          questions: 3,
          todos: 0,
          unread: null,
        ),
      ),
    );
  });

  test("loads the counts again on every connect, since missed changes are not replayed", () async {
    computer.add(_ready(profile: _main));
    final cubit = createCubit();
    await pumpEventQueue();

    storedCounts["main"] = const InboxCounts(
      profileId: "main",
      questions: 5,
      todos: 2,
      unread: null,
    );
    status
      ..add(
        const ConnectionStatus.reconnecting(
          config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
        ),
      )
      ..add(_connected());
    await pumpEventQueue();

    expect(cubit.state, SesoriHomeState.chat(profile: _main, counts: storedCounts["main"]));
  });

  test("keeps the tabs without counts when they cannot load", () async {
    when(
      () => inboxRepository.loadCounts(profileId: any(named: "profileId")),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    computer.add(_ready(profile: _main));

    final cubit = createCubit();
    await pumpEventQueue();

    expect(cubit.state, const SesoriHomeState.chat(profile: _main, counts: null));
  });

  group("first run", () {
    test("shows the pick in flight, and opens the chat once the computer is set up", () async {
      final answer = Completer<ApiResponse<SesoriState>>();
      when(
        () => profileService.setUp(profileName: "Main", pluginId: "codex"),
      ).thenAnswer((_) => answer.future);
      computer.add(_notSetUp);
      final cubit = createCubit();

      final setUp = cubit.setUp(profileName: "Main", pluginId: "codex");
      expect(
        cubit.state,
        const SesoriHomeState.firstRun(
          eligibleHarnesses: [_harness],
          setup: SesoriFirstRunSetup.settingUp(pluginId: "codex"),
        ),
      );
      // A second tap while the first runs does nothing.
      await cubit.setUp(profileName: "Main", pluginId: "codex");

      computer.add(_ready(profile: _main));
      answer.complete(ApiResponse.success(_sesori));
      await setUp;
      await pumpEventQueue();

      expect(cubit.state, SesoriHomeState.chat(profile: _main, counts: storedCounts["main"]));
      verify(() => profileService.setUp(profileName: "Main", pluginId: "codex")).called(1);
    });

    test("shows a failed pick, and lets another pick try again", () async {
      when(
        () => profileService.setUp(profileName: "Main", pluginId: "codex"),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      computer.add(_notSetUp);
      final cubit = createCubit();

      await cubit.setUp(profileName: "Main", pluginId: "codex");

      expect(
        cubit.state,
        const SesoriHomeState.firstRun(
          eligibleHarnesses: [_harness],
          setup: SesoriFirstRunSetup.failed(pluginId: "codex"),
        ),
      );
      await cubit.setUp(profileName: "Main", pluginId: "codex");
      verify(() => profileService.setUp(profileName: "Main", pluginId: "codex")).called(2);
    });

    test("a failure from a pick the screen no longer shows leaves the new pick alone", () async {
      final firstAnswer = Completer<ApiResponse<SesoriState>>();
      when(
        () => profileService.setUp(profileName: "Main", pluginId: "codex"),
      ).thenAnswer((_) => firstAnswer.future);
      when(
        () => profileService.setUp(profileName: "Main", pluginId: "claude"),
      ).thenAnswer((_) => Completer<ApiResponse<SesoriState>>().future);
      computer.add(_notSetUp);
      final cubit = createCubit();
      final firstPick = cubit.setUp(profileName: "Main", pluginId: "codex");
      // A reconnect resets the screen, and the user picks again.
      computer
        ..add(const SesoriComputerState.pending())
        ..add(_notSetUp);
      await pumpEventQueue();
      unawaited(cubit.setUp(profileName: "Main", pluginId: "claude"));

      firstAnswer.complete(ApiResponse.error(ApiError.generic()));
      await firstPick;

      expect(
        cubit.state,
        const SesoriHomeState.firstRun(
          eligibleHarnesses: [_harness],
          setup: SesoriFirstRunSetup.settingUp(pluginId: "claude"),
        ),
      );
    });
  });

  test("keeps a count change that lands while the counts load", () async {
    final load = Completer<ApiResponse<InboxCounts>>();
    when(() => inboxRepository.loadCounts(profileId: "main")).thenAnswer((_) => load.future);
    computer.add(_ready(profile: _main));
    final cubit = createCubit();

    countChanges.add(
      const InboxCounts(
        profileId: "main",
        questions: 7,
        todos: 7,
        unread: null,
      ),
    );
    await pumpEventQueue();
    load.complete(
      ApiResponse.success(
        const InboxCounts(
          profileId: "main",
          questions: 1,
          todos: 1,
          unread: null,
        ),
      ),
    );
    await pumpEventQueue();

    expect(
      cubit.state,
      const SesoriHomeState.chat(
        profile: _main,
        counts: InboxCounts(
          profileId: "main",
          questions: 7,
          todos: 7,
          unread: null,
        ),
      ),
    );
  });

  test("refresh loads Sesori again", () async {
    await createCubit().refresh();

    verify(() => profileService.refresh()).called(1);
  });

  test("undoes a shared skill in the open profile and passes on what came of it", () async {
    computer.add(_ready(profile: _work));
    final cubit = createCubit();
    when(
      () => profileService.unshareSkill(profileId: "work", skillId: "deploy"),
    ).thenAnswer((_) async => SkillShareUndo.alreadyUndone);

    expect(await cubit.undoSkillShare(skillId: "deploy"), SkillShareUndo.alreadyUndone);
  });
}
