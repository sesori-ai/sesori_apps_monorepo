import "dart:async";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  group("BridgeProcessRepository", () {
    late _ProcessHandleFixture fixture;
    late _FakeBridgeProcessApi processApi;
    late _FakeControlChannelServer controlServer;
    late BridgeProcessRepository repository;

    setUp(() {
      fixture = _ProcessHandleFixture(pid: 123);
      processApi = _FakeBridgeProcessApi(handle: fixture.handle);
      controlServer = _FakeControlChannelServer();
      repository = BridgeProcessRepository.forTesting(
        processApi: processApi,
        controlChannelServer: controlServer,
        gracefulShutdownTimeout: const Duration(milliseconds: 20),
        gracefulTreeStopTimeout: const Duration(milliseconds: 20),
        forcedExitTimeout: const Duration(milliseconds: 20),
      );
    });

    tearDown(() async {
      if (!fixture.exitCode.isCompleted) {
        fixture.exitCode.complete(0);
      }
      await pumpEventQueue();
      await repository.dispose();
      await fixture.dispose();
    });

    test("resolves the launch environment through the process API", () async {
      processApi.environment = const <String, String>{"PATH": "/user/bin"};

      expect(await repository.resolveEnvironment(), const <String, String>{"PATH": "/user/bin"});
      expect(processApi.resolveEnvironmentCalls, 1);
    });

    for (final (exitCode, result) in const [
      (90, OtherBridgesExitCode.none),
      (91, OtherBridgesExitCode.running),
      (92, OtherBridgesExitCode.survived),
      (0, null),
      // An older bridge doesn't know the command.
      (1, null),
      (88, null),
    ]) {
      test("reads exit code $exitCode of the check for other bridges as $result", () async {
        fixture.exitCode.complete(exitCode);
        expect(await repository.checkOtherBridges(executable: "/tmp/bridge", end: false), result);
        expect(processApi.spawnedArguments, ["other-bridges"]);
        expect(repository.isRunning, isFalse, reason: "it is no bridge");
      });
    }

    test("passes on that other bridges are to be ended", () async {
      fixture.exitCode.complete(90);
      await repository.checkOtherBridges(executable: "/tmp/bridge", end: true);
      expect(processApi.spawnedArguments, ["other-bridges", "--end"]);
    });

    test("gives up on a check for other bridges that hangs", () {
      fakeAsync((async) {
        OtherBridgesExitCode? result = OtherBridgesExitCode.none;
        unawaited(
          repository.checkOtherBridges(executable: "/tmp/bridge", end: true).then((value) => result = value),
        );
        async.elapse(BridgeProcessRepository.otherBridgesTimeout);
        expect(result, isNull);
        expect(processApi.gracefulSignalPids, [123]);
      });
    });

    test("spawn hands off raw stdio and emits an unexpected exit", () async {
      final Future<BridgeProcessExit> exit = repository.exits.first;

      final BridgeProcessStreams streams = await _spawn(repository);

      expect(streams.pid, 123);
      expect(streams.stdin, same(fixture.stdin));
      expect(streams.stdout, same(fixture.stdout));
      expect(streams.stderr, same(fixture.stderr));
      expect(repository.isRunning, isTrue);
      await expectLater(_spawn(repository), throwsA(isA<BridgeProcessAlreadyRunningException>()));

      fixture.exitCode.complete(7);
      expect(await exit, const BridgeProcessExit(pid: 123, exitCode: 7, expected: false));
      expect(repository.isRunning, isFalse);
    });

    test("expected stop marks before sending shutdown and emits expected exit", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      controlServer.onSend = () {
        fixture.exitCode.complete(0);
      };

      await repository.stopExpected();

      expect(controlServer.sentFrames, hasLength(1));
      final ControlMessage message = ControlMessage.fromJson(jsonDecodeMap(controlServer.sentFrames.single));
      expect(message, const ControlMessage.shutdown());
      expect(await exit, const BridgeProcessExit(pid: 123, exitCode: 0, expected: true));
      expect(processApi.gracefulSignalPids, isEmpty);
      expect(processApi.killedTreePids, isEmpty);
    });

    test("waits for an external shutdown command without sending another frame", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;

      final Future<void> stopping = repository.stopExpectedAfterCommand();

      expect(controlServer.sentFrames, isEmpty);
      fixture.exitCode.complete(0);
      await stopping;

      expect(await exit, const BridgeProcessExit(pid: 123, exitCode: 0, expected: true));
      expect(processApi.gracefulSignalPids, isEmpty);
      expect(processApi.killedTreePids, isEmpty);
    });

    test("an external command delivery failure can upgrade the same wait to shutdown", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      controlServer.onSend = () {
        fixture.exitCode.complete(0);
      };

      final Future<void> stopping = repository.stopExpectedAfterCommand();
      repository.requestExpectedShutdown();
      await stopping;

      final ControlMessage message = ControlMessage.fromJson(jsonDecodeMap(controlServer.sentFrames.single));
      expect(message, const ControlMessage.shutdown());
      expect(processApi.gracefulSignalPids, isEmpty);
      expect(processApi.killedTreePids, isEmpty);
      expect((await exit).expected, isTrue);
    });

    test("external shutdown command is force-killed after the graceful deadline", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      processApi.onKill = () {
        fixture.exitCode.complete(-9);
      };

      await repository.stopExpectedAfterCommand();

      expect(controlServer.sentFrames, isEmpty);
      expect(processApi.gracefulSignalPids, isEmpty);
      expect(processApi.killedTreePids, [123]);
      expect(await exit, const BridgeProcessExit(pid: 123, exitCode: -9, expected: true));
    });

    test("channel loss falls back to POSIX graceful signal", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      controlServer.sendError = const ControlHelperNotConnectedException();
      processApi.onGracefulSignal = () {
        fixture.exitCode.complete(0);
      };

      await repository.stopExpected();

      expect(processApi.gracefulSignalPids, [123]);
      expect(processApi.killedTreePids, isEmpty);
      expect((await exit).expected, isTrue);
    });

    test("no graceful path force-kills the whole tree immediately", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      controlServer.sendError = const ControlHelperNotConnectedException();
      processApi.gracefulSignalResult = false;
      processApi.onKill = () {
        fixture.exitCode.complete(-9);
      };

      await repository.stopExpected();

      expect(processApi.gracefulSignalPids, [123]);
      expect(processApi.killedTreePids, [123]);
      expect(await exit, const BridgeProcessExit(pid: 123, exitCode: -9, expected: true));
    });

    test("a failed stop can be retried while the same child remains active", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      controlServer.sendError = const ControlHelperNotConnectedException();
      processApi.gracefulSignalResult = false;
      processApi.killError = StateError("taskkill failed");

      await expectLater(repository.stopExpected(), throwsA(isA<StateError>()));
      expect(repository.isRunning, isTrue);

      processApi.killError = null;
      processApi.onKill = () {
        fixture.exitCode.complete(-9);
      };
      await repository.stopExpected();

      expect(processApi.killedTreePids, [123, 123]);
      expect((await exit).expected, isTrue);
    });

    test("a stalled process-tree kill is bounded and remains retryable", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      controlServer.sendError = const ControlHelperNotConnectedException();
      processApi.gracefulSignalResult = false;
      processApi.killFuture = Completer<void>().future;

      await expectLater(repository.stopExpected(), throwsA(isA<TimeoutException>()));
      expect(repository.isRunning, isTrue);

      processApi.killFuture = null;
      processApi.onKill = () {
        fixture.exitCode.complete(-9);
      };
      await repository.stopExpected();

      expect(processApi.killedTreePids, [123, 123]);
      expect((await exit).expected, isTrue);
    });

    test("a helper that exceeds the graceful deadline is tree-killed without losing the marker", () async {
      await _spawn(repository);
      final Future<BridgeProcessExit> exit = repository.exits.first;
      processApi.onKill = () {
        fixture.exitCode.complete(-9);
      };

      final Future<void> first = repository.stopExpected();
      final Future<void> second = repository.stopExpected();
      expect(second, same(first));
      await first;

      expect(controlServer.sentFrames, hasLength(1));
      expect(processApi.killedTreePids, [123]);
      expect((await exit).expected, isTrue);
    });

    test("a hung helper's tree is asked to end before it is killed", () async {
      await _spawn(repository);
      processApi.onKill = () {
        expect(processApi.gracefulTreeSignalPids, [123]);
        fixture.exitCode.complete(-9);
      };

      await repository.stopExpected();

      expect(processApi.killedTreePids, [123]);
    });

    test("a tree that ends cleanly is not killed", () async {
      await _spawn(repository);
      processApi.processGroupRunning = false;
      fixture.exitCode.future.ignore();
      Timer(const Duration(milliseconds: 60), () => fixture.exitCode.complete(0));

      await repository.stopExpected();

      expect(processApi.gracefulTreeSignalPids, [123]);
      expect(processApi.killedTreePids, isEmpty);
    });

    test("production grace strictly exceeds the bridge teardown maximum", () {
      const Duration bridgeMaximum = Duration(seconds: 46);

      expect(BridgeProcessRepository.defaultGracefulShutdownTimeout, greaterThan(bridgeMaximum));
    });
  });
}

