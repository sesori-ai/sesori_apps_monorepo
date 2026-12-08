import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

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

  SesoriNewProfileCubit createCubit() {
    final cubit = SesoriNewProfileCubit(profileService: profileService);
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    profileService = _MockSesoriProfileService();
    computer = BehaviorSubject.seeded(_ready);
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
  });

  tearDown(() => computer.close());

  test("offers the computer's harnesses, and nothing while Sesori is not ready there", () async {
    final cubit = createCubit();
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.idle()));

    computer.add(const SesoriComputerState.pending());
    await pumpEventQueue();

    expect(cubit.state, const SesoriNewProfileState.unavailable());
  });

  test("adds the trimmed name on the picked harness and answers it was added", () async {
    final answer = Completer<ApiResponse<SesoriProfileSummary>>();
    when(
      () => profileService.addProfile(profileName: "Game idea", pluginId: "codex"),
    ).thenAnswer((_) => answer.future);
    final cubit = createCubit();

    final creating = cubit.create(profileName: "  Game idea ", pluginId: "codex");
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.settingUp(pluginId: "codex")));
    // A second pick waits for the first.
    expect(await cubit.create(profileName: "Other", pluginId: "codex"), isFalse);
    answer.complete(ApiResponse.success(_game));

    expect(await creating, isTrue);
    // The picker holds still while the screen closes.
    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.settingUp(pluginId: "codex")));
    verify(() => profileService.addProfile(profileName: "Game idea", pluginId: "codex")).called(1);
  });

  test("shows a failure on the picker, where another pick tries again", () async {
    when(() => profileService.addProfile(profileName: "Game idea", pluginId: "codex")).thenAnswer(
      (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null)),
    );
    final cubit = createCubit();

    expect(await cubit.create(profileName: "Game idea", pluginId: "codex"), isFalse);

    expect(cubit.state, _picking(setup: const SesoriFirstRunSetup.failed(pluginId: "codex")));
  });
}
