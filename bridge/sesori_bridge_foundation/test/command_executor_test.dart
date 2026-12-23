import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

const _ready = CommandResult(exitCode: 0, stdout: "1.0.0", stderr: "");

/// Answers each run with the next of [_outcomes], thrown unless it is a result.
class _ScriptedExecutor({required final List<Object> _outcomes}) implements CommandExecutor {
  final List<Duration?> timeouts = [];

  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async {
    timeouts.add(timeout);
    final outcome = _outcomes.removeAt(0);
    if (outcome is CommandResult) return outcome;
    throw outcome;
  }
}

Future<CommandResult> _check(_ScriptedExecutor executor, {Duration timeout = const Duration(seconds: 10)}) =>
    executor.runHarnessCheck(
      executable: "harness",
      arguments: const ["--version"],
      workingDirectory: null,
      environment: null,
      timeout: timeout,
    );

void main() {
  group("runHarnessCheck", () {
    test("runs a check that answers once", () async {
      final executor = _ScriptedExecutor(outcomes: [_ready]);

      expect(await _check(executor), _ready);
      expect(executor.timeouts, const [Duration(seconds: 10)]);
    });

    test("gives a slow harness a longer second try", () async {
      final executor = _ScriptedExecutor(outcomes: [TimeoutException("slow"), _ready]);

      expect(await _check(executor), _ready);
      expect(executor.timeouts, const [Duration(seconds: 10), Duration(seconds: 20)]);
    });

    test("reports a harness that never answers after the second try", () async {
      final executor = _ScriptedExecutor(outcomes: [TimeoutException("slow"), TimeoutException("hung")]);

      await expectLater(_check(executor), throwsA(isA<TimeoutException>()));
      expect(executor.timeouts, hasLength(2));
    });

    test("does not repeat a check that fails, or one with a long limit", () async {
      final failing = _ScriptedExecutor(outcomes: [StateError("broken")]);
      await expectLater(_check(failing), throwsStateError);
      expect(failing.timeouts, hasLength(1));

      final long = _ScriptedExecutor(outcomes: [TimeoutException("hung")]);
      await expectLater(_check(long, timeout: const Duration(seconds: 30)), throwsA(isA<TimeoutException>()));
      expect(long.timeouts, hasLength(1));
    });
  });
}
