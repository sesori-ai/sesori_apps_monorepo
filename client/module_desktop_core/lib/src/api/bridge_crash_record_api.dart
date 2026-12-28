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
  /// any record, readable or not, is handled exactly once; a record that
  /// cannot be deleted is dropped rather than reported again on every launch.
  /// Null when there is no record or it could not be read or deleted. A
  /// decoding failure is logged by error type only, since it can quote the
  /// record's untrusted contents.
  Future<BridgeCrashRecord?> take() async {
    final String? recordPath = _recordPath;
    if (recordPath == null) return null;
    final File file = File(recordPath);
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } on PathNotFoundException {
      return null;
    } on Object catch (error, stackTrace) {
      // A filesystem error carries the path and OS error, never the contents.
      await _delete(file: file);
      logw("Dropped an unreadable bridge crash record", error, stackTrace);
      return null;
    }
    if (!await _delete(file: file)) return null;
    try {
      return BridgeCrashRecord.fromJson(jsonDecodeMap(utf8.decode(bytes)));
    } on Object catch (error) {
      // Decoding errors can quote the record's contents, so only the type.
      logw("Dropped an unreadable bridge crash record (${error.runtimeType.toString()})");
      return null;
    }
  }

  /// Whether the record is gone.
  static Future<bool> _delete({required File file}) async {
    try {
      await file.delete();
      return true;
    } on Object catch (error, stackTrace) {
      logw("Failed to delete the bridge crash record", error, stackTrace);
      return false;
    }
  }
}
