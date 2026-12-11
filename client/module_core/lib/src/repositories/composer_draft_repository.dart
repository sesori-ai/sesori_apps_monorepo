import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../api/storage/composer_draft_storage.dart";
import "../foundation/models/composer/composer_draft.dart";

@lazySingleton
class ComposerDraftRepository({
  required final ComposerDraftStorage _storage,
  required final AuthSession _authSession,
}) {
  late final StreamSubscription<AuthState> _authStates;

  this {
    // Drafts belong to the account that typed them: signing out drops their
    // text, images and files, so the next account's composer never opens with
    // them.
    _authStates = _authSession.authStateStream.listen((state) {
      if (state is! AuthUnauthenticated) return;
      _storage.clearAll();
    });
  }

  ComposerDraft readForSession({required String sessionId}) =>
      _storage.read(key: sessionId) ?? ComposerDraft.typed(text: "");

  void saveForSession({required String sessionId, required ComposerDraft draft}) {
    _save(key: sessionId, draft: draft);
  }

  void clearForSession({required String sessionId}) => _storage.clear(key: sessionId);

  void _save({required String key, required ComposerDraft draft}) {
    if (draft.text.trim().isEmpty) {
      _storage.clear(key: key);
    } else {
      _storage.write(key: key, draft: draft);
    }
  }

  @disposeMethod
  Future<void> dispose() async {
    await _authStates.cancel();
  }
}
