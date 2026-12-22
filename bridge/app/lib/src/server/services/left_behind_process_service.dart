import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/harness_process_record.dart";
import "../repositories/harness_process_repository.dart";
import "../repositories/process_repository.dart";

/// Ends harness processes whose bridge died without stopping them (a crash or
/// `kill -9`), so none keeps working next to the one this bridge starts.
class LeftBehindProcessService({
  required final HarnessProcessRepository _harnessProcessRepository,
  required final ProcessRepository _processRepository,
  required final ServerClock _clock,
}) {
  static const Duration _exitPollInterval = Duration(milliseconds: 100);

  /// As long as a harness server gets in a normal stop. After that it is
  /// forced, since what still runs could change files next to the session the
  /// new bridge resumes.
  static const Duration _gracefulExitWait = Duration(seconds: 10);
  static const Duration _commandExitWait = Duration(seconds: 2);
  static const Duration _forcedExitWait = Duration(seconds: 2);

  /// A single failed look at the process table must not leave a process behind.
  static const int _checkAttempts = 3;
  static const Duration _checkRetryDelay = Duration(seconds: 1);
  static const Duration _checkTimeout = Duration(seconds: 3);

  /// Bounds how long the bridge start waits. All waits and a check that has to
  /// be repeated fit into it.
  static const Duration _deadline = Duration(seconds: 20);

  /// Call before any plugin starts. Never throws and never waits longer than
  /// [_deadline].
  Future<void> endLeftBehindProcesses() async {
    try {
      await _endAll().timeout(_deadline);
    } on Object catch (error, stackTrace) {
      Log.w("Could not finish ending the harness processes an earlier bridge left behind", error, stackTrace);
    }
  }

  Future<void> _endAll() async {
    final records = await _harnessProcessRepository.readAll();
    if (records.isEmpty) return;
    final settled = await Future.wait([
      for (final record in records) _settle(record: record).then((settled) => settled ? record : null),
    ]);
    await _harnessProcessRepository.remove(records: settled.nonNulls.toSet());
  }

  /// Whether [record] is done with: its process is gone, or was never provably
  /// ours. Otherwise the record stays for the next start.
  Future<bool> _settle({required HarnessProcessRecord record}) async {
    try {
      final process = await _inspect(pid: record.pid);
      if (process == null) return true;
      if (!record.matches(identity: process)) {
        Log.i("Leaving pid ${record.pid} alone: it is not the ${record.program} an earlier bridge started");
        return true;
      }
      if (await _isBridgeRunning(record: record)) {
        Log.i("Leaving pid ${record.pid} alone: its bridge, pid ${record.bridgePid}, is still running");
        return false;
      }
      return await _end(record: record, process: process);
    } on Object catch (error, stackTrace) {
      Log.w("Could not end pid ${record.pid} (${record.program}), left by an earlier bridge", error, stackTrace);
      return false;
    }
  }

  /// A start marker can read differently for the same process after a clock or
  /// time zone change, so a bridge at that pid running the recorded program
  /// also counts as running.
  Future<bool> _isBridgeRunning({required HarnessProcessRecord record}) async {
    final bridge = await _inspect(pid: record.bridgePid);
    return bridge != null &&
        (bridge.startMarker == record.bridgeStartMarker || bridge.executablePath == record.bridgeExecutable);
  }

  /// Ends [process] and what it runs, except its shared helpers. The commands
  /// are captured before the first signal, because one whose parent exits can no
  /// longer be found through it. [process] goes first and usually ends its own
  /// commands: with a command ended before it, it would carry on its turn with
  /// that result, next to the session the new bridge resumes.
  Future<bool> _end({required HarnessProcessRecord record, required ProcessIdentity process}) async {
    Log.w("Ending pid ${record.pid} (${record.program}): the bridge that started it is gone");
    final commands = await _descendantsOf(record: record, process: process);
    final running = [
      ...await _stop(processes: [process], gracefulWait: _gracefulExitWait),
      ...await _stop(processes: commands, gracefulWait: _commandExitWait),
    ];
    if (running.isEmpty) return true;
    Log.e("Pids ${running.map((member) => member.pid).join(", ")}, left by an earlier bridge, did not end");
    return false;
  }

  /// Asks [processes] to end, forces what is left after [gracefulWait] and
  /// returns what still runs. Each is checked again right before a signal, so a
  /// reused pid is never hit.
  Future<List<ProcessIdentity>> _stop({
    required List<ProcessIdentity> processes,
    required Duration gracefulWait,
  }) async {
    for (final process in processes) {
      if (await _isRunning(process: process)) await _processRepository.sendGracefulSignal(pid: process.pid);
    }
    final running = await _awaitExit(processes: processes, wait: gracefulWait);
    for (final process in running) {
      if (await _isRunning(process: process)) await _processRepository.sendForceSignal(pid: process.pid);
    }
    return await _awaitExit(processes: running, wait: _forcedExitWait);
  }

  /// Listed before and after reading the identities, with [process] still
  /// running at the end: a pid another process took over in between is not a
  /// descendant both times.
  Future<List<ProcessIdentity>> _descendantsOf({
    required HarnessProcessRecord record,
    required ProcessIdentity process,
  }) async {
    Future<List<int>> list() => _check(
      read: () => _processRepository.listDescendants(
        pid: record.pid,
        sharedHelperArguments: record.sharedHelperArguments.toSet(),
      ),
    );
    final identities = await Future.wait((await list()).map((pid) => _inspect(pid: pid)));
    final stillDescendants = (await list()).toSet();
    if (!await _isRunning(process: process)) return const [];
    return identities.nonNulls.where((identity) => stillDescendants.contains(identity.pid)).toList();
  }

  /// The [processes] still running after at most [wait].
  Future<List<ProcessIdentity>> _awaitExit({required List<ProcessIdentity> processes, required Duration wait}) async {
    var running = processes;
    final until = _clock.now().add(wait);
    while (running.isNotEmpty && _clock.now().isBefore(until)) {
      await _clock.delay(duration: _exitPollInterval);
      final checks = await Future.wait(running.map((process) => _isRunning(process: process)));
      running = [
        for (final (index, isRunning) in checks.indexed)
          if (isRunning) running[index],
      ];
    }
    return running;
  }

  Future<bool> _isRunning({required ProcessIdentity process}) async {
    final live = await _inspect(pid: process.pid);
    return live != null && process.startMarker != null && live.startMarker == process.startMarker;
  }

  Future<ProcessIdentity?> _inspect({required int pid}) =>
      _check(read: () => _processRepository.inspectProcess(pid: pid));

  Future<T> _check<T>({required Future<T> Function() read}) async {
    for (var attempt = 1; ; attempt++) {
      try {
        return await read().timeout(_checkTimeout);
      } on Object catch (error, stackTrace) {
        if (attempt == _checkAttempts) rethrow;
        Log.w("Reading the process table failed (attempt $attempt)", error, stackTrace);
        await _clock.delay(duration: _checkRetryDelay);
      }
    }
  }
}
