import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockHostUpdateRepository() extends Mock implements HostUpdateRepository;

class _MockRestartImpactRepository() extends Mock implements RestartImpactRepository;

class _Locality({required final String? localId}) implements ActiveBridgeLocality {
  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == localId;

  @override
  String? get localBridgeId => localId;

  @override
  Stream<String?> get localBridgeIdStream => const Stream.empty();
}

class _RecordingSink() implements LogSink {
  final List<LogRecord> records = [];

  @override
  void write({required LogRecord record}) => records.add(record);

  @override
  Future<void> flush() async {}
}

ConnectionStatus _connected({String bridgeId = "bridge"}) => ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: bridgeId),
  health: const HealthResponse(
    healthy: true,
    version: "1.0.0",
    filesystemAccessDegraded: false,
    bridgeKind: BridgeKind.cli,
  ),
);

ConnectionStatus _reconnecting({String bridgeId = "bridge"}) => ConnectionStatus.reconnecting(
  config: ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: bridgeId),
);

HostUpdateState _shown(HostUpdateStatus status, {bool requesting = false, bool notRestarted = false}) =>
    HostUpdateState.shown(status: status, requesting: requesting, notRestarted: notRestarted);

void main() {
  setUpAll(registerAllFallbackValues);

  late _MockHostUpdateRepository repository;
  late _MockRestartImpactRepository impacts;
  late MockConnectionService connection;
  late StreamController<SseEvent> events;
  late BehaviorSubject<ConnectionStatus> statuses;
  late TestClock clock;
  late BridgeRestartTracker restartService;
  late HostRestartService hostRestart;

  setUp(() {
    repository = _MockHostUpdateRepository();
    impacts = _MockRestartImpactRepository();
    connection = MockConnectionService();
    events = StreamController<SseEvent>.broadcast();
    statuses = BehaviorSubject<ConnectionStatus>.seeded(_connected());
    when(() => connection.events).thenAnswer((_) => events.stream);
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    clock = TestClock();
    restartService = testBridgeRestartTracker(connection: connection, clock: clock);
    // The bridge runs the version its health reports on connect.
    when(() => repository.loadRunningVersion())
        .thenAnswer((_) async => const HostRunningVersionLoaded(version: "1.0.0"));
    when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoaded(status: HostUpdateStatus.idle()));
    when(() => repository.startCheck(computer: any(named: "computer")))
        .thenAnswer((_) async => const HostUpdateCheckStarted());
    addTearDown(events.close);
    addTearDown(statuses.close);
    addTearDown(restartService.dispose);
  });

  HostUpdateCubit create({String? localId}) {
    // Made here, so a fakeAsync test's zone runs its subscriptions too.
    hostRestart = HostRestartService(
      connectionService: connection,
      repository: repository,
      bridgeRestartTracker: restartService,
    );
    addTearDown(hostRestart.dispose);
    final cubit = HostUpdateCubit(
      connectionService: connection,
      repository: repository,
      restartImpactRepository: impacts,
      activeBridgeLocality: _Locality(localId: localId),
      bridgeRestartTracker: restartService,
      hostRestartService: hostRestart,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  void push(HostUpdateStatus status) => events.add(SseEvent(data: SesoriSseEvent.hostUpdateChanged(status: status)));

  test("a remote bridge's status shows once loaded", () async {
    final cubit = create();
    await pumpEventQueue();

    expect(cubit.state, _shown(const HostUpdateStatus.idle()));
  });

  test("this surface's own bridge is never followed", () async {
    final cubit = create(localId: "bridge");
    await pumpEventQueue();
    push(const HostUpdateStatus.checking());
    await pumpEventQueue();

    expect(cubit.state, const HostUpdateState.hidden());
    verifyNever(() => repository.load());
  });

  test("a 404 means the bridge is too old", () async {
    when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoadUnsupported());
    final cubit = create();
    await pumpEventQueue();

    expect(cubit.state, const HostUpdateState.bridgeTooOld());
  });

  test("status events are followed", () async {
    final cubit = create();
    await pumpEventQueue();
    push(const HostUpdateStatus.checking());
    await pumpEventQueue();
    expect(cubit.state, _shown(const HostUpdateStatus.checking()));

    push(const HostUpdateStatus.installed(version: "2.0.0"));
    await pumpEventQueue();
    expect(cubit.state, _shown(const HostUpdateStatus.installed(version: "2.0.0")));
  });

  test("the status stays while the connection drops for the same computer", () async {
    final cubit = create();
    await pumpEventQueue();
    push(const HostUpdateStatus.upToDate());
    await pumpEventQueue();

    statuses.add(_reconnecting());
    await pumpEventQueue();

    expect(cubit.state, _shown(const HostUpdateStatus.upToDate()));
  });

  test("a switch to another computer resets and loads that one", () async {
    final cubit = create();
    await pumpEventQueue();
    push(const HostUpdateStatus.upToDate());
    await pumpEventQueue();
    when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoadUnsupported());

    statuses.add(_connected(bridgeId: "other"));
    await pumpEventQueue();

    expect(cubit.state, const HostUpdateState.bridgeTooOld());
  });

  test("a disconnect hides the row", () async {
    final cubit = create();
    await pumpEventQueue();

    statuses.add(const ConnectionStatus.disconnected());
    await pumpEventQueue();

    expect(cubit.state, const HostUpdateState.hidden());
  });

  test("a check is requesting until the POST answers, and never moves the status", () async {
    final answer = Completer<HostUpdateCheckResult>();
    when(() => repository.startCheck(computer: any(named: "computer"))).thenAnswer((_) => answer.future);
    final cubit = create();
    await pumpEventQueue();

    final outcome = cubit.check();
    expect(cubit.state, _shown(const HostUpdateStatus.idle(), requesting: true));

    answer.complete(const HostUpdateCheckStarted());
    expect(await outcome, HostUpdateCheckOutcome.started);
    expect(cubit.state, _shown(const HostUpdateStatus.idle()));
  });

  test("status events that arrive before the POST answers win", () async {
    final answer = Completer<HostUpdateCheckResult>();
    when(() => repository.startCheck(computer: any(named: "computer"))).thenAnswer((_) => answer.future);
    final cubit = create();
    await pumpEventQueue();

    final outcome = cubit.check();
    push(const HostUpdateStatus.checking());
    push(const HostUpdateStatus.upToDate());
    await pumpEventQueue();
    answer.complete(const HostUpdateCheckStarted());
    await outcome;

    expect(cubit.state, _shown(const HostUpdateStatus.upToDate()));
  });

  test("a failed POST reports failure and keeps the status", () async {
    when(() => repository.startCheck(computer: any(named: "computer"))).thenAnswer(
      (_) async => HostUpdateCheckFailure(error: ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null)),
    );
    final cubit = create();
    await pumpEventQueue();
    push(const HostUpdateStatus.upToDate());
    await pumpEventQueue();

    expect(await cubit.check(), HostUpdateCheckOutcome.failed);
    expect(cubit.state, _shown(const HostUpdateStatus.upToDate()));
  });

  HostUpdateLoadResult unavailable() =>
      HostUpdateLoadFailure(error: ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null));

  test("a failed first read shows a retryable failure, and a retry on the same connection recovers", () async {
    when(() => repository.load()).thenAnswer((_) async => unavailable());
    final cubit = create();
    await pumpEventQueue();
    expect(cubit.state, const HostUpdateState.loadFailed());

    when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoaded(status: HostUpdateStatus.upToDate()));
    await cubit.reload();

    expect(cubit.state, _shown(const HostUpdateStatus.upToDate()));
  });

  test("a failed read after a reconnect never shows a stale too-old bridge", () async {
    when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoadUnsupported());
    final cubit = create();
    await pumpEventQueue();
    expect(cubit.state, const HostUpdateState.bridgeTooOld());

    when(() => repository.load()).thenAnswer((_) async => unavailable());
    statuses.add(_reconnecting());
    statuses.add(_connected());
    await pumpEventQueue();

    expect(cubit.state, const HostUpdateState.loadFailed());
  });

  test("a failed read after a reconnect drops a stale checking status", () async {
    final cubit = create();
    await pumpEventQueue();
    push(const HostUpdateStatus.checking());
    await pumpEventQueue();
    // The completion event is missed while the connection is down.
    when(() => repository.load()).thenAnswer((_) async => unavailable());
    statuses.add(_reconnecting());
    statuses.add(_connected());
    await pumpEventQueue();

    expect(cubit.state, const HostUpdateState.loadFailed());
  });

  test("a read that started before the latest status event never overwrites it", () async {
    final cubit = create();
    await pumpEventQueue();
    final stale = Completer<HostUpdateLoadResult>();
    when(() => repository.load()).thenAnswer((_) => stale.future);
    statuses.add(_reconnecting());
    statuses.add(_connected());
    await pumpEventQueue();

    push(const HostUpdateStatus.installed(version: "2.0.0"));
    await pumpEventQueue();
    stale.complete(const HostUpdateLoaded(status: HostUpdateStatus.checking()));
    await pumpEventQueue();

    expect(cubit.state, _shown(const HostUpdateStatus.installed(version: "2.0.0")));
  });

  group("unknown values", () {
    late _RecordingSink sink;

    setUp(() {
      sink = _RecordingSink();
      setLogSink(sink: sink);
      addTearDown(() => setLogSink(sink: const StdoutLogSink()));
    });

    List<LogRecord> errors() => sink.records.where((record) => record.level == LogLevel.error).toList();

    test("are shown and reported once per kind per session", () async {
      final cubit = create();
      await pumpEventQueue();

      push(const HostUpdateStatus.unknown());
      push(const HostUpdateStatus.unknown());
      push(const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.unknown));
      push(const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.unknown));
      await pumpEventQueue();
      expect(cubit.state, _shown(const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.unknown)));

      // A switch to another computer is still the same app session.
      when(
        () => repository.load(),
      ).thenAnswer((_) async => const HostUpdateLoaded(status: HostUpdateStatus.unknown()));
      statuses.add(_connected(bridgeId: "other"));
      await pumpEventQueue();

      expect(cubit.state, _shown(const HostUpdateStatus.unknown()));
      expect(errors(), hasLength(2));
    });

    test("known blockers are never reported", () async {
      create();
      await pumpEventQueue();

      push(const HostUpdateStatus.cannotUpdate(reason: HostUpdateBlocker.developmentBuild));
      await pumpEventQueue();

      expect(errors(), isEmpty);
    });
  });

  group("restart", () {
    const installed = HostUpdateStatus.installed(version: "2.0.1", restartable: true);

    test("an accepted restart is under way until the bridge is back", () async {
      when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoaded(status: installed));
      when(() => repository.requestRestart(computer: any(named: "computer")))
          .thenAnswer((_) async => HostRestartResult.accepted);
      final cubit = create();
      await pumpEventQueue();

      expect(await cubit.restart(computer: const OnlyComputer(bridgeId: "bridge")), HostRestartResult.accepted);
      expect(
        restartService.restart.value,
        BridgeRestart(
          bridgeId: "bridge",
          app: RestartingApp.bridge,
          startedAt: clock.now,
          step: BridgeRestartStep.restarting,
        ),
      );

      statuses.add(
        const ConnectionStatus.bridgeOffline(
          config: ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: "bridge"),
        ),
      );
      await pumpEventQueue();
      expect(restartService.restart.value, isNotNull);

      statuses.add(_connected());
      await pumpEventQueue();
      expect(restartService.restart.value, isNull);
    });

    test("a refused restart starts nothing", () async {
      when(() => repository.requestRestart(computer: any(named: "computer")))
          .thenAnswer((_) async => HostRestartResult.unavailable);
      final cubit = create();
      await pumpEventQueue();

      await cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));

      expect(restartService.restart.value, isNull);
    });

    group("stages", () {
      const offline = ConnectionStatus.bridgeOffline(
        config: ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: "bridge"),
      );
      HostUpdateState restarting(HostRestartStage stage, {bool slow = false}) =>
          HostUpdateState.restarting(version: "2.0.1", stage: stage, slow: slow);

      setUp(() {
        when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoaded(status: installed));
        when(() => repository.requestRestart(computer: any(named: "computer")))
            .thenAnswer((_) async => HostRestartResult.accepted);
      });

      test("a restart walks each stage and says when the bridge came back updated", () {
        fakeAsync((async) {
          final cubit = create();
          async.flushMicrotasks();
          cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));
          async.flushMicrotasks();
          expect(cubit.state, restarting(HostRestartStage.stopping));

          statuses.add(offline);
          async.flushMicrotasks();
          expect(cubit.state, restarting(HostRestartStage.starting));

          statuses.add(_reconnecting());
          async.flushMicrotasks();
          expect(cubit.state, restarting(HostRestartStage.reconnecting));

          // Back on the update: only the fresh health read confirms it.
          when(() => repository.load())
              .thenAnswer((_) async => const HostUpdateLoaded(status: HostUpdateStatus.idle()));
          final running = Completer<HostRunningVersionResult>();
          when(() => repository.loadRunningVersion()).thenAnswer((_) => running.future);
          statuses.add(_connected());
          async.flushMicrotasks();
          expect(cubit.state, restarting(HostRestartStage.reconnecting));

          running.complete(const HostRunningVersionLoaded(version: "2.0.1"));
          async.flushMicrotasks();
          expect(cubit.state, const HostUpdateState.updated(version: "2.0.1"));

          async.elapse(HostRestartService.updatedHold - const Duration(milliseconds: 1));
          expect(cubit.state, const HostUpdateState.updated(version: "2.0.1"));
          async.elapse(const Duration(milliseconds: 1));
          expect(cubit.state, _shown(const HostUpdateStatus.idle()));
        });
      });

      test("a bridge that comes back on its old version never says it updated", () async {
        final cubit = create();
        await pumpEventQueue();
        await cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));
        statuses.add(offline);
        await pumpEventQueue();

        // The old binary starts again: health says 1.0.0, and its status is
        // idle because the bridge cleared the install attempt.
        when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoaded(status: HostUpdateStatus.idle()));
        statuses.add(_connected());
        await pumpEventQueue();

        expect(cubit.state, _shown(const HostUpdateStatus.idle()));
      });

      test("a bridge that comes back still offering the update shows it again", () async {
        final cubit = create();
        await pumpEventQueue();
        await cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));
        statuses.add(offline);
        await pumpEventQueue();

        statuses.add(_connected());
        await pumpEventQueue();

        expect(cubit.state, _shown(installed));
      });

      test("a restart that takes longer than usual says so until the bridge is back", () {
        fakeAsync((async) {
          // In the fake zone, so the clock moves its timers.
          restartService = testBridgeRestartTracker(connection: connection, clock: clock);
          addTearDown(restartService.dispose);
          final cubit = create();
          async.flushMicrotasks();
          cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));
          async.flushMicrotasks();
          statuses.add(offline);
          async.flushMicrotasks();

          clock.elapse(async: async, duration: BridgeRestartTracker.slowAfter);
          expect(cubit.state, restarting(HostRestartStage.starting, slow: true));

          when(() => repository.load())
              .thenAnswer((_) async => const HostUpdateLoaded(status: HostUpdateStatus.idle()));
          when(() => repository.loadRunningVersion())
              .thenAnswer((_) async => const HostRunningVersionLoaded(version: "2.0.1"));
          statuses.add(_connected());
          async.flushMicrotasks();
          expect(cubit.state, const HostUpdateState.updated(version: "2.0.1"));
          async.elapse(HostRestartService.updatedHold);
        });
      });

      test("a restart the bridge never starts offers the update again", () {
        fakeAsync((async) {
          final cubit = create();
          async.flushMicrotasks();
          cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));
          async.flushMicrotasks();

          async.elapse(HostRestartService.stoppingTimeout - const Duration(seconds: 1));
          expect(cubit.state, restarting(HostRestartStage.stopping));
          async.elapse(const Duration(seconds: 1));

          expect(cubit.state, _shown(installed, notRestarted: true));
          expect(restartService.restart.value, isNull);
        });
      });

      test("a bridge replaced without going offline after a restart it never started leaves no trace", () {
        fakeAsync((async) {
          final cubit = create();
          async.flushMicrotasks();
          cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));
          async.flushMicrotasks();
          async.elapse(HostRestartService.stoppingTimeout);
          expect(cubit.state, _shown(installed, notRestarted: true));

          // A plain reconnect that still offers the update changes nothing.
          statuses.add(_reconnecting());
          async.flushMicrotasks();
          statuses.add(_connected());
          async.flushMicrotasks();
          expect(cubit.state, _shown(installed, notRestarted: true));

          when(() => repository.load())
              .thenAnswer((_) async => const HostUpdateLoaded(status: HostUpdateStatus.upToDate()));
          statuses.add(_reconnecting());
          async.flushMicrotasks();
          statuses.add(_connected());
          async.flushMicrotasks();
          expect(cubit.state, _shown(const HostUpdateStatus.upToDate()));

          const next = HostUpdateStatus.installed(version: "2.0.2", restartable: true);
          when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoaded(status: next));
          unawaited(cubit.reload());
          async.flushMicrotasks();
          expect(cubit.state, _shown(next));
        });
      });

      test("a refused restart shows no stage", () async {
        when(() => repository.requestRestart(computer: any(named: "computer")))
            .thenAnswer((_) async => HostRestartResult.failed);
        final cubit = create();
        await pumpEventQueue();

        await cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));

        expect(cubit.state, _shown(installed));
      });
    });

    test("a switch to another computer ends it", () async {
      when(() => repository.load()).thenAnswer((_) async => const HostUpdateLoaded(status: installed));
      when(() => repository.requestRestart(computer: any(named: "computer")))
          .thenAnswer((_) async => HostRestartResult.accepted);
      final cubit = create();
      await pumpEventQueue();
      await cubit.restart(computer: const OnlyComputer(bridgeId: "bridge"));

      statuses.add(_reconnecting(bridgeId: "other"));
      await pumpEventQueue();

      expect(restartService.restart.value, isNull);
    });
  });
}
