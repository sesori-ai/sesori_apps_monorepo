import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/storage/composer_draft_storage.dart";
import "package:sesori_dart_core/src/foundation/models/page_draft.dart";
import "package:sesori_dart_core/src/repositories/page_draft_repository.dart";
import "package:sesori_dart_core/src/repositories/todo_note_draft_repository.dart";
import "package:sesori_dart_core/testing.dart";
import "package:test/test.dart";

void main() {
  for (final (description, ended) in [
    ("signing out", const AuthState.unauthenticated()),
    ("another account taking over", AuthState.authenticated(user: testAuthUser().copyWith(id: "user-2"))),
  ]) {
    test("$description drops the unsent answers and notes, and the same account signing in again does not", () async {
      final authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
      final persister = InMemoryStringPersister();
      final storage = ComposerDraftStorage(persister: persister);
      final pages = PageDraftRepository(storage: storage, authSession: authSession);
      final todos = TodoNoteDraftRepository(storage: storage, authSession: authSession);
      addTearDown(authSession.dispose);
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

      authSession.emit(AuthState.authenticated(user: testAuthUser()));
      await pumpEventQueue();
      expect(pages.refineNote(requestId: "page"), "Shorter");
      expect(todos.get(todoId: "dns"), "Added it");

      authSession.emit(ended);
      await pumpEventQueue();
      expect(pages.get(requestId: "page"), isNull);
      expect(pages.refineNote(requestId: "page"), isNull);
      expect(pages.rejectNote(requestId: "page"), isNull);
      expect(todos.get(todoId: "dns"), isNull);
      expect(persister.strings, isEmpty);
    });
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
