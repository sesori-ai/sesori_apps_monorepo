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
      processStarter: Process.start,
      processRepository: processes,
      harnessProcessRepository: records,
      currentBridge: await _identityOf(processes: processes, pid: bridge.pid),
      clock: const ServerClock(),
      currentUser: null,
      isWindows: false,
    );
    final harness = await host.spawn(
      executable: executable ?? "/bin/sh",
      arguments: executable == null ? ["-c", script, "test-harness"] : const [],
      environment: null,
      workingDirectory: null,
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

  Future<void> startNextBridge() => LeftBehindProcessService(
    harnessProcessRepository: records,
    processRepository: processes,
    clock: _FastClock(),
  ).endLeftBehindProcesses();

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
          r"sleep 60 & command=$!; trap 'kill $command; exit' TERM; echo $command; wait $command; "
          "echo > '${carriedOn.path}'; sleep 60",
      childCount: 1,
    );
    await killBridge(bridge);

    await startNextBridge();

    expect(await _isRunning(pid: harness), isFalse);
    expect(await _isRunning(pid: children.single), isFalse);
    expect(carriedOn.existsSync(), isFalse);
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
      script: r"trap '' TERM; (while :; do sleep 0.2; done) & echo $!; while :; do sleep 0.2; done",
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

class _DelegatingProcessRepository({required final ProcessRepository _inner}) implements ProcessRepository {
  @override
  Future<ProcessIdentity?> inspectProcess({required int pid}) => _inner.inspectProcess(pid: pid);

  @override
  Future<List<int>> listDescendants({required int pid, required Set<String> sharedHelperArguments}) =>
      _inner.listDescendants(pid: pid, sharedHelperArguments: sharedHelperArguments);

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
