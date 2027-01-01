import "dart:async";
import "dart:io" as io;

import "package:path/path.dart" as path;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        HostProcessService,
        Log,
        ProcessEndsWithBridge,
        ProcessIdentity,
        ProcessLifetime,
        ProcessUser,
        ServerClock,
        ShutdownSignal,
        SignalResult,
        SpawnedProcess;

import "../models/harness_process_record.dart";
import "../repositories/harness_process_repository.dart";
import "../repositories/process_repository.dart";
import "local_addresses_environment.dart";

/// Spawn seam for [BridgeHostProcessService]; production passes
/// `io.Process.start`. Unlike `OpenCodeProcessStarter` it carries
/// [workingDirectory], which the host contract requires.
typedef HostProcessStarter = Future<io.Process> Function(
  String executable,
  List<String> arguments, {
  Map<String, String>? environment,
  String? workingDirectory,
  bool runInShell,
  required bool includeParentEnvironment,
});

class BridgeHostProcessService({
  required final HostProcessStarter _processStarter,
  required final ProcessRepository _processRepository,
  required final HarnessProcessRepository _harnessProcessRepository,
  required final ProcessIdentity _currentBridge,

  /// The plugin whose sessions the children run, or null for setup checks and
  /// sign-ins.
  required final String? _pluginId,
  required final ServerClock _clock,
  required final ProcessUser? _currentUser,
  required final bool _isWindows,

  /// The bridge's own environment, which children inherit unless told not to.
  required final Map<String, String> _bridgeEnvironment,
}) implements HostProcessService {
  /// Running children spawned with [ProcessLifetime.endsWithBridge] that the
  /// bridge stops as a tree itself, each with its shared-helper arguments:
  /// every such child on POSIX, and on Windows those that declare shared
  /// helpers. Signalling one also signals its descendants, which a harness can
  /// leave behind when it exits (tool commands, detached helpers), except the
  /// shared helpers and what runs below them. Other Windows children are in
  /// the job object and their signals end the whole tree.
  final Map<int, Set<String>> _treeOwners = <int, Set<String>>{};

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
    final localAddresses = localAddressesEnvironment(
      environment: {if (includeParentEnvironment) ..._bridgeEnvironment, ...?environment},
    );
    final childEnvironment = localAddresses.isEmpty ? environment : {...?environment, ...localAddresses};
    // A Windows child that shares helpers stays out of the job object, which
    // would otherwise end those helpers with the bridge.
    final startInJob = _isWindows && lifetime is ProcessEndsWithBridge && lifetime.sharedHelperArguments.isEmpty;
    final process = startInJob
        ? await _startEndingWithBridge(
            executable: executable,
            arguments: arguments,
            environment: childEnvironment,
            workingDirectory: workingDirectory,
            runInShell: runInShell,
            includeParentEnvironment: includeParentEnvironment,
          )
        : await _processStarter(
            executable,
            arguments,
            environment: childEnvironment,
            workingDirectory: workingDirectory,
            runInShell: runInShell,
            includeParentEnvironment: includeParentEnvironment,
          );
    if (lifetime case ProcessEndsWithBridge(:final sharedHelperArguments) when !startInJob) {
      final pid = process.pid;
      _treeOwners[pid] = sharedHelperArguments;
      unawaited(process.exitCode.whenComplete(() => _treeOwners.remove(pid)));
    }

    final spawnIdentity = ProcessIdentity(
      pid: process.pid,
      startMarker: null,
      executablePath: executable,
      commandLine: [executable, ...arguments].join(" "),
      ownerUser: _currentUser,
      capturedAt: _clock.now(),
    );

    final inspectedIdentity = await _inspectSpawned(pid: process.pid);
    if (lifetime case ProcessEndsWithBridge(:final sharedHelperArguments) when !_isWindows) {
      await _recordHarnessProcess(
        process: process,
        startMarker: inspectedIdentity?.startMarker,
        executable: executable,
        workingDirectory: workingDirectory,
        sharedHelperArguments: sharedHelperArguments,
      );
    }

    return _HostSpawnedProcess(
      process: process,
      identity: _resolveSpawnedIdentity(
        spawnIdentity: spawnIdentity,
        inspectedIdentity: inspectedIdentity,
        spawnedExecutable: executable,
        arguments: arguments,
      ),
    );
  }

  /// Remembers a POSIX child on disk until it exits, so the next bridge can end
  /// it when this one is killed. [spawn] returns only after the write, so
  /// nothing sends work to a child that is not recorded yet. A child that
  /// cannot be recorded still runs: that only matters if the bridge is also
  /// killed, while failing the spawn would stop the user's work now.
  Future<void> _recordHarnessProcess({
    required io.Process process,
    required String? startMarker,
    required String executable,
    required String? workingDirectory,
    required Set<String> sharedHelperArguments,
  }) async {
    final bridgeStartMarker = _currentBridge.startMarker;
    if (startMarker == null || bridgeStartMarker == null) {
      Log.w("Pid ${process.pid} ($executable) has no start marker, so a killed bridge would leave it running");
      return;
    }
    final record = HarnessProcessRecord(
      pid: process.pid,
      pluginId: _pluginId,
      workingDirectory: workingDirectory,
      startMarker: startMarker,
      program: path.basename(executable),
      sharedHelperArguments: sharedHelperArguments.toList(),
      bridgePid: _currentBridge.pid,
      bridgeStartMarker: bridgeStartMarker,
      bridgeExecutable: _currentBridge.executablePath,
    );
    try {
      await _harnessProcessRepository.add(record: record);
      unawaited(process.exitCode.whenComplete(() => _forgetHarnessProcess(record: record)));
    } on Object catch (error, stackTrace) {
      Log.w("Could not record pid ${process.pid}; a killed bridge would leave it running", error, stackTrace);
    }
  }

  Future<void> _forgetHarnessProcess({required HarnessProcessRecord record}) async {
    try {
      await _harnessProcessRepository.remove(records: {record});
    } on Object catch (error, stackTrace) {
      Log.w("Could not drop the record of pid ${record.pid}; the next bridge start does", error, stackTrace);
    }
  }

  /// Windows only. Starts the process inside the bridge's job object, so it
  /// and anything it starts end with the bridge. When that fails the process
  /// still runs: it starts normally and is bound right after, and a runtime
  /// the shell launched in between stays outside the job.
  Future<io.Process> _startEndingWithBridge({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
  }) async {
    try {
      return _processRepository.startBoundToBridgeLifetime(
        executable: executable,
        arguments: arguments,
        environment: environment,
        workingDirectory: workingDirectory,
        runInShell: runInShell,
        includeParentEnvironment: includeParentEnvironment,
      );
    } on Object catch (error, stackTrace) {
      // Like the bind, starting inside the job is best effort and must not
      // fail a spawn that a normal start can still serve.
      Log.w(
        "Could not start $executable inside the bridge's job object; binding it after a normal start",
        error,
        stackTrace,
      );
    }
    final process = await _processStarter(
      executable,
      arguments,
      environment: environment,
      workingDirectory: workingDirectory,
      runInShell: runInShell,
      includeParentEnvironment: includeParentEnvironment,
    );
    _processRepository.bindToBridgeLifetime(pid: process.pid);
    return process;
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) {
    return _processRepository.inspectProcess(pid: pid);
  }

  @override
  Future<SignalResult> signalGraceful({required int pid}) {
    return _signalWithDescendants(pid: pid, requestedSignal: .graceful, send: _processRepository.sendGracefulSignal);
  }

  @override
  Future<SignalResult> signalForce({required int pid}) {
    return _signalWithDescendants(pid: pid, requestedSignal: .force, send: _processRepository.sendForceSignal);
  }

  /// Signals the descendants [pid] has right now and [pid] itself, so a
  /// harness tree cannot outlive its root. Callers wait only for the root to
  /// exit, so on Windows and by force it goes last: by then the rest is
  /// already signalled. A graceful POSIX stop tells the root first, and the
  /// rest before its exit can be seen: a harness whose command ends before it
  /// knows about the stop takes that for the command's own end, and the shell
  /// around the command goes on with its next one (seen with Claude Code).
  Future<SignalResult> _signalWithDescendants({
    required int pid,
    required ShutdownSignal requestedSignal,
    required Future<SignalResult> Function({required int pid}) send,
  }) async {
    final sharedHelperArguments = _treeOwners[pid];
    if (sharedHelperArguments == null) return await send(pid: pid);
    final descendants = await _descendantsOf(pid: pid, sharedHelperArguments: sharedHelperArguments);
    // `taskkill /T` would also end the shared helpers, so Windows kills each
    // process on its own.
    Future<SignalResult> signalOne({required int pid}) =>
        _isWindows ? _processRepository.killWindowsProcess(pid: pid, requestedSignal: requestedSignal) : send(pid: pid);
    Future<void> signalDescendants() async {
      for (final descendant in descendants) {
        try {
          await signalOne(pid: descendant);
        } on Object catch (error, stackTrace) {
          Log.w("Could not signal pid $descendant, a descendant of pid $pid", error, stackTrace);
        }
      }
    }

    if (requestedSignal == ShutdownSignal.graceful && !_isWindows) {
      try {
        return await signalOne(pid: pid);
      } finally {
        await signalDescendants();
      }
    }
    await signalDescendants();
    return await signalOne(pid: pid);
  }

  Future<List<int>> _descendantsOf({required int pid, required Set<String> sharedHelperArguments}) async {
    try {
      return await _processRepository.listDescendants(pid: pid, sharedHelperArguments: sharedHelperArguments);
    } on Object catch (error, stackTrace) {
      Log.w("Could not list the descendants of pid $pid; signalling only the process itself", error, stackTrace);
      return const <int>[];
    }
  }

  Future<ProcessIdentity?> _inspectSpawned({required int pid}) async {
    try {
      return await _processRepository.inspectProcess(pid: pid);
    } on Object catch (error, stackTrace) {
      // The child is already running and only the returned handle lets the
      // caller stop it, so nothing thrown by the process-table read — Errors
      // included — may fail the spawn. Fall back to the partial spawn-time
      // identity.
      Log.w("Post-spawn identity inspection failed for pid $pid", error, stackTrace);
      return null;
    }
  }

  ProcessIdentity _resolveSpawnedIdentity({
    required ProcessIdentity spawnIdentity,
    required ProcessIdentity? inspectedIdentity,
    required String spawnedExecutable,
    required List<String> arguments,
  }) {
    if (inspectedIdentity != null &&
        _matchesSpawnedIdentity(
          spawnIdentity: spawnIdentity,
          spawnedExecutable: spawnedExecutable,
          inspectedIdentity: inspectedIdentity,
          arguments: arguments,
        )) {
      return inspectedIdentity;
    }
    return spawnIdentity;
  }

  bool _matchesSpawnedIdentity({
    required ProcessIdentity spawnIdentity,
    required String spawnedExecutable,
    required ProcessIdentity inspectedIdentity,
    required List<String> arguments,
  }) {
    if (inspectedIdentity.pid != spawnIdentity.pid) {
      return false;
    }

    if (_isWindows && _isWindowsImageNameOnlyCommandLine(inspectedIdentity.commandLine)) {
      return _samePath(actual: inspectedIdentity.executablePath, expected: spawnedExecutable);
    }

    final inspectedCommandLine = inspectedIdentity.commandLine;
    final spawnCommandLine = spawnIdentity.commandLine;
    if (inspectedCommandLine == spawnCommandLine) {
      return true;
    }

    // The executable part of the live command line can differ from what we
    // spawned while the arguments stay ours: an interpreter shim (a
    // `#!/usr/bin/env node` script) shows as `node <shim> <args>`, and a
    // launcher that execs its native binary in the same pid shows as
    // `<native> <args>`. This is the pid we just spawned, so ending with our
    // exact arguments is enough to adopt the identity and its start marker.
    // Without the marker the ownership record never re-matches the child, so
    // the bridge could not stop it and its port would leak.
    final spawnArguments = arguments.join(" ");
    return spawnArguments.isNotEmpty && inspectedCommandLine.endsWith(" $spawnArguments");
  }

  bool _samePath({required String? actual, required String expected}) {
    if (actual == null) {
      return false;
    }

    if (_isWindows) {
      final normalizedActual = _normalizeWindowsPath(actual);
      final normalizedExpected = _normalizeWindowsPath(expected);
      if (normalizedActual == normalizedExpected) {
        return true;
      }

      return _windowsPathBasename(normalizedActual) == _windowsPathBasename(normalizedExpected);
    }

    return actual == expected;
  }

  bool _isWindowsImageNameOnlyCommandLine(String commandLine) {
    return commandLine.isNotEmpty && !commandLine.contains(" ") && !commandLine.contains("\t");
  }

  String _normalizeWindowsPath(String path) {
    var normalized = path.replaceAll("/", String.fromCharCode(92));
    if (normalized.toLowerCase().endsWith(".exe")) {
      normalized = normalized.substring(0, normalized.length - 4);
    }
    return normalized.toLowerCase();
  }

  String _windowsPathBasename(String path) {
    final segments = path.split(RegExp(r"[\\/]+"));
    return segments.isEmpty ? path : segments.last;
  }
}

class _HostSpawnedProcess({
  required final io.Process _process,
  @override required final ProcessIdentity identity,
}) implements SpawnedProcess {
  @override
  int get pid => _process.pid;

  @override
  io.IOSink get stdin => _process.stdin;

  @override
  Stream<List<int>> get stdout => _process.stdout;

  @override
  Stream<List<int>> get stderr => _process.stderr;

  @override
  Future<int> get exitCode => _process.exitCode;
}
