import "dart:convert";
import "dart:io";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show redactSecrets;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Console;

import "../foundation/data_directory_hardening.dart";

/// Keeps the log of a bridge whose terminal shows only text for the person
/// reading it, so a problem that already happened can still be looked up.
///
/// Nothing here throws: the bridge must run without its log file. The first
/// failed write is told on stderr, since the log itself is what failed.
class BridgeLogFile({
  required final String dataDirectory,

  /// The size at which the file moves to `bridge.log.1`, replacing the older one.
  final int _maxBytes = 5 * 1024 * 1024,
}) {
  /// Whether the last write reached the file.
  bool _works = false;
  bool _warned = false;

  String get _path => p.join(dataDirectory, "logs", "bridge.log");

  /// Tells a person where the details of a failure are.
  String get detailsHint => _works ? "Details: $_path" : "To see the details, run `sesori-bridge --log-level debug`.";

  /// Appends [text] with the time and without secrets.
  void write(String text) {
    try {
      final line = utf8.encode("${clock.now().toUtc().toIso8601String()} ${redactSecrets(text: text)}\n");
      final file = File(_path);
      if (file.existsSync() && file.lengthSync() + line.length > _maxBytes) file.renameSync("$_path.1");
      if (!file.existsSync()) {
        createHardenedDirectory(directoryPath: p.dirname(_path));
        createHardenedFile(filePath: _path);
      }
      file.writeAsBytesSync(line, mode: FileMode.append);
      _works = true;
    } on Object catch (error) {
      _works = false;
      if (_warned) return;
      _warned = true;
      final reason = switch (error) {
        FileSystemException(:final osError?) => osError.message,
        FileSystemException(:final message) => message,
        _ => "$error",
      };
      Console.warning("Sesori can't write its log file ($reason). The bridge keeps running.");
    }
  }
}
