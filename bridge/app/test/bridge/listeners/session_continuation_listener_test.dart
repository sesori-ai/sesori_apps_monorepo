import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/listeners/session_continuation_listener.dart";
import "package:sesori_bridge/src/services/session_continuation_service.dart";
import "package:test/test.dart";

void main() {
  test("a failed trigger does not stop the next one", () {
    fakeAsync((time) {
      final service = _Service()..failNext = true;
      final listener = SessionContinuationListener(service: service)..start();
      service.triggers.add(SessionContinuationTrigger.dueCheck);
      time.flushMicrotasks();
      service.triggers.add(SessionContinuationTrigger.computerSwitchChanged);
      time.flushMicrotasks();
      expect(service.handled, [SessionContinuationTrigger.dueCheck, SessionContinuationTrigger.computerSwitchChanged]);
      unawaited(listener.dispose());
      time.flushMicrotasks();
    });
  });

  test("triggers run one at a time and dispose waits for the one in flight", () {
    fakeAsync((time) {
      final pending = Completer<void>();
      final service = _Service()..pending = pending.future;
      final listener = SessionContinuationListener(service: service)..start();
      service.triggers
        ..add(SessionContinuationTrigger.dueCheck)
        ..add(SessionContinuationTrigger.computerSwitchChanged);
      time.flushMicrotasks();
      expect(service.handled, [SessionContinuationTrigger.dueCheck]);
      var disposed = false;
      unawaited(listener.dispose().then((_) => disposed = true));
      time.flushMicrotasks();
      expect(disposed, isFalse);
      pending.complete();
      time.flushMicrotasks();
      expect(disposed, isTrue);
      expect(service.handled, [SessionContinuationTrigger.dueCheck]);
    });
  });
}

class _Service() implements SessionContinuationService {
  final triggers = StreamController<SessionContinuationTrigger>();
  final handled = <SessionContinuationTrigger>[];
  bool failNext = false;
  Future<void>? pending;

  @override
  Stream<SessionContinuationTrigger> watchTriggers() => triggers.stream;

  @override
  Future<void> handle({required SessionContinuationTrigger trigger}) async {
    handled.add(trigger);
    if (failNext) {
      failNext = false;
      throw StateError("fixture trigger failed");
    }
    await pending;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
