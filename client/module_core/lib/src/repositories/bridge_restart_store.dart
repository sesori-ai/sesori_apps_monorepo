import "dart:convert";

import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";
import "models/bridge_restart.dart";

const _storageVersion = 1;

/// Keeps the restart a computer has not come back from on this device, so an
/// app the system ended in the background still knows about it when reopened.
@lazySingleton
class BridgeRestartStore({required final PersisterRepository _persister}) {
  /// The stored restart, or null when none is stored or it is unreadable.
  Future<BridgeRestart?> read() async {
    try {
      final value = await _persister.readString(key: StringPreferenceKey.bridgeRestart);
      if (value == null) return null;
      return switch (jsonDecodeMap(value)) {
        {
          "version": _storageVersion,
          "bridgeId": final String bridgeId,
          "app": final String app,
          "startedAt": final int startedAt,
        } =>
          BridgeRestart(
            bridgeId: bridgeId,
            app: RestartingApp.values.byName(app),
            startedAt: DateTime.fromMillisecondsSinceEpoch(startedAt),
            step: BridgeRestartStep.restarting,
          ),
        _ => throw const FormatException("Invalid stored restart"),
      };
    } on Object catch (error, stackTrace) {
      logw("Discarding an unreadable stored restart", error, stackTrace);
      return null;
    }
  }

  Future<void> write({required BridgeRestart restart}) async {
    try {
      await _persister.writeString(
        key: StringPreferenceKey.bridgeRestart,
        value: jsonEncode({
          "version": _storageVersion,
          "bridgeId": restart.bridgeId,
          "app": restart.app.name,
          "startedAt": restart.startedAt.millisecondsSinceEpoch,
        }),
      );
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
