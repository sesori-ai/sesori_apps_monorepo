import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show sesoriDataDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord;

import "../foundation/data_directory_hardening.dart";

/// Writes the [BridgeCrashRecord] the desktop supervisor reads after a crash.
///
/// Synchronous, so the record is on disk before the process exits.
class BridgeCrashRecordStorage() {
  String? _dataDirectory;

  /// Sets the data directory the record goes to. Until a command resolves its
  /// `--data-dir`, it is the default one, which a desktop-supervised bridge
  /// uses.
  void useDataDirectory({required String? directory}) => _dataDirectory = directory;

  /// Writes [record], replacing any earlier one. A failure is logged, never
  /// thrown: the crash being recorded must still end the process.
  void write({required BridgeCrashRecord record}) {
    try {
      final String directory = _dataDirectory ?? sesoriDataDirectory();
      createHardenedDirectory(directoryPath: directory);
      createHardenedFile(
        filePath: BridgeCrashRecord.pathIn(dataDirectory: directory),
      ).writeAsStringSync(jsonEncode(record.toJson()), flush: true);
    } on Object catch (error, stackTrace) {
      Log.w("Failed to write the bridge crash record", error, stackTrace);
    }
  }
}
