import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/storage/composer_draft_storage.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/repositories/composer_draft_repository.dart";
import "package:sesori_dart_core/src/testing/test_helpers.dart";
import "package:test/test.dart";

void main() {
  late FakeAuthSession authSession;
  late ComposerDraftRepository repository;

  setUp(() {
    authSession = FakeAuthSession(initialState: const AuthState.initial());
    repository = ComposerDraftRepository(storage: ComposerDraftStorage(), authSession: authSession);
  });

  tearDown(() => repository.dispose());

  test("restores exact mixed attribution for a session", () {
    final draft = ComposerDraft(
      text: "typed voice",
      voiceSpans: [VoiceOriginSpan(start: 6, end: 11)],
    );

    repository.saveForSession(sessionId: "session", draft: draft);

    expect(repository.readForSession(sessionId: "session"), draft);
  });

  test("whitespace-only save clears the stored draft and attribution", () {
    repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft(
        text: "voice",
        voiceSpans: [VoiceOriginSpan(start: 0, end: 5)],
      ),
    );

    repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft.typed(text: "  \n"),
    );

    expect(repository.readForSession(sessionId: "session"), ComposerDraft.typed(text: ""));
  });

  test("signing out drops every draft, so the next account's composer opens empty", () async {
    repository.saveForSession(
      sessionId: "session",
      draft: ComposerDraft.typed(text: "existing"),
    );

    authSession.emit(const AuthState.unauthenticated());
    await Future<void>.delayed(Duration.zero);

    expect(repository.readForSession(sessionId: "session").text, isEmpty);
  });
}
