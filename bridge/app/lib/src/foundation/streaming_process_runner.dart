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
/// spawn and final cleanup at the Foundation boundary.
class const StreamingProcessRunner() {
  /// Kills the process once [operation] ends. There is no timeout, so
  /// [operation] must end by itself.
  Future<T> run<T>({
    required String executable,
    required List<String> arguments,
    required Future<T> Function({required StreamingProcess process}) operation,
    required String? workingDirectory,
    required Map<String, String>? environment,
  }) async {
    final ioProcess = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
    );
    final process = _IoStreamingProcess(ioProcess);
    try {
      return await operation(process: process);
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
