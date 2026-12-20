import "dart:async";
import "dart:io";

/// Runs shell commands with automatic subprocess cleanup on timeout.
///
/// Production code uses the default implementation which spawns real processes
/// via [Process.start] and kills them on timeout. Tests create a class that
/// `implements ProcessRunner` and override [run].
class ProcessRunner() {
  /// The children of [run] still running.
  final Set<Process> _running = {};
  bool _closed = false;

  Future<ProcessResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (_closed) throw ProcessException(executable, arguments, "The bridge is shutting down");
    final process = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
    );
    // Closed while the child was starting: it ends like one that was running.
    if (_closed) process.kill();
    _running.add(process);
    try {
      final (exitCode, stdout, stderr) =
          await (
            process.exitCode,
            process.stdout.transform(const SystemEncoding().decoder).join(),
            process.stderr.transform(const SystemEncoding().decoder).join(),
          ).wait.timeout(
            timeout,
            onTimeout: () {
              process.kill();
              throw TimeoutException("$executable timed out after $timeout", timeout);
            },
          );
      return ProcessResult(process.pid, exitCode, stdout, stderr);
    } finally {
      _running.remove(process);
    }
  }

  /// Kills every child of [run] still running or starting, so none outlives
  /// the bridge: a child keeps running after this process exits. Each such
  /// [run] then ends with the killed child's exit code, and every later [run]
  /// throws a [ProcessException].
  void close() {
    _closed = true;
    for (final process in _running) {
      process.kill();
    }
  }

  /// Spawns [executable] and returns its pid without waiting for it to exit.
  ///
  /// The child runs with [ProcessStartMode.inheritStdio] so it attaches to the
  /// same terminal and keeps running after this process exits. Throws if the
  /// process cannot be started.
  Future<int> startDetached({
    required String executable,
    required List<String> arguments,
  }) async {
    final process = await Process.start(
      executable,
      arguments,
      mode: ProcessStartMode.inheritStdio,
    );
    return process.pid;
  }
}
