import "dart:async";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../api/storage/composer_draft_storage.dart";
import "../capabilities/server_connection/connection_service.dart" show ClockProvider;

/// The unsent note of each To-do on this device, keyed by To-do id, which is
/// unique across accounts, profiles and computers. It is stored after every
/// change, so what the user wrote stays until it is sent, the To-do closes or
/// the user signs out.
@lazySingleton
class TodoNoteDraftRepository({
  required final ComposerDraftStorage _storage,
  required final AuthSession _authSession,
  @ignoreParam @visibleForTesting final ClockProvider _clock = const ClockProvider(),
}) {
  late final StreamSubscription<void> _accountEnds;

  this {
    _accountEnds = _authSession.accountEnded.listen(
      (_) => unawaited(_storage.clearInbox(ids: _storage.inbox.keys.toSet())),
    );
  }

  String? get({required String todoId}) => switch (_storage.inbox[todoId]) {
    StoredTodoDraft(:final note) => note,
    StoredPageDraft() || null => null,
  };

  void save({required String todoId, required String note}) => note.isEmpty
      ? remove(todoId: todoId)
      : unawaited(
          _storage.writeInbox(
            id: todoId,
            draft: StoredTodoDraft(note: note, savedAt: _clock().millisecondsSinceEpoch),
          ),
        );

  void remove({required String todoId}) => unawaited(_storage.clearInbox(ids: {todoId}));

  @disposeMethod
  Future<void> dispose() => _accountEnds.cancel();
}
