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

  final StreamController<String> _appended = StreamController.broadcast();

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

  /// Adds [text] on its own line after what [sessionId]'s draft holds, such
  /// as a question started on another page. An open composer shows it through
  /// [appended].
  void appendToSession({required String sessionId, required String text}) {
    final held = readForSession(sessionId: sessionId);
    saveForSession(
      sessionId: sessionId,
      draft: held.text.trim().isEmpty
          ? ComposerDraft.typed(text: text)
          // Appending keeps the voice ranges of the text before it valid.
          : ComposerDraft(
              text: held.text.endsWith("\n") ? "${held.text}$text" : "${held.text}\n$text",
              voiceSpans: held.voiceSpans,
            ),
    );
    _appended.add(sessionId);
  }

  /// The sessions whose draft [appendToSession] changed.
  Stream<String> get appended => _appended.stream;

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
    await _appended.close();
  }
}
