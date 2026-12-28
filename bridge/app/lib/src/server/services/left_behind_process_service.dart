import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/harness_process_record.dart";
import "../models/left_behind_harness_exception.dart";
import "../repositories/harness_process_repository.dart";
import "../repositories/process_repository.dart";

/// What became of a recorded process. After [done] its record has served; with
/// [bridgeRunning] it belongs to another bridge; [running] could not be ended.
enum _Outcome() {
  done,
  bridgeRunning,
  running,
}

/// Ends harness processes whose bridge died without stopping them (a crash or
/// `kill -9`), so none keeps working next to the one this bridge starts.
class LeftBehindProcessService({
  required final HarnessProcessRepository _harnessProcessRepository,
  required final ProcessRepository _processRepository,
  required final ServerClock _clock,

  /// The display name of each harness by its plugin id.
  required final Map<String, String> _harnessNames,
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

  /// Bounds only how long the bridge start waits. All waits and a check that has to
  /// be repeated fit into it.
  static const Duration _deadline = Duration(seconds: 20);

  /// Bounds what one prompt waits for. Ending a harness and its commands by
  /// force can take longer: the prompt is refused then, and a retry joins.
  static const Duration _sendDeadline = Duration(seconds: 8);

  /// The records of dead bridges whose process is not known to have ended.
  final Set<HarnessProcessRecord> _unended = {};

  /// What is being ended right now, so nothing is signalled by two at once.
  final Map<HarnessProcessRecord, Future<_Outcome>> _settling = {};

  /// Those of [_settling] whose process was seen running and is ours.
  final Set<HarnessProcessRecord> _ending = {};

  /// Call before any plugin starts. Never throws. Returns after [_deadline] at
  /// the latest; what is not done by then goes on in the background, so the
  /// old harness still ends.
  Future<void> endLeftBehindProcesses() async {
    try {
      await _endAll().timeout(_deadline);
    } on Object catch (error, stackTrace) {
      Log.w("Could not finish ending the harness processes an earlier bridge left behind", error, stackTrace);
    }
  }

  Future<void> _endAll() async {
    final records = await _harnessProcessRepository.readAll();
    _unended.addAll(records);
    await Future.wait(records.map((record) => _endAtStart(record: record)));
  }

  Future<void> _endAtStart({required HarnessProcessRecord record}) async {
    try {
      final outcome = await _settle(record: record, gracefulWait: _gracefulExitWait);
      if (outcome != _Outcome.running) _unended.remove(record);
      if (outcome == _Outcome.done) await _drop(record: record);
    } on Object catch (error, stackTrace) {
      Log.w("Could not end pid ${record.pid} (${record.program}), left by an earlier bridge", error, stackTrace);
    }
  }

  /// Tries once more to end what an earlier bridge left of [pluginId] in
  /// [directory], and throws a [LeftBehindHarnessException] while it still runs,
  /// so no second process joins it there. When it was seen running but its end
  /// can't be confirmed in time, that counts as still running. When it can't
  /// be checked at all, its record is dropped instead: a failing check must
  /// not lock anyone out.
  Future<void> requireEnded({required String pluginId, required String directory}) async {
    final records = _unended.where(
      (record) => record.pluginId == pluginId && record.workingDirectory == directory,
    );
    for (final record in records.toList()) {
      final attempt = _settle(record: record, gracefulWait: _forcedExitWait);
      _Outcome outcome;
      try {
        outcome = await attempt.timeout(
          _sendDeadline,
          onTimeout: () => _ending.contains(record)
              ? _Outcome.running
              : throw TimeoutException("The process table did not answer", _sendDeadline),
        );
      } on Object catch (error, stackTrace) {
        Log.e("Could not check pid ${record.pid}, left by an earlier bridge; going on without", error, stackTrace);
        outcome = _Outcome.done;
      }
      if (outcome == _Outcome.running) {
        throw LeftBehindHarnessException(
          userFacingReason:
              "${_harnessNames[pluginId] ?? pluginId} is still running in this folder from before Sesori restarted, "
              "and it couldn't be stopped. Try again in a moment. If it keeps happening, restart the computer Sesori "
              "runs on.",
          ended: attempt.then((settled) => settled != _Outcome.running),
        );
      }
      _unended.remove(record);
      if (outcome == _Outcome.done) await _drop(record: record);
    }
  }

  Future<void> _drop({required HarnessProcessRecord record}) async {
    try {
      await _harnessProcessRepository.remove(records: {record});
    } on Object catch (error, stackTrace) {
      Log.w("Could not drop the record of pid ${record.pid}", error, stackTrace);
    }
  }

  /// Ends the process of [record] when it is provably ours and its bridge is
  /// gone, or joins the attempt already under way. Throws when the process
  /// table can't be read.
  Future<_Outcome> _settle({required HarnessProcessRecord record, required Duration gracefulWait}) =>
      _settling[record] ??= _settleNow(record: record, gracefulWait: gracefulWait).whenComplete(() {
        _settling.remove(record);
        _ending.remove(record);
      });

  Future<_Outcome> _settleNow({required HarnessProcessRecord record, required Duration gracefulWait}) async {
    final process = await _inspect(pid: record.pid);
    if (process == null) return _Outcome.done;
    if (!record.matches(identity: process)) {
      Log.i("Leaving pid ${record.pid} alone: it is not the ${record.program} an earlier bridge started");
      return _Outcome.done;
    }
    if (await _isBridgeRunning(record: record)) {
      Log.i("Leaving pid ${record.pid} alone: its bridge, pid ${record.bridgePid}, is still running");
      return _Outcome.bridgeRunning;
    }
    _ending.add(record);
    try {
      final ended = await _end(record: record, process: process, gracefulWait: gracefulWait);
      return ended ? _Outcome.done : _Outcome.running;
    } on Object catch (error, stackTrace) {
      Log.e("Could not confirm that pid ${record.pid}, left by an earlier bridge, ended", error, stackTrace);
      return _Outcome.running;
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
  Future<bool> _end({
    required HarnessProcessRecord record,
    required ProcessIdentity process,
    required Duration gracefulWait,
  }) async {
    Log.w("Ending pid ${record.pid} (${record.program}): the bridge that started it is gone");
    final commands = await _descendantsOf(record: record, process: process);
    final running = [
      // Claude Code saves the reply it is writing on an interrupt, but drops it
      // on a graceful signal.
      ...await _stop(
        processes: [process],
        askToEnd: _processRepository.sendInterruptSignal,
        gracefulWait: gracefulWait,
      ),
      ...await _stop(
        processes: commands,
        askToEnd: _processRepository.sendGracefulSignal,
        gracefulWait: _commandExitWait,
      ),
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
    required Future<SignalResult> Function({required int pid}) askToEnd,
    required Duration gracefulWait,
  }) async {
    for (final process in processes) {
      if (await _isRunning(process: process)) await askToEnd(pid: process.pid);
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
