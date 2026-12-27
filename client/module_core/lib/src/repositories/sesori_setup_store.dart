import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";

import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";

/// Remembers that Sesori's chat has opened on this install. Until it has, the
/// first setup may still be ahead, so the home waits for the computer on a
/// neutral page instead of the chat's placeholder, which a new user should
/// never see.
@lazySingleton
class SesoriSetupStore({required final PersisterRepository _persister}) {
  bool _chatOpened = false;

  bool get hasChatOpened => _chatOpened;

  /// Reads the mark, once at launch and before the home shows.
  Future<void> load() async {
    try {
      _chatOpened = await _persister.readBool(key: BoolPreferenceKey.sesoriChatOpened) ?? false;
    } on Object catch (error, stackTrace) {
      loge("Failed to read whether Sesori's chat has opened", error, stackTrace);
    }
  }

  Future<void> markChatOpened() async {
    if (_chatOpened) return;
    _chatOpened = true;
    try {
      await _persister.writeBool(key: BoolPreferenceKey.sesoriChatOpened, value: true);
    } on Object catch (error, stackTrace) {
      loge("Failed to store that Sesori's chat has opened", error, stackTrace);
    }
  }
}
