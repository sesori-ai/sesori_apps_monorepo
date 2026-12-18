import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockInboxRepository() extends Mock implements InboxRepository;

const _harness = SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null);
const _main = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "scratch",
    sessionNumber: 1,
    sessionId: "orchestrator-main",
  ),
);
const _game = SesoriProfileSummary(
  id: "game",
  name: "Game idea",
  pluginId: "claude",
  openCount: 2,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "scratch",
    sessionNumber: 1,
    sessionId: "orchestrator-game",
  ),
);
const _sesori = SesoriState(profiles: [_main, _game], eligibleHarnesses: [_harness]);

ConnectionStatus _connected() => const ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
  health: HealthResponse(healthy: true, version: "2.0.0", filesystemAccessDegraded: false, bridgeKind: BridgeKind.cli),
);

SesoriComputerState _ready({required SesoriState sesori, required SesoriProfileSummary open}) =>
    SesoriComputerState.ready(bridgeId: "computer-a", sesori: sesori, openProfile: open);

void main() {
  late _MockSesoriProfileService profileService;
  late _MockInboxRepository inboxRepository;
  late BehaviorSubject<SesoriComputerState> computer;
  late StreamController<InboxCounts> countChanges;
  late MockConnectionService connectionService;
  late BehaviorSubject<ConnectionStatus> status;

  ProfileSwitcherCubit createCubit() {
    final cubit = ProfileSwitcherCubit(
      profileService: profileService,
      inboxRepository: inboxRepository,
      connectionService: connectionService,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUp(() {
    profileService = _MockSesoriProfileService();
    inboxRepository = _MockInboxRepository();
    computer = BehaviorSubject.seeded(const SesoriComputerState.pending());
    countChanges = StreamController<InboxCounts>.broadcast();
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => profileService.select(profileId: any(named: "profileId"))).thenAnswer((_) async {});
    when(() => inboxRepository.countChanges).thenAnswer((_) => countChanges.stream);
    connectionService = MockConnectionService();
    status = BehaviorSubject.seeded(_connected());
    when(() => connectionService.status).thenAnswer((_) => status.stream);
  });

  tearDown(() async {
    await computer.close();
    await countChanges.close();
    await status.close();
  });

  test("starts from the service's current state", () {
    computer.add(_ready(sesori: _sesori, open: _main));

    final cubit = createCubit();

    expect(cubit.state, const ProfileSwitcherState.ready(profiles: [_main, _game], openProfileId: "main"));
  });

  test("follows the open profile and goes unavailable without Sesori", () async {
    final cubit = createCubit();
    expect(cubit.state, const ProfileSwitcherState.unavailable());

    computer.add(_ready(sesori: _sesori, open: _main));
    await pumpEventQueue();
    expect(cubit.state, const ProfileSwitcherState.ready(profiles: [_main, _game], openProfileId: "main"));

    computer.add(_ready(sesori: _sesori, open: _game));
    await pumpEventQueue();
    expect(cubit.state, const ProfileSwitcherState.ready(profiles: [_main, _game], openProfileId: "game"));

    computer.add(const SesoriComputerState.pending());
    await pumpEventQueue();
    expect(cubit.state, const ProfileSwitcherState.unavailable());
  });

  test("badges each profile with the counts the bridge sends for it", () async {
    computer.add(_ready(sesori: _sesori, open: _main));
    final cubit = createCubit();

    countChanges
      ..add(
        const InboxCounts(
          profileId: "game",
          questions: 3,
          todos: 1,
          unread: null,
        ),
      )
      ..add(
        const InboxCounts(
          profileId: "main",
          questions: 1,
          todos: 0,
          unread: null,
        ),
      );
    await pumpEventQueue();

    expect(
      cubit.state,
      ProfileSwitcherState.ready(
        profiles: [_main.copyWith(openCount: 1), _game.copyWith(openCount: 4)],
        openProfileId: "main",
      ),
    );
  });

  test("keeps sent counts across a switch and reloads, and drops them on reconnect", () async {
    computer.add(_ready(sesori: _sesori, open: _main));
    final cubit = createCubit();
    countChanges.add(
      const InboxCounts(
        profileId: "game",
        questions: 0,
        todos: 0,
        unread: null,
      ),
    );
    await pumpEventQueue();

    computer.add(_ready(sesori: _sesori, open: _game));
    await pumpEventQueue();
    final sent = ProfileSwitcherState.ready(profiles: [_main, _game.copyWith(openCount: 0)], openProfileId: "game");
    expect(cubit.state, sent);

    // A load in this connection may predate the count the bridge sent.
    computer.add(
      _ready(
        sesori: _sesori.copyWith(eligibleHarnesses: []),
        open: _game,
      ),
    );
    await pumpEventQueue();
    expect(cubit.state, sent);

    // Counts sent while away are not replayed, so the reload's count wins.
    status
      ..add(
        const ConnectionStatus.reconnecting(
          config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
        ),
      )
      ..add(_connected());
    await pumpEventQueue();
    expect(cubit.state, const ProfileSwitcherState.ready(profiles: [_main, _game], openProfileId: "game"));
  });

  test("keeps sent counts when a new profile joins the list", () async {
    computer.add(_ready(sesori: _sesori, open: _main));
    final cubit = createCubit();
    countChanges.add(
      const InboxCounts(
        profileId: "game",
        questions: 1,
        todos: 0,
        unread: null,
      ),
    );
    await pumpEventQueue();

    const added = SesoriProfileSummary(
      id: "added",
      name: "Added",
      pluginId: "claude",
      openCount: 0,
      agentCount: 0,
      skillCount: 0,
      orchestrator: SesoriOrchestratorSummary(
        agentId: "sesori",
        projectId: "scratch",
        sessionNumber: 1,
        sessionId: "orchestrator-added",
      ),
    );
    computer.add(
      _ready(
        sesori: _sesori.copyWith(profiles: [_main, _game, added]),
        open: added,
      ),
    );
    await pumpEventQueue();

    expect(
      cubit.state,
      ProfileSwitcherState.ready(profiles: [_main, _game.copyWith(openCount: 1), added], openProfileId: "added"),
    );
  });

  test("says when a profile other than the open one has something waiting", () async {
    computer.add(_ready(sesori: _sesori, open: _main));
    final cubit = createCubit();
    expect(cubit.state.othersWaiting, isTrue);

    computer.add(_ready(sesori: _sesori, open: _game));
    await pumpEventQueue();
    expect(cubit.state.othersWaiting, isFalse);
  });

  test("select opens the profile through the service", () async {
    computer.add(_ready(sesori: _sesori, open: _main));
    final cubit = createCubit();

    await cubit.select(profileId: "game");

    verify(() => profileService.select(profileId: "game")).called(1);
  });
}
