import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class _MockAuthSession() extends Mock implements AuthSession;

class _RecordingRouteDispatcher({required final List<String> _calls}) implements RouteDispatcher {
  @override
  String get homePath => "/shell-home";

  @override
  void dismissPopups() => _calls.add("dismiss");

  @override
  void returnToSignIn() => throw UnimplementedError();

  @override
  void returnHome() => _calls.add("home");

  @override
  void replaceStack({required RouteStack stack}) => _calls.addAll(stack.paths);
}

ServerConnectionConfig _configFor({required String? bridgeId}) =>
    ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "test-token", bridgeId: bridgeId);

/// The real list, selection, dispatcher and alert together: only the server,
/// the connection and the navigator are stand-ins.
void main() {
  final a = testBridgeSummary(id: "a", name: "Studio Mac");
  final b = testBridgeSummary(id: "b", name: "Laptop");
  late BehaviorSubject<ConnectionStatus> status;
  late List<Completer<ApiResponse<List<BridgeSummary>>>> requests;
  late RegisteredBridgesService registeredBridges;
  late List<String> moves;
  late List<ComputerAlert?> alerts;

  void answer({required int request, required List<BridgeSummary> bridges}) =>
      requests[request].complete(ApiResponse.success(bridges));

  void parkOfflineOn({required String bridgeId}) {
    final config = _configFor(bridgeId: bridgeId);
    status
      ..add(ConnectionStatus.reconnecting(config: config))
      ..add(ConnectionStatus.bridgeOffline(config: config));
  }

  setUpAll(registerAllFallbackValues);

  setUp(() {
    status = BehaviorSubject.seeded(const ConnectionStatus.disconnected());
    addTearDown(status.close);
    requests = [];
    moves = [];
    alerts = [];
    final connection = MockConnectionService();
    when(() => connection.status).thenAnswer((_) => status.stream);
    when(() => connection.currentStatus).thenAnswer((_) => status.value);
    when(() => connection.retarget(bridgeId: any(named: "bridgeId"))).thenAnswer((call) async {
      final bridgeId = call.namedArguments[#bridgeId] as String?;
      moves.add("to $bridgeId");
      status.add(ConnectionStatus.reconnecting(config: _configFor(bridgeId: bridgeId)));
    });
    final repository = MockBridgeRepository();
    when(repository.getRegisteredBridges).thenAnswer((_) {
      final request = Completer<ApiResponse<List<BridgeSummary>>>();
      requests.add(request);
      return request.future;
    });
    final store = MockRegisteredBridgesStore();
    when(store.hasRegisteredBridges).thenAnswer((_) async => true);
    when(store.markRegistered).thenAnswer((_) async {});
    when(store.clear).thenAnswer((_) async {});
    final auth = _MockAuthSession();
    when(() => auth.authStateStream).thenAnswer((_) => BehaviorSubject.seeded(const AuthState.initial()).stream);
    final analytics = stubbedProductAnalyticsService();
    registeredBridges = RegisteredBridgesService(
      bridgeRepository: repository,
      productAnalyticsService: analytics,
      registeredBridgesStore: store,
      connectionService: connection,
      authSession: auth,
    );
    addTearDown(registeredBridges.dispose);
    final selectedComputer = SelectedComputerService(
      connectionService: connection,
      activeBridgeLocality: const FakeActiveBridgeLocality(),
      registeredBridgesService: registeredBridges,
      productAnalyticsService: analytics,
    );
    addTearDown(selectedComputer.dispose);
    final dispatcher = GoneComputerDispatcher(
      registeredBridgesService: registeredBridges,
      selectedComputerService: selectedComputer,
      routeDispatcher: _RecordingRouteDispatcher(calls: moves),
    )..start();
    addTearDown(dispatcher.dispose);
    final alertCubit = ComputerAlertCubit(
      registeredBridgesService: registeredBridges,
      activeBridgeLocality: const FakeActiveBridgeLocality(),
      selectedComputerService: selectedComputer,
      bridgeSettingsService: stubbedBridgeSettingsService(),
    );
    addTearDown(alertCubit.close);
    alertCubit.stream.listen(alerts.add);
  });

  List<String?> removalsAnnounced() => [
    for (final alert in alerts)
      if (alert case RemovedComputerAlert(:final name)) name,
  ];

  for (final (name, before) in [
    ("on another computer", ConnectionStatus.reconnecting(config: _configFor(bridgeId: "a"))),
    ("before any computer was known", const ConnectionStatus.disconnected()),
  ]) {
    group("a list requested $name", () {
      setUp(() async {
        status.add(before);
        unawaited(registeredBridges.getRegisteredBridges());
        parkOfflineOn(bridgeId: "b");
        await pumpEventQueue();
        expect(requests, hasLength(1));

        answer(request: 0, bridges: [a]);
        await pumpEventQueue();
      });

      test("does not remove the one selected since, and the next one keeps it", () async {
        expect(moves, isEmpty);
        expect(requests, hasLength(2), reason: "a fresh request follows");

        answer(request: 1, bridges: [a, b]);
        await pumpEventQueue();

        expect(moves, isEmpty);
        expect(removalsAnnounced(), isEmpty);
      });

      test("leaves a real removal to the next one, which tells it once", () async {
        answer(request: 1, bridges: [a]);
        await pumpEventQueue();

        expect(moves, ["home", "to a"]);
        expect(removalsAnnounced(), hasLength(1));
      });
    });
  }

  test("a list requested on the selected computer tells its removal once", () async {
    parkOfflineOn(bridgeId: "b");
    await pumpEventQueue();
    answer(request: 0, bridges: [a, b]);
    await pumpEventQueue();
    expect(moves, isEmpty);

    parkOfflineOn(bridgeId: "b");
    await pumpEventQueue();
    answer(request: 1, bridges: [a]);
    await pumpEventQueue();

    expect(moves, ["home", "to a"]);
    expect(removalsAnnounced(), ["Laptop"]);
  });
}
