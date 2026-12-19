import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";

import "../foundation/persistence/persistence_keys.dart";
import "../logging/logging.dart";

/// Remembers, per Sesori chat, that the user has acted there on this device,
/// so the chat's opening never comes back once they have.
///
/// The value is an ordinary plaintext device preference and survives logout.
/// Session ids are globally unique, so no account prefix is needed.
@lazySingleton
class SesoriOpeningRepository({required final PersisterRepository _persister}) {
  final _doneSessions = StreamController<String>.broadcast();

  /// The chats the user acts in from now on, by session id, as [markDone]
  /// marks them.
  Stream<String> get doneSessions => _doneSessions.stream;

  /// Whether the user has acted in [sessionId]'s chat. A failed read counts
  /// as not yet, so the chat shows its opening rather than nothing.
  Future<bool> isDone({required String sessionId}) async {
    try {
      return await _persister.readBoolOrDefault(key: SesoriOpeningDoneKey(sessionId: sessionId), defaultValue: false);
    } on Object catch (error, stackTrace) {
      logw("Failed to read whether Sesori's opening is done", error, stackTrace);
      return false;
    }
  }

  /// A failed write only costs the opening a return on this device's next
  /// visit, so it is logged rather than surfaced.
  Future<void> markDone({required String sessionId}) async {
    try {
      await _persister.writeBool(key: SesoriOpeningDoneKey(sessionId: sessionId), value: true);
    } on Object catch (error, stackTrace) {
      logw("Failed to persist that Sesori's opening is done", error, stackTrace);
    }
    _doneSessions.add(sessionId);
  }
}
