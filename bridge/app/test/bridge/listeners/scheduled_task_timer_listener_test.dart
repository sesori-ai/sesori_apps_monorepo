import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/listeners/scheduled_task_timer_listener.dart";
import "package:sesori_bridge/src/services/duty_script_service.dart";
import "package:sesori_bridge/src/services/duty_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_run_service.dart";
import "package:test/test.dart";

void main() {
  test("each pass fires due tasks, then due duties, then starts due scripts, and the next follows 30 s later", () {
    fakeAsync((async) {
      final passes = <String>[];
      final listener = ScheduledTaskTimerListener(
        service: _FakeTaskRuns(passes: passes, fails: false),
        duties: _FakeDuties(passes: passes, fails: false),
        scripts: _FakeScripts(passes: passes, fails: false),
      )..start();
      async.flushMicrotasks();
      expect(passes, ["tasks", "duties", "scripts"]);

      async.elapse(const Duration(seconds: 29));
      expect(passes, hasLength(3));
      async.elapse(const Duration(seconds: 1));
      expect(passes, ["tasks", "duties", "scripts", "tasks", "duties", "scripts"]);
      listener.dispose();
      async.flushMicrotasks();
    });
  });

  test("a failing pass leaves the later ones in the pass, and the next pass still comes", () {
    fakeAsync((async) {
      final passes = <String>[];
      final listener = ScheduledTaskTimerListener(
        service: _FakeTaskRuns(passes: passes, fails: true),
        duties: _FakeDuties(passes: passes, fails: true),
        scripts: _FakeScripts(passes: passes, fails: true),
      )..start();
      async.flushMicrotasks();
      expect(passes, ["tasks", "duties", "scripts"]);

      async.elapse(const Duration(seconds: 30));
      expect(passes, ["tasks", "duties", "scripts", "tasks", "duties", "scripts"]);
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

class _FakeScripts({required final List<String> passes, required final bool fails}) implements DutyScriptService {
  @override
  Future<void> runDue() async {
    passes.add("scripts");
    if (fails) throw StateError("script pass failed");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
