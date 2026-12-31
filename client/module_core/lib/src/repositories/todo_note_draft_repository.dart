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

  /// To-dos with an outcome on its way or failed, so nobody knows if it arrived.
  final Set<String> _unconfirmed = {};

  this {
    _accountEnds = _authSession.accountEnded.listen(
      (_) => unawaited(
        _storage.clearInbox(
          ids: {
            for (final MapEntry(key: id, value: draft) in _storage.inbox.entries)
              if (draft is StoredTodoDraft) id,
          },
        ),
      ),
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

  /// Keeps [removeClosed] from the note until [sendAnswered], so also after a
  /// send that failed.
  void sendStarted({required String todoId}) => _unconfirmed.add(todoId);

  void sendAnswered({required String todoId}) => _unconfirmed.remove(todoId);

  /// Drops the notes of To-dos closed meanwhile, such as on another device.
  void removeClosed({required Set<String> todoIds}) =>
      unawaited(_storage.clearInbox(ids: todoIds.difference(_unconfirmed)));

  @disposeMethod
  Future<void> dispose() => _accountEnds.cancel();
}
