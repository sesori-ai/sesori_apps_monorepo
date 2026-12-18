import "dart:async";
import "dart:convert";
import "dart:io" show ProcessException;
import "dart:typed_data" show BytesBuilder;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/shell_command_api.dart";
import "models/secret_command_result.dart";

/// Runs the commands agents run with a secret. Their output stays in memory,
/// up to a limit per stream, and is never written anywhere: it may hold the
/// secret until the caller masks it. Nothing here logs the command or its
/// environment.
class SecretCommandRepository({required final ShellCommandApi _shell}) {
  /// How long the streams may stay open after the shell ended or was killed:
  /// a process it started in the background can hold them.
  static const Duration _drainGrace = Duration(seconds: 5);

  /// Runs [command] in [workingDirectory] with [environment] added to the
  /// bridge's own, keeping up to [captureLimit] bytes of each stream. Kills
  /// it after [timeout], or once [stop] completes.
  Future<SecretCommandResult> run({
    required String command,
    required String workingDirectory,
    required Map<String, String> environment,
    required Duration timeout,
    required int captureLimit,
    required Future<void> stop,
  }) async {
    final ({ShellCommandEnding ending, ({_MemoryCapture stdout, _MemoryCapture stderr}) output}) run;
    try {
      run = await _shell.run(
        command: command,
        workingDirectory: workingDirectory,
        environment: environment,
        timeout: timeout,
        stop: stop,
        capture: ({required stdout, required stderr}) => (
          stdout: _MemoryCapture(stream: stdout, limit: captureLimit),
          stderr: _MemoryCapture(stream: stderr, limit: captureLimit),
        ),
      );
    } on ProcessException catch (error) {
      return SecretCommandCouldNotStart(error: error.message);
    }
    final (stdout, stderr) = await (
      run.output.stdout.finish(grace: _drainGrace),
      run.output.stderr.finish(grace: _drainGrace),
    ).wait;
    return switch (run.ending) {
      ShellCommandExited(:final exitCode) => SecretCommandExited(exitCode: exitCode, stdout: stdout, stderr: stderr),
      ShellCommandTimedOut() => SecretCommandTimedOut(stdout: stdout, stderr: stderr),
      ShellCommandStopped() => SecretCommandStopped(stdout: stdout, stderr: stderr),
      ShellCommandInterruptedBySleep() => SecretCommandInterruptedBySleep(stdout: stdout, stderr: stderr),
    };
  }
}

/// Keeps a stream's first [_limit] bytes in memory and drains the rest.
final class _MemoryCapture({required Stream<List<int>> stream, required final int _limit}) {
  final BytesBuilder _bytes = BytesBuilder(copy: false);
  final Completer<void> _ended = Completer<void>();
  late final StreamSubscription<List<int>> _subscription;
  bool _cut = false;

  this {
    _subscription = stream.listen(
      (chunk) {
        final room = _limit - _bytes.length;
        if (chunk.length > room) _cut = true;
        if (room > 0) _bytes.add(chunk.length > room ? chunk.sublist(0, room) : chunk);
      },
      // Only the error's type: its text could hold the output.
      onError: (Object error, StackTrace stackTrace) =>
          Log.w("Could not read a command's output: ${error.runtimeType}", null, stackTrace),
      onDone: _ended.complete,
    );
  }

  /// Waits up to [grace] for the stream to end, then returns what it kept.
  Future<CapturedOutput> finish({required Duration grace}) async {
    // A stream still open after [grace] is cut short where it stands.
    await _ended.future.timeout(grace, onTimeout: () => _cut = true);
    await _subscription.cancel();
    final bytes = _bytes.takeBytes();
    try {
      return CapturedOutput(text: utf8.decode(bytes), cut: _cut, malformed: false);
    } on FormatException {
      return CapturedOutput(text: utf8.decode(bytes, allowMalformed: true), cut: _cut, malformed: true);
    }
  }
}
