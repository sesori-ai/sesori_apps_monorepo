import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../cubits/agents/sesori_agents_fixtures.dart";
import "../../helpers/test_helpers.dart";

const _todo = SesoriInboxTodo(
  id: "dns",
  title: "Add the record",
  details: "",
  summary: null,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: SesoriInboxTodoState.open(),
  kind: SesoriInboxTodoOrdinary(),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
);

SesoriInbox _inboxWith({required List<SesoriInboxTodo> todos}) => SesoriInbox(
  pages: const [],
  todos: todos,
  settledPageCount: 0,
  settledTodoCount: 0,
  olderPages: null,
  olderTodos: null,
  unread: todos.length,
  handedOverPages: null,
  handedOverTodos: null,
);

SesoriComputerState _ready({required String bridgeId}) => SesoriComputerState.ready(
  bridgeId: bridgeId,
  sesori: const SesoriState(profiles: [mainProfile], eligibleHarnesses: []),
  openProfile: mainProfile,
);

/// What is on screen can still be acted on while the app moves to another
/// computer: it reaches its own computer or none.
void main() {
  late TwoComputers computers;

  setUpAll(registerAllFallbackValues);

  setUp(() {
    computers = TwoComputers();
    addTearDown(computers.dispose);
  });

  group("To-dos", () {
    late InMemoryStringPersister persister;
    late InboxCubit inbox;
    late BehaviorSubject<SesoriComputerState> shown;
    late TodoNoteDraftRepository notes;

    /// A fresh start of the app on [bridgeId], over what is stored, whose
    /// Inbox lists [todos].
    Future<void> launchApp({required String bridgeId, required List<SesoriInboxTodo> todos}) async {
      computers.answers["GET /inbox"] = () => (status: 200, body: _inboxWith(todos: todos).toJson());
      final profiles = MockSesoriProfileService();
      shown = BehaviorSubject<SesoriComputerState>.seeded(
        _ready(bridgeId: bridgeId),
      );
      addTearDown(shown.close);
      when(() => profiles.computer).thenAnswer((_) => shown);
      final authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
      addTearDown(authSession.dispose);
      final storage = ComposerDraftStorage(persister: persister);
      await storage.load();
      final pages = PageDraftRepository(storage: storage, authSession: authSession)..restore();
      addTearDown(pages.dispose);
      notes = TodoNoteDraftRepository(storage: storage, authSession: authSession);
      addTearDown(notes.dispose);
      inbox = InboxCubit(
        profileService: profiles,
        inboxRepository: InboxRepository(
          api: InboxApi(client: computers.client),
          connectionService: computers.connection,
        ),
        connectionService: computers.connection,
        productAnalyticsService: stubbedProductAnalyticsService(),
        noteDrafts: notes,
        pageDrafts: pages,
        fileReferenceOpener: MockFileReferenceOpenService(),
        failureReporter: MockFailureReporter(),
        notificationCanceller: MockNotificationCanceller(),
      );
      addTearDown(inbox.close);
      await pumpEventQueue();
      expect(inbox.state, isA<InboxLoaded>());
    }

    setUp(() async {
      persister = InMemoryStringPersister();
      await launchApp(bridgeId: "a", todos: [_todo]);
      inbox.setTodoNote(todoId: "dns", note: "done it");
      computers.switchToB();
    });

    for (final (name, act) in <(String, Future<Object?> Function())>[
      ("done", () => inbox.markDone(todoId: "dns", note: "done it")),
      ("a rejection", () => inbox.reject(todoId: "dns", note: "done it")),
      (
        "an approval",
        () => inbox.answerApproval(todoId: "dns", decision: SesoriApprovalDecision.approve, allowFor: null),
      ),
      (
        "an approval for a time",
        () => inbox.answerApproval(
          todoId: "dns",
          decision: SesoriApprovalDecision.allowForTime,
          allowFor: const Duration(hours: 1),
        ),
      ),
      ("a request to refine", () => inbox.refine(todoId: "dns", note: "done it")),
      ("read", () => inbox.markTodoRead(todoId: "dns")),
    ]) {
      test("$name is not sent to another computer, and the note stays", () async {
        await act();
        await pumpEventQueue();

        expect(computers.changes, {"a": isEmpty, "b": isEmpty});
        expect(notes.get(todoId: "dns"), "done it");
      });

      test("$name is not sent there once its lists show either", () async {
        computers.answers["GET /inbox"] = () => (status: 200, body: _inboxWith(todos: const []).toJson());
        shown.add(
          _ready(bridgeId: "b"),
        );
        await pumpEventQueue();
        expect(inbox.state, isA<InboxLoaded>().having((state) => state.openTodos, "To-dos", isEmpty));

        await act();
        await pumpEventQueue();

        expect(computers.changes, {"a": isEmpty, "b": isEmpty});
        expect(notes.get(todoId: "dns"), "done it");
      });
    }

    for (final (name, answer, onB)
        in <(String, FutureOr<({int status, Map<String, dynamic> body})> Function(), Matcher)>[
          ("fails", () => (status: 500, body: const <String, dynamic>{}), isA<InboxLoadFailed>()),
          ("never answers", () => Completer<({int status, Map<String, dynamic> body})>().future, isA<InboxLoading>()),
        ]) {
      test("a To-do can't be acted on at once on another computer whose inbox $name, and comes back", () async {
        computers.answers["GET /inbox"] = answer;
        shown.add(const SesoriComputerState.pending());
        await pumpEventQueue(times: 1);
        expect(inbox.state, isA<InboxLoading>());

        shown.add(_ready(bridgeId: "b"));
        await pumpEventQueue();
        expect(inbox.state, onB);
        expect(await inbox.markDone(todoId: "dns", note: "done it"), TodoOutcomeResult.failed);
        expect(computers.changes, {"a": isEmpty, "b": isEmpty});

        computers.answers["GET /inbox"] = () => (status: 200, body: _inboxWith(todos: [_todo]).toJson());
        computers.switchToA();
        shown.add(_ready(bridgeId: "a"));
        await pumpEventQueue();
        expect(inbox.state, isA<InboxLoaded>().having((state) => state.todoById(id: "dns"), "the To-do", isNotNull));
        expect(inbox.todoNote(todoId: "dns"), "done it");
      });
    }

    test("a note kept while the app was closed shows and is sent only on its own computer", () async {
      await pumpEventQueue();
      await inbox.close();
      final other = _todo.copyWith(id: "logo");
      computers.answers["POST /todo/settle"] = () => (status: 200, body: const TodoSettleResult.accepted().toJson());
      await launchApp(bridgeId: "b", todos: [other]);
      expect(inbox.state, isA<InboxLoaded>().having((state) => state.todoById(id: "dns"), "the To-do", isNull));
      expect(inbox.todoNote(todoId: "logo"), isNull);
      expect(await inbox.markDone(todoId: "dns", note: "done it"), TodoOutcomeResult.failed);
      await inbox.markDone(
        todoId: "logo",
        note: "",
      );
      await pumpEventQueue();
      await inbox.close();

      computers.switchToA();
      await launchApp(bridgeId: "a", todos: [_todo]);
      expect(inbox.todoNote(todoId: "dns"), "done it");
      await inbox.markDone(
        todoId: "dns",
        note: "done it",
      );
      await pumpEventQueue();
      expect(computers.changes, {
        "a": ["POST /todo/settle"],
        "b": ["POST /todo/settle"],
      });
      expect(persister.strings, isEmpty);
    });
  });
}
