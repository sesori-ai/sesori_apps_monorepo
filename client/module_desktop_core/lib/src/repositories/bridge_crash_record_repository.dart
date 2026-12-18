import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart" show BridgeCrashRecord;

import "../api/bridge_crash_record_api.dart";

/// Layer-2 owner of the bridge's crash record.
@lazySingleton
class BridgeCrashRecordRepository({required final BridgeCrashRecordApi _api}) {
  /// The pending record, removed from disk. Null when there is none or it was
  /// unreadable: that one is dropped, never retried.
  Future<BridgeCrashRecord?> take() => _api.take();
}
