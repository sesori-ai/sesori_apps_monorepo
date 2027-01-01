import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/storage/composer_draft_storage.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/foundation/models/page_draft.dart";
import "package:sesori_dart_core/src/repositories/page_draft_repository.dart";
import "package:sesori_dart_core/src/repositories/todo_note_draft_repository.dart";
import "package:sesori_dart_core/testing.dart";
import "package:test/test.dart";

void main() {
  for (final (description, ended) in [
    ("signing out", const [AuthState.unauthenticated()]),
    ("another account taking over", [AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2"))]),
    // As when the relay hears of the deletion before the app does.
    (
      "deleting an account whose session has already ended",
      const [AuthState.unauthenticated(sessionEnded: true), AuthState.unauthenticated()],
    ),
  ]) {
    test("$description drops the unsent answers and notes, and the same account signing in again does not", () async {
      final authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
      final persister = InMemoryStringPersister();
      final storage = ComposerDraftStorage(persister: persister);
      final pages = PageDraftRepository(storage: storage, authSession: authSession);
      final todos = TodoNoteDraftRepository(storage: storage, authSession: authSession);
      final chats = composerDraftRepositoryOver(persister: persister, authSession: authSession);
      addTearDown(authSession.dispose);
      addTearDown(chats.dispose);
      addTearDown(pages.dispose);
      addTearDown(todos.dispose);

      pages
        ..save(
          requestId: "page",
          draft: PageDraft.empty.withNote(note: "Thanks"),
        )
        ..saveRefineNote(requestId: "page", note: "Shorter")
        ..saveRejectNote(requestId: "page", note: "Too late");
      todos.save(todoId: "dns", note: "Added it");
      await chats.saveForSession(
        sessionId: "chat",
        draft: ComposerDraft.typed(text: "Not sent"),
      );

      authSession.emit(AuthState.authenticated(user: testAuthUser()));
      await pumpEventQueue();
      expect(pages.refineNote(requestId: "page"), "Shorter");
      expect(todos.get(todoId: "dns"), "Added it");

      for (final state in ended) {
        authSession.emit(state);
        await pumpEventQueue();
      }
      expect(chats.readForSession(sessionId: "chat").text, isEmpty);
      expect(pages.get(requestId: "page"), isNull);
      expect(pages.refineNote(requestId: "page"), isNull);
      expect(pages.rejectNote(requestId: "page"), isNull);
      expect(todos.get(todoId: "dns"), isNull);
      expect(persister.strings, isEmpty);
    });
  }

  for (final restarted in [false, true]) {
    for (final sameAccount in [true, false]) {
      final name =
          "a session that ends ${restarted ? "before a restart " : ""}"
          "${sameAccount ? "gives the same account its unsent input back" : "never shows it to another account"}";
      test(name, () async {
        final persister = InMemoryStringPersister();
        var authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
        Future<(PageDraftRepository, TodoNoteDraftRepository)> launch() async {
          final storage = ComposerDraftStorage(persister: persister);
          await storage.load();
          final pages = PageDraftRepository(storage: storage, authSession: authSession)..restore();
          final todos = TodoNoteDraftRepository(storage: storage, authSession: authSession);
          addTearDown(authSession.dispose);
          addTearDown(pages.dispose);
          addTearDown(todos.dispose);
          return (pages, todos);
        }

        var (pages, todos) = await launch();
        // The last letters are typed as the session ends.
        pages
          ..save(
            requestId: "page",
            draft: PageDraft.empty
                .withChoice(questionId: "plan", optionId: "a")
                .withText(questionId: "why", text: "Faster"),
          )
          ..saveRefineNote(requestId: "page", note: "Shorter")
          ..saveRejectNote(requestId: "page", note: "Too late");
        todos.save(todoId: "dns", note: "Added it");
        authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
        await pumpEventQueue();

        if (restarted) {
          authSession = FakeAuthSession(initialState: const AuthState.initial());
          (pages, todos) = await launch();
        }
        authSession.emit(
          sameAccount
              ? AuthState.authenticated(user: testAuthUser())
              : AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2"), replacesAccount: true),
        );
        await pumpEventQueue();

        expect(pages.get(requestId: "page")?.answers.keys, sameAccount ? ["plan", "why"] : null);
        expect(pages.refineNote(requestId: "page"), sameAccount ? "Shorter" : null);
        expect(pages.rejectNote(requestId: "page"), sameAccount ? "Too late" : null);
        expect(todos.get(todoId: "dns"), sameAccount ? "Added it" : null);
        expect(persister.strings, sameAccount ? isNotEmpty : isEmpty);
      });
    }
  }

  test("a To-do's unsent note is there after a restart, and emptying it stores nothing", () async {
    final persister = InMemoryStringPersister();
    final authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
    addTearDown(authSession.dispose);
    Future<TodoNoteDraftRepository> launch() async {
      final storage = ComposerDraftStorage(persister: persister);
      await storage.load();
      final todos = TodoNoteDraftRepository(storage: storage, authSession: authSession);
      addTearDown(todos.dispose);
      return todos;
    }

    (await launch()).save(todoId: "dns", note: "Added it ");
    await pumpEventQueue();
    final todos = await launch();
    expect(todos.get(todoId: "dns"), "Added it ");
    todos.save(todoId: "dns", note: "");
    await pumpEventQueue();
    expect(persister.strings, isEmpty);
  });
}
