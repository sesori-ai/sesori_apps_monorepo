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
  void dismissPopups() {}

  @override
  void replaceStack({required RouteStack stack}) => _calls.addAll(stack.paths);
}

void main() {
  late BehaviorSubject<RegisteredBridgesLoad> load;
  late _MockSelectedComputerService selectedComputer;
  late List<String> calls;

  setUp(() {
    load = BehaviorSubject.seeded(const RegisteredBridgesPending());
    addTearDown(load.close);
    calls = [];
    selectedComputer = _MockSelectedComputerService();
    when(selectedComputer.leaveGone).thenAnswer((_) async => calls.add("leave"));
    final registeredBridges = MockRegisteredBridgesService();
    when(() => registeredBridges.load).thenAnswer((_) => load.stream);
    final dispatcher = GoneComputerDispatcher(
      registeredBridgesService: registeredBridges,
      selectedComputerService: selectedComputer,
      routeDispatcher: _RecordingRouteDispatcher(calls: calls),
    )..start();
    addTearDown(dispatcher.dispose);
  });

  test("a loaded list without the target returns home, then leaves it", () async {
    when(() => selectedComputer.isTargetGone).thenReturn(true);

    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();

    expect(calls, ["/shell-home", "leave"]);
  });

  test("a waiting or failed list leaves nothing", () async {
    when(() => selectedComputer.isTargetGone).thenReturn(true);

    load.add(const RegisteredBridgesLoadFailed(reason: RemoteFailureReason.unknown));
    load.add(const RegisteredBridgesPending());
    await pumpEventQueue();

    expect(calls, isEmpty);
  });

  test("every load is checked, and a target that is still there stays", () async {
    when(() => selectedComputer.isTargetGone).thenReturn(false);
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();
    expect(calls, isEmpty);

    when(() => selectedComputer.isTargetGone).thenReturn(true);
    load.add(const RegisteredBridgesLoaded());
    await pumpEventQueue();
    expect(calls, ["/shell-home", "leave"]);
  });
}