Future<BridgeProcessStreams> _spawn(BridgeProcessRepository repository) => repository.spawn(
  executable: "/tmp/bridge",
  arguments: const ["--control-url", "ws://127.0.0.1:1"],
  workingDirectory: null,
  environment: null,
);

class _ProcessHandleFixture({required int pid}) {
  final _MockIOSink stdin = _MockIOSink();
  final StreamController<List<int>> stdoutController = StreamController<List<int>>.broadcast();
  final StreamController<List<int>> stderrController = StreamController<List<int>>.broadcast();
  final Completer<int> exitCode = Completer<int>();
  late final Stream<List<int>> stdout = stdoutController.stream;
  late final Stream<List<int>> stderr = stderrController.stream;
  late final BridgeProcessApiHandle handle;

  this {
    when(stdin.close).thenAnswer((_) async {});
    handle = BridgeProcessApiHandle(
      pid: pid,
      stdin: stdin,
      stdout: stdout,
      stderr: stderr,
      exitCode: exitCode.future,
    );
  }

  Future<void> dispose() async {
    await stdoutController.close();
    await stderrController.close();
  }
}

class _MockIOSink() extends Mock implements IOSink;

class _FakeBridgeProcessApi({required final BridgeProcessApiHandle handle}) implements BridgeProcessApi {
  final List<int> gracefulSignalPids = <int>[];
  Map<String, String> environment = const <String, String>{};
  int resolveEnvironmentCalls = 0;
  List<String>? spawnedArguments;
  final List<int> killedTreePids = <int>[];
  bool gracefulSignalResult = true;
  void Function()? onGracefulSignal;
  void Function()? onKill;
  final List<int> gracefulTreeSignalPids = <int>[];
  bool gracefulTreeSignalResult = true;
  bool processGroupRunning = true;
  Object? killError;
  Future<void>? killFuture;

