import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class _MockHostUpdateRepository() extends Mock implements HostUpdateRepository;

ServerConnectionConfig _config(String bridgeId) =>
    ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: bridgeId);

// A resumed connection keeps the health from before the restart.
ConnectionStatus _connected(String bridgeId) => ConnectionStatus.connected(
  config: _config(bridgeId),
  health: const HealthResponse(healthy: true, version: "1.0.0", filesystemAccessDegraded: false),
);

ConnectionStatus _offline(String bridgeId) => ConnectionStatus.bridgeOffline(config: _config(bridgeId));

HostRestart _running(HostRestartStage stage) => HostRestart.running(bridgeId: "bridge", version: "2.0.1", stage: stage);

void main() {
  setUpAll(registerAllFallbackValues);

  late _MockHostUpdateRepository repository;
  late MockConnectionService connection;
  late BehaviorSubject<ConnectionStatus> statuses;

  setUp(() {
    repository = _MockHostUpdateRepository();
    connection = MockConnectionService();
    statuses = BehaviorSubject<ConnectionStatus>.seeded(_connected("bridge"));
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    when(() => repository.requestRestart(computer: any(named: "computer")))
        .thenAnswer((_) async => HostRestartResult.accepted);
    addTearDown(statuses.close);
  });

  // Made inside each test, so a fakeAsync test's zone runs its subscriptions.
  (HostRestartService, BridgeRestartTracker) create() {
    final tracker = testBridgeRestartTracker(connection: connection, clock: TestClock());
    final service = HostRestartService(
      connectionService: connection,
      repository: repository,
      bridgeRestartTracker: tracker,
    );
    addTearDown(service.dispose);
    addTearDown(tracker.dispose);
    return (service, tracker);
  }

  void runsVersion(String version) => when(
    () => repository.loadRunningVersion(),
  ).thenAnswer((_) async => HostRunningVersionLoaded(version: version));

  test("a bridge back on the target version reads as updated for a moment", () {
    fakeAsync((async) {
      final (service, tracker) = create();
      runsVersion("2.0.1");
      service.request(
        version: "2.0.1",
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      async.flushMicrotasks();
      expect(service.restart.value, _running(HostRestartStage.stopping));
      expect(tracker.restart.value?.app, RestartingApp.bridge);

      statuses.add(_offline("bridge"));
      async.flushMicrotasks();
      expect(service.restart.value, _running(HostRestartStage.starting));

      statuses.add(_connected("bridge"));
      async.flushMicrotasks();
      expect(service.restart.value, const HostRestart.updated(bridgeId: "bridge", version: "2.0.1"));

      async.elapse(HostRestartService.updatedHold);
      expect(service.restart.value, isNull);
    });
  });

  test("a bridge back on its old version ends the restart without claiming it", () async {
    final (service, _) = create();
    runsVersion("1.0.0");
    await service.request(
      version: "2.0.1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    statuses.add(_offline("bridge"));
    await pumpEventQueue();

    statuses.add(_connected("bridge"));
    await pumpEventQueue();

    expect(service.restart.value, isNull);
  });

  test("a read from a connection that dropped again never decides the restart", () async {
    final (service, _) = create();
    final first = Completer<HostRunningVersionResult>();
    when(() => repository.loadRunningVersion()).thenAnswer((_) => first.future);
    await service.request(
      version: "2.0.1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    statuses.add(_offline("bridge"));
    await pumpEventQueue();
    statuses.add(_connected("bridge"));
    await pumpEventQueue();

    statuses.add(_offline("bridge"));
    await pumpEventQueue();
    first.complete(
      HostRunningVersionFailure(error: ApiError.nonSuccessCode(errorCode: 503, rawErrorString: "fixture")),
    );
    await pumpEventQueue();
    expect(service.restart.value, _running(HostRestartStage.starting));

    runsVersion("2.0.1");
    statuses.add(_connected("bridge"));
    await pumpEventQueue();
    expect(service.restart.value, const HostRestart.updated(bridgeId: "bridge", version: "2.0.1"));
  });

  test("a failed version read ends the restart without claiming it", () async {
    final (service, _) = create();
    when(() => repository.loadRunningVersion()).thenAnswer(
      (_) async => HostRunningVersionFailure(error: ApiError.nonSuccessCode(errorCode: 500, rawErrorString: "fixture")),
    );
    await service.request(
      version: "2.0.1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    statuses.add(_offline("bridge"));
    await pumpEventQueue();

    statuses.add(_connected("bridge"));
    await pumpEventQueue();

    expect(service.restart.value, isNull);
  });

  test(
    "a restart the bridge never starts says so until the next try or the bridge goes offline, without the banner",
    () {
      fakeAsync((async) {
        final (service, tracker) = create();
        service.request(
          version: "2.0.1",
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        async.flushMicrotasks();

        async.elapse(HostRestartService.stoppingTimeout);

        const notRestarted = HostRestart.notRestarted(bridgeId: "bridge", version: "2.0.1");
        expect(service.restart.value, notRestarted);
        expect(tracker.restart.value, isNull);

        service.request(
          version: "2.0.1",
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        expect(service.restart.value, isNull);
        async.flushMicrotasks();
        expect(service.restart.value, isA<HostRestartRunning>());

        async.elapse(HostRestartService.stoppingTimeout);
        expect(service.restart.value, notRestarted);
        statuses.add(_offline("bridge"));
        async.flushMicrotasks();
        expect(service.restart.value, isNull);
      });
    },
  );

  test("a restart accepted after a switch to another computer starts nothing", () async {
    final (service, _) = create();
    final answer = Completer<HostRestartResult>();
    when(() => repository.requestRestart(computer: any(named: "computer"))).thenAnswer((_) => answer.future);
    final request = service.request(
      version: "2.0.1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    statuses.add(_connected("other"));
    await pumpEventQueue();
    answer.complete(HostRestartResult.accepted);

    expect(await request, HostRestartResult.accepted);
    expect(service.restart.value, isNull);
  });

  test("a switch to another computer ends a running restart", () async {
    final (service, _) = create();
    await service.request(
      version: "2.0.1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    statuses.add(_offline("other"));
    await pumpEventQueue();

    expect(service.restart.value, isNull);
  });

  group("a read whose connection was lost before it answered", () {
    for (final (name, late) in <(String, HostRunningVersionResult)>[
      ("a late match", const HostRunningVersionLoaded(version: "2.0.1")),
      (
        "a late failure",
        HostRunningVersionFailure(error: ApiError.nonSuccessCode(errorCode: 503, rawErrorString: "x")),
      ),
    ]) {
      test("$name decides nothing; the next connection's read does", () async {
        final (service, _) = create();
        final first = Completer<HostRunningVersionResult>();
        when(() => repository.loadRunningVersion()).thenAnswer((_) => first.future);
        await service.request(
          version: "2.0.1",
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        statuses.add(_offline("bridge"));
        await pumpEventQueue();
        statuses.add(_connected("bridge"));
        await pumpEventQueue();

        // A background drop: straight from connected to lost.
        statuses.add(ConnectionStatus.connectionLost(config: _config("bridge")));
        await pumpEventQueue();
        first.complete(late);
        await pumpEventQueue();
        expect(service.restart.value, _running(HostRestartStage.reconnecting));

        runsVersion("1.0.0");
        statuses.add(_connected("bridge"));
        await pumpEventQueue();
        expect(service.restart.value, isNull);
      });
    }
  });

  test("an acceptance that arrives after a disconnect changes nothing", () async {
    final (service, tracker) = create();
    final answer = Completer<HostRestartResult>();
    when(() => repository.requestRestart(computer: any(named: "computer"))).thenAnswer((_) => answer.future);
    final request = service.request(
      version: "2.0.1",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );

    statuses.add(const ConnectionStatus.disconnected());
    await pumpEventQueue();
    // The same computer connects again before the old request answers.
    statuses.add(_connected("bridge"));
    await pumpEventQueue();
    answer.complete(HostRestartResult.accepted);
    await request;

    expect(service.restart.value, isNull);
    expect(tracker.restart.value, isNull);
  });
}
