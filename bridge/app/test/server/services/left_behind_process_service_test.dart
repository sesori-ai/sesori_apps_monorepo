@TestOn("!windows")
library;

import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge/src/foundation/process_runner.dart";
import "package:sesori_bridge/src/server/api/runtime_file_api.dart";
import "package:sesori_bridge/src/server/api/system_process_api.dart";
import "package:sesori_bridge/src/server/api/windows_job_object_api.dart";
import "package:sesori_bridge/src/server/host/bridge_host_process_service.dart";
import "package:sesori_bridge/src/server/models/harness_process_record.dart";
import "package:sesori_bridge/src/server/models/left_behind_harness_exception.dart";
import "package:sesori_bridge/src/server/repositories/harness_process_repository.dart";
import "package:sesori_bridge/src/server/repositories/process_repository.dart";
import "package:sesori_bridge/src/server/services/left_behind_process_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

// Runs over real short-lived processes and the real process table. A killed
// bridge is a `sleep` that is recorded as the one that started the harness and
// then ended, while the harness itself keeps running.
void main() {
  late Directory directory;
  late HarnessProcessRepository records;
  late ProcessRepository processes;

  setUp(() {
    directory = Directory.systemTemp.createTempSync("left-behind-");
    addTearDown(() => directory.deleteSync(recursive: true));
    records = HarnessProcessRepository(fileApi: RuntimeFileApi(runtimeDirectory: directory.path));
    processes = ProcessRepository(
      api: SystemProcessApi(processRunner: ProcessRunner(), clock: const ServerClock(), isWindows: false),
      windowsJobObjectApi: WindowsJobObjectApi(),
      currentUser: null,
    );
  });

  Future<Process> startBridge() async {
    final bridge = await Process.start("sleep", const ["60"]);
    addTearDown(() => bridge.kill(ProcessSignal.sigkill));
    return bridge;
  }

  Future<void> killBridge(Process bridge) async {
    bridge.kill(ProcessSignal.sigkill);
    await bridge.exitCode;
  }

  /// Starts [script] as a harness of [bridge] through the real host service
  /// and returns its pid with the [childCount] pids it prints.
  Future<({int harness, List<int> children})> startHarness({
    required Process bridge,
    required String script,
    required int childCount,
    String? executable,
    Set<String> sharedHelperArguments = const {},
  }) async {
    final host = BridgeHostProcessService(
      pluginId: "agent",
      processStarter: Process.start,
      processRepository: processes,
      harnessProcessRepository: records,
      currentBridge: await _identityOf(processes: processes, pid: bridge.pid),
      clock: const ServerClock(),
      currentUser: null,
      isWindows: false,
      bridgeEnvironment: const {},
    );
    final harness = await host.spawn(
      executable: executable ?? "/bin/sh",
      arguments: executable == null ? ["-c", script, "test-harness"] : const [],
      environment: null,
      workingDirectory: directory.path,
      runInShell: false,
      includeParentEnvironment: true,
      lifetime: ProcessLifetime.endsWithBridge(sharedHelperArguments: sharedHelperArguments),
    );
    addTearDown(() => Process.killPid(harness.pid, ProcessSignal.sigkill));
    unawaited(harness.stderr.drain<void>());
    final children = await harness.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .take(childCount)
        .map(int.parse)
        .toList();
    for (final child in children) {
      addTearDown(() => Process.killPid(child, ProcessSignal.sigkill));
    }
    return (harness: harness.pid, children: children);
  }

  LeftBehindProcessService nextBridge() => LeftBehindProcessService(
    harnessNames: const {"agent": "Test Agent"},
    harnessProcessRepository: records,
    processRepository: processes,
    clock: _FastClock(),
  );

  Future<void> startNextBridge() => nextBridge().endLeftBehindProcesses();

  test("a killed bridge's harness ends with the command it was running", () async {
    final bridge = await startBridge();
    final (:harness, :children) = await startHarness(
      bridge: bridge,
      script: r"sleep 60 & echo $!; wait",
      childCount: 1,
    );
    await killBridge(bridge);
    expect(await _isRunning(pid: harness), isTrue);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    expect(await _isRunning(pid: children.single), isFalse);
    expect(await records.readAll(), isEmpty);
  });

  test("a harness never carries on its turn with a command the cleanup ended", () async {
    final carriedOn = File("${directory.path}/carried-on");
    final bridge = await startBridge();
    final (:harness, :children) = await startHarness(
      bridge: bridge,
      script:
          r"sleep 60 & command=$!; trap 'kill $command; exit' INT; echo $command; wait $command; "
          "echo > '${carriedOn.path}'; sleep 60",
      childCount: 1,
    );
    await killBridge(bridge);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    expect(await _isRunning(pid: children.single), isFalse);
    expect(carriedOn.existsSync(), isFalse);
  });

  test("a harness that saves its reply only on an interrupt gets to save it", () async {
    final saved = File("${directory.path}/saved");
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(
      bridge: bridge,
      // As Claude Code: an interrupt saves the unfinished reply, SIGTERM drops it.
      script: "trap \"echo reply > '${saved.path}'; exit\" INT; trap exit TERM; sleep 60 & echo \$!; wait",
      childCount: 1,
    );
    await killBridge(bridge);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    expect(saved.existsSync(), isTrue);
  });

  test("a harness installed with npm, which runs through node, ends", () async {
    final package = File("${directory.path}/lib/node_modules/some-package/index.js")
      ..createSync(recursive: true)
      ..writeAsStringSync("#!/usr/bin/env node\nconsole.log(process.pid); setInterval(() => {}, 1000);\n");
    await Process.run("chmod", ["+x", package.path]);
    final launcher = Link("${directory.path}/bin/npm-harness")..createSync(package.path, recursive: true);
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(
      bridge: bridge,
      executable: launcher.path,
      script: "",
      childCount: 1,
    );
    await killBridge(bridge);
    expect(await _isRunning(pid: harness), isTrue);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
  });

  test("a harness and a command that ignore the graceful signal are forced", () async {
    final bridge = await startBridge();
    final (:harness, :children) = await startHarness(
      bridge: bridge,
      script: r"trap '' INT TERM; (while :; do sleep 0.2; done) & echo $!; while :; do sleep 0.2; done",
      childCount: 1,
    );
    await killBridge(bridge);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    expect(await _isRunning(pid: children.single), isFalse);
  });

  test("a command that outlives its harness's graceful exit is still forced", () async {
    final bridge = await startBridge();
    final (:harness, :children) = await startHarness(
      bridge: bridge,
      script: r"(trap '' TERM; while :; do sleep 0.2; done) & echo $!; wait",
      childCount: 1,
    );
    await killBridge(bridge);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    expect(await _isRunning(pid: children.single), isFalse);
  });

  test("the harnesses of two bridges killed in a row both end", () async {
    final harnesses = <int>[];
    for (var kill = 0; kill < 2; kill++) {
      final bridge = await startBridge();
      harnesses.add((await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0)).harness);
      await killBridge(bridge);
    }

    await startNextBridge();

    for (final harness in harnesses) {
      expect(await _isRunning(pid: harness), isFalse);
    }
  });

  test("a bridge running side by side keeps its harness and its record", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isTrue);
    expect((await records.readAll()).single.pid, harness);
  });

  test("a bridge whose start marker reads differently now still counts as running", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await _changeRecord(
      records: records,
      change: (record) => record.copyWith(bridgeStartMarker: "another time zone"),
    );

    await startNextBridge();

    expect(await _isRunning(pid: harness), isTrue);
  });

  test("a process that reused the pid survives and its record is dropped", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    await _changeRecord(
      records: records,
      change: (record) => record.copyWith(startMarker: "Mon Jan  1 00:00:00 2024"),
    );

    await startNextBridge();

    expect(await _isRunning(pid: harness), isTrue);
    expect(await records.readAll(), isEmpty);
  });

  test("another program at the recorded pid and start time survives", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    await _changeRecord(
      records: records,
      change: (record) => record.copyWith(program: "claude"),
    );

    await startNextBridge();

    expect(await _isRunning(pid: harness), isTrue);
    expect(await records.readAll(), isEmpty);
  });

  test("a process whose start marker cannot be read survives", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    processes = _MarkerlessProcessRepository(target: harness, inner: processes);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isTrue);
  });

  test("a check that fails twice still ends the harness", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    processes = _FailingProcessRepository(failures: 2, inner: processes);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
  });

  test("a check that keeps failing signals nothing and keeps the record", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    processes = _FailingProcessRepository(failures: 3, inner: processes);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isTrue);
    expect((await records.readAll()).single.pid, harness);
  });

  test("a process that took over the pid of a listed command survives", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    final unrelated = await startBridge();
    processes = _ReusedPidProcessRepository(reused: unrelated.pid, inner: processes);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    expect(await _isRunning(pid: unrelated.pid), isTrue);
  });

  test("a harness that can't be ended is refused in its folder until it is gone", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    processes = _UnstoppableProcessRepository(inner: processes);
    final leftBehind = nextBridge();
    await leftBehind.endLeftBehindProcesses();

    // Every retry is refused, however many there are.
    for (var attempt = 0; attempt < 5; attempt++) {
      await expectLater(
        leftBehind.requireEnded(pluginId: "agent", directory: directory.path),
        throwsA(
          isA<LeftBehindHarnessException>().having(
            (refusal) => refusal.userFacingReason,
            "userFacingReason",
            "Test Agent is still running in this folder from before Sesori restarted, and it couldn't be stopped. "
                "Try again in a moment. If it keeps happening, restart the computer Sesori runs on.",
          ),
        ),
      );
    }
    await leftBehind.requireEnded(pluginId: "agent", directory: "/another/folder");
    await leftBehind.requireEnded(pluginId: "another-agent", directory: directory.path);
    expect((await records.readAll()).single.pid, harness);

    Process.killPid(harness, ProcessSignal.sigkill);
    await _waitUntil(() async => !await _isRunning(pid: harness));
    await leftBehind.requireEnded(pluginId: "agent", directory: directory.path);
    expect(await records.readAll(), isEmpty);
  });

  test("a prompt waits for the start's cleanup of its harness, which signals only once", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(
      bridge: bridge,
      script: "trap '' INT TERM; while :; do sleep 0.2; done",
      childCount: 0,
    );
    await killBridge(bridge);
    final signals = _SignalCountingProcessRepository(inner: processes);
    processes = signals;
    final leftBehind = nextBridge();
    final cleanup = leftBehind.endLeftBehindProcesses();
    await _waitUntil(() async => signals.graceful.contains(harness));

    await leftBehind.requireEnded(pluginId: "agent", directory: directory.path);

    expect(await _isRunning(pid: harness), isFalse);
    await cleanup;
    expect(signals.graceful.where((pid) => pid == harness), hasLength(1));
    expect(signals.forced.where((pid) => pid == harness), hasLength(1));
  });

  test("a harness that needs longer than a prompt waits ends on its own, and a retry goes through", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(
      bridge: bridge,
      script: "trap 'sleep 1; exit' INT; while :; do sleep 0.1; done",
      childCount: 0,
    );
    await killBridge(bridge);
    final signals = _SignalCountingProcessRepository(inner: processes);
    processes = signals;
    final leftBehind = nextBridge();
    final cleanup = leftBehind.endLeftBehindProcesses();
    await _waitUntil(() async => signals.graceful.contains(harness));

    var refusals = 0;
    Future<bool>? ended;
    await _waitUntil(() async {
      try {
        await _withShortTimers(
          factor: 40,
          body: () => leftBehind.requireEnded(pluginId: "agent", directory: directory.path),
        );
        return true;
      } on LeftBehindHarnessException catch (refusal) {
        refusals++;
        ended ??= refusal.ended;
        return false;
      }
    });

    expect(refusals, greaterThan(0));
    expect(await ended, isTrue);
    expect(await _isRunning(pid: harness), isFalse);
    await cleanup;
    expect(signals.graceful.where((pid) => pid == harness), hasLength(1));
    expect(signals.forced, isNot(contains(harness)));
  });

  test("a harness that could not be checked at start is ended before the next prompt", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    processes = _FailingProcessRepository(failures: 3, inner: processes);
    final leftBehind = nextBridge();
    await leftBehind.endLeftBehindProcesses();

    await leftBehind.requireEnded(pluginId: "agent", directory: directory.path);

    expect(await _isRunning(pid: harness), isFalse);
    expect(await records.readAll(), isEmpty);
  });

  test("a check that keeps failing locks nobody out", () async {
    final bridge = await startBridge();
    await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    processes = _FailingProcessRepository(failures: 6, inner: processes);
    final leftBehind = nextBridge();
    await leftBehind.endLeftBehindProcesses();

    await leftBehind.requireEnded(pluginId: "agent", directory: directory.path);

    expect(await records.readAll(), isEmpty);
  });

  test(
    "a harness seen running is refused when its end can't be confirmed, until the table can't be read at all",
    () async {
      final bridge = await startBridge();
      final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
      await killBridge(bridge);
      final table = _HangingProcessRepository(inner: processes);
      processes = table;
      final leftBehind = nextBridge();
      await leftBehind.endLeftBehindProcesses();
      table.hangsAfterSignal = true;
      Future<void> prompt() => _withShortTimers(
        factor: 4,
        body: () => leftBehind.requireEnded(pluginId: "agent", directory: directory.path),
      );

      await expectLater(prompt(), throwsA(isA<LeftBehindHarnessException>()));
      expect((await records.readAll()).single.pid, harness);

      // Once that attempt gave up, a prompt can't even see the process.
      await _waitUntil(() async {
        try {
          await prompt();
          return true;
        } on LeftBehindHarnessException {
          return false;
        }
      });
      expect(await records.readAll(), isEmpty);
    },
  );

  test("a process table that fails while ending a harness refuses it too", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    final table = _HangingProcessRepository(inner: processes);
    processes = table;
    final leftBehind = nextBridge();
    await leftBehind.endLeftBehindProcesses();
    table.failsAfterSignal = true;

    await expectLater(
      leftBehind.requireEnded(pluginId: "agent", directory: directory.path),
      throwsA(isA<LeftBehindHarnessException>()),
    );
    expect((await records.readAll()).single.pid, harness);
  });

  test("a process table that never answers locks nobody out", () async {
    final bridge = await startBridge();
    await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    await killBridge(bridge);
    final table = _HangingProcessRepository(inner: processes);
    processes = table;
    final leftBehind = nextBridge();
    await leftBehind.endLeftBehindProcesses();
    table.hangs = true;

    await _withShortTimers(
      factor: 4,
      body: () => leftBehind.requireEnded(pluginId: "agent", directory: directory.path),
    );

    expect(await records.readAll(), isEmpty);
  });

  test("another bridge's running harness refuses nothing", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    final leftBehind = nextBridge();
    await leftBehind.endLeftBehindProcesses();

    await leftBehind.requireEnded(pluginId: "agent", directory: directory.path);

    expect(await _isRunning(pid: harness), isTrue);
  });

  test("a shared helper keeps running with what runs below it", () async {
    final bridge = await startBridge();
    final (:harness, :children) = await startHarness(
      bridge: bridge,
      script: r"""
/bin/sh -c 'sleep 60 & echo $!; echo $$; wait' gateway --shared-helper &
wait""",
      childCount: 2,
      sharedHelperArguments: const {"--shared-helper"},
    );
    await killBridge(bridge);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    for (final child in children) {
      expect(await _isRunning(pid: child), isTrue);
    }
  });

  test("an unreadable list stops nothing, and the next harness is recorded again", () async {
    final file = File("${directory.path}/${HarnessProcessRepository.fileName}");
    for (final damaged in [
      utf8.encode('{"processes": [{"pid"'),
      const [0xff, 0xfe, 0x80],
    ]) {
      file.writeAsBytesSync(damaged);

      await startNextBridge();

      final bridge = await startBridge();
      final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
      expect((await records.readAll()).single.pid, harness);
      await killBridge(bridge);
      await startNextBridge();
      expect(await _isRunning(pid: harness), isFalse);
    }
  });

  test("after a normal stop the next start finds nothing to end", () async {
    final bridge = await startBridge();
    final (:harness, children: _) = await startHarness(bridge: bridge, script: "sleep 60; :", childCount: 0);
    Process.killPid(harness);
    await _waitUntil(() async => (await records.readAll()).isEmpty);
    await killBridge(bridge);
    // Any look at the process table would throw.
    processes = _ForbiddenProcessRepository();

    await startNextBridge();
  });

  test("the launched program is recognised however its launcher shows it", () {
    bool matches({required String program, required String commandLine}) =>
        HarnessProcessRecord(
          pluginId: "agent",
          workingDirectory: null,
          pid: 7,
          startMarker: "start",
          program: program,
          sharedHelperArguments: const [],
          bridgePid: 1,
          bridgeStartMarker: "start",
          bridgeExecutable: "sesori-bridge",
        ).matches(
          identity: ProcessIdentity(
            pid: 7,
            startMarker: "start",
            executablePath: null,
            commandLine: commandLine,
            ownerUser: null,
            capturedAt: DateTime.utc(2026),
          ),
        );

    // A native binary, Pi's title, a script launcher, Hermes's inline Python.
    expect(matches(program: "claude", commandLine: "/Users/me/.local/bin/claude -p --resume=1"), isTrue);
    expect(matches(program: "pi", commandLine: "pi"), isTrue);
    expect(matches(program: "copilot", commandLine: "node /opt/homebrew/bin/copilot --acp"), isTrue);
    expect(
      matches(program: "hermes", commandLine: "/x/python3 -I -c sys.path.insert(0, '/Users/me/.hermes/hermes-agent')"),
      isTrue,
    );
    // Hermes in a folder of the user's choice.
    expect(
      matches(program: "hermes", commandLine: "/x/python3 -I -c runpy.run_module('hermes_cli.main')"),
      isTrue,
    );
    expect(matches(program: "claude", commandLine: "node server.js"), isFalse);
    expect(matches(program: "pi", commandLine: "node /x/pipeline.js --api"), isFalse);
  });
}

