import "dart:async";
import "dart:io";

abstract interface class StreamingProcess() {
  int get pid;

  Stream<List<int>> get stdout;

  Stream<List<int>> get stderr;

  Future<int> get exitCode;

  /// Ends the process's input, so a command that reads it sees end of file
  /// instead of waiting.
  Future<void> closeStdin();

  bool kill();
}

/// Runs a process whose output must be consumed incrementally, while owning
/// spawn, timeout, and final cleanup at the Foundation boundary.
class const StreamingProcessRunner() {
  /// Kills the process and throws a `TimeoutException` when [operation] has
  /// not ended after [timeout]; null leaves ending it to [operation].
  Future<T> run<T>({
    required String executable,
    required List<String> arguments,
    required Future<T> Function({required StreamingProcess process}) operation,
    required String? workingDirectory,
    required Map<String, String>? environment,
    Duration? timeout = const Duration(seconds: 15),
  }) async {
    final ioProcess = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
    );
    final process = _IoStreamingProcess(ioProcess);
    try {
      if (timeout == null) return await operation(process: process);
      return await operation(process: process).timeout(
        timeout,
        onTimeout: () {
          process.kill();
          throw TimeoutException("$executable timed out after $timeout", timeout);
        },
      );
    } finally {
      process.kill();
    }
  }
}

final class _IoStreamingProcess(final Process _process) implements StreamingProcess {
  @override
  int get pid => _process.pid;

  @override
  Stream<List<int>> get stdout => _process.stdout;

  @override
  Stream<List<int>> get stderr => _process.stderr;

  @override
  Future<int> get exitCode => _process.exitCode;

  @override
  Future<void> closeStdin() => _process.stdin.close();

  @override
  bool kill() => _process.kill();
}
