import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/listeners/scheduled_task_timer_listener.dart";
import "package:sesori_bridge/src/services/agent_worktree_cleanup_service.dart";
import "package:sesori_bridge/src/services/duty_script_service.dart";
import "package:sesori_bridge/src/services/duty_service.dart";
import "package:sesori_bridge/src/services/scheduled_task_run_service.dart";
import "package:test/test.dart";

void main() {
  test("each pass fires due tasks, then due duties, then starts due scripts and the worktree cleanup, and the next follows 30 s later", () {
    fakeAsync((async) {
      final passes = <String>[];
      final listener = ScheduledTaskTimerListener(
        service: _FakeTaskRuns(passes: passes, fails: false),
        duties: _FakeDuties(passes: passes, fails: false),
        scripts: _FakeScripts(passes: passes, fails: false),
        worktrees: _FakeWorktreeCleanup(passes: passes),
      )..start();
      async.flushMicrotasks();
      expect(passes, ["tasks", "duties", "scripts", "worktrees"]);

      async.elapse(const Duration(seconds: 29));
      expect(passes, hasLength(4));
      async.elapse(const Duration(seconds: 1));
      expect(passes, ["tasks", "duties", "scripts", "worktrees", "tasks", "duties", "scripts", "worktrees"]);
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
        worktrees: _FakeWorktreeCleanup(passes: passes),
      )..start();
      async.flushMicrotasks();
      expect(passes, ["tasks", "duties", "scripts", "worktrees"]);

      async.elapse(const Duration(seconds: 30));
      expect(passes, ["tasks", "duties", "scripts", "worktrees", "tasks", "duties", "scripts", "worktrees"]);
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

class _FakeWorktreeCleanup({required final List<String> passes}) implements AgentWorktreeCleanupService {
  @override
  Future<void> runDue() async => passes.add("worktrees");

  @override
  Future<void> dispose() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
