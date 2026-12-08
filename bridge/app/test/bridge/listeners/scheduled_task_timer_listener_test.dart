import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/listeners/scheduled_task_timer_listener.dart";
import "package:sesori_bridge/src/services/duty_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_run_service.dart";
import "package:test/test.dart";

void main() {
  test("each pass fires due tasks, then due duties, and the next pass follows 30 seconds later", () {
    fakeAsync((async) {
      final passes = <String>[];
      final listener = ScheduledTaskTimerListener(
        service: _FakeTaskRuns(passes: passes, fails: false),
        duties: _FakeDuties(passes: passes, fails: false),
      )..start();
      async.flushMicrotasks();
      expect(passes, ["tasks", "duties"]);

      async.elapse(const Duration(seconds: 29));
      expect(passes, hasLength(2));
      async.elapse(const Duration(seconds: 1));
      expect(passes, ["tasks", "duties", "tasks", "duties"]);
      listener.dispose();
      async.flushMicrotasks();
    });
  });

  test("a failing task pass still fires duties, and a failing duty pass still schedules the next pass", () {
    fakeAsync((async) {
      final passes = <String>[];
      final listener = ScheduledTaskTimerListener(
        service: _FakeTaskRuns(passes: passes, fails: true),
        duties: _FakeDuties(passes: passes, fails: true),
      )..start();
      async.flushMicrotasks();
      expect(passes, ["tasks", "duties"]);

      async.elapse(const Duration(seconds: 30));
      expect(passes, ["tasks", "duties", "tasks", "duties"]);
      listener.dispose();
      async.flushMicrotasks();
    });
  });
}

class _FakeTaskRuns({required final List<String> passes, required final bool fails})
    implements ScheduledTaskRunService {
  @override
  Future<void> runDue() async {
    passes.add("tasks");
    if (fails) throw StateError("task pass failed");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDuties({required final List<String> passes, required final bool fails}) implements DutyService {
  @override
  Future<void> runDue() async {
    passes.add("duties");
    if (fails) throw StateError("duty pass failed");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
