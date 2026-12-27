import "dart:async";
import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show bridgeVersion;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord;

import "../persistence/bridge_crash_record_storage.dart";
import "../persistence/bridge_log_file.dart";
import "bridge_failure_message.dart";

/// Listens for errors that reach the bridge's root zone and ends the process,
/// after leaving a [BridgeCrashRecord] for the desktop supervisor.
///
/// The record holds the error's runtime type and stack frames only, never the
/// error's message or `toString()`: those can contain secret-derived text.
class BridgeCrashListener({
  required final BridgeCrashRecordStorage _storage,
  required final DateTime Function() _now,

  /// The quiet terminal's log file, once a command chose one.
  required final BridgeLogFile? Function() _logFile,
}) {
  /// The exit code the Dart VM uses for an unhandled exception.
  static const int unhandledExceptionExitCode = 255;

  bool _crashing = false;

  /// Runs [body] so an uncaught error is recorded, then reported on stderr and
  /// ends the process exactly as the VM's own unhandled-exception path does.
  Future<void> run({required Future<void> Function() body}) {
    final Completer<void> done = Completer<void>();
    runZonedGuarded(
      () async {
        await body();
        if (!done.isCompleted) done.complete();
      },
      // ignore: no_slop_linter/prefer_required_named_parameters, runZonedGuarded error callbacks are positional
      (Object error, StackTrace stackTrace) {
        if (_logFile() case final logFile?) {
          if (_crashing) {
            Log.e("Unhandled exception", error, stackTrace);
          } else {
            // It can come from any part of the bridge, so its type doesn't
            // tell what went wrong.
            reportBridgeFailure(
              logFile: logFile,
              message: unexpectedBridgeFailureMessage,
              error: error,
              stackTrace: stackTrace,
            );
          }
        } else {
          stderr
            ..writeln("Unhandled exception:")
            ..writeln(error)
            ..writeln(stackTrace);
        }
        // Only the first error is recorded and ends the process; later ones
        // are usually its fallout while stderr flushes.
        if (_crashing) return;
        _crashing = true;
        _storage.write(
          record: recordFor(error: error, stackTrace: stackTrace, at: _now().toUtc()),
        );
        unawaited(_exitAfterFlush());
      },
    );
    return done.future;
  }

  static BridgeCrashRecord recordFor({required Object error, required StackTrace stackTrace, required DateTime at}) =>
      BridgeCrashRecord(
        type: error.runtimeType.toString(),
        frames: stackTrace
            .toString()
            .split("\n")
            .where((line) => line.trim().isNotEmpty)
            .take(BridgeCrashRecord.maxFrames)
            .toList(),
        bridgeVersion: bridgeVersion,
        at: at,
      );

  static Future<void> _exitAfterFlush() async {
    try {
      await stderr.flush().timeout(const Duration(seconds: 1));
    } on Object {
      // The exit below must happen even when stderr is gone.
    }
    exit(unhandledExceptionExitCode);
  }
}
