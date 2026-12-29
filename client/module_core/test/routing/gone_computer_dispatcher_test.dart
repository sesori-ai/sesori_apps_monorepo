import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/testing/test_helpers.dart";
import "package:test/test.dart";

class _MockSelectedComputerService() extends Mock implements SelectedComputerService;

class _RecordingRouteDispatcher({required final List<String> _calls}) implements RouteDispatcher {
  @override
  String get homePath => "/shell-home";

  @override
  void dismissPopups() => _calls.add("dismiss");

  @override
  void replaceStack({required RouteStack stack}) => _calls.addAll(stack.paths);
}

void main() {
  late BehaviorSubject<RegisteredBridgesLoad> load;
  late _MockSelectedComputerService selectedComputer;
  late List<String> calls;
  late MockRegisteredBridgesService registeredBridges;
  late List<String?> left;

  setUp(() {
    load = BehaviorSubject.seeded(const RegisteredBridgesPending());
    addTearDown(load.close);
    calls = [];
    selectedComputer = _MockSelectedComputerService();
    when(selectedComputer.leaveGone).thenAnswer((_) async => calls.add("leave"));
    registeredBridges = MockRegisteredBridgesService();
    when(() => registeredBridges.load).thenAnswer((_) => load.stream);
    final dispatcher = GoneComputerDispatcher(
      registeredBridgesService: registeredBridges,
      selectedComputerService: selectedComputer,
      routeDispatcher: _RecordingRouteDispatcher(calls: calls),
    )..start();
    addTearDown(dispatcher.dispose);
    left = [];
    dispatcher.left.listen(left.add);
  });

  test("a loaded list without the target returns home, then leaves it", () async {
    when(() => selectedComputer.goneTargetId).thenReturn("gone");

    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();

    expect(calls, ["dismiss", "/shell-home", "leave"]);
  });

  test("names the computer it left by the list before the fresh one, once", () async {
    when(() => selectedComputer.goneTargetId).thenReturn(null);
    registeredBridges.emitBridges(
      bridges: [testBridgeSummary(id: "gone", name: "Studio Mac")],
    );
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();
    expect(left, isEmpty);

    when(() => selectedComputer.goneTargetId).thenReturn("gone");
    registeredBridges.emitBridges(bridges: const []);
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();
    when(() => selectedComputer.goneTargetId).thenReturn(null);
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();

    expect(left, ["Studio Mac"]);
  });

  test("leaves a computer no list named without a name", () async {
    when(() => selectedComputer.goneTargetId).thenReturn("gone");
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();

    expect(left, [null]);
  });

  // As after a removal in this app, which changes the list without a load.
  test("a list that only loses the computer announces nothing", () async {
    when(() => selectedComputer.goneTargetId).thenReturn("gone");
    registeredBridges.emitBridges(
      bridges: [testBridgeSummary(id: "gone", name: "Studio Mac")],
    );
    registeredBridges.emitBridges(bridges: const []);
    await pumpEventQueue();

    expect(left, isEmpty);
    expect(calls, isEmpty);
  });

  test("a waiting or failed list leaves nothing", () async {
    when(() => selectedComputer.goneTargetId).thenReturn("gone");

    load.add(const RegisteredBridgesLoadFailed(reason: RemoteFailureReason.unknown));
    load.add(const RegisteredBridgesPending());
    await pumpEventQueue();

    expect(calls, isEmpty);
  });

  test("every load is checked, and a target that is still there stays", () async {
    when(() => selectedComputer.goneTargetId).thenReturn(null);
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();
    expect(calls, isEmpty);

    when(() => selectedComputer.goneTargetId).thenReturn("gone");
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();
    expect(calls, ["dismiss", "/shell-home", "leave"]);
  });
}
