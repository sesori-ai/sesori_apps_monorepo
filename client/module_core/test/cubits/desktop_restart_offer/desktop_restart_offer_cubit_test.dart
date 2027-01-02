import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockDesktopUpdateOfferRepository() extends Mock implements DesktopUpdateOfferRepository;

class _MockRestartImpactRepository() extends Mock implements RestartImpactRepository;

class _Locality({required final String? localId}) implements ActiveBridgeLocality {
  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == localId;

  @override
  String? get localBridgeId => localId;

  @override
  Stream<String?> get localBridgeIdStream => const Stream.empty();
}

const _update = DesktopUpdateVersion(version: "1.11.0", internalBuildNumber: null);
const _ready = DesktopUpdateOffer.ready(update: _update);
const _wait = RestartWait(
  impact: RestartImpact(
    commandCount: 1,
    commandNames: ["npm run dev"],
    subAgentCount: 0,
    subAgentsResumable: true,
    requestCount: 0,
    secretCount: 0,
    scheduledJobCount: 0,
    scheduledJobNames: [],
    unseenPluginIds: [],
    agentTurnRunning: false,
  ),
  sessionCount: 0,
  quietPluginIds: [],
  activityUnavailable: false,
);
const _whenIdle = DesktopUpdateOffer.restartWhenIdle(update: _update, waitingFor: _wait);

ServerConnectionConfig _config({required String bridgeId}) =>
    ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: bridgeId);

ConnectionStatus _connected({
  String bridgeId = "bridge",
  BridgeKind kind = BridgeKind.desktop,
  // A loss-aware bridge by default; a pre-2.0.4 version exercises the legacy row.
  String version = "2.0.4",
}) => ConnectionStatus.connected(
  config: _config(bridgeId: bridgeId),
  health: HealthResponse(healthy: true, version: version, filesystemAccessDegraded: false, bridgeKind: kind),
);

SessionActivityInfo _activity({required bool running}) =>
    SessionActivityInfo(isRunning: running, lastUserActivityAt: null, updatedAt: null, sending: null);

