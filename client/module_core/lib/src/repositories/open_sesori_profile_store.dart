import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";

import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";

/// Remembers which Sesori profile the user last opened on each computer, so
/// switching computers and back reopens it.
///
/// The value is an ordinary plaintext device preference and survives logout.
/// Bridge ids are globally unique, so no account prefix is needed.
@lazySingleton
class OpenSesoriProfileStore({required final PersisterRepository _persister}) {
  /// The profile last opened on [bridgeId], or `null` when none was chosen
  /// there or storage fails.
  Future<String?> read({required String bridgeId}) async {
    try {
      return await _persister.readString(key: OpenSesoriProfileKey(bridgeId: bridgeId));
    } on Object catch (error, stackTrace) {
      logw("Failed to read the open Sesori profile", error, stackTrace);
      return null;
    }
  }

  /// A failed write only costs the choice its persistence, so it is logged
  /// rather than surfaced.
  Future<void> write({required String bridgeId, required String profileId}) async {
    try {
      await _persister.writeString(
        key: OpenSesoriProfileKey(bridgeId: bridgeId),
        value: profileId,
      );
    } on Object catch (error, stackTrace) {
      logw("Failed to persist the open Sesori profile", error, stackTrace);
    }
  }
}
