import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

class _MockSelectedComputerService() extends Mock implements SelectedComputerService;

class _RecordingRouteDispatcher({required final List<String> _calls}) implements RouteDispatcher {
  final List<RouteStack> stacks = [];

  @override
  String get homePath => "/shell-home";

  @override
  void dismissPopups() {}

  @override
  void returnToSignIn() => throw UnimplementedError();

  @override
  void returnHome() {
    _calls.add("home");
    stacks.add(RouteStack(paths: [homePath]));
  }

  @override
  void replaceStack({required RouteStack stack}) {
    _calls.add("navigate");
    stacks.add(stack);
  }
}

void main() {
  test("a switch returns to the shell's home, then selects the computer", () async {
    final calls = <String>[];
    final selectedComputer = _MockSelectedComputerService();
    final routes = _RecordingRouteDispatcher(calls: calls);
    when(
      () => selectedComputer.select(bridgeId: "br_b", source: ComputerSwitchSource.menu),
    ).thenAnswer((_) async => calls.add("select"));

    await ComputerSwitchDispatcher(
      selectedComputerService: selectedComputer,
      routeDispatcher: routes,
    ).switchTo(bridgeId: "br_b", source: ComputerSwitchSource.menu);

    expect(calls, ["home", "select"]);
    expect(routes.stacks.single.paths, ["/shell-home"]);
  });
}