void main() {
  setUpAll(registerAllFallbackValues);

  late _MockDesktopUpdateOfferRepository repository;
  late _MockRestartImpactRepository impacts;
  late MockConnectionService connection;
  late MockSseEventTracker tracker;
  late MockProductAnalyticsService analytics;
  late StreamController<SseEvent> events;
  late BehaviorSubject<ConnectionStatus> statuses;
  late TestClock clock;
  late BridgeRestartTracker restartService;

  setUp(() {
    repository = _MockDesktopUpdateOfferRepository();
    impacts = _MockRestartImpactRepository();
    connection = MockConnectionService();
    tracker = MockSseEventTracker();
    analytics = stubbedProductAnalyticsService();
    events = StreamController<SseEvent>.broadcast();
    statuses = BehaviorSubject<ConnectionStatus>.seeded(_connected());
    when(() => connection.events).thenAnswer((_) => events.stream);
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    clock = TestClock();
    restartService = testBridgeRestartTracker(connection: connection, clock: clock);
    when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
    addTearDown(events.close);
    addTearDown(statuses.close);
    addTearDown(restartService.dispose);
    addTearDown(tracker.onDispose);
  });

  DesktopRestartOfferCubit create({String? localId}) {
    final cubit = DesktopRestartOfferCubit(
      connectionService: connection,
      repository: repository,
      restartImpactRepository: impacts,
      sseEventTracker: tracker,
      activeBridgeLocality: _Locality(localId: localId),
      productAnalyticsService: analytics,
      bridgeRestartTracker: restartService,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  List<ProductAnalyticsEvent> reportedEvents() => verify(
    () => analytics.logEvent(
      event: captureAny(named: "event"),
      occurredAtUtc: any(named: "occurredAtUtc"),
    ),
  ).captured.cast<ProductAnalyticsEvent>();

  void verifyNothingReported() => verifyNever(
    () => analytics.logEvent(
      event: any(named: "event"),
      occurredAtUtc: any(named: "occurredAtUtc"),
    ),
  );

  const readyState = DesktopRestartOfferState.ready(
    update: _update,
    runningSessionCount: 0,
    busy: false,
    notRestarted: false,
  );
  const notRestartedState = DesktopRestartOfferState.ready(
    update: _update,
    runningSessionCount: 0,
    busy: false,
    notRestarted: true,
  );
  const scheduledState = DesktopRestartOfferState.scheduled(
    update: _update,
    waitingFor: _wait,
    runningSessionCount: 0,
    busy: false,
    lossAware: true,
  );

  group("who gets the offer", () {
    test("the offer is busy while the bridge says what a restart stops", () async {
      final answer = Completer<RestartImpact?>();
      when(() => impacts.read(computer: any(named: "computer"))).thenAnswer((_) => answer.future);
      final cubit = create();
      await pumpEventQueue();
      Matcher busy(bool busy) => isA<DesktopRestartOfferReady>().having((offer) => offer.busy, "busy", busy);

      final asked = cubit.restartImpact(computer: cubit.computer);
      expect(cubit.state, busy(true));
      answer.complete(null);
      expect(await asked, isNull);
      expect(cubit.state, busy(false));
    });

    test("a remote Desktop bridge with a ready update offers it", () async {
      final cubit = create();
      await pumpEventQueue();

      expect(cubit.state, readyState);
    });

    test("a command-line bridge never asks", () async {
      statuses.add(_connected(kind: BridgeKind.cli));
      final cubit = create();
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
      verifyNever(() => repository.load());
    });

    test("this surface's own bridge never asks", () async {
      final cubit = create(localId: "bridge");
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
      verifyNever(() => repository.load());
    });

    test("a bridge without the routes hides it", () async {
      when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferUnsupported());
      final cubit = create();
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
    });

    test("an offer event from a command-line bridge is ignored", () async {
      statuses.add(_connected(kind: BridgeKind.cli));
      final cubit = create();
      await pumpEventQueue();

      events.add(SseEvent(data: const SesoriSseEvent.desktopUpdateChanged(offer: _ready)));
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
    });
  });

  group("following the offer", () {
    test("a pending restart loads as scheduled", () async {
      when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
      final cubit = create();
      await pumpEventQueue();

      expect(cubit.state, scheduledState);
    });

    test("offer events move it between ready, scheduled and hidden", () async {
      when(
        () => repository.load(),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
      final cubit = create();
      await pumpEventQueue();
      expect(cubit.state, const DesktopRestartOfferState.hidden());

      events.add(SseEvent(data: const SesoriSseEvent.desktopUpdateChanged(offer: _ready)));
      await pumpEventQueue();
      expect(cubit.state, readyState);

      events.add(SseEvent(data: const SesoriSseEvent.desktopUpdateChanged(offer: _whenIdle)));
      await pumpEventQueue();
      expect(cubit.state, scheduledState);

      events.add(SseEvent(data: const SesoriSseEvent.desktopUpdateChanged(offer: DesktopUpdateOffer.none())));
      await pumpEventQueue();
      expect(cubit.state, const DesktopRestartOfferState.hidden());
    });

    test("counts the running sessions live", () async {
      final cubit = create();
      await pumpEventQueue();

      tracker.emitSessionActivity({
        "project-1": {"a": _activity(running: true), "b": _activity(running: false)},
        "project-2": {"c": _activity(running: true)},
      });
      await pumpEventQueue();
      expect((cubit.state as DesktopRestartOfferReady).runningSessionCount, 2);

      tracker.emitSessionActivity({
        "project-1": {"a": _activity(running: false)},
      });
      await pumpEventQueue();
      expect((cubit.state as DesktopRestartOfferReady).runningSessionCount, 0);
    });

    test("stays put while the connection drops for the same computer", () async {
      final cubit = create();
      await pumpEventQueue();

      statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      expect(cubit.state, readyState);

      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      expect(cubit.state, readyState);
    });

    test("reloads when the connection comes back", () async {
      final cubit = create();
      await pumpEventQueue();
      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();

      when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
      statuses.add(_connected());
      await pumpEventQueue();

      expect(cubit.state, scheduledState);
      verify(() => repository.load()).called(2);
    });

    test("goes on a switch to another computer", () async {
      final cubit = create();
      await pumpEventQueue();

      statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "other")));
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
    });

    test("goes on a disconnect", () async {
      final cubit = create();
      await pumpEventQueue();

      statuses.add(const ConnectionStatus.disconnected());
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
    });

    test("a failed load keeps what is shown", () async {
      final cubit = create();
      await pumpEventQueue();
      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();

      when(
        () => repository.load(),
      ).thenAnswer((_) async => DesktopUpdateOfferFailure(error: ApiError.generic()));
      statuses.add(_connected());
      await pumpEventQueue();

      expect(cubit.state, readyState);
    });
  });

  group("restarting", () {
    const stopping = DesktopRestartOfferState.restarting(
      slow: false,
      update: _update,
      stage: DesktopRestartStage.stopping(runningSessionCount: 0, commandCount: 0),
    );
    const installing = DesktopRestartOfferState.restarting(
      slow: false,
      update: _update,
      stage: DesktopRestartStage.installing(),
    );
    const reconnecting = DesktopRestartOfferState.restarting(
      slow: false,
      update: _update,
      stage: DesktopRestartStage.reconnecting(),
    );

    test("now walks stopping, installing, reconnecting and updated, and reports the timing", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
      final cubit = create();
      await pumpEventQueue();

      final pending = cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(
        cubit.state,
        const DesktopRestartOfferState.ready(update: _update, runningSessionCount: 0, busy: true, notRestarted: false),
      );

      expect(await pending, DesktopRestartRequestOutcome.accepted);
      expect(cubit.state, stopping);
      expect(restartService.restart.value?.bridgeId, "bridge");
      expect(restartService.restart.value?.app, RestartingApp.sesoriDesktop);
      final reported = reportedEvents();
      expect(reported, [
        const ProductAnalyticsEvent.desktopRestartRequested(timing: AnalyticsDesktopRestartTiming.now),
      ]);
      expect(reported.single.parameters, {"timing": "now"});

      // The bridge still offers the update until Desktop has gone.
      events.add(SseEvent(data: const SesoriSseEvent.desktopUpdateChanged(offer: _ready)));
      await pumpEventQueue();
      expect(cubit.state, stopping);

      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      expect(cubit.state, installing);

      // The relay says the bridge is back; the app reconnects to it.
      statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      expect(cubit.state, reconnecting);

      // Connected, but the new version hasn't answered yet.
      final load = Completer<DesktopUpdateOfferResult>();
      when(() => repository.load()).thenAnswer((_) => load.future);
      statuses.add(_connected());
      await pumpEventQueue();
      expect(cubit.state, reconnecting);
      expect(restartService.restart.value, isNull, reason: "the computer is back, so the banner reads as usual");

      load.complete(const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
      await pumpEventQueue();
      expect(cubit.state, const DesktopRestartOfferState.updated(update: _update));
    });

    test("a failed read after the reconnect never pins the stage, and the next offer event wins", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
      final cubit = create();
      await pumpEventQueue();
      await cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();

      when(() => repository.load()).thenAnswer((_) async => DesktopUpdateOfferFailure(error: ApiError.generic()));
      statuses.add(_connected());
      await pumpEventQueue();
      // Not claimed as updated, and not left busy.
      expect(cubit.state, const DesktopRestartOfferState.hidden());

      const newer = DesktopUpdateVersion(version: "1.12.0", internalBuildNumber: null);
      events.add(
        SseEvent(
          data: const SesoriSseEvent.desktopUpdateChanged(offer: DesktopUpdateOffer.ready(update: newer)),
        ),
      );
      await pumpEventQueue();
      expect(
        cubit.state,
        const DesktopRestartOfferState.ready(update: newer, runningSessionCount: 0, busy: false, notRestarted: false),
      );
    });

    test("a read sent before the restart can't undo its stage", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
      final cubit = create();
      await pumpEventQueue();

      // A same-computer reconnect sends a read that answers late.
      final late = Completer<DesktopUpdateOfferResult>();
      when(() => repository.load()).thenAnswer((_) => late.future);
      statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "bridge")));
      statuses.add(_connected());
      await pumpEventQueue();

      await cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(cubit.state, stopping);

      late.complete(const DesktopUpdateOfferLoaded(offer: _ready));
      await pumpEventQueue();
      expect(cubit.state, stopping);
    });

    test("a restart that takes longer than usual says so until the computer is back", () {
      fakeAsync((async) {
        // In the fake zone, so the clock moves its timers.
        restartService = testBridgeRestartTracker(connection: connection, clock: clock);
        addTearDown(restartService.dispose);
        when(
          () => repository.requestRestart(
            timing: DesktopRestartTiming.now,
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
        final cubit = create();
        async.flushMicrotasks();
        cubit.restart(
          timing: DesktopRestartTiming.now,
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
        async.flushMicrotasks();
        statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
        async.flushMicrotasks();
        expect(cubit.state, installing);

        clock.elapse(async: async, duration: BridgeRestartTracker.slowAfter);
        expect(
          cubit.state,
          const DesktopRestartOfferState.restarting(
            update: _update,
            stage: DesktopRestartStage.installing(),
            slow: true,
          ),
        );

        // Back: the reload decides, and the row no longer says slow.
        final load = Completer<DesktopUpdateOfferResult>();
        when(() => repository.load()).thenAnswer((_) => load.future);
        statuses.add(_connected());
        async.flushMicrotasks();
        expect(cubit.state, reconnecting);
        load.complete(const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
        async.flushMicrotasks();
        expect(cubit.state, const DesktopRestartOfferState.updated(update: _update));
        async.elapse(DesktopRestartOfferCubit.updatedHold);
      });
    });

    test("a drop before the restart is accepted counts as the restart under way", () async {
      final answer = Completer<DesktopUpdateOfferResult>();
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => answer.future);
      final cubit = create();
      await pumpEventQueue();

      final pending = cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      answer.complete(const DesktopUpdateOfferLoaded(offer: _ready));
      await pending;

      expect(cubit.state, installing);
    });

    test("stopping counts the agents still running, live", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
      tracker.emitSessionActivity({
        "project-1": {"a": _activity(running: true), "b": _activity(running: true)},
      });
      final cubit = create();
      await pumpEventQueue();

      when(() => impacts.read(computer: any(named: "computer"))).thenAnswer(
        (_) async => const RestartImpact(
          commandCount: 3,
          commandNames: [],
          subAgentCount: 0,
          subAgentsResumable: true,
          requestCount: 0,
          secretCount: 0,
          scheduledJobCount: 0,
          scheduledJobNames: [],
          unseenPluginIds: [],
          agentTurnRunning: true,
        ),
      );
      await cubit.restartImpact(computer: cubit.computer);

      await cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      expect(
        cubit.state,
        const DesktopRestartOfferState.restarting(
          slow: false,
          update: _update,
          stage: DesktopRestartStage.stopping(runningSessionCount: 2, commandCount: 3),
        ),
      );

      tracker.emitSessionActivity({
        "project-1": {"a": _activity(running: true), "b": _activity(running: false)},
      });
      await pumpEventQueue();
      expect(
        cubit.state,
        const DesktopRestartOfferState.restarting(
          slow: false,
          update: _update,
          stage: DesktopRestartStage.stopping(runningSessionCount: 1, commandCount: 3),
        ),
      );
    });

    group("a restart Desktop never starts", () {
      DesktopRestartOfferCubit started(FakeAsync async) {
        when(
          () => repository.requestRestart(
            timing: DesktopRestartTiming.now,
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
        final cubit = create();
        async.flushMicrotasks();
        unawaited(
          cubit.restart(
            timing: DesktopRestartTiming.now,
            computer: const OnlyComputer(bridgeId: "bridge"),
          ),
        );
        async.flushMicrotasks();
        expect(cubit.state, stopping);
        return cubit;
      }

      test("gives up stopping after a while and offers the update again", () {
        fakeAsync((async) {
          final cubit = started(async);

          async.elapse(DesktopRestartOfferCubit.stoppingTimeout - const Duration(seconds: 1));
          expect(cubit.state, stopping);
          async.elapse(const Duration(seconds: 1));
          expect(cubit.state, notRestartedState);
          expect(restartService.restart.value, isNull);

          unawaited(
            cubit.restart(
              timing: DesktopRestartTiming.now,
              computer: const OnlyComputer(bridgeId: "bridge"),
            ),
          );
          async.flushMicrotasks();
          expect(cubit.state, stopping);
          async.elapse(DesktopRestartOfferCubit.stoppingTimeout);
          expect(cubit.state, notRestartedState);
          statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
          async.flushMicrotasks();
          expect(cubit.state, readyState);
        });
      });

      test("a Desktop replaced without going offline after a restart it never started leaves no trace", () {
        fakeAsync((async) {
          final cubit = started(async);
          async.elapse(DesktopRestartOfferCubit.stoppingTimeout);
          expect(cubit.state, notRestartedState);

          when(
            () => repository.load(),
          ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
          statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "bridge")));
          async.flushMicrotasks();
          statuses.add(_connected());
          async.flushMicrotasks();
          expect(cubit.state, const DesktopRestartOfferState.hidden());

          const newer = DesktopUpdateVersion(version: "1.12.0", internalBuildNumber: null);
          events.add(
            SseEvent(
              data: const SesoriSseEvent.desktopUpdateChanged(offer: DesktopUpdateOffer.ready(update: newer)),
            ),
          );
          async.flushMicrotasks();
          expect(
            cubit.state,
            const DesktopRestartOfferState.ready(
              update: newer,
              runningSessionCount: 0,
              busy: false,
              notRestarted: false,
            ),
          );
        });
      });

      test("a fresh offer while stopping brings the offer back at once", () {
        fakeAsync((async) {
          final cubit = started(async);
          const newer = DesktopUpdateVersion(version: "1.12.0", internalBuildNumber: null);

          // The bridge's echo of the update it restarts into changes nothing.
          events.add(SseEvent(data: const SesoriSseEvent.desktopUpdateChanged(offer: _ready)));
          async.flushMicrotasks();
          expect(cubit.state, stopping);

          events.add(
            SseEvent(
              data: const SesoriSseEvent.desktopUpdateChanged(offer: DesktopUpdateOffer.ready(update: newer)),
            ),
          );
          async.flushMicrotasks();
          expect(
            cubit.state,
            const DesktopRestartOfferState.ready(
              update: newer,
              runningSessionCount: 0,
              busy: false,
              notRestarted: false,
            ),
          );
          expect(restartService.restart.value, isNull);
        });
      });

      test("a disconnect before the timeout still walks the stages", () {
        fakeAsync((async) {
          // In the fake zone, so the clock moves its timers.
          restartService = testBridgeRestartTracker(connection: connection, clock: clock);
          addTearDown(restartService.dispose);
          final cubit = started(async);

          statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
          async.flushMicrotasks();
          expect(cubit.state, installing);
          clock.elapse(async: async, duration: DesktopRestartOfferCubit.stoppingTimeout * 2);
          // Still installing; by now it also says it takes longer than usual.
          expect(
            cubit.state,
            const DesktopRestartOfferState.restarting(
              update: _update,
              stage: DesktopRestartStage.installing(),
              slow: true,
            ),
          );
          expect(restartService.restart.value, isNotNull);
        });
      });
    });

    test("updated stays a moment, then the row goes", () {
      fakeAsync((async) {
        when(
          () => repository.requestRestart(
            timing: DesktopRestartTiming.now,
            computer: any(named: "computer"),
          ),
        ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
        final cubit = create();
        async.flushMicrotasks();
        unawaited(
          cubit.restart(
            timing: DesktopRestartTiming.now,
            computer: const OnlyComputer(bridgeId: "bridge"),
          ),
        );
        async.flushMicrotasks();
        statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
        async.flushMicrotasks();
        when(
          () => repository.load(),
        ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
        statuses.add(_connected());
        async.flushMicrotasks();
        expect(cubit.state, const DesktopRestartOfferState.updated(update: _update));

        async.elapse(DesktopRestartOfferCubit.updatedHold - const Duration(milliseconds: 1));
        expect(cubit.state, const DesktopRestartOfferState.updated(update: _update));
        async.elapse(const Duration(milliseconds: 1));
        expect(cubit.state, const DesktopRestartOfferState.hidden());
      });
    });

    test("a Desktop that comes back still offering the same update offers it again", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
      final cubit = create();
      await pumpEventQueue();
      await cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();

      statuses.add(_connected());
      await pumpEventQueue();

      expect(cubit.state, readyState);
      expect(restartService.restart.value, isNull);
    });

    test("a switch to another computer ends the restart", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
      final cubit = create();
      await pumpEventQueue();
      await cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );

      statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "other")));
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
      expect(restartService.restart.value, isNull);
    });

    test("when idle schedules it and reports the timing", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.whenIdle,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
      final cubit = create();
      await pumpEventQueue();

      expect(
        await cubit.restart(
          timing: DesktopRestartTiming.whenIdle,
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        DesktopRestartRequestOutcome.accepted,
      );

      expect(cubit.state, scheduledState);
      expect(reportedEvents().single.parameters, {"timing": "when_idle"});
    });

    // When the idle clock fires, the bridge announces the restart it sent,
    // then offers the update as ready again.
    SseEvent restartStarted() => SseEvent(data: const SesoriSseEvent.desktopUpdateRestartStarted(update: _update));
    SseEvent readyAgain() => SseEvent(data: const SesoriSseEvent.desktopUpdateChanged(offer: _ready));

    Future<DesktopRestartOfferCubit> scheduled() async {
      when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
      final cubit = create();
      await pumpEventQueue();
      expect(cubit.state, scheduledState);
      return cubit;
    }

    test("a scheduled restart whose ready comes before the drop walks the stages", () async {
      final cubit = await scheduled();

      events.add(restartStarted());
      events.add(readyAgain());
      await pumpEventQueue();
      expect(cubit.state, stopping);
      expect(restartService.restart.value?.bridgeId, "bridge");
      expect(restartService.restart.value?.app, RestartingApp.sesoriDesktop);

      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      expect(cubit.state, installing);

      statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      expect(cubit.state, reconnecting);

      when(
        () => repository.load(),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
      statuses.add(_connected());
      await pumpEventQueue();
      expect(cubit.state, const DesktopRestartOfferState.updated(update: _update));
    });

    test("a scheduled restart whose drop comes before the ready walks the stages", () async {
      final cubit = await scheduled();

      events.add(restartStarted());
      await pumpEventQueue();
      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      events.add(readyAgain());
      await pumpEventQueue();

      expect(cubit.state, installing);
      expect(restartService.restart.value?.bridgeId, "bridge");
    });

    test("a scheduled restart Desktop never starts offers the update as ready, not as scheduled", () {
      fakeAsync((async) {
        when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
        final cubit = create();
        async.flushMicrotasks();
        expect(cubit.state, scheduledState);

        events.add(restartStarted());
        events.add(readyAgain());
        async.flushMicrotasks();
        expect(cubit.state, stopping);

        async.elapse(DesktopRestartOfferCubit.stoppingTimeout);
        expect(cubit.state, notRestartedState);
      });
    });

    test("a drop before the scheduled restart fires is not taken for it", () async {
      final cubit = await scheduled();

      statuses.add(ConnectionStatus.bridgeOffline(config: _config(bridgeId: "bridge")));
      await pumpEventQueue();
      expect(cubit.state, scheduledState);
      expect(restartService.restart.value, isNull);

      // A fresh bridge offers nothing until Desktop reports its update.
      when(
        () => repository.load(),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
      statuses.add(_connected());
      await pumpEventQueue();
      expect(cubit.state, const DesktopRestartOfferState.hidden());
    });

    test("a loss-aware bridge (>= 2.0.4) schedules with the new controls", () async {
      when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
      statuses.add(_connected(version: "2.0.4"));
      final cubit = create();
      await pumpEventQueue();
      expect(cubit.state, isA<DesktopRestartOfferScheduled>().having((state) => state.lossAware, "lossAware", isTrue));
    });

    test("a legacy bridge (< 2.0.4) schedules with the legacy controls", () async {
      when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
      statuses.add(_connected(version: "2.0.2"));
      final cubit = create();
      await pumpEventQueue();
      expect(cubit.state, isA<DesktopRestartOfferScheduled>().having((state) => state.lossAware, "lossAware", isFalse));
    });

    for (final (version, bridge) in [("2.0.4", "loss-aware"), ("2.0.2", "older"), ("latest", "unreadable")]) {
      test("a restart when idle on a $bridge bridge is said to wait for what it really waits for", () async {
        statuses.add(_connected(version: version));
        final cubit = create();
        await pumpEventQueue();

        expect(cubit.whenIdleFor(impact: null), const WhenIdleRestart.notOffered());
        for (final unseen in [
          const <String>[],
          const ["cursor"],
        ]) {
          expect(
            cubit.whenIdleFor(impact: _wait.impact.copyWith(requestCount: 1, unseenPluginIds: unseen)),
            bridge == "loss-aware"
                ? WhenIdleRestart.untilNothingIsLost(quietPluginIds: unseen)
                : const WhenIdleRestart.afterQuietWindow(),
          );
        }
      });
    }

    test("cancelling a scheduled restart returns to ready without reporting", () async {
      when(() => repository.load()).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _whenIdle));
      when(() => repository.cancelPendingRestart(computer: any(named: "computer")))
          .thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: _ready));
      final cubit = create();
      await pumpEventQueue();

      final pending = cubit.cancelScheduled();
      expect(
        cubit.state,
        const DesktopRestartOfferState.scheduled(
          update: _update,
          waitingFor: _wait,
          runningSessionCount: 0,
          busy: true,
          lossAware: true,
        ),
      );

      expect(await pending, DesktopRestartRequestOutcome.accepted);
      expect(cubit.state, readyState);
      verifyNothingReported();
    });

    test("a Desktop the bridge can't reach fails and keeps the state", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer(
        (_) async => DesktopUpdateOfferFailure(error: ApiError.nonSuccessCode(errorCode: 503, rawErrorString: null)),
      );
      final cubit = create();
      await pumpEventQueue();

      expect(
        await cubit.restart(
          timing: DesktopRestartTiming.now,
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        DesktopRestartRequestOutcome.failed,
      );

      expect(cubit.state, readyState);
      verifyNothingReported();
    });

    test("an update that is no longer ready reloads the offer", () async {
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.whenIdle,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const DesktopUpdateNotReady());
      final cubit = create();
      await pumpEventQueue();

      when(
        () => repository.load(),
      ).thenAnswer((_) async => const DesktopUpdateOfferLoaded(offer: DesktopUpdateOffer.none()));
      expect(
        await cubit.restart(
          timing: DesktopRestartTiming.whenIdle,
          computer: const OnlyComputer(bridgeId: "bridge"),
        ),
        DesktopRestartRequestOutcome.updateGone,
      );
      await pumpEventQueue();

      expect(cubit.state, const DesktopRestartOfferState.hidden());
      verifyNothingReported();
    });

    test("an answer after a switch to another computer leaves the new computer alone", () async {
      final answer = Completer<DesktopUpdateOfferResult>();
      when(
        () => repository.requestRestart(
          timing: DesktopRestartTiming.now,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) => answer.future);
      final cubit = create();
      await pumpEventQueue();

      final pending = cubit.restart(
        timing: DesktopRestartTiming.now,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
      statuses.add(ConnectionStatus.reconnecting(config: _config(bridgeId: "other")));
      await pumpEventQueue();
      answer.complete(const DesktopUpdateOfferLoaded(offer: _ready));
      await pending;

      expect(cubit.state, const DesktopRestartOfferState.hidden());
    });
  });
}
