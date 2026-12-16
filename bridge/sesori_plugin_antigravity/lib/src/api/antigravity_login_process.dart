import "dart:async";
import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Layer-1 process boundary for `antigravity acp --login`.
class const AntigravityLoginApi({
  required final HostProcessService _processes,
  final Duration _killGrace = const Duration(seconds: 5),
}) {
  Future<AntigravityLoginProcess> start({
    required String binaryPath,
    required List<String> arguments,
    required Map<String, String> environment,
  }) async {
    final process = await _processes.spawn(
      executable: binaryPath,
      arguments: arguments,
      environment: environment,
      workingDirectory: null,
      runInShell: false,
      includeParentEnvironment: false,
      lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: {}),
    );
    // A broken pipe surfaces here; the exit code reports the failure itself.
    unawaited(
      process.stdin.done.catchError(
        (Object error, StackTrace stackTrace) => Log.w("[antigravity] login stdin closed", error, stackTrace),
      ),
    );
    return AntigravityLoginProcess(process: process, processes: _processes, killGrace: _killGrace);
  }
}

/// One running login child.
final class AntigravityLoginProcess({
  required final SpawnedProcess _process,
  required final HostProcessService _processes,
  required final Duration _killGrace,
}) {
  Stream<String> get stdoutLines => _lines(bytes: _process.stdout);

  Stream<String> get stderrLines => _lines(bytes: _process.stderr);

  Future<int> get exitCode => _process.exitCode;

  Future<void> writeLine({required String line}) async {
    _process.stdin.add(utf8.encode("$line\n"));
    await _process.stdin.flush();
  }

  /// Stops the CLI, forcing it after a grace period, and waits for it to exit.
  Future<void> stop() async {
    await _processes.signalGraceful(pid: _process.pid);
    try {
      await _process.exitCode.timeout(_killGrace);
    } on TimeoutException {
      await _processes.signalForce(pid: _process.pid);
      await _process.exitCode;
    }
  }

  Stream<String> _lines({required Stream<List<int>> bytes}) =>
      bytes.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter());
}