Future<ProcessIdentity> _identityOf({required ProcessRepository processes, required int pid}) async =>
    await processes.inspectProcess(pid: pid) ?? fail("pid $pid is not running");

Future<void> _changeRecord({
  required HarnessProcessRepository records,
  required HarnessProcessRecord Function(HarnessProcessRecord record) change,
}) async => await records.add(record: change((await records.readAll()).single));

Future<void> _waitUntil(Future<bool> Function() condition) async {
  for (var attempt = 0; attempt < 50; attempt++) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  fail("condition not met in time");
}

Future<bool> _isRunning({required int pid}) async {
  final result = await Process.run("ps", ["-p", "$pid", "-o", "stat="]);
  final state = result.stdout.toString().trim();
  // An exited process can linger briefly as a zombie until its parent reaps it.
  return result.exitCode == 0 && state.isNotEmpty && !state.startsWith("Z");
}

/// Runs five times faster than real time, so the waits stay short.
class _FastClock() extends ServerClock {
  final DateTime _start = DateTime.now().toUtc();

  @override
  DateTime now() => _start.add(DateTime.now().toUtc().difference(_start) * 5);

  @override
  Future<void> delay({required Duration duration}) => super.delay(duration: duration ~/ 5);
}

/// Reads [_target] without its start marker, as an unreadable marker would.
class _MarkerlessProcessRepository({
  required final int _target,
  required final ProcessRepository _inner,
}) implements ProcessRepository {
  @override
  Future<ProcessIdentity?> inspectProcess({required int pid}) async {
    final identity = await _inner.inspectProcess(pid: pid);
    if (identity == null || pid != _target) return identity;
    return ProcessIdentity(
      pid: pid,
      startMarker: null,
      executablePath: identity.executablePath,
      commandLine: identity.commandLine,
      ownerUser: identity.ownerUser,
      capturedAt: identity.capturedAt,
    );
  }

  @override
  Object? noSuchMethod(Invocation invocation) => fail("unexpected ${invocation.memberName}");
}

