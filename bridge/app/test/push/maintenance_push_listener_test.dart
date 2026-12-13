import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/push/maintenance_push_listener.dart";
import "package:sesori_bridge/src/push/push_session_state_tracker.dart";
import "package:test/test.dart";

void main() {
  group("MaintenancePushListener", () {
    test("construction is passive until start", () {
      fakeAsync((async) {
        final harness = _newHarness(maintenanceInterval: const Duration(minutes: 2));
        addTearDown(harness.listener.dispose);

        async.elapse(const Duration(minutes: 3));
        expect(harness.tracker.passCount, 0);

        harness.listener.start();

        async.elapse(const Duration(minutes: 1, seconds: 59));
        expect(harness.tracker.passCount, 0);

        async.elapse(const Duration(seconds: 1));
        expect(harness.tracker.passCount, 1);
      });
    });

    test("start is idempotent", () {
      fakeAsync((async) {
        final harness = _newHarness(maintenanceInterval: const Duration(minutes: 1));
        addTearDown(harness.listener.dispose);

        harness.listener.start();
        harness.listener.start();

        async.elapse(const Duration(minutes: 2));

        expect(harness.tracker.passCount, 2);
      });
    });

    test("runNow runs one maintenance pass", () {
      final harness = _newHarness();
      addTearDown(harness.listener.dispose);

      harness.listener.runNow();

      expect(harness.tracker.passCount, 1);
    });

    test("dispose cancels the periodic timer", () {
      fakeAsync((async) {
        final harness = _newHarness(maintenanceInterval: const Duration(minutes: 1));

        harness.listener.start();
        async.elapse(const Duration(minutes: 1));
        expect(harness.tracker.passCount, 1);

        harness.listener.dispose();
        async.elapse(const Duration(minutes: 5));

        expect(harness.tracker.passCount, 1);
      });
    });
  });
}

class _CountingTracker({required super.now}) extends PushSessionStateTracker {
  int passCount = 0;

  @override
  List<String> findPrunableRoots() {
    passCount += 1;
    return super.findPrunableRoots();
  }
}

({MaintenancePushListener listener, _CountingTracker tracker}) _newHarness({
  Duration maintenanceInterval = const Duration(minutes: 10),
}) {
  final tracker = _CountingTracker(now: DateTime.now);
  final listener = MaintenancePushListener(tracker: tracker, maintenanceInterval: maintenanceInterval);
  return (listener: listener, tracker: tracker);
}
