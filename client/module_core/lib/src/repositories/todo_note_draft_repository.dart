import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../foundation/account_ended.dart";

/// The unsent note of each To-do on this surface, keyed by To-do id. They live
/// in memory only, so closing and reopening a To-do keeps what the user wrote
/// until it is sent, the To-do closes, the user signs out or the app quits.
@lazySingleton
class TodoNoteDraftRepository({required final AuthSession _authSession}) {
  late final StreamSubscription<void> _accountEnds;
  final Map<String, String> _notes = {};

  this {
    _accountEnds = _authSession.accountEnded.listen((_) => _notes.clear());
  }

  String? get({required String todoId}) => _notes[todoId];

  void save({required String todoId, required String note}) => _notes[todoId] = note;

  void remove({required String todoId}) => _notes.remove(todoId);

  @disposeMethod
  Future<void> dispose() => _accountEnds.cancel();
}
