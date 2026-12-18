import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord, jsonDecodeMap;

import "../api/bridge_crash_record_api.dart";

/// Layer-2 owner of the bridge's crash record: takes it off disk and parses it.
@lazySingleton
class BridgeCrashRecordRepository({required final BridgeCrashRecordApi _api}) {
  /// The pending record, removed from disk. Null when there is none, or when
  /// it was malformed: that one is dropped, never retried.
  Future<BridgeCrashRecord?> take() async {
    final String? contents = await _api.take();
    if (contents == null) return null;
    try {
      return BridgeCrashRecord.fromJson(jsonDecodeMap(contents));
    } on Object catch (error, stackTrace) {
      logw("Dropped a malformed bridge crash record", error, stackTrace);
      return null;
    }
  }
}
