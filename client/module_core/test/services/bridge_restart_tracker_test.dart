import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

ServerConnectionConfig _config(String bridgeId) =>
    ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: bridgeId);

ConnectionStatus _connected(String bridgeId) => ConnectionStatus.connected(
  config: _config(bridgeId),
  health: const HealthResponse(healthy: true, version: "2.0.1", filesystemAccessDegraded: false),
);

ConnectionStatus _offline(String bridgeId) => ConnectionStatus.bridgeOffline(config: _config(bridgeId));

void main() {
  late BehaviorSubject<ConnectionStatus> statuses;
  late InMemoryStringPersister persister;
  late TestClock clock;
  late BridgeRestartTracker tracker;

  setUp(() {
    persister = InMemoryStringPersister();
    clock = TestClock();
  });

  /// A tracker of a newly started app whose first status is [initial].
  void setUpTracker({required ConnectionStatus initial}) {
    final connection = MockConnectionService();
    statuses = BehaviorSubject<ConnectionStatus>.seeded(initial);
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    tracker = BridgeRestartTracker(
      connection,
      store: BridgeRestartStore(persister: persister),
      clock: clock,
    );
  }

  /// The app the system ended in the background, opened again.
  void reopen({required FakeAsync async, required ConnectionStatus initial}) {
    tracker.dispose();
    statuses.close();
    async.flushMicrotasks();
    setUpTracker(initial: initial);
    async.flushMicrotasks();
  }

  test("holds a started restart through the drop, and ends once that computer connects again", () {
    fakeAsync((async) {
      setUpTracker(initial: _connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
      expect(
        tracker.restart.value,
        BridgeRestart(
          bridgeId: "studio",
          app: RestartingApp.sesoriDesktop,
          startedAt: clock.now,
          step: BridgeRestartStep.restarting,
        ),
      );

      statuses.add(_connected("studio"));
      async.flushMicrotasks();
      expect(tracker.restart.value, isNotNull, reason: "still connected before the drop");

      statuses.add(_offline("studio"));
      async.flushMicrotasks();
      expect(tracker.restart.value, isNotNull);

      statuses.add(_connected("studio"));
      async.flushMicrotasks();
      expect(tracker.restart.value, isNull);
      tracker.dispose();
      statuses.close();
    });
  });

  test("turns slow after a minute and not back after five, and an end before that never does", () {
    fakeAsync((async) {
      setUpTracker(initial: _connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.bridge);
      statuses.add(_offline("studio"));

      clock.elapse(async: async, duration: BridgeRestartTracker.slowAfter - const Duration(seconds: 1));
      expect(tracker.restart.value?.step, BridgeRestartStep.restarting);
      clock.elapse(async: async, duration: const Duration(seconds: 1));
      expect(tracker.restart.value?.step, BridgeRestartStep.slow);
      clock.elapse(async: async, duration: const Duration(minutes: 4) - const Duration(seconds: 1));
      expect(tracker.restart.value?.step, BridgeRestartStep.slow);
      clock.elapse(async: async, duration: const Duration(seconds: 1));
      expect(tracker.restart.value?.step, BridgeRestartStep.notBack);

      statuses.add(_connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.bridge);
      clock.elapse(async: async, duration: const Duration(seconds: 30));
      statuses.add(_offline("studio"));
      statuses.add(_connected("studio"));
      clock.elapse(async: async, duration: BridgeRestartTracker.slowAfter);
      expect(tracker.restart.value, isNull);
      tracker.dispose();
      statuses.close();
    });
  });

  test("a drop that arrives before the request's answer still ends on the next connect", () {
    fakeAsync((async) {
      setUpTracker(initial: _connected("studio"));
      statuses.add(_offline("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
      expect(tracker.restart.value, isNotNull);

      statuses.add(_connected("studio"));
      async.flushMicrotasks();
      expect(tracker.restart.value, isNull);
      tracker.dispose();
      statuses.close();
    });
  });

  test("ends on a switch to another computer or a disconnect", () {
    fakeAsync((async) {
      setUpTracker(initial: _connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
      statuses.add(_offline("laptop"));
      async.flushMicrotasks();
      expect(tracker.restart.value, isNull);

      tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
      statuses.add(const ConnectionStatus.disconnected());
      async.flushMicrotasks();
      expect(tracker.restart.value, isNull);
      tracker.dispose();
      statuses.close();
    });
  });

  test("coming back from the background reads the step off the clock, not the timers", () {
    fakeAsync((async) {
      setUpTracker(initial: _connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
      statuses.add(_offline("studio"));
      async.flushMicrotasks();

      clock.now = clock.now.add(const Duration(minutes: 30));
      expect(tracker.restart.value?.step, BridgeRestartStep.restarting);
      statuses.add(ConnectionStatus.reconnecting(config: _config("studio")));
      async.flushMicrotasks();
      expect(tracker.restart.value?.step, BridgeRestartStep.notBack);
      tracker.dispose();
      statuses.close();
    });
  });

  test("a reopened app still waits for the restart, at the step it is on by then", () {
    fakeAsync((async) {
      setUpTracker(initial: _connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.bridge);
      final startedAt = clock.now;
      statuses.add(_offline("studio"));
      async.flushMicrotasks();

      clock.now = clock.now.add(const Duration(minutes: 2));
      reopen(async: async, initial: const ConnectionStatus.disconnected());
      expect(
        tracker.restart.value,
        isA<BridgeRestart>()
            .having((restart) => restart.bridgeId, "bridgeId", "studio")
            .having((restart) => restart.app, "app", RestartingApp.bridge)
            .having((restart) => restart.startedAt.isAtSameMomentAs(startedAt), "same start", isTrue)
            .having((restart) => restart.step, "step", BridgeRestartStep.slow),
      );
      clock.elapse(async: async, duration: const Duration(minutes: 3));
      expect(tracker.restart.value?.step, BridgeRestartStep.notBack);

      statuses.add(_connected("studio"));
      async.flushMicrotasks();
      expect(tracker.restart.value, isNull);

      reopen(async: async, initial: const ConnectionStatus.disconnected());
      expect(tracker.restart.value, isNull, reason: "it came back, so nothing is kept");
      tracker.dispose();
      statuses.close();
    });
  });

  test("a reopened app that is already connected, or on another computer, forgets the restart", () {
    for (final initial in [_connected("studio"), _offline("laptop")]) {
      fakeAsync((async) {
        setUpTracker(initial: _connected("studio"));
        async.flushMicrotasks();
        tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
        reopen(async: async, initial: initial);
        expect(tracker.restart.value, isNull);
        expect(persister.strings, isEmpty);
        tracker.dispose();
        statuses.close();
      });
    }
  });

  test("signing out after reopening forgets the restart", () {
    fakeAsync((async) {
      setUpTracker(initial: _connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
      reopen(async: async, initial: const ConnectionStatus.disconnected());
      statuses.add(_offline("studio"));
      statuses.add(const ConnectionStatus.disconnected());
      async.flushMicrotasks();
      expect(tracker.restart.value, isNull);
      expect(persister.strings, isEmpty);
      tracker.dispose();
      statuses.close();
    });
  });

  test("a stored restart that can't be read is ignored", () {
    for (final stored in [
      "not json",
      "{}",
      '{"bridgeId":"studio","app":"later","startedAt":"2026-12-31T12:00:00.000Z"}',
    ]) {
      fakeAsync((async) {
        persister.strings[StringPreferenceKey.bridgeRestart.storageKey] = stored;
        setUpTracker(initial: _offline("studio"));
        async.flushMicrotasks();
        expect(tracker.restart.value, isNull);
        tracker.dispose();
        statuses.close();
      });
    }
  });
}