/// Fails the first [_failures] process table reads.
class _FailingProcessRepository({
  required int failures,
  required super.inner,
}) extends _DelegatingProcessRepository {
  int _failures = failures;

  @override
  Future<ProcessIdentity?> inspectProcess({required int pid}) async {
    if (_failures-- > 0) throw const ProcessException("ps", [], "not now", 1);
    return await super.inspectProcess(pid: pid);
  }
}

/// Lists [_reused] as a descendant once, as if a command had just had that pid.
class _ReusedPidProcessRepository({
  required final int _reused,
  required super.inner,
}) extends _DelegatingProcessRepository {
  bool _listed = false;

  @override
  Future<List<int>> listDescendants({required int pid, required Set<String> sharedHelperArguments}) async {
    final descendants = await super.listDescendants(pid: pid, sharedHelperArguments: sharedHelperArguments);
    if (_listed) return descendants;
    _listed = true;
    return [_reused, ...descendants];
  }
}

class _SignalCountingProcessRepository({required super.inner}) extends _DelegatingProcessRepository {
  final List<int> graceful = [];
  final List<int> forced = [];

  @override
  Future<SignalResult> sendInterruptSignal({required int pid}) {
    graceful.add(pid);
    return super.sendInterruptSignal(pid: pid);
  }

