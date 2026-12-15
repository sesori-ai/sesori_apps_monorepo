import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/listeners/session_continuation_timer_listener.dart";
import "package:sesori_bridge/src/repositories/bridge_settings.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/services/session_continuation_service.dart";
import "package:test/test.dart";

void main() {
  test("a failed immediate tick rearms the regular interval", () {
    fakeAsync((time) {
      final service = _Service()..failNext = true;
      final listener = SessionContinuationTimerListener(
        service: service,
        settingsChanges: StreamController<BridgeSettingsChange>().stream,
      );
      listener.start();
      time.flushMicrotasks();
      expect(service.calls, 1);
      time.elapse(const Duration(seconds: 29));
      expect(service.calls, 1);
      time.elapse(const Duration(seconds: 1));
      expect(service.calls, 2);
      unawaited(listener.dispose());
      time.flushMicrotasks();
      time.elapse(const Duration(minutes: 1));
      expect(service.calls, 2);
    });
  });

  test("ticks cannot overlap and disposing an in-flight tick prevents rearming", () {
    fakeAsync((time) {
      final pending = Completer<void>();
      final service = _Service()..pending = pending.future;
      final listener = SessionContinuationTimerListener(
        service: service,
        settingsChanges: StreamController<BridgeSettingsChange>().stream,
      );
      listener.start();
      time.flushMicrotasks();
      time.elapse(const Duration(minutes: 3));
      expect(service.calls, 1);
      var disposed = false;
      unawaited(
        listener.dispose().then((_) {
          disposed = true;
        }),
      );
      time.flushMicrotasks();
      expect(disposed, isFalse);
      pending.complete();
      time.flushMicrotasks();
      expect(disposed, isTrue);
      time.elapse(const Duration(minutes: 3));
      expect(service.calls, 1);
      expect(time.pendingTimers, isEmpty);
    });
  });

  test("only a change of the computer's switch republishes", () {
    fakeAsync((time) {
      final service = _Service();
      final changes = StreamController<BridgeSettingsChange>();
      final listener = SessionContinuationTimerListener(service: service, settingsChanges: changes.stream);
      listener.start();
      const on = BridgeSettings();
      final off = on.copyWith(checkIns: on.checkIns.copyWith(autoContinueAfterQuota: false));
      changes.add(
        BridgeSettingsChange(
          previous: on,
          current: on.copyWith(yolo: !on.yolo),
        ),
      );
      time.flushMicrotasks();
      expect(service.republishes, 0);
      changes.add(BridgeSettingsChange(previous: on, current: off));
      time.flushMicrotasks();
      expect(service.republishes, 1);
      unawaited(listener.dispose());
      time.flushMicrotasks();
    });
  });
}

class _Service() implements SessionContinuationService {
  int calls = 0;
  int republishes = 0;
  @override
  Future<void> publishComputerSwitchChange() async => republishes++;
  bool failNext = false;
  Future<void>? pending;
  @override
  Future<void> runDue() async {
    calls++;
    if (failNext) {
      failNext = false;
      throw StateError("fixture tick failed");
    }
    await pending;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
