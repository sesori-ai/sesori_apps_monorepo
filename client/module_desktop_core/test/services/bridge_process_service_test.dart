import "dart:async";
import "dart:convert";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../support/bridge_id_storage.dart";

void main() {
  group("BridgeProcessService", () {
    late _ProcessStreamsFixture streams;
    late _FakeBridgeProcessRepository repository;
    late _FakeBridgeProcessLogTracker logTracker;
    late BridgeStatusTracker statusTracker;
    late _FakeControlChannelServer controlServer;
    late _FakeAuthSession authSession;
    late _FakeBridgeExecutablePathResolver executablePathResolver;
    late DateTime now;
    late List<String> warnings;
    late BridgeProcessService service;

    setUp(() {
      streams = _ProcessStreamsFixture(pid: 42);
      repository = _FakeBridgeProcessRepository(streams: streams.value);
      logTracker = _FakeBridgeProcessLogTracker();
      controlServer = _FakeControlChannelServer();
      authSession = _FakeAuthSession(initialState: const AuthState.unauthenticated());
      statusTracker = BridgeStatusTracker(bridgeIdStorage: MemoryBridgeIdStorage());
      executablePathResolver = _FakeBridgeExecutablePathResolver(path: "/repo/bridge");
      now = DateTime.utc(2026, 8, 28);
      warnings = <String>[];
      service = BridgeProcessService.forTesting(
        repository: repository,
        logTracker: logTracker,
        statusTracker: statusTracker,
        controlChannelServer: controlServer,
        authSession: authSession,
        executablePathResolver: executablePathResolver,
        crashBackoffDelays: const <Duration>[Duration(hours: 1)],
        contentionBackoffDelays: BridgeProcessService.defaultContentionBackoffDelays,
        stableRuntime: const Duration(minutes: 5),
        now: () => now,
        reportWarning: ({required String message, required Object error, required StackTrace stackTrace}) {
          warnings.add(message);
        },
      );
    });

    Future<void> rebuildService({
      required List<Duration> crashBackoffDelays,
      required Duration stableRuntime,
    }) async {
      await service.dispose();
      repository.stopCalls = 0;
      controlServer.stopCalls = 0;
      service = BridgeProcessService.forTesting(
        repository: repository,
        logTracker: logTracker,
        statusTracker: statusTracker,
        controlChannelServer: controlServer,
        authSession: authSession,
        executablePathResolver: executablePathResolver,
        crashBackoffDelays: crashBackoffDelays,
        contentionBackoffDelays: BridgeProcessService.defaultContentionBackoffDelays,
        stableRuntime: stableRuntime,
        now: () => now,
        reportWarning: ({required String message, required Object error, required StackTrace stackTrace}) {
          warnings.add(message);
        },
      );
    }

    tearDown(() async {
      repository.stopError = null;
      controlServer.stopError = null;
      await service.dispose();
      await repository.disposeFake();
      await authSession.disposeFake();
      await statusTracker.dispose();
    });

    test("signed-out On waits without infrastructure and resumes after sign-in", () async {
      await service.start();

      expect(service.desiredState, BridgeProcessDesiredState.on);
      expect(service.state, isA<BridgeProcessLoginRequired>());
      expect(controlServer.startCalls, 0);
      expect(repository.spawnCalls, 0);
      final running = service.states.firstWhere((state) => state is BridgeProcessRunning);
      authSession.state = _authenticatedState;
      await running;
      expect(controlServer.startCalls, 1);
      expect(repository.spawnCalls, 1);
    });

    test("authenticated start creates the channel, spawns, attaches, and sends the secret off argv", () async {
      authSession.state = _authenticatedState;

      await service.start();

      expect(controlServer.startCalls, 1);
      expect(repository.spawnCalls, 1);
      expect(repository.executable, "/repo/bridge");
      expect(repository.arguments, ["--control-url", "ws://127.0.0.1:41001"]);
      expect(repository.environment, repository.resolvedEnvironment);
      expect(repository.arguments, isNot(contains("spawn-secret-1")));
      expect(logTracker.attachedStdout, same(streams.stdout));
      expect(logTracker.attachedStderr, same(streams.stderr));
      verify(() => streams.stdin.writeln("spawn-secret-1")).called(1);
      verify(() => streams.stdin.flush()).called(1);
      expect(
        service.state,
        isA<BridgeProcessRunning>().having((state) => state.pid, "pid", 42),
      );
    });

    test("clean stop delegates to the repository and tears down the channel", () async {
      authSession.state = _authenticatedState;
      await service.start();

      await service.stop();

      expect(repository.stopCalls, 1);
      expect(controlServer.stopCalls, 1);
      expect(service.state, isA<BridgeProcessStopped>());
    });

    test("unregister stop waits without sending a competing repository shutdown", () async {
      authSession.state = _authenticatedState;
      await service.start();
      repository.emitExpectedExitOnStop = true;

      final BridgeProcessStopRequest stopRequest = service.requestStopForLogout();
      expect(stopRequest.mode, BridgeProcessStopMode.unregister);
      await stopRequest.completion;

      expect(repository.stopAfterCommandCalls, 1);
      expect(repository.stopCalls, 0);
      expect(controlServer.stopCalls, greaterThanOrEqualTo(1));
      expect(service.state, isA<BridgeProcessStopped>());
    });

    test("logout joins an ordinary stop already in flight without sending unregister", () async {
      authSession.state = _authenticatedState;
      await service.start();
      final Completer<void> stopGate = Completer<void>();
      repository.stopGate = stopGate;

      final Future<void> ordinaryStop = service.stop();
      await pumpEventQueue();

      final BridgeProcessStopRequest logoutStop = service.requestStopForLogout();
      expect(logoutStop.mode, BridgeProcessStopMode.ordinary);
      expect(logoutStop.shouldSendUnregister, isFalse);

      stopGate.complete();
      await ordinaryStop;
      await logoutStop.completion;
      expect(repository.stopCalls, 1);
      expect(repository.stopAfterCommandCalls, 0);
    });

    test("delivery failure upgrades an unregister stop to the ordinary fallback", () async {
      authSession.state = _authenticatedState;
      await service.start();
      final Completer<void> stopAfterCommandGate = Completer<void>();
      repository.stopAfterCommandGate = stopAfterCommandGate;

      final BridgeProcessStopRequest logoutStop = service.requestStopForLogout();
      await pumpEventQueue();
      final Future<void> fallbackStop = service.fallbackStopAfterUnregisterFailure();

      expect(repository.expectedShutdownRequests, 1);
      stopAfterCommandGate.complete();
      await fallbackStop;
      await logoutStop.completion;
      expect(repository.stopAfterCommandCalls, 1);
    });

    test("control-channel loss tears down the channel and schedules a bounded retry", () async {
      authSession.state = _authenticatedState;
      await service.start();

      repository.emitExit(exitCode: 1, expected: false);
      await pumpEventQueue();

      expect(controlServer.stopCalls, 1);
      expect(
        service.state,
        isA<BridgeProcessCrashRetryScheduled>()
            .having((state) => state.exitCode, "exitCode", 1)
            .having((state) => state.crashCount, "crashCount", 1)
            .having((state) => state.delay, "delay", const Duration(hours: 1)),
      );
    });

    test("environment resolution failure is cleaned up and permits retry", () async {
      authSession.state = _authenticatedState;
      final StateError environmentError = StateError("login environment unavailable");
      repository.resolveEnvironmentError = environmentError;

      await expectLater(service.start(), throwsA(same(environmentError)));

      expect(repository.resolveEnvironmentCalls, 1);
      expect(repository.spawnCalls, 0);
      expect(controlServer.startCalls, 1);
      expect(controlServer.stopCalls, 1);
      expect(service.state, isA<BridgeProcessStopped>());

      repository.resolveEnvironmentError = null;
      await service.start();
      expect(repository.spawnCalls, 1);
    });

    test("rechecks cancellation after environment resolution before spawning", () async {
      authSession.state = _authenticatedState;
      final Completer<Map<String, String>> environmentGate = Completer<Map<String, String>>();
      repository.resolveEnvironmentGate = environmentGate;

      final Future<void> start = service.start();
      await pumpEventQueue(times: 2);
      expect(repository.resolveEnvironmentCalls, 1);
      final Future<void> stop = service.stop();
      await pumpEventQueue(times: 2);

      environmentGate.complete(repository.resolvedEnvironment);
      await start;
      await stop;

      expect(repository.resolveEnvironmentCalls, 1);
      expect(repository.spawnCalls, 0);
      expect(service.state, isA<BridgeProcessStopped>());
    });

    test("control bind failure is cleaned up and permits retry", () async {
      authSession.state = _authenticatedState;
      final StateError bindError = StateError("port bind failed");
      controlServer.startError = bindError;

      await expectLater(service.start(), throwsA(same(bindError)));

      expect(controlServer.stopCalls, 1);
      expect(repository.spawnCalls, 0);
      expect(service.state, isA<BridgeProcessStopped>());

      controlServer.startError = null;
      await service.start();
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("bundle refusal cleans up without spawning and retains repair guidance until a valid retry", () async {
      authSession.state = _authenticatedState;
      const failure = _BundleRefusal();
      executablePathResolver.refusal = failure;

      await expectLater(service.start(), throwsA(same(failure)));

      expect(repository.spawnCalls, 0);
      expect(repository.stopCalls, 0);
      expect(controlServer.stopCalls, 1);
      expect(service.desiredState, BridgeProcessDesiredState.on);
      expect(
        service.state,
        isA<BridgeProcessStartFailed>().having((state) => state.message, "repair guidance", failure.userMessage),
      );
      expect(await service.states.first, same(service.state));

      executablePathResolver.refusal = null;
      await service.start();

      expect(controlServer.startCalls, 2);
      expect(repository.spawnCalls, 1);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("bundle refusal during automatic restart retains guidance instead of spending the crash budget", () async {
      authSession.state = _authenticatedState;
      await service.start();
      executablePathResolver.refusal = const _BundleRefusal();

      repository.emitExit(exitCode: 0, expected: true);
      await pumpEventQueue();

      expect(repository.spawnCalls, 1);
      expect(service.state, isA<BridgeProcessStartFailed>());
      expect(warnings, isNotEmpty);
    });

    test("spawn failure rolls back the channel, surfaces the original error, and permits retry", () async {
      authSession.state = _authenticatedState;
      final StateError spawnError = StateError("missing helper");
      repository.spawnError = spawnError;

      await expectLater(service.start(), throwsA(same(spawnError)));

      expect(repository.stopCalls, 0);
      expect(controlServer.stopCalls, 1);
      expect(service.state, isA<BridgeProcessStopped>());

      repository.spawnError = null;
      await service.start();

      expect(controlServer.startCalls, 2);
      expect(repository.spawnCalls, 2);
      verify(() => streams.stdin.writeln("spawn-secret-2")).called(1);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("attach failure expected-stops the child and permits a clean retry", () async {
      authSession.state = _authenticatedState;
      final StateError attachError = StateError("pipe attach failed");
      logTracker.attachError = attachError;

      await expectLater(service.start(), throwsA(same(attachError)));

      expect(repository.stopCalls, 1);
      expect(controlServer.stopCalls, 1);
      expect(service.state, isA<BridgeProcessStopped>());

      logTracker.attachError = null;
      await service.start();

      expect(repository.spawnCalls, 2);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("rollback-generated expected exit still enters automatic startup retry", () async {
      authSession.state = _authenticatedState;
      await service.start();
      logTracker.attachError = StateError("pipe attach failed");
      repository.emitExpectedExitOnStop = true;
      final Future<BridgeProcessState> retryScheduled = service.states.firstWhere(
        (state) => state is BridgeProcessCrashRetryScheduled,
      );

      repository.emitExit(exitCode: 0, expected: true);
      final BridgeProcessState retryState = await retryScheduled;

      expect(repository.spawnCalls, 2);
      expect(
        retryState,
        isA<BridgeProcessCrashRetryScheduled>()
            .having((state) => state.exitCode, "exitCode", isNull)
            .having((state) => state.crashCount, "crashCount", 1),
      );
      expect(service.desiredState, BridgeProcessDesiredState.on);
    });

    test("exit during startup is surfaced and rolled back", () async {
      authSession.state = _authenticatedState;
      logTracker.onAttach = () {
        repository.emitExit(exitCode: 1, expected: false);
      };

      await expectLater(
        service.start(),
        throwsA(
          isA<BridgeProcessExitedDuringStartException>().having(
            (error) => error.pid,
            "pid",
            42,
          ),
        ),
      );

      await pumpEventQueue();
      expect(controlServer.stopCalls, greaterThanOrEqualTo(1));
      expect(
        service.state,
        isA<BridgeProcessCrashRetryScheduled>()
            .having((state) => state.exitCode, "exitCode", 1)
            .having((state) => state.crashCount, "crashCount", 1),
      );
    });

    test("cleanup failures never replace the original startup error", () async {
      authSession.state = _authenticatedState;
      final StateError attachError = StateError("pipe attach failed");
      logTracker.attachError = attachError;
      repository.stopError = StateError("kill failed");
      controlServer.stopError = StateError("server stop failed");

      await expectLater(service.start(), throwsA(same(attachError)));

      expect(warnings, hasLength(2));
      expect(
        service.state,
        isA<BridgeProcessStopping>().having((state) => state.pid, "pid", 42),
      );
    });

    test("disposal revokes the control server while preserving the process-stop error", () async {
      authSession.state = _authenticatedState;
      await service.start();
      final StateError stopError = StateError("process stop failed");
      repository.stopError = stopError;
      controlServer.stopError = StateError("control stop failed");

      await expectLater(service.dispose(), throwsA(same(stopError)));

      expect(controlServer.stopCalls, 1);
      expect(
        warnings,
        contains("Failed to stop the bridge control server during disposal"),
      );
    });

    test("a claimed exit followed by broken-pipe startup failure consumes one crash entry", () async {
      authSession.state = _authenticatedState;
      await service.start();
      when(streams.stdin.flush).thenAnswer((_) {
        repository.emitExit(exitCode: 9, expected: false);
        return Future<void>.error(StateError("broken pipe"));
      });
      final Future<BridgeProcessState> retryScheduled = service.states.firstWhere(
        (state) => state is BridgeProcessCrashRetryScheduled,
      );

      repository.emitExit(exitCode: 0, expected: true);
      final BridgeProcessState retryState = await retryScheduled;

      expect(repository.spawnCalls, 2);
      expect(
        retryState,
        isA<BridgeProcessCrashRetryScheduled>()
            .having((state) => state.exitCode, "exitCode", 9)
            .having((state) => state.crashCount, "crashCount", 1),
      );
      await pumpEventQueue();
      expect(service.state, same(retryState));
      expect(warnings, contains("Bridge startup failed after its process exit was already claimed"));
    });

    test("an exit emitted before spawn returns is claimed by exactly one retry policy", () async {
      authSession.state = _authenticatedState;
      await service.start();
      repository.onSpawnBeforeReturn = () {
        repository.onSpawnBeforeReturn = null;
        repository.emitExit(exitCode: 9, expected: false);
      };
      final Future<BridgeProcessState> retryScheduled = service.states.firstWhere(
        (state) => state is BridgeProcessCrashRetryScheduled,
      );

      repository.emitExit(exitCode: 0, expected: true);
      final BridgeProcessState retryState = await retryScheduled;

      expect(repository.spawnCalls, 2);
      expect(
        retryState,
        isA<BridgeProcessCrashRetryScheduled>()
            .having((state) => state.exitCode, "exitCode", 9)
            .having((state) => state.crashCount, "crashCount", 1),
      );
      await pumpEventQueue();
      expect(service.state, same(retryState));
    });

    test("exit 87 waits for a successful sign-in before restarting desired On", () async {
      authSession.state = _authenticatedState;
      await service.start();

      repository.emitExit(exitCode: 87, expected: false);
      await pumpEventQueue();

      expect(service.state, isA<BridgeProcessLoginRequired>());
      expect(service.desiredState, BridgeProcessDesiredState.on);
      expect(repository.spawnCalls, 1);

      authSession.state = const AuthState.unauthenticated();
      authSession.state = _authenticatedState;
      await pumpEventQueue();

      expect(repository.spawnCalls, 2);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("an authentication completed before the exit-87 event still restarts desired On", () async {
      authSession.state = _authenticatedState;
      await service.start();
      authSession.state = const AuthState.unauthenticated();
      authSession.state = _authenticatedState;
      await pumpEventQueue(times: 2);
      final Future<BridgeProcessState> restarted = service.states
          .skip(1)
          .firstWhere(
            (state) => state is BridgeProcessRunning,
          );

      repository.emitExit(exitCode: 87, expected: false);
      await restarted;

      expect(repository.spawnCalls, 2);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("an authentication completed during exit-87 cleanup still restarts desired On", () async {
      authSession.state = _authenticatedState;
      await service.start();
      final Completer<void> stopGate = Completer<void>();
      controlServer.stopGate = stopGate;
      final Future<BridgeProcessState> restarted = service.states
          .skip(1)
          .firstWhere(
            (state) => state is BridgeProcessRunning,
          );

      repository.emitExit(exitCode: 87, expected: false);
      await pumpEventQueue(times: 2);
      authSession.state = const AuthState.unauthenticated();
      authSession.state = _authenticatedState;
      await pumpEventQueue(times: 2);
      stopGate.complete();
      await restarted;

      expect(repository.spawnCalls, 2);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("manual Off while login is required prevents a later sign-in restart", () async {
      authSession.state = _authenticatedState;
      await service.start();
      repository.emitExit(exitCode: 87, expected: false);
      await pumpEventQueue();

      await service.stop();
      authSession.state = const AuthState.unauthenticated();
      authSession.state = _authenticatedState;
      await pumpEventQueue();

      expect(service.desiredState, BridgeProcessDesiredState.off);
      expect(service.state, isA<BridgeProcessStopped>());
      expect(repository.spawnCalls, 1);
    });

    test("exit 88 surfaces contention and an explicit start performs a plain respawn", () async {
      authSession.state = _authenticatedState;
      await service.start();

      repository.emitExit(exitCode: 88, expected: false);
      await pumpEventQueue();

      expect(service.state, isA<BridgeProcessContention>());
      expect(repository.spawnCalls, 1);

      await service.start();

      expect(repository.spawnCalls, 2);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("data from a newer version stops the bridge with its reason and without retries", () async {
      authSession.state = _authenticatedState;
      await service.start();
      final int spawns = repository.spawnCalls;

      repository.emitExit(exitCode: BridgeSupervisedExitCode.dataFromNewerVersion.code, expected: false);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(
        service.state,
        isA<BridgeProcessStartFailed>().having(
          (state) => state.message,
          "message",
          "Your data is from a newer version of Sesori. Install the newest version again. Nothing is lost.",
        ),
      );
      expect(repository.spawnCalls, spawns);
    });

    group("while another bridge is running", () {
      const Duration helperAnswerTime = Duration(seconds: 1);
      late bool otherBridgeRuns;
      late ControlStartupState startupWithoutOtherBridge;
      late List<Duration> spawnTimes;
      late List<BridgeProcessState> shownStates;
      late _RefusalRetries retries;

      /// Runs [body] on a fake clock against a helper that finds out about the
      /// other bridge a second after its spawn, like the real one.
      void runScenario({required void Function(FakeAsync async) body}) => fakeAsync((async) {
        otherBridgeRuns = true;
        startupWithoutOtherBridge = ControlStartupState.ready;
        spawnTimes = <Duration>[];
        shownStates = <BridgeProcessState>[];
        authSession.state = _authenticatedState;
        repository.onSpawnBeforeReturn = () {
          spawnTimes.add(async.elapsed);
          final int spawn = repository.spawnCalls;
          Timer(helperAnswerTime, () {
            if (!repository.isRunning || spawn != repository.spawnCalls) return;
            statusTracker.markHelperConnected();
            if (otherBridgeRuns) {
              statusTracker.markHelperDisconnected();
              repository.emitExit(exitCode: BridgeSupervisedExitCode.bridgeContention.code, expected: false);
            } else {
              statusTracker.applyStatus(
                status: ControlStatus(
                  startup: startupWithoutOtherBridge,
                  relay: ControlRelayConnectionState.connecting,
                  unhealthyPlugins: const [],
                ),
              );
            }
          });
        };
        service = BridgeProcessService.forTesting(
          repository: repository,
          logTracker: logTracker,
          statusTracker: statusTracker,
          controlChannelServer: controlServer,
          authSession: authSession,
          executablePathResolver: executablePathResolver,
          crashBackoffDelays: const <Duration>[Duration(seconds: 1)],
          contentionBackoffDelays: BridgeProcessService.defaultContentionBackoffDelays,
          stableRuntime: const Duration(minutes: 5),
          now: () => now,
          reportWarning: ({required String message, required Object error, required StackTrace stackTrace}) {
            warnings.add(message);
          },
        );
        retries = _RefusalRetries(processService: service);
        unawaited(service.start());
        async.elapse(helperAnswerTime);
        expect(service.state, isA<BridgeProcessContention>());
        final StreamSubscription<BridgeProcessState> subscription = service.states.skip(1).listen(shownStates.add);
        body(async);
        unawaited(subscription.cancel());
        unawaited(retries.dispose());
        unawaited(service.dispose());
        async.flushMicrotasks();
      });

      test("a slow old bridge that is gone at the first check makes room by itself", () {
        runScenario(
          body: (async) {
            otherBridgeRuns = false;
            async.elapse(const Duration(seconds: 5));
            expect(repository.spawnCalls, 2);
            expect(shownStates, isEmpty, reason: "nothing changes on screen before the bridge is up");

            async.elapse(const Duration(hours: 1));

            expect(shownStates, [isA<BridgeProcessRunning>()]);
            expect(repository.spawnCalls, 2);
          },
        );
      });

      test("without internet, contention ends once the other bridge is known to be gone", () {
        runScenario(
          body: (async) {
            otherBridgeRuns = false;
            startupWithoutOtherBridge = ControlStartupState.waitingForServer;
            async.elapse(const Duration(seconds: 6));

            expect(shownStates, [isA<BridgeProcessRunning>()]);
          },
        );
      });

      test("a helper still waiting for a token knows nothing about the other bridge yet", () {
        runScenario(
          body: (async) {
            otherBridgeRuns = false;
            startupWithoutOtherBridge = ControlStartupState.waitingForAuthentication;
            async.elapse(const Duration(minutes: 10));

            expect(shownStates, isEmpty);
            expect(repository.spawnCalls, 2);
          },
        );
      });

      test("a left-over bridge that ends after several checks makes room", () {
        runScenario(
          body: (async) {
            async.elapse(const Duration(minutes: 1));
            expect(repository.spawnCalls, 4);
            expect(shownStates, everyElement(isA<BridgeProcessContention>()));
            shownStates.clear();
            otherBridgeRuns = false;

            async.elapse(const Duration(hours: 1));

            expect(shownStates, [isA<BridgeProcessRunning>()]);
            expect(repository.spawnCalls, 5);
          },
        );
      });

      test("a bridge that never ends is checked ever more slowly, without end", () {
        runScenario(
          body: (async) {
            async.elapse(const Duration(minutes: 10));

            final List<int> waits = [
              for (int i = 1; i < spawnTimes.length; i++)
                (spawnTimes[i] - spawnTimes[i - 1] - helperAnswerTime).inSeconds,
            ];
            expect(waits.take(7), [5, 10, 20, 40, 90, 90, 90]);
            expect(shownStates, everyElement(isA<BridgeProcessContention>()));
            expect(repository.stopCalls, 0);

            async.elapse(const Duration(days: 1));
            expect(service.state, isA<BridgeProcessContention>());
            expect(repository.spawnCalls, greaterThan(900));
          },
        );
      });

      test("the checks start soon again after the bridge ran in between", () {
        runScenario(
          body: (async) {
            async.elapse(const Duration(minutes: 5));
            otherBridgeRuns = false;
            async.elapse(const Duration(minutes: 2));
            expect(service.state, isA<BridgeProcessRunning>());

            final int spawnsBefore = repository.spawnCalls;
            repository.emitExit(exitCode: BridgeSupervisedExitCode.bridgeContention.code, expected: false);
            async.elapse(const Duration(seconds: 5));

            expect(repository.spawnCalls, spawnsBefore + 1);
          },
        );
      });

      test("a crash during a check is shown as one", () {
        runScenario(
          body: (async) {
            async.elapse(const Duration(seconds: 5));
            repository.emitExit(exitCode: 1, expected: false);
            async.flushMicrotasks();

            expect(shownStates, [isA<BridgeProcessCrashRetryScheduled>()]);
          },
        );
      });

      for (final (:name, :wait) in [
        (name: "between two checks", wait: const Duration(seconds: 3)),
        (name: "during a check", wait: const Duration(seconds: 5, milliseconds: 500)),
      ]) {
        test("Off $name ends the checks", () {
          runScenario(
            body: (async) {
              async.elapse(wait);
              final int spawnsBefore = repository.spawnCalls;
              unawaited(service.stop());
              async.elapse(const Duration(hours: 1));

              expect(service.state, isA<BridgeProcessStopped>());
              expect(repository.spawnCalls, spawnsBefore);
              expect(repository.isRunning, isFalse);
            },
          );
        });

        test("logout $name ends the checks", () {
          runScenario(
            body: (async) {
              async.elapse(wait);
              final int spawnsBefore = repository.spawnCalls;
              unawaited(service.requestStopForLogout().completion);
              async.elapse(const Duration(hours: 1));

              expect(service.state, isA<BridgeProcessStopped>());
              expect(repository.spawnCalls, spawnsBefore);
              expect(repository.isRunning, isFalse);
            },
          );
        });

        test("Take over $name starts exactly one bridge", () {
          runScenario(
            body: (async) {
              async.elapse(wait);
              final int spawnsBefore = repository.spawnCalls;
              // What DesktopBridgeTakeoverOrchestrator does; its helper ends the other bridge.
              unawaited(service.stop().then((_) => service.start()));
              otherBridgeRuns = false;
              async.elapse(const Duration(hours: 1));

              expect(service.state, isA<BridgeProcessRunning>());
              expect(repository.spawnCalls, spawnsBefore + 1);
            },
          );
        });
      }

      test("a check retries a refused connection only once it found no other bridge", () {
        runScenario(
          body: (async) {
            expect(retries.count, 1, reason: "the first start");
            otherBridgeRuns = false;
            async.elapse(const Duration(seconds: 5, milliseconds: 500));
            expect(repository.spawnCalls, 2);
            expect(retries.count, 1, reason: "the check still runs");

            async.elapse(const Duration(hours: 1));

            expect(retries.count, 2);
          },
        );
      });

      test("On during a check retries a refused connection once", () {
        runScenario(
          body: (async) {
            otherBridgeRuns = false;
            async.elapse(const Duration(seconds: 5, milliseconds: 500));
            expect(repository.isRunning, isTrue);
            expect(retries.count, 1);

            unawaited(service.start());
            async.flushMicrotasks();
            expect(retries.count, 2);

            async.elapse(const Duration(hours: 1));
            expect(retries.count, 2);
            expect(repository.spawnCalls, 2);
          },
        );
      });

      test("a failed Off during a check retries nothing until On", () {
        runScenario(
          body: (async) {
            otherBridgeRuns = false;
            async.elapse(const Duration(seconds: 5, milliseconds: 500));
            repository.stopError = StateError("process remained alive");
            unawaited(expectLater(service.stop(), throwsStateError));
            async.elapse(const Duration(minutes: 1));
            expect(service.state, isA<BridgeProcessRunning>());
            expect(retries.count, 1);

            repository.stopError = null;
            unawaited(service.start());
            async.flushMicrotasks();
            expect(retries.count, 2);
          },
        );
      });

      test("dispose ends the checks", () {
        runScenario(
          body: (async) {
            unawaited(service.dispose());
            async.elapse(const Duration(hours: 1));

            expect(repository.spawnCalls, 1);
          },
        );
      });
    });

    group("a refused connection", () {
      late _RefusalRetries retries;

      setUp(() async {
        await rebuildService(
          crashBackoffDelays: const <Duration>[Duration.zero],
          stableRuntime: const Duration(minutes: 5),
        );
        retries = _RefusalRetries(processService: service);
        authSession.state = _authenticatedState;
        await service.start();
        statusTracker.handleRegistered(bridgeId: "bridge-1", accountId: "user-1");
        await pumpEventQueue();
        expect(retries.count, 1, reason: "the first start");
      });

      tearDown(() => retries.dispose());

      test("is not retried by a failed Off, nor by On after it", () async {
        repository.stopError = StateError("process remained alive");
        await expectLater(service.stop(), throwsStateError);
        await pumpEventQueue();
        expect(service.state, isA<BridgeProcessRunning>());
        expect(retries.count, 1);

        repository.stopError = null;
        await service.start();
        await pumpEventQueue();
        expect(retries.count, 1);
        expect(repository.spawnCalls, 1);
      });

      test("is not retried by a failed stop for sign-out", () async {
        repository.stopError = StateError("process remained alive");
        await expectLater(service.requestStopForLogout().completion, throwsStateError);
        await pumpEventQueue();

        expect(service.state, isA<BridgeProcessRunning>());
        expect(retries.count, 1);
      });

      test("is retried once by the start after a crash", () async {
        repository.emitExit(exitCode: 1, expected: false);
        await service.states.firstWhere((state) => state is BridgeProcessRunning && repository.spawnCalls == 2);
        await pumpEventQueue();

        expect(retries.count, 2);
      });

      test("is retried once by Off then On, also when the bridge keeps its id", () async {
        await service.stop();
        await service.start();
        statusTracker.handleRegistered(bridgeId: "bridge-1", accountId: "user-1");
        await pumpEventQueue();

        expect(repository.spawnCalls, 2);
        expect(retries.count, 2);
      });
    });

    test("clean exit never respawns", () async {
      authSession.state = _authenticatedState;
      await service.start();

      repository.emitExit(exitCode: 0, expected: false);
      await pumpEventQueue();

      expect(service.state, isA<BridgeProcessStopped>());
      expect(service.desiredState, BridgeProcessDesiredState.off);
      expect(repository.spawnCalls, 1);
    });

    test("Start supersedes the expected marker retained by a failed Off", () async {
      authSession.state = _authenticatedState;
      await service.start();
      repository.stopError = StateError("process remained alive");
      await expectLater(service.stop(), throwsA(isA<StateError>()));

      repository.stopError = null;
      await service.start();
      final Future<BridgeProcessState> retryScheduled = service.states.firstWhere(
        (state) => state is BridgeProcessCrashRetryScheduled,
      );
      repository.emitExit(exitCode: 35, expected: true);
      final BridgeProcessState retryState = await retryScheduled;

      expect(
        retryState,
        isA<BridgeProcessCrashRetryScheduled>()
            .having((state) => state.exitCode, "exitCode", 35)
            .having((state) => state.crashCount, "crashCount", 1),
      );
      expect(service.desiredState, BridgeProcessDesiredState.on);
    });

    test("rapid crashes exhaust the bounded budget and surface the final exit", () async {
      await rebuildService(
        crashBackoffDelays: const <Duration>[Duration.zero, Duration.zero],
        stableRuntime: const Duration(minutes: 5),
      );
      authSession.state = _authenticatedState;
      await service.start();

      repository.emitExit(exitCode: 11, expected: false);
      await pumpEventQueue();
      expect(repository.spawnCalls, 2);
      repository.emitExit(exitCode: 12, expected: false);
      await pumpEventQueue();
      expect(repository.spawnCalls, 3);
      repository.emitExit(exitCode: 13, expected: false);
      await pumpEventQueue();

      expect(
        service.state,
        isA<BridgeProcessCrashGiveUp>()
            .having((state) => state.exitCode, "exitCode", 13)
            .having((state) => state.crashCount, "crashCount", 3),
      );
      await pumpEventQueue();
      expect(repository.spawnCalls, 3);
    });

    test("a stable control-connected runtime resets the crash budget", () async {
      await rebuildService(
        crashBackoffDelays: const <Duration>[Duration.zero, Duration(hours: 1)],
        stableRuntime: const Duration(minutes: 5),
      );
      authSession.state = _authenticatedState;
      await service.start();

      final Future<BridgeProcessState> respawned = service.states
          .skip(1)
          .firstWhere((state) => state is BridgeProcessRunning);
      repository.emitExit(exitCode: 20, expected: false);
      await respawned;
      expect(repository.spawnCalls, 2);

      statusTracker.markHelperConnected();
      await pumpEventQueue(times: 2);
      now = now.add(const Duration(minutes: 6));
      statusTracker.markHelperDisconnected();
      await pumpEventQueue(times: 2);
      repository.emitExit(exitCode: 21, expected: false);
      await pumpEventQueue();

      expect(repository.spawnCalls, 3);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("a disconnected interval does not reset the crash budget", () async {
      await rebuildService(
        crashBackoffDelays: const <Duration>[Duration.zero, Duration(hours: 1)],
        stableRuntime: const Duration(minutes: 5),
      );
      authSession.state = _authenticatedState;
      await service.start();

      final Future<BridgeProcessState> respawned = service.states
          .skip(1)
          .firstWhere((state) => state is BridgeProcessRunning);
      repository.emitExit(exitCode: 20, expected: false);
      await respawned;

      statusTracker.markHelperConnected();
      await pumpEventQueue(times: 2);
      now = now.add(const Duration(minutes: 4));
      statusTracker.markHelperDisconnected();
      await pumpEventQueue(times: 2);
      statusTracker.markHelperConnected();
      await pumpEventQueue(times: 2);
      now = now.add(const Duration(minutes: 2));
      repository.emitExit(exitCode: 21, expected: false);
      await pumpEventQueue();

      expect(
        service.state,
        isA<BridgeProcessCrashRetryScheduled>()
            .having((state) => state.crashCount, "crashCount", 2)
            .having((state) => state.delay, "delay", const Duration(hours: 1)),
      );
      expect(repository.spawnCalls, 2);
    });

    test("manual Start cancels a pending retry without a delayed second helper", () async {
      await rebuildService(
        crashBackoffDelays: const <Duration>[Duration(milliseconds: 25)],
        stableRuntime: const Duration(minutes: 5),
      );
      authSession.state = _authenticatedState;
      await service.start();
      repository.emitExit(exitCode: 30, expected: false);
      await pumpEventQueue(times: 2);
      expect(service.state, isA<BridgeProcessCrashRetryScheduled>());

      await service.start();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(repository.spawnCalls, 2);
      expect(service.state, isA<BridgeProcessRunning>());
    });

    test("manual Off cancels a pending retry", () async {
      await rebuildService(
        crashBackoffDelays: const <Duration>[Duration(milliseconds: 25)],
        stableRuntime: const Duration(minutes: 5),
      );
      authSession.state = _authenticatedState;
      await service.start();
      repository.emitExit(exitCode: 31, expected: false);
      await pumpEventQueue(times: 2);
      expect(service.state, isA<BridgeProcessCrashRetryScheduled>());

      await service.stop();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(repository.spawnCalls, 1);
      expect(service.state, isA<BridgeProcessStopped>());
    });
  });

  test("dispatcher started before spawn completes a real authenticated token handshake", () async {
    final _ProcessStreamsFixture streams = _ProcessStreamsFixture(pid: 91);
    final _FakeBridgeProcessRepository repository = _FakeBridgeProcessRepository(streams: streams.value);
    final _FakeBridgeProcessLogTracker logTracker = _FakeBridgeProcessLogTracker();
    final ControlChannelServer server = ControlChannelServer();
    final _FakeAuthSession authSession = _FakeAuthSession(initialState: _authenticatedState);
    final BridgeStatusTracker statusTracker = BridgeStatusTracker(
      bridgeIdStorage: MemoryBridgeIdStorage(),
    );
    final BridgePromptTracker promptTracker = BridgePromptTracker();
    final ControlMessageDispatcher dispatcher = ControlMessageDispatcher(
      server: server,
      tokenProvider: _FakeAuthTokenProvider(),
      authSession: authSession,
      statusTracker: statusTracker,
      promptTracker: promptTracker,
      updateService: _MockDesktopUpdateService(),
      controlCommands: ControlCommandRepository(api: ControlChannelApi(server: server)),
      identityKeyService: _MockHostedBridgeIdentityKeyService(),
      restartImpactService: DesktopRestartImpactService(
        controlCommands: ControlCommandRepository(api: ControlChannelApi(server: server)),
        drafts: _MockComposerDraftRepository(),
      ),
    );
    final BridgeProcessService service = BridgeProcessService.forTesting(
      repository: repository,
      logTracker: logTracker,
      statusTracker: statusTracker,
      controlChannelServer: server,
      authSession: authSession,
      executablePathResolver: _FakeBridgeExecutablePathResolver(path: "/repo/bridge"),
      crashBackoffDelays: const <Duration>[Duration(hours: 1)],
      contentionBackoffDelays: BridgeProcessService.defaultContentionBackoffDelays,
      stableRuntime: const Duration(minutes: 5),
      now: DateTime.now,
      reportWarning: ({required String message, required Object error, required StackTrace stackTrace}) {},
    );
    WebSocket? socket;
    addTearDown(() async {
      await socket?.close();
      await service.dispose();
      await dispatcher.dispose();
      await server.dispose();
      await statusTracker.dispose();
      promptTracker.dispose();
      await repository.disposeFake();
      await authSession.disposeFake();
    });

    await dispatcher.start();
    await service.start();
    socket = await WebSocket.connect(
      server.url.toString(),
      headers: {HttpHeaders.authorizationHeader: "Bearer ${server.secret}"},
    );
    final Future<Object?> response = socket.first;

    socket.add(
      jsonEncode(
        const ControlMessage.tokenRequest(id: "bootstrap-token").toJson(),
      ),
    );

    final Object? encodedResponse = await response;
    expect(encodedResponse, isA<String>());
    if (encodedResponse is! String) fail("the token response was not a text frame");
    final ControlMessage message = ControlMessage.fromJson(
      jsonDecodeMap(encodedResponse),
    );
    expect(
      message,
      const ControlMessage.tokenResponse(id: "bootstrap-token", accessToken: "fresh-token"),
    );
    expect(statusTracker.status.helperOnline, isTrue);
  });
}

const AuthState _authenticatedState = AuthState.authenticated(
  user: AuthUser(
    id: "user-1",
    provider: AuthProvider.github,
    providerUserId: "provider-user-1",
    providerUsername: "octocat",
    email: null,
  ),
);

class _ProcessStreamsFixture({required int pid}) {
  final _MockIOSink stdin = _MockIOSink();
  final Stream<List<int>> stdout = const Stream<List<int>>.empty();
  final Stream<List<int>> stderr = const Stream<List<int>>.empty();
  late final BridgeProcessStreams value;

  this {
    when(stdin.flush).thenAnswer((invocation) {
      expect(invocation.memberName, #flush);
      return Future<void>.value();
    });
    value = BridgeProcessStreams(
      pid: pid,
      stdin: stdin,
      stdout: stdout,
      stderr: stderr,
    );
  }
}

/// Counts the retries the real orchestrator asks for.
class _RefusalRetries({required BridgeProcessService processService}) {
  final _MockRelayConnectionService _relay = _MockRelayConnectionService();
  late final DesktopRefusedConnectionOrchestrator _orchestrator;
  int count = 0;

  this {
    when(_relay.recoverFromRefusal).thenAnswer((_) async => count++);
    _orchestrator = DesktopRefusedConnectionOrchestrator(
      processService: processService,
      relayConnectionService: _relay,
    )..start();
  }

  Future<void> dispose() => _orchestrator.dispose();
}

class _MockRelayConnectionService() extends Mock implements DesktopRelayConnectionService;

class _MockIOSink() extends Mock implements IOSink;

class _MockDesktopUpdateService() extends Mock implements DesktopUpdateService;

class _MockHostedBridgeIdentityKeyService() extends Mock implements HostedBridgeIdentityKeyService;

class _FakeBridgeProcessRepository({required final BridgeProcessStreams streams}) implements BridgeProcessRepository {
  final StreamController<BridgeProcessExit> _exits = StreamController<BridgeProcessExit>.broadcast(sync: true);
  final Map<String, String> resolvedEnvironment = const <String, String>{"PATH": "/resolved/bin"};
  int resolveEnvironmentCalls = 0;
  Object? resolveEnvironmentError;
  Completer<Map<String, String>>? resolveEnvironmentGate;
  int spawnCalls = 0;
  int stopCalls = 0;
  int stopAfterCommandCalls = 0;
  int expectedShutdownRequests = 0;
  Completer<void>? stopGate;
  Completer<void>? stopAfterCommandGate;
  String? executable;
  List<String>? arguments;
  Map<String, String>? environment;
  Object? spawnError;
  Object? stopError;
  bool emitExpectedExitOnStop = false;
  void Function()? onSpawnBeforeReturn;
  bool _isRunning = false;
  int? _activePid;

  @override
  Stream<BridgeProcessExit> get exits => _exits.stream;

  @override
  bool get isRunning => _isRunning;

  @override
  int? get activePid => _activePid;

  @override
  Future<Map<String, String>> resolveEnvironment() async {
    resolveEnvironmentCalls++;
    final Completer<Map<String, String>>? gate = resolveEnvironmentGate;
    if (gate != null) {
      await gate.future;
    }
    final Object? failure = resolveEnvironmentError;
    if (failure != null) {
      throw failure;
    }
    return resolvedEnvironment;
  }

  @override
  Future<BridgeProcessStreams> spawn({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
  }) async {
    spawnCalls++;
    this.executable = executable;
    this.arguments = List<String>.of(arguments, growable: false);
    this.environment = environment;
    final Object? failure = spawnError;
    if (failure != null) {
      throw failure;
    }
    _isRunning = true;
    _activePid = streams.pid;
    onSpawnBeforeReturn?.call();
    return streams;
  }

  @override
  Future<void> stopExpected() async {
    stopCalls++;
    final Completer<void>? gate = stopGate;
    if (gate != null) {
      await gate.future;
    }
    final Object? failure = stopError;
    if (failure != null) {
      throw failure;
    }
    if (emitExpectedExitOnStop) {
      emitExit(exitCode: 0, expected: true);
      return;
    }
    _isRunning = false;
    _activePid = null;
  }

  @override
  Future<void> stopExpectedAfterCommand() async {
    if (!_isRunning) {
      return;
    }
    stopAfterCommandCalls++;
    final Completer<void>? gate = stopAfterCommandGate;
    if (gate != null) {
      await gate.future;
    }
    final Object? failure = stopError;
    if (failure != null) {
      throw failure;
    }
    if (emitExpectedExitOnStop) {
      emitExit(exitCode: 0, expected: true);
      return;
    }
    _isRunning = false;
    _activePid = null;
  }

  @override
  void requestExpectedShutdown() {
    expectedShutdownRequests++;
  }

  void emitExit({required int exitCode, required bool expected}) {
    final int? pid = _activePid;
    if (pid == null) {
      return;
    }
    _isRunning = false;
    _activePid = null;
    _exits.add(BridgeProcessExit(pid: pid, exitCode: exitCode, expected: expected));
  }

  Future<void> disposeFake() => _exits.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBridgeProcessLogTracker() implements BridgeProcessLogTracker {
  int attachCalls = 0;
  Stream<List<int>>? attachedStdout;
  Stream<List<int>>? attachedStderr;
  Object? attachError;
  void Function()? onAttach;

  @override
  Future<void> attach({required Stream<List<int>> stdout, required Stream<List<int>> stderr}) async {
    attachCalls++;
    attachedStdout = stdout;
    attachedStderr = stderr;
    onAttach?.call();
    final Object? failure = attachError;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeControlChannelServer() implements ControlChannelServer {
  int startCalls = 0;
  int stopCalls = 0;
  bool isRunning = false;
  Object? startError;
  Object? stopError;
  Completer<void>? stopGate;

  @override
  Uri get url => Uri.parse("ws://127.0.0.1:${41000 + startCalls}");

  @override
  String get secret => "spawn-secret-$startCalls";

  @override
  Future<void> start() async {
    startCalls++;
    final Object? failure = startError;
    if (failure != null) {
      throw failure;
    }
    isRunning = true;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    isRunning = false;
    final Completer<void>? gate = stopGate;
    if (gate != null) {
      await gate.future;
    }
    final Object? failure = stopError;
    if (failure != null) {
      throw failure;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthSession({required AuthState initialState}) implements AuthSession {
  late final BehaviorSubject<AuthState> _states;

  this {
    _states = BehaviorSubject<AuthState>.seeded(initialState);
  }

  AuthState get state => _states.value;

  set state(AuthState value) => _states.add(value);

  @override
  ValueStream<AuthState> get authStateStream => _states.stream;

  @override
  AuthState get currentState => state;

  Future<void> disposeFake() => _states.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBridgeExecutablePathResolver({required final String path}) implements BridgeExecutablePathResolver {
  BridgeExecutableResolutionException? refusal;

  @override
  String resolve() {
    final failure = refusal;
    if (failure != null) {
      throw failure;
    }
    return path;
  }
}

class const _BundleRefusal() implements BridgeExecutableResolutionException {
  @override
  String get userMessage =>
      "Restart Sesori after an update. If this persists, reinstall the matching desktop download.";
}

class _FakeAuthTokenProvider() implements AuthTokenProvider {
  @override
  Future<String?> getFreshAccessToken({
    Duration minTtl = const Duration(seconds: 30),
    bool forceRefresh = false,
  }) async => "fresh-token";
}

class _MockComposerDraftRepository() extends Mock implements ComposerDraftRepository;