  @override
  Future<SignalResult> sendGracefulSignal({required int pid}) {
    graceful.add(pid);
    return super.sendGracefulSignal(pid: pid);
  }

  @override
  Future<SignalResult> sendForceSignal({required int pid}) {
    forced.add(pid);
    return super.sendForceSignal(pid: pid);
  }
}

/// Delivers no signal, as if the process were stuck.
class _UnstoppableProcessRepository({required super.inner}) extends _DelegatingProcessRepository {
  @override
  Future<SignalResult> sendInterruptSignal({required int pid}) => sendGracefulSignal(pid: pid);

  @override
  Future<SignalResult> sendGracefulSignal({required int pid}) async =>
      _undelivered(pid: pid, requestedSignal: ShutdownSignal.graceful);

  @override
  Future<SignalResult> sendForceSignal({required int pid}) async =>
      _undelivered(pid: pid, requestedSignal: ShutdownSignal.force);

  SignalResult _undelivered({required int pid, required ShutdownSignal requestedSignal}) => SignalResult(
    pid: pid,
    requestedSignal: requestedSignal,
    deliveredSignal: ProcessSignal.sigterm,
    wasRequested: false,
    attemptedAt: DateTime.utc(2026),
  );
}

/// Delivers no signal, and can stop answering, either at once or after a signal.
class _HangingProcessRepository({required super.inner}) extends _UnstoppableProcessRepository {
  bool hangs = false;
  bool hangsAfterSignal = false;
  bool failsAfterSignal = false;
  bool _fails = false;

