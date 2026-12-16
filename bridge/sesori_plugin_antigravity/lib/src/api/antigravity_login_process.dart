import "dart:async";
import "dart:convert";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// One running `antigravity acp --login` child, started by
/// `AntigravityAcpApi.startLogin`. It owns the child's stdin and teardown.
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
