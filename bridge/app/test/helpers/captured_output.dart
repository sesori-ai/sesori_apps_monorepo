import "dart:async";
import "dart:io";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, LogLevel;

/// Everything [body] writes to stdout or stderr, logs at every level
/// included, for asserting what never reaches the bridge's output.
Future<String> captureOutput(Future<void> Function() body) async {
  final written = StringBuffer();
  final level = Log.level;
  Log.level = LogLevel.verbose;
  try {
    await IOOverrides.runZoned(
      body,
      stdout: () => _CapturingStdout(written),
      stderr: () => _CapturingStdout(written),
    );
  } finally {
    Log.level = level;
  }
  return written.toString();
}

class _CapturingStdout(final StringBuffer _written) implements Stdout {
  @override
  void write(Object? object) => _written.write(object);

  @override
  void writeln([Object? object = ""]) => _written.writeln(object);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
