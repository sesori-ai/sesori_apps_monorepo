import "dart:async";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/runtime/setup_check_processes.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late _Processes processes;
  late SetupCheckProcesses checks;

  Future<SpawnedProcess> spawn() => _spawnFrom(checks);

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

  test("ends only the check that takes too long, and lets it start nothing more", () {
    fakeAsync((async) {
      Object? error;
      Object? lateError;
      Future<int> checkTwice(HostProcessService own) async {
        Future<int> probe() async => await (await _spawnFrom(own)).exitCode;
        // The first probe gives up by itself, like a harness's own timeout.
        await probe().timeout(const Duration(seconds: 20), onTimeout: () => 1);
        await probe().timeout(const Duration(seconds: 20), onTimeout: () => 1);
        try {
          return await probe();
        } on Object catch (e) {
          lateError = e;
          rethrow;
        }
      }

      unawaited(
        checks
            .run(limit: const Duration(seconds: 25), check: checkTwice)
            .then<void>((_) {}, onError: (Object e) => error = e),
      );
      unawaited(spawn());
      async.elapse(const Duration(seconds: 24));
      expect(error, isNull);
      expect(processes.spawned, hasLength(3));

      async.elapse(const Duration(seconds: 2));
      expect(error, isA<TimeoutException>());
      // The other harness's process, the second one started, goes on.
      expect(processes.forced, [1, 3]);

      async.elapse(const Duration(seconds: 30));
      expect(lateError, isStateError);
      expect(processes.spawned, hasLength(3));
    });
  });
}

Future<SpawnedProcess> _spawnFrom(HostProcessService processes) => processes.spawn(
  executable: "harness",
  arguments: const ["--version"],
  environment: null,
  workingDirectory: null,
  runInShell: false,
  includeParentEnvironment: true,
  lifetime: const ProcessLifetime.mayOutliveBridge(),
);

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
