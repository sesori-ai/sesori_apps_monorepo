import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockSesoriRepository() extends Mock implements SesoriRepository;

class _MemoryPersister() extends Fake implements PersisterRepository {
  final values = <String, String>{};

  @override
  Future<String?> readString({required StringPersistenceKey key}) async => values[key.storageKey];

  @override
  Future<void> writeString({required StringPersistenceKey key, required String value}) async =>
      values[key.storageKey] = value;
}

const _codex = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);
const _main = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);
const _game = SesoriProfileSummary(
  id: "game",
  name: "Game idea",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);
const _ready = SesoriComputerState.ready(
  bridgeId: "computer-a",
  sesori: SesoriState(profiles: [_main], eligibleHarnesses: [_codex]),
  openProfile: _main,
);
SesoriNewProfileState _picking({required SesoriFirstRunSetup setup}) =>
    SesoriNewProfileState.picking(eligibleHarnesses: const [_codex], setup: setup);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockSesoriProfileService profileService;
  late BehaviorSubject<SesoriComputerState> computer;
  late StreamController<SesoriKeptProfileAdd> keptAdds;

  SesoriNewProfileCubit createCubit() {
    final cubit = SesoriNewProfileCubit(profileService: profileService);
    addTearDown(cubit.close);
    return cubit;
  }

  setUpAll(() => registerFallbackValue(SesoriProfileAddAttempt(profileName: "", pluginId: "")));

  setUp(() {
    profileService = _MockSesoriProfileService();
    computer = BehaviorSubject.seeded(_ready);
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    keptAdds = StreamController.broadcast();
    when(() => profileService.keptProfileAdds).thenAnswer((_) => keptAdds.stream);
  });

  tearDown(() async {
    await computer.close();
    await keptAdds.close();
  });

  test("offers the computer's harnesses, and nothing while Sesori is not ready there", () async {
    final cubit = createCubit();
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.idle()));

    computer.add(const SesoriComputerState.pending());
    await pumpEventQueue();

    expect(cubit.state, const SesoriNewProfileState.unavailable());
  });

  /// Answers every add with [answer] and returns the attempts it got.
  List<SesoriProfileAddAttempt> answerAdds({required Future<ApiResponse<SesoriProfileSummary>> Function() answer}) {
    final attempts = <SesoriProfileAddAttempt>[];
    when(() => profileService.addProfile(attempt: any(named: "attempt"))).thenAnswer((invocation) {
      attempts.add(invocation.namedArguments[#attempt] as SesoriProfileAddAttempt);
      return answer();
    });
    return attempts;
  }

  test("adds the trimmed name on the picked harness, then turns added", () async {
    final answer = Completer<ApiResponse<SesoriProfileSummary>>();
    final attempts = answerAdds(answer: () => answer.future);
    final cubit = createCubit();

    final creating = cubit.create(profileName: "  Game idea ", pluginId: "codex");
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.settingUp(pluginId: "codex")));
    // A second pick waits for the first.
    await cubit.create(profileName: "Other", pluginId: "codex");
    answer.complete(ApiResponse.success(_game));

    await creating;
    expect(cubit.state, const SesoriNewProfileState.added(eligibleHarnesses: [_codex], pluginId: "codex"));
    expect([for (final attempt in attempts) (attempt.profileName, attempt.pluginId)], [("Game idea", "codex")]);
  });

  test("shows a failure on the picker, where another pick tries again", () async {
    answerAdds(answer: () async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null)));
    final cubit = createCubit();

    await cubit.create(profileName: "Game idea", pluginId: "codex");

    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.failed(pluginId: "codex")));
  });

  test("turns added when its own failed pick's profile shows up kept, and ignores another add's", () async {
    final attempts = answerAdds(answer: () async => ApiResponse.error(ApiError.generic()));
    final cubit = createCubit();
    await cubit.create(profileName: "Game idea", pluginId: "codex");
    final kept = _game.copyWith(pluginId: "codex");

    keptAdds.add((attempt: SesoriProfileAddAttempt(profileName: "Game idea", pluginId: "codex"), profile: kept));
    await pumpEventQueue();
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.failed(pluginId: "codex")));

    keptAdds.add((attempt: attempts.single, profile: kept));
    await pumpEventQueue();
    expect(cubit.state, const SesoriNewProfileState.added(eligibleHarnesses: [_codex], pluginId: "codex"));
  });

  test("forgets its add when it closes", () async {
    final attempts = answerAdds(answer: () async => ApiResponse.error(ApiError.generic()));
    final cubit = SesoriNewProfileCubit(profileService: profileService);
    await cubit.create(profileName: "Game idea", pluginId: "codex");

    await cubit.close();

    verify(() => profileService.forgetAdd(attempt: attempts.single)).called(1);
  });

  group("with the real service", () {
    late BehaviorSubject<ConnectionStatus> status;
    late _MockSesoriRepository repository;
    late SesoriState sesori;
    late SesoriProfileService service;
    final kept = _game.copyWith(pluginId: "codex");

    setUp(() async {
      final connectionService = MockConnectionService();
      status = BehaviorSubject<ConnectionStatus>.seeded(_connected);
      when(() => connectionService.status).thenAnswer((_) => status.stream);
      when(() => connectionService.currentStatus).thenAnswer((_) => status.value);
      when(() => connectionService.events).thenAnswer((_) => const Stream.empty());
      repository = _MockSesoriRepository();
      sesori = const SesoriState(profiles: [_main], eligibleHarnesses: [_codex]);
      when(repository.loadState).thenAnswer((_) async => ApiResponse.success(sesori));
      when(
        () => repository.addProfile(
          profileName: "Game idea",
          pluginId: "codex",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async {
        // The bridge stores the profile, but the connection drops first.
        sesori = SesoriState(profiles: [_main, kept], eligibleHarnesses: const [_codex]);
        status.add(const ConnectionStatus.reconnecting(config: _config));
        await pumpEventQueue();
        return ApiResponse.error(ApiError.generic());
      });
      service = SesoriProfileService(
        connectionService: connectionService,
        repository: repository,
        openProfileStore: OpenSesoriProfileStore(persister: _MemoryPersister()),
      );
      await pumpEventQueue();
    });

    tearDown(() async {
      await service.onDispose();
      await status.close();
    });

    test("closes onto the bridge's profile after the connection drops before the answer, adding no second", () async {
      final cubit = SesoriNewProfileCubit(profileService: service);
      addTearDown(cubit.close);

      await cubit.create(profileName: "Game idea", pluginId: "codex");
      expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.failed(pluginId: "codex")));

      status.add(_connected);
      await pumpEventQueue();

      expect(service.selection.value?.profileId, "game");
      expect(cubit.state, const SesoriNewProfileState.added(eligibleHarnesses: [_codex], pluginId: "codex"));
      // The closing picker takes no other pick.
      await cubit.create(profileName: "Game idea", pluginId: "codex");
      verify(
        () => repository.addProfile(
          profileName: "Game idea",
          pluginId: "codex",
          computer: any(named: "computer"),
        ),
      ).called(1);
    });

    test("still closes when a disconnect in between reset the picker", () async {
      final cubit = SesoriNewProfileCubit(profileService: service);
      addTearDown(cubit.close);
      await cubit.create(profileName: "Game idea", pluginId: "codex");

      status.add(const ConnectionStatus.disconnected());
      await pumpEventQueue();
      expect(cubit.state, const SesoriNewProfileState.unavailable());
      status.add(_connected);
      await pumpEventQueue();

      expect(service.selection.value?.profileId, "game");
      expect(cubit.state, isA<SesoriNewProfileAdded>());
    });

    test("does not open a profile that shows up after the screen closed", () async {
      final cubit = SesoriNewProfileCubit(profileService: service);
      await cubit.create(profileName: "Game idea", pluginId: "codex");
      await cubit.close();

      status.add(_connected);
      await pumpEventQueue();

      expect(service.selection.value?.profileId, "main");
    });
  });
}

const _config = ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a");

const _connected = ConnectionStatus.connected(
  config: _config,
  health: HealthResponse(
    healthy: true,
    version: "2.0.0",
    filesystemAccessDegraded: false,
    bridgeKind: BridgeKind.cli,
  ),
);
