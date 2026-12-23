import "dart:async";

import "package:meta/meta.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

/// Runs a child process to completion and returns its captured output.
///
/// This is the run-to-completion seam used by runtime-acquisition primitives
/// (archive extraction, version probing) that need a command's exit code and
/// stdout/stderr — distinct from [HostProcessService], which spawns and
/// supervises long-lived runtimes. Production wires an adapter over the
/// bridge's `ProcessRunner`; tests implement this directly.
abstract class CommandExecutor() {
  /// Runs [executable] with [arguments], waits for it to exit, and returns the
  /// captured result. Implementations must enforce a timeout (killing the child
  /// and throwing) so a hung command can never stall the caller; a non-null
  /// [timeout] overrides the implementation default.
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  });
}

/// Runs the read-only checks that decide whether a harness can be used.
extension HarnessCheckExecutor on CommandExecutor {
  /// A check allowed this long gets no second try.
  static const Duration _singleTryFrom = Duration(seconds: 20);

  /// Like [CommandExecutor.run], with a second try of twice the [timeout] after
  /// a timeout: on a busy computer a working harness can need more than
  /// [timeout] to start the first time.
  Future<CommandResult> runHarnessCheck({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration timeout,
  }) async {
    Future<CommandResult> attempt({required Duration limit}) => run(
      executable: executable,
      arguments: arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      timeout: limit,
    );
    if (timeout >= _singleTryFrom) return await attempt(limit: timeout);
    try {
      return await attempt(limit: timeout);
    } on TimeoutException catch (error, stackTrace) {
      Log.w(
        "'$executable ${arguments.join(" ")}' took over ${timeout.inSeconds}s, trying once more",
        error,
        stackTrace,
      );
      return await attempt(limit: timeout * 2);
    }
  }
}

/// The captured outcome of a [CommandExecutor.run] call.
@immutable
class const CommandResult({
  required final int exitCode,
  required final String stdout,
  required final String stderr,
}) {
  @override
  bool operator ==(Object other) =>
      other is CommandResult && other.exitCode == exitCode && other.stdout == stdout && other.stderr == stderr;

  @override
  int get hashCode => Object.hash(exitCode, stdout, stderr);

  @override
  String toString() => "CommandResult(exitCode: $exitCode, stdout: $stdout, stderr: $stderr)";
}
