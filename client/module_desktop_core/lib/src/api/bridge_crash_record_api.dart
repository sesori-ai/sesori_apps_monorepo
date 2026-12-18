import "dart:io";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord, defaultBridgeDataDirectory;

/// Layer-1 access to the crash record the supervised bridge leaves in its
/// default data directory when an uncaught error ends it.
@lazySingleton
class BridgeCrashRecordApi.forTesting({required final String? _recordPath}) {
  new()
    : this.forTesting(
        recordPath: switch (defaultBridgeDataDirectory(
          environment: Platform.environment,
          isWindows: Platform.isWindows,
        )) {
          final String dataDirectory => BridgeCrashRecord.pathIn(dataDirectory: dataDirectory),
          null => null,
        },
      );

  @visibleForTesting
  this;

  /// Reads the record's raw contents and deletes the file, so a record that
  /// later fails to parse or send can never be reported twice. Null when there
  /// is no record.
  Future<String?> take() async {
    final String? recordPath = _recordPath;
    if (recordPath == null) return null;
    final File file = File(recordPath);
    final String contents;
    try {
      contents = await file.readAsString();
    } on PathNotFoundException {
      return null;
    }
    await file.delete();
    return contents;
  }
}
