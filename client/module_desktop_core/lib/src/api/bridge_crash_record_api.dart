import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord, defaultBridgeDataDirectory, jsonDecodeMap;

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

  /// Takes the record off disk. The file is deleted before it is decoded, so
  /// any record, readable or not, is handled exactly once. Null when there is
  /// no record or it could not be read; an unreadable one is logged by error
  /// type only, since its contents are untrusted.
  Future<BridgeCrashRecord?> take() async {
    final String? recordPath = _recordPath;
    if (recordPath == null) return null;
    final File file = File(recordPath);
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return null;
    } on Object catch (error) {
      await _delete(file: file);
      logw("Dropped an unreadable bridge crash record (${error.runtimeType})");
      return null;
    }
    await _delete(file: file);
    try {
      return BridgeCrashRecord.fromJson(jsonDecodeMap(utf8.decode(bytes)));
    } on Object catch (error) {
      logw("Dropped an unreadable bridge crash record (${error.runtimeType})");
      return null;
    }
  }

  static Future<void> _delete({required File file}) async {
    try {
      await file.delete();
    } on Object catch (error) {
      logw("Failed to delete the bridge crash record (${error.runtimeType})");
    }
  }
}
