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

const _codex = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true);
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
  late _MockSesoriProfileService profileService;
  late BehaviorSubject<SesoriComputerState> computer;
  late StreamController<SesoriProfileSummary> keptAdds;

  SesoriNewProfileCubit createCubit() {
    final cubit = SesoriNewProfileCubit(profileService: profileService);
    addTearDown(cubit.close);
    return cubit;
  }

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

  test("adds the trimmed name on the picked harness, then turns added", () async {
    final answer = Completer<ApiResponse<SesoriProfileSummary>>();
    when(
      () => profileService.addProfile(profileName: "Game idea", pluginId: "codex"),
    ).thenAnswer((_) => answer.future);
    final cubit = createCubit();

    final creating = cubit.create(profileName: "  Game idea ", pluginId: "codex");
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.settingUp(pluginId: "codex")));
    // A second pick waits for the first.
    await cubit.create(profileName: "Other", pluginId: "codex");
    answer.complete(ApiResponse.success(_game));

    await creating;
    expect(cubit.state, const SesoriNewProfileState.added(eligibleHarnesses: [_codex], pluginId: "codex"));
    verify(() => profileService.addProfile(profileName: "Game idea", pluginId: "codex")).called(1);
  });

  test("shows a failure on the picker, where another pick tries again", () async {
    when(() => profileService.addProfile(profileName: "Game idea", pluginId: "codex")).thenAnswer(
      (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null)),
    );
    final cubit = createCubit();

    await cubit.create(profileName: "Game idea", pluginId: "codex");

    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.failed(pluginId: "codex")));
  });

  test("turns added when a failed pick's profile shows up kept, and ignores another harness", () async {
    when(() => profileService.addProfile(profileName: "Game idea", pluginId: "codex")).thenAnswer(
      (_) async => ApiResponse.error(ApiError.generic()),
    );
    final cubit = createCubit();
    await cubit.create(profileName: "Game idea", pluginId: "codex");

    keptAdds.add(_game);
    await pumpEventQueue();
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.failed(pluginId: "codex")));

    keptAdds.add(_game.copyWith(pluginId: "codex"));
    await pumpEventQueue();
    expect(cubit.state, const SesoriNewProfileState.added(eligibleHarnesses: [_codex], pluginId: "codex"));
  });

  test("closes onto the bridge's profile after the connection drops before the answer, adding no second", () async {
    final connectionService = MockConnectionService();
    final status = BehaviorSubject<ConnectionStatus>.seeded(_connected);
    addTearDown(status.close);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => connectionService.currentStatus).thenAnswer((_) => status.value);
    final repository = _MockSesoriRepository();
    var sesori = const SesoriState(profiles: [_main], eligibleHarnesses: [_codex]);
    when(repository.loadState).thenAnswer((_) async => ApiResponse.success(sesori));
    final kept = _game.copyWith(pluginId: "codex");
    when(() => repository.addProfile(profileName: "Game idea", pluginId: "codex")).thenAnswer((_) async {
      // The bridge stores the profile, but the connection drops first.
      sesori = SesoriState(profiles: [_main, kept], eligibleHarnesses: const [_codex]);
      status.add(const ConnectionStatus.reconnecting(config: _config));
      await pumpEventQueue();
      return ApiResponse.error(ApiError.generic());
    });
    final service = SesoriProfileService(
      connectionService: connectionService,
      repository: repository,
      openProfileStore: OpenSesoriProfileStore(persister: _MemoryPersister()),
    );
    addTearDown(service.onDispose);
    await pumpEventQueue();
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
    verify(() => repository.addProfile(profileName: "Game idea", pluginId: "codex")).called(1);
  });
}

const _config = ServerConnectionConfig(relayHost: "relay.test", authToken: "token", bridgeId: "computer-a");

const _connected = ConnectionStatus.connected(
  config: _config,
  health: HealthResponse(
    healthy: true,
    version: "2.0.0",
    filesystemAccessDegraded: false,
    bridgeKind: BridgeKind.cli,
  ),
);
