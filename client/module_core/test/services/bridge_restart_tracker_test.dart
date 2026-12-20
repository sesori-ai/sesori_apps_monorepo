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
  late BridgeRestartTracker tracker;

  void setUpTracker() {
    final connection = MockConnectionService();
    statuses = BehaviorSubject<ConnectionStatus>.seeded(_connected("studio"));
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    tracker = BridgeRestartTracker(connection);
  }

  test("holds a started restart through the drop, and ends once that computer connects again", () {
    fakeAsync((async) {
      setUpTracker();
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.sesoriDesktop);
      expect(
        tracker.restart.value,
        const BridgeRestart(bridgeId: "studio", app: RestartingApp.sesoriDesktop, slow: false),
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

  test("turns slow after a minute, and an end before that never does", () {
    fakeAsync((async) {
      setUpTracker();
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.bridge);
      statuses.add(_offline("studio"));

      async.elapse(BridgeRestartTracker.slowAfter - const Duration(seconds: 1));
      expect(tracker.restart.value?.slow, isFalse);
      async.elapse(const Duration(seconds: 1));
      expect(
        tracker.restart.value,
        const BridgeRestart(bridgeId: "studio", app: RestartingApp.bridge, slow: true),
      );

      statuses.add(_connected("studio"));
      async.flushMicrotasks();
      tracker.markStarted(bridgeId: "studio", app: RestartingApp.bridge);
      async.elapse(const Duration(seconds: 30));
      statuses.add(_offline("studio"));
      statuses.add(_connected("studio"));
      async.elapse(BridgeRestartTracker.slowAfter);
      expect(tracker.restart.value, isNull);
      tracker.dispose();
      statuses.close();
    });
  });

  test("a drop that arrives before the request's answer still ends on the next connect", () {
    fakeAsync((async) {
      setUpTracker();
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
      setUpTracker();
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
}
