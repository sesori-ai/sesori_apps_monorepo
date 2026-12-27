import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockSelectedComputerService() extends Mock implements SelectedComputerService;

class _MockSesoriRepository() extends Mock implements SesoriRepository;

class _Locality({required final BehaviorSubject<String?> _localId}) implements ActiveBridgeLocality {
  @override
  String? get localBridgeId => _localId.value;

  @override
  Stream<String?> get localBridgeIdStream => _localId.stream;

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == _localId.value;
}

ConnectionStatus _reconnectingTo({required String? bridgeId}) => ConnectionStatus.reconnecting(
  config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "t", bridgeId: bridgeId),
);

void main() {
  late MockRegisteredBridgesService registeredBridges;
  late MockConnectionService connection;
  late BehaviorSubject<ConnectionStatus> status;
  late _MockSelectedComputerService selectedComputer;
  late BehaviorSubject<String?> localId;
  late _MockSesoriRepository sesori;
  String? storedTarget;

  setUp(() {
    registeredBridges = MockRegisteredBridgesService();
    connection = MockConnectionService();
    status = BehaviorSubject<ConnectionStatus>.seeded(const ConnectionStatus.disconnected());
    selectedComputer = _MockSelectedComputerService();
    localId = BehaviorSubject<String?>.seeded(null);
    sesori = _MockSesoriRepository();
    storedTarget = null;
    when(() => connection.status).thenAnswer((_) => status.stream);
    when(() => connection.currentStatus).thenAnswer((_) => status.value);
    when(selectedComputer.targetBridgeId).thenAnswer((_) async => status.value.targetBridgeId ?? storedTarget);
  });

  tearDown(() async {
    await status.close();
    await localId.close();
  });

  ComputerSwitcherCubit build() {
    final cubit = ComputerSwitcherCubit(
      registeredBridgesService: registeredBridges,
      connectionService: connection,
      selectedComputerService: selectedComputer,
      activeBridgeLocality: _Locality(localId: localId),
      sesoriRepository: sesori,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test("starts from the held list and the live target", () {
    final computers = [testBridgeSummary(id: "a"), testBridgeSummary(id: "b")];
    registeredBridges.emitBridges(bridges: computers);
    status.add(_reconnectingTo(bridgeId: "b"));

    final cubit = build();

    expect(cubit.state.computers, computers);
    expect(cubit.state.targetId, "b");
  });

  test("takes the stored pick while no connection names a target", () async {
    storedTarget = "a";

    final cubit = build();
    expect(cubit.state.targetId, isNull);
    await pumpEventQueue();

    expect(cubit.state.targetId, "a");
  });

  test("marks the list's first computer while no target is known, as the relay serves it", () {
    registeredBridges.emitBridges(
      bridges: [
        testBridgeSummary(id: "a"),
        testBridgeSummary(id: "b"),
      ],
    );

    final state = build().state;

    expect(state.targetId, isNull);
    expect(state.currentId, "a");
    expect(
      ComputerSwitcherState(
        computers: state.computers,
        targetId: "b",
        localId: null,
        waitingCounts: const {},
      ).currentId,
      "b",
    );
  });

  test("names the current computer, or nothing while the list doesn't hold it", () {
    ComputerSwitcherState state({required String? targetId}) => ComputerSwitcherState(
      computers: [testBridgeSummary(id: "a", name: "Studio Mac")],
      targetId: targetId,
      localId: null,
      waitingCounts: const {},
    );

    expect(state(targetId: "a").currentName, "Studio Mac");
    expect(state(targetId: "missing").currentName, isNull);
  });

  test("without a target it views this computer, never another one", () async {
    registeredBridges.emitBridges(
      bridges: [
        testBridgeSummary(id: "other"),
        testBridgeSummary(id: "local"),
      ],
    );
    localId.add("local");

    final cubit = build();

    expect(cubit.state.currentId, "local");
    expect(cubit.state.viewsAnotherComputer, isFalse);

    localId.add(null);
    await pumpEventQueue();
    expect(cubit.state.viewsAnotherComputer, isFalse);
  });

  test("follows this computer's id and tells another computer's target apart", () async {
    status.add(_reconnectingTo(bridgeId: "local"));
    final cubit = build();
    expect(cubit.state.viewsAnotherComputer, isTrue);

    localId.add("local");
    await pumpEventQueue();
    expect(cubit.state.localId, "local");
    expect(cubit.state.viewsAnotherComputer, isFalse);

    status.add(_reconnectingTo(bridgeId: "other"));
    await pumpEventQueue();
    expect(cubit.state.viewsAnotherComputer, isTrue);
  });

  test("follows the list and the connection's target", () async {
    final cubit = build();
    await pumpEventQueue();

    final computers = [testBridgeSummary(id: "a")];
    registeredBridges.emitBridges(bridges: computers);
    status.add(_reconnectingTo(bridgeId: "a"));
    await pumpEventQueue();
    expect(cubit.state.computers, computers);
    expect(cubit.state.targetId, "a");

    status.add(_reconnectingTo(bridgeId: "b"));
    await pumpEventQueue();
    expect(cubit.state.targetId, "b");
  });

  test("keeps the target while disconnected and drops it once the connection is unpinned", () async {
    status.add(_reconnectingTo(bridgeId: "other"));
    localId.add("local");
    final cubit = build();
    expect(cubit.state.viewsAnotherComputer, isTrue);

    status.add(const ConnectionStatus.disconnected());
    await pumpEventQueue();
    expect(cubit.state.targetId, "other");

    // Removing the only registered computer unpins the connection.
    status.add(_reconnectingTo(bridgeId: null));
    await pumpEventQueue();
    expect(cubit.state.targetId, isNull);
    expect(cubit.state.viewsAnotherComputer, isFalse);
  });

  test("this computer is the local one only, and none on a surface without one", () {
    final computers = [testBridgeSummary(id: "local"), testBridgeSummary(id: "other")];
    final desktop = ComputerSwitcherState(
      computers: computers,
      targetId: "other",
      localId: "local",
      waitingCounts: const {},
    );
    final phone = ComputerSwitcherState(
      computers: computers,
      targetId: "local",
      localId: null,
      waitingCounts: const {},
    );

    expect(desktop.isThisComputer(bridgeId: "local"), isTrue);
    expect(desktop.isThisComputer(bridgeId: "other"), isFalse);
    expect(phone.isThisComputer(bridgeId: "local"), isFalse);
  });

  test("views this computer only when both ids are known and match", () {
    ComputerSwitcherState state({required String? targetId, required String? localId}) =>
        ComputerSwitcherState(computers: const [], targetId: targetId, localId: localId, waitingCounts: const {});

    expect(state(targetId: "local", localId: "local").viewsThisComputer, isTrue);
    expect(state(targetId: "other", localId: "local").viewsThisComputer, isFalse);
    expect(state(targetId: null, localId: "local").viewsThisComputer, isFalse);
    expect(state(targetId: "local", localId: null).viewsThisComputer, isFalse);
  });

  test("only an offline computer other than this one can be removed", () {
    final computers = [
      testBridgeSummary(id: "local", status: BridgeRegistrationStatus.inactive),
      testBridgeSummary(id: "online"),
      testBridgeSummary(id: "offline", status: BridgeRegistrationStatus.inactive),
    ];
    final desktop = ComputerSwitcherState(
      computers: computers,
      targetId: "online",
      localId: "local",
      waitingCounts: const {},
    );
    final phone = ComputerSwitcherState(
      computers: computers,
      targetId: "online",
      localId: null,
      waitingCounts: const {},
    );

    expect(desktop.canRemove(bridgeId: "offline"), isTrue);
    expect(desktop.canRemove(bridgeId: "online"), isFalse);
    expect(desktop.canRemove(bridgeId: "local"), isFalse);
    expect(desktop.canRemove(bridgeId: "unlisted"), isFalse);
    expect(phone.canRemove(bridgeId: "local"), isTrue);
  });

  test("a connection without a target keeps the picked computer", () async {
    status.add(_reconnectingTo(bridgeId: "a"));
    final cubit = build();

    status.add(const ConnectionStatus.disconnected());
    await pumpEventQueue();

    expect(cubit.state.targetId, "a");
  });

  test("reads what waits on each other online computer, one at a time, and badges only those", () async {
    registeredBridges.emitBridges(
      bridges: [
        testBridgeSummary(id: "current"),
        testBridgeSummary(id: "studio"),
        testBridgeSummary(id: "laptop"),
        testBridgeSummary(id: "offline", status: BridgeRegistrationStatus.inactive),
      ],
    );
    status.add(_reconnectingTo(bridgeId: "current"));
    final studio = Completer<int?>();
    when(() => sesori.waitingCountOn(bridgeId: "studio")).thenAnswer((_) => studio.future);
    when(() => sesori.waitingCountOn(bridgeId: "laptop")).thenAnswer((_) async => 0);
    final cubit = build();

    final refresh = cubit.refreshWaitingCounts();
    // A second open while the first read runs reads nothing more.
    await cubit.refreshWaitingCounts();
    await pumpEventQueue();
    verify(() => sesori.waitingCountOn(bridgeId: "studio")).called(1);
    verifyNever(() => sesori.waitingCountOn(bridgeId: "laptop"));

    studio.complete(3);
    await refresh;

    verifyNever(() => sesori.waitingCountOn(bridgeId: "current"));
    verifyNever(() => sesori.waitingCountOn(bridgeId: "offline"));
    expect(cubit.state.waitingCounts, {"studio": 3, "laptop": 0});
    expect(cubit.state.waitingCount(bridgeId: "studio"), 3);
    expect(cubit.state.waitingCount(bridgeId: "laptop"), 0);
  });

  test("a computer that cannot be read loses its count, and the current one shows none", () async {
    registeredBridges.emitBridges(
      bridges: [
        testBridgeSummary(id: "current"),
        testBridgeSummary(id: "studio"),
      ],
    );
    status.add(_reconnectingTo(bridgeId: "current"));
    int? count = 2;
    when(() => sesori.waitingCountOn(bridgeId: "studio")).thenAnswer((_) async => count);
    final cubit = build();
    await cubit.refreshWaitingCounts();
    expect(cubit.state.waitingCount(bridgeId: "studio"), 2);

    count = null;
    await cubit.refreshWaitingCounts();
    expect(cubit.state.waitingCounts, isEmpty);

    count = 2;
    await cubit.refreshWaitingCounts();
    status.add(_reconnectingTo(bridgeId: "studio"));
    await pumpEventQueue();
    expect(cubit.state.waitingCount(bridgeId: "studio"), 0);
  });
}
