import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show bridgeVersion, sesoriDataDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord;

import "data_directory_hardening.dart";

/// Leaves a [BridgeCrashRecord] behind when an uncaught error ends the bridge,
/// so the desktop supervisor can send it to the crash sweep.
///
/// The record holds the error's runtime type and stack frames only, never the
/// error's message or `toString()`: those can contain secret-derived text.
class BridgeCrashRecorder({required final DateTime Function() _now}) {
  /// The exit code the Dart VM uses for an unhandled exception.
  static const int unhandledExceptionExitCode = 255;

  /// The data directory the record goes to. Until a command resolves its
  /// `--data-dir`, the default one, which a desktop-supervised bridge uses.
  String? dataDirectory;

  bool _crashing = false;

  /// Writes the record synchronously, replacing any earlier one.
  void record({required Object error, required StackTrace stackTrace}) {
    final BridgeCrashRecord record = recordFor(error: error, stackTrace: stackTrace, at: _now().toUtc());
    try {
      final String directory = dataDirectory ?? sesoriDataDirectory();
      createHardenedDirectory(directoryPath: directory);
      createHardenedFile(
        filePath: BridgeCrashRecord.pathIn(dataDirectory: directory),
      ).writeAsStringSync(jsonEncode(record.toJson()), flush: true);
    } on Object catch (writeError, writeStackTrace) {
      Log.w("Failed to write the bridge crash record", writeError, writeStackTrace);
    }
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
        _printUnhandled(error: error, stackTrace: stackTrace);
        // Only the first error is recorded and ends the process; later ones
        // are usually its fallout while stderr flushes.
        if (_crashing) return;
        _crashing = true;
        record(error: error, stackTrace: stackTrace);
        unawaited(_exitAfterFlush());
      },
    );
    return done.future;
  }

  static void _printUnhandled({required Object error, required StackTrace stackTrace}) {
    stderr
      ..writeln("Unhandled exception:")
      ..writeln(error)
      ..writeln(stackTrace);
  }

  static Future<void> _exitAfterFlush() async {
    try {
      await stderr.flush().timeout(const Duration(seconds: 1));
    } on Object {
      // The exit below must happen even when stderr is gone.
    }
    exit(unhandledExceptionExitCode);
  }
}
