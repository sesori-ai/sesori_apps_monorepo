import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

const _harness = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true);
const _main = SesoriProfileSummary(id: "main", name: "Main", openCount: 2, orchestratorMissing: false);
const _work = SesoriProfileSummary(id: "work", name: "Work", openCount: 0, orchestratorMissing: true);
const _sesori = SesoriState(profiles: [_main, _work], eligibleHarnesses: [_harness]);

void main() {
  late _MockSesoriProfileService profileService;
  late BehaviorSubject<SesoriComputerState> computer;

  SesoriHomeCubit createCubit() {
    final cubit = SesoriHomeCubit(profileService: profileService);
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    profileService = _MockSesoriProfileService();
    computer = BehaviorSubject.seeded(const SesoriComputerState.pending());
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => profileService.refresh()).thenAnswer((_) async {});
  });

  tearDown(() => computer.close());

  test("starts from the service's current state", () {
    computer.add(const SesoriComputerState.ready(bridgeId: "computer-a", sesori: _sesori, openProfile: _work));

    expect(createCubit().state, const SesoriHomeState.chat(profile: _work));
  });

  test("follows the computer through the version gate, the first run and profile switches", () async {
    final cubit = createCubit();
    final states = <SesoriHomeState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);

    computer
      ..add(
        const SesoriComputerState.bridgeOutdated(
          bridgeId: "computer-a",
          bridgeVersion: "1.17.0",
          bridgeKind: BridgeKind.desktop,
        ),
      )
      ..add(const SesoriComputerState.notSetUp(bridgeId: "computer-a", eligibleHarnesses: [_harness]))
      ..add(const SesoriComputerState.ready(bridgeId: "computer-a", sesori: _sesori, openProfile: _main))
      ..add(const SesoriComputerState.ready(bridgeId: "computer-a", sesori: _sesori, openProfile: _work))
      ..add(const SesoriComputerState.pending())
      ..add(const SesoriComputerState.loadFailed(bridgeId: "computer-b"));
    await pumpEventQueue();

    expect(states, const [
      SesoriHomeState.bridgeUpdateRequired(bridgeVersion: "1.17.0", bridgeKind: BridgeKind.desktop),
      SesoriHomeState.firstRun(eligibleHarnesses: [_harness]),
      SesoriHomeState.chat(profile: _main),
      SesoriHomeState.chat(profile: _work),
      SesoriHomeState.loading(),
      SesoriHomeState.loadFailed(),
    ]);
  });

  test("retry loads Sesori again", () async {
    await createCubit().retry();

    verify(() => profileService.refresh()).called(1);
  });
}