  @override
  Future<Map<String, String>> resolveEnvironment() async {
    resolveEnvironmentCalls++;
    return environment;
  }

  @override
  Future<BridgeProcessApiHandle> spawn({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
  }) async {
    spawnedArguments = arguments;
    return handle;
  }

  @override
  bool sendGracefulTreeSignal({required int pid}) {
    gracefulTreeSignalPids.add(pid);
    return gracefulTreeSignalResult;
  }

  @override
  bool isProcessGroupRunning({required int pid}) => processGroupRunning;

  @override
  bool sendGracefulSignal({required int pid}) {
    gracefulSignalPids.add(pid);
    onGracefulSignal?.call();
    return gracefulSignalResult;
  }

  @override
  Future<void> killProcessTree({required int pid}) async {
    killedTreePids.add(pid);
    final Object? failure = killError;
    if (failure != null) {
      throw failure;
    }
    onKill?.call();
    final Future<void>? pending = killFuture;
    if (pending != null) {
      await pending;
    }
  }
}

class _FakeControlChannelServer() implements ControlChannelServer {
  final List<String> sentFrames = <String>[];
  Object? sendError;
  void Function()? onSend;

  @override
  void send(String text) {
    final Object? error = sendError;
    if (error != null) {
      throw error;
    }
    sentFrames.add(text);
    onSend?.call();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
