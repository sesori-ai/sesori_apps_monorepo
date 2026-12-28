import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/storage/composer_draft_storage.dart";
import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../foundation/models/composer/composer_draft.dart";

/// The unsent words of each session's composer. A session id is unique across
/// accounts, profiles and computers, so it alone names a draft.
@lazySingleton
class ComposerDraftRepository({
  required final ComposerDraftStorage _storage,
  required final AuthSession _authSession,
  required final ConnectionService _connectionService,
}) {
  late final StreamSubscription<AuthState> _authStates;
  late final StreamSubscription<SseEvent> _events;

  this {
    // Drafts belong to the account that typed them: signing out drops their
    // text, so the next account's composer never opens with it.
    _authStates = _authSession.authStateStream.listen((state) {
      if (state is! AuthUnauthenticated) return;
      _storage.clearAll();
    });
    _events = _connectionService.events.listen((event) {
      if (event.data case SesoriSessionDeleted(:final info)) clearForSession(sessionId: info.id);
    });
  }

  /// Reads the drafts of earlier launches, once at launch and before a composer
  /// opens.
  Future<void> load() => _storage.load();

  ComposerDraft readForSession({required String sessionId}) => switch (_storage.read(key: sessionId)) {
    null => ComposerDraft.typed(text: ""),
    StoredComposerDraft(:final text, :final voiceSpans) => ComposerDraft(
      text: text,
      voiceSpans: [for (final span in voiceSpans) VoiceOriginSpan(start: span.start, end: span.end)],
    ),
  };

  void saveForSession({required String sessionId, required ComposerDraft draft}) {
    _save(key: sessionId, draft: draft);
  }

  void clearForSession({required String sessionId}) => _storage.clear(key: sessionId);

  void _save({required String key, required ComposerDraft draft}) {
    if (draft.text.trim().isEmpty) {
      _storage.clear(key: key);
    } else {
      _storage.write(
        key: key,
        draft: StoredComposerDraft(
          text: draft.text,
          voiceSpans: [for (final span in draft.voiceSpans) StoredVoiceSpan(start: span.start, end: span.end)],
        ),
      );
    }
  }

  @disposeMethod
  Future<void> dispose() async {
    await _authStates.cancel();
    await _events.cancel();
  }
}
