import "dart:convert";

import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";
import "models/stored_bridge_restart.dart";

/// Keeps the restart a computer has not come back from on this device, so an
/// app the system ended in the background still knows about it when reopened.
@lazySingleton
class BridgeRestartStore({required final PersisterRepository _persister}) {
  /// The stored restart, or null when none is stored or it is unreadable.
  Future<StoredBridgeRestart?> read() async {
    try {
      final value = await _persister.readString(key: StringPreferenceKey.bridgeRestart);
      return value == null ? null : StoredBridgeRestart.fromJson(jsonDecodeMap(value));
    } on Object catch (error, stackTrace) {
      logw("Discarding an unreadable stored restart", error, stackTrace);
      return null;
    }
  }

  Future<void> write({required StoredBridgeRestart restart}) async {
    try {
      await _persister.writeString(key: StringPreferenceKey.bridgeRestart, value: jsonEncode(restart.toJson()));
    } on Object catch (error, stackTrace) {
      loge("Failed to store the restart under way", error, stackTrace);
    }
  }

  Future<void> clear() async {
    try {
      await _persister.deleteString(key: StringPreferenceKey.bridgeRestart);
    } on Object catch (error, stackTrace) {
      loge("Failed to forget the stored restart", error, stackTrace);
    }
  }
}
