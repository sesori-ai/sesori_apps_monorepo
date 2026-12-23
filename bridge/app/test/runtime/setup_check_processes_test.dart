import "dart:async";
import "dart:io";

import "package:sesori_bridge/src/runtime/setup_check_processes.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late _Processes processes;
  late SetupCheckProcesses checks;

  Future<SpawnedProcess> spawn() => checks.spawn(
    executable: "harness",
    arguments: const ["--version"],
    environment: null,
    workingDirectory: null,
    runInShell: false,
    includeParentEnvironment: true,
    lifetime: const ProcessLifetime.mayOutliveBridge(),
  );

  setUp(() {
    processes = _Processes();
    checks = SetupCheckProcesses(processes: processes);
  });

  test("ends the checks that still run, and no finished one", () async {
    await spawn();
    await spawn();
    processes.spawned.first.exit.complete(0);
    await pumpEventQueue();

    await checks.end();

    expect(processes.forced, [2]);
  });

  test("starts no further check afterwards", () async {
    await checks.end();

    await expectLater(spawn(), throwsStateError);
    expect(processes.spawned, isEmpty);
  });

  test("ends a check that was just starting", () async {
    final starting = spawn();
    await checks.end();
    await starting;

    expect(processes.forced, [1]);
  });
}

class _Processes() implements HostProcessService {
  final List<_Process> spawned = [];
  final List<int> forced = [];

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) async {
    final process = _Process(pid: spawned.length + 1);
    spawned.add(process);
    return process;
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    forced.add(pid);
    return SignalResult(
      pid: pid,
      requestedSignal: ShutdownSignal.force,
      deliveredSignal: ProcessSignal.sigkill,
      wasRequested: true,
      attemptedAt: DateTime.utc(2026),
    );
  }

  @override
  Future<SignalResult> signalGraceful({required int pid}) => throw UnsupportedError("unused");

  @override
  Future<ProcessIdentity?> inspect({required int pid}) => throw UnsupportedError("unused");
}

class _Process({@override required final int pid}) implements SpawnedProcess {
  final Completer<int> exit = Completer();

  @override
  Future<int> get exitCode => exit.future;

  @override
  ProcessIdentity get identity => throw UnsupportedError("unused");

  @override
  IOSink get stdin => throw UnsupportedError("unused");

  @override
  Stream<List<int>> get stdout => const Stream.empty();

  @override
  Stream<List<int>> get stderr => const Stream.empty();
}
