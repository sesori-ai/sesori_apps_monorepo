import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";

import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";

/// Remembers that this installation has asked the user for the OS notification
/// permission, so it never asks twice.
///
/// Needed because Android reports the permission as denied both before asking
/// and after a refusal. The value survives logout.
@lazySingleton
class NotificationAskRepository({required final PersisterRepository _persister}) {
  /// A failed read counts as not asked yet.
  Future<bool> wasAsked() async {
    try {
      return await _persister.readBoolOrDefault(
        key: BoolPreferenceKey.notificationPermissionAsked,
        defaultValue: false,
      );
    } on Object catch (error, stackTrace) {
      logw("Failed to read whether notifications were asked for", error, stackTrace);
      return false;
    }
  }

  /// A failed write only costs one more ask, so it is logged rather than
  /// surfaced.
  Future<void> markAsked() async {
    try {
      await _persister.writeBool(key: BoolPreferenceKey.notificationPermissionAsked, value: true);
    } on Object catch (error, stackTrace) {
      logw("Failed to store that notifications were asked for", error, stackTrace);
    }
  }
}