  @override
  Future<ProcessIdentity?> inspectProcess({required int pid}) {
    if (hangs) return Completer<ProcessIdentity?>().future;
    if (_fails) throw const ProcessException("ps", [], "not now", 1);
    return super.inspectProcess(pid: pid);
  }

  @override
  Future<SignalResult> sendGracefulSignal({required int pid}) {
    hangs = hangsAfterSignal;
    _fails = failsAfterSignal;
    return super.sendGracefulSignal(pid: pid);
  }
}

/// Runs [body] with every timer [factor] times as fast, so timeouts pass
/// quickly while keeping their proportions.
Future<void> _withShortTimers({required int factor, required Future<void> Function() body}) => runZoned(
  body,
  zoneSpecification: ZoneSpecification(
    createTimer: (self, parent, zone, duration, callback) => parent.createTimer(zone, duration ~/ factor, callback),
  ),
);

class _DelegatingProcessRepository({required final ProcessRepository _inner}) implements ProcessRepository {
  @override
  Future<ProcessIdentity?> inspectProcess({required int pid}) => _inner.inspectProcess(pid: pid);

  @override
  Future<List<int>> listDescendants({required int pid, required Set<String> sharedHelperArguments}) =>
      _inner.listDescendants(pid: pid, sharedHelperArguments: sharedHelperArguments);

  @override
  Future<SignalResult> sendInterruptSignal({required int pid}) => _inner.sendInterruptSignal(pid: pid);

  @override
  Future<SignalResult> sendGracefulSignal({required int pid}) => _inner.sendGracefulSignal(pid: pid);

  @override
  Future<SignalResult> sendForceSignal({required int pid}) => _inner.sendForceSignal(pid: pid);

  @override
  Object? noSuchMethod(Invocation invocation) => fail("unexpected ${invocation.memberName}");
}

class _ForbiddenProcessRepository() implements ProcessRepository {
  @override
  Object? noSuchMethod(Invocation invocation) => fail("unexpected ${invocation.memberName}");
}
