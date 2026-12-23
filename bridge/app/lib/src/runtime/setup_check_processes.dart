import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Runs the harnesses' setup checks and can end them: a check may still run
/// when the bridge stops. Ends only the processes it started itself, not what
/// those left running, such as a harness's own background service.
class SetupCheckProcesses({required final HostProcessService _processes}) extends HostProcessService {
  final Set<int> _running = {};
  bool _ended = false;

  /// Runs one harness's whole [check], and throws a [TimeoutException] when it
  /// takes longer than [limit]. The processes it still runs are ended then, and
  /// it can't start another.
  Future<T> run<T>({
    required Duration limit,
    required Future<T> Function(HostProcessService processes) check,
  }) async {
    final own = SetupCheckProcesses(processes: this);
    try {
      return await check(own).timeout(limit);
    } on TimeoutException {
      unawaited(own.end());
      rethrow;
    }
  }

  Future<void> end() async {
    _ended = true;
    await Future.wait([for (final pid in _running) _processes.signalForce(pid: pid)]);
  }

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
    if (_ended) throw StateError("The setup check was ended.");
    final process = await _processes.spawn(
      executable: executable,
      arguments: arguments,
      environment: environment,
      workingDirectory: workingDirectory,
      runInShell: runInShell,
      includeParentEnvironment: includeParentEnvironment,
      lifetime: lifetime,
    );
    _running.add(process.pid);
    unawaited(process.exitCode.whenComplete(() => _running.remove(process.pid)));
    if (_ended) await _processes.signalForce(pid: process.pid);
    return process;
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) => _processes.inspect(pid: pid);

  @override
  Future<SignalResult> signalGraceful({required int pid}) => _processes.signalGraceful(pid: pid);

  @override
  Future<SignalResult> signalForce({required int pid}) => _processes.signalForce(pid: pid);
}
