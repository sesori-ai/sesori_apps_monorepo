import "dart:async";
import "dart:io";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/runtime/bridge_shutdown_coordinator.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show Log, LogLevel, PluginStartAbortedException, StartAbortController, StartAbortSignal;
import "package:sesori_shared/sesori_shared.dart" show BridgeSupervisedExitCode;
import "package:test/test.dart";

void main() {
  group("BridgeShutdownCoordinator", () {
    test("runs signal, drain, plugin disposal, lifecycle, runtime disposal, and shared phases in order", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final operations = <String>[];

      coordinator
        ..addPhase(
          phase: BridgeShutdownPhase.shared,
          action: () => operations.add("shared"),
        )
        ..addPhase(
          phase: BridgeShutdownPhase.pluginDispose,
          action: () => operations.add("pluginDispose"),
        )
        ..addPhase(
          phase: BridgeShutdownPhase.signal,
          action: () => operations.add("signal"),
        )
        ..addPhase(
          phase: BridgeShutdownPhase.lifecycle,
          action: () => operations.add("lifecycle"),
        )
        ..addPhase(
          phase: BridgeShutdownPhase.runtimeDispose,
          action: () => operations.add("runtimeDispose"),
        )
        ..addPhase(
          phase: BridgeShutdownPhase.drain,
          action: () => operations.add("drain"),
        )
        ..addPhase(
          phase: BridgeShutdownPhase.record,
          action: () => operations.add("record"),
        );

      await coordinator.shutdown();

      expect(operations, ["record", "signal", "drain", "pluginDispose", "lifecycle", "runtimeDispose", "shared"]);
    });

    test("runs ordered steps in order, before the parallel phase", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final operations = <String>[];

      coordinator.add(disposable: () => operations.add("parallel.a"));
      coordinator.addPhase(
        phase: BridgeShutdownPhase.lifecycle,
        action: () async => operations.add("ordered.1"),
        budget: const Duration(seconds: 5),
      );
      coordinator.addPhase(
        phase: BridgeShutdownPhase.lifecycle,
        action: () async => operations.add("ordered.2"),
        budget: const Duration(seconds: 5),
      );
      coordinator.add(disposable: () => operations.add("parallel.b"));

      await coordinator.shutdown();

      expect(operations, ["ordered.1", "ordered.2", "parallel.a", "parallel.b"]);
    });

    test("a failing ordered step does not block later steps or the parallel phase, then surfaces", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final operations = <String>[];

      coordinator.addPhase(
        phase: BridgeShutdownPhase.lifecycle,
        action: () async => throw StateError("plugin shutdown failed"),
        budget: const Duration(seconds: 5),
      );
      coordinator.addPhase(
        phase: BridgeShutdownPhase.lifecycle,
        action: () async => operations.add("ordered.2"),
        budget: const Duration(seconds: 5),
      );
      coordinator.add(disposable: () => operations.add("parallel"));

      await expectLater(
        coordinator.shutdown(),
        throwsA(isA<StateError>()),
        reason: "a failed plugin stop must stay loud (non-zero exit), as it was as a parallel disposable",
      );
      expect(operations, ["ordered.2", "parallel"]);
    });

    test("a synchronously throwing disposable does not prevent the others from running", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final operations = <String>[];

      coordinator.add(disposable: () => throw StateError("sync disposable failure"));
      coordinator.add(disposable: () => operations.add("parallel.b"));

      await expectLater(coordinator.shutdown(), throwsA(isA<StateError>()));
      expect(operations, ["parallel.b"]);
    });

    test("an async signal action is awaited before the drain phase starts", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final interrupt = Completer<void>();
      final operations = <String>[];

      coordinator
        ..addPhase(
          phase: BridgeShutdownPhase.signal,
          action: () {
            operations.add("signal.interrupt");
            return interrupt.future;
          },
        )
        ..addPhase(
          phase: BridgeShutdownPhase.drain,
          action: () => operations.add("drain"),
        );

      final shutdown = coordinator.shutdown();
      await Future<void>.delayed(Duration.zero);
      expect(
        operations,
        ["signal.interrupt"],
        reason: "drain must not race a still-running signal action (e.g. the agent-work interrupt)",
      );

      interrupt.complete();
      await shutdown;
      expect(operations, ["signal.interrupt", "drain"]);
    });

    test("runtime disposal starts only after lifecycle disposal settles", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final lifecycleSettled = Completer<void>();
      final operations = <String>[];

      coordinator
        ..addPhase(
          phase: BridgeShutdownPhase.lifecycle,
          action: () async {
            operations.add("lifecycle.start");
            await lifecycleSettled.future;
            operations.add("lifecycle.done");
          },
        )
        ..addPhase(
          phase: BridgeShutdownPhase.runtimeDispose,
          action: () => operations.add("runtime.dispose"),
        );

      final shutdown = coordinator.shutdown();
      await Future<void>.delayed(Duration.zero);
      expect(operations, ["lifecycle.start"]);

      lifecycleSettled.complete();
      await shutdown;
      expect(operations, ["lifecycle.start", "lifecycle.done", "runtime.dispose"]);
    });

    test("starts plugin shutdown and catalog drain together before awaiting either", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final catalogDrainStarted = Completer<void>();
      final pluginTransportClosed = Completer<void>();
      final operations = <String>[];

      coordinator.addPhase(
        phase: BridgeShutdownPhase.pluginDispose,
        action: () async {
          operations.add("plugin.shutdown");
          await catalogDrainStarted.future;
          pluginTransportClosed.complete();
        },
      );
      coordinator.addPhase(
        phase: BridgeShutdownPhase.pluginDispose,
        action: () async {
          operations.add("catalog.drain");
          catalogDrainStarted.complete();
          await pluginTransportClosed.future;
        },
      );

      await coordinator.shutdown().timeout(const Duration(seconds: 1));

      expect(operations, ["plugin.shutdown", "catalog.drain"]);
    });

    test("an aborted plugin start does not block phases after plugin disposal", () async {
      final startAbortController = StartAbortController();
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: startAbortController.signal,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      final operations = <String>[];

      coordinator
        ..addPhase(
          phase: BridgeShutdownPhase.signal,
          action: startAbortController.abort,
        )
        ..addPhase(
          phase: BridgeShutdownPhase.pluginDispose,
          action: () async {
            operations.add("pluginDispose");
            throw const PluginStartAbortedException();
          },
        )
        ..addPhase(
          phase: BridgeShutdownPhase.lifecycle,
          action: () => operations.add("lifecycle"),
        )
        ..addPhase(
          phase: BridgeShutdownPhase.shared,
          action: () => operations.add("shared"),
        );

      await coordinator.shutdown();

      expect(operations, ["pluginDispose", "lifecycle", "shared"]);
    });

    test("repeated shutdown calls share one run", () async {
      final coordinator = BridgeShutdownCoordinator(
        startAbortSignal: StartAbortSignal.never,
        backstopExitCode: () => 0,
        emergencyDisposal: () async {},
        exitProcess: (_) {},
      );
      var disposals = 0;
      coordinator.add(disposable: () => disposals++);

      final first = coordinator.shutdown();
      final second = coordinator.shutdown();
      await first;
      await second;

      expect(identical(first, second), isTrue);
      expect(disposals, 1);
    });

    test("backstop fires at ordered budget plus slack with the latch-derived exit code", () {
      fakeAsync((async) {
        final exitCalls = <int>[];
        final coordinator = BridgeShutdownCoordinator(
          startAbortSignal: StartAbortSignal.never,
          emergencyDisposal: () async {},
          backstopExitCode: () => 1,
          exitProcess: exitCalls.add,
        );
        coordinator.addPhase(
          phase: BridgeShutdownPhase.lifecycle,
          action: () => Completer<void>().future,
          budget: const Duration(seconds: 10),
        );

        unawaited(coordinator.shutdown());
        async.elapse(const Duration(seconds: 19));
        expect(exitCalls, isEmpty, reason: "backstop is sized budget (10s) + slack (10s)");

        async.elapse(const Duration(seconds: 2));
        expect(exitCalls, [1]);
      });
    });

    test("backstop log identifies the phase that did not drain", () {
      final stderr = BufferingStdout();
      final previousLevel = Log.level;
      try {
        Log.level = LogLevel.debug;
        IOOverrides.runZoned(
          () {
            fakeAsync((async) {
              final coordinator = BridgeShutdownCoordinator(
                startAbortSignal: StartAbortSignal.never,
                backstopExitCode: () => 0,
                emergencyDisposal: () async {},
                exitProcess: (_) {},
              );
              coordinator.addPhase(
                phase: BridgeShutdownPhase.drain,
                action: () => Completer<void>().future,
              );

              unawaited(coordinator.shutdown());
              async.elapse(const Duration(seconds: 11));
            });
          },
          stderr: () => stderr,
        );

        expect(stderr.text, contains("during the drain phase"));
      } finally {
        Log.level = previousLevel;
      }
    });

    test("backstop covers a hung parallel phase even with no ordered steps", () {
      fakeAsync((async) {
        final exitCalls = <int>[];
        final coordinator = BridgeShutdownCoordinator(
          startAbortSignal: StartAbortSignal.never,
          backstopExitCode: () => 0,
          emergencyDisposal: () async {},
          exitProcess: exitCalls.add,
        );
        coordinator.add(disposable: () => Completer<void>().future);

        unawaited(coordinator.shutdown());
        async.elapse(const Duration(seconds: 11));

        expect(exitCalls, [0]);
      });
    });

    test("backstop sums the longest budget from each sequential phase", () {
      fakeAsync((async) {
        final exitCalls = <int>[];
        final coordinator = BridgeShutdownCoordinator(
          startAbortSignal: StartAbortSignal.never,
          backstopExitCode: () => 0,
          emergencyDisposal: () async {},
          exitProcess: exitCalls.add,
        );
        coordinator.addPhase(
          phase: BridgeShutdownPhase.pluginDispose,
          action: () => Completer<void>().future,
          budget: const Duration(seconds: 10),
        );
        coordinator.addPhase(
          phase: BridgeShutdownPhase.lifecycle,
          action: () => Completer<void>().future,
          budget: const Duration(seconds: 10),
        );

        unawaited(coordinator.shutdown());
        async.elapse(const Duration(seconds: 21));
        expect(exitCalls, isEmpty, reason: "both serial phase budgets must precede the 10 second slack");

        async.elapse(const Duration(seconds: 10));
        expect(exitCalls, [0]);
      });
    });

    test("backstop runs the emergency disposal (capped) before forcing exit", () {
      fakeAsync((async) {
        final exitCalls = <int>[];
        var emergencyRuns = 0;
        final coordinator = BridgeShutdownCoordinator(
          startAbortSignal: StartAbortSignal.never,
          backstopExitCode: () => 0,
          emergencyDisposal: () async {
            emergencyRuns++;
            await Completer<void>().future;
          },
          exitProcess: exitCalls.add,
        );
        coordinator.add(disposable: () => Completer<void>().future);

        unawaited(coordinator.shutdown());
        // Backstop fires at 10s (no phase budgets + slack); the emergency
        // disposal starts then.
        async.elapse(const Duration(seconds: 11));
        expect(emergencyRuns, 1);
        expect(exitCalls, isEmpty, reason: "exit waits for the bounded emergency disposal");

        // The cap exceeds the plugins' 5s SIGTERM→SIGKILL escalation so a
        // hung disposal is still granted the full kill window before exit.
        async.elapse(const Duration(seconds: 4));
        expect(exitCalls, isEmpty, reason: "the kill escalation window must fit inside the cap");

        async.elapse(const Duration(seconds: 1));
        expect(exitCalls, [0]);
      });
    });

    test("a latched supervised exit survives the backstop and disposes plugins before exit", () {
      fakeAsync((async) {
        final operations = <String>[];
        BridgeSupervisedExitCode? requestedExit;
        final coordinator = BridgeShutdownCoordinator(
          startAbortSignal: StartAbortSignal.never,
          backstopExitCode: () => requestedExit?.code ?? 0,
          emergencyDisposal: () async {
            operations.add("emergency-plugin-disposal");
          },
          exitProcess: (code) => operations.add("exit:$code"),
        );
        coordinator.add(disposable: () => Completer<void>().future);

        // Mirrors the runtime auth-required exit: latch the code before the
        // shutdown request arms the coordinator backstop.
        requestedExit = BridgeSupervisedExitCode.authRequired;
        unawaited(coordinator.shutdown());
        async.elapse(const Duration(seconds: 11));
        async.flushMicrotasks();

        expect(operations, <String>["emergency-plugin-disposal", "exit:87"]);
      });
    });

    test("backstop exits promptly when the emergency disposal completes early", () {
      fakeAsync((async) {
        final exitCalls = <int>[];
        final coordinator = BridgeShutdownCoordinator(
          startAbortSignal: StartAbortSignal.never,
          backstopExitCode: () => 0,
          emergencyDisposal: () async {},
          exitProcess: exitCalls.add,
        );
        coordinator.add(disposable: () => Completer<void>().future);

        unawaited(coordinator.shutdown());
        async.elapse(const Duration(seconds: 11));

        expect(exitCalls, [0]);
      });
    });

    test("backstop never fires when shutdown completes in time", () {
      fakeAsync((async) {
        final exitCalls = <int>[];
        final coordinator = BridgeShutdownCoordinator(
          startAbortSignal: StartAbortSignal.never,
          backstopExitCode: () => 0,
          emergencyDisposal: () async {},
          exitProcess: exitCalls.add,
        );
        coordinator.addPhase(
          phase: BridgeShutdownPhase.lifecycle,
          action: () async {},
          budget: const Duration(seconds: 10),
        );
        coordinator.add(disposable: () {});

        unawaited(coordinator.shutdown());
        async.elapse(const Duration(minutes: 5));

        expect(exitCalls, isEmpty);
      });
    });

    test("logs each phase's start and end with its duration at info level", () async {
      final stderr = BufferingStdout();
      final previousLevel = Log.level;
      try {
        Log.level = LogLevel.info;
        await IOOverrides.runZoned(
          () async {
            final coordinator = BridgeShutdownCoordinator(
              startAbortSignal: StartAbortSignal.never,
              backstopExitCode: () => 0,
              emergencyDisposal: () async {},
              exitProcess: (_) {},
            );
            coordinator
              ..addPhase(phase: BridgeShutdownPhase.signal, action: () {})
              ..addPhase(phase: BridgeShutdownPhase.drain, action: () {});
            await coordinator.shutdown();
          },
          stderr: () => stderr,
        );

        expect(stderr.text, contains("[shutdown] signal phase started"));
        expect(stderr.text, matches(RegExp(r"\[shutdown\] signal phase finished in \d+ms")));
        expect(stderr.text, contains("[shutdown] drain phase started"));
        expect(stderr.text, matches(RegExp(r"\[shutdown\] drain phase finished in \d+ms")));
      } finally {
        Log.level = previousLevel;
      }
    });
  });
}
