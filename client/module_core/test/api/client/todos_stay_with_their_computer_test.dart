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
    late InboxCubit inbox;
    late BehaviorSubject<SesoriComputerState> shown;
    late TodoNoteDraftRepository notes;

    setUp(() async {
      computers.answers["GET /inbox"] = () => (status: 200, body: _inboxWith(todos: const [_todo]).toJson());
      final profiles = MockSesoriProfileService();
      shown = BehaviorSubject<SesoriComputerState>.seeded(
        const SesoriComputerState.ready(
          bridgeId: "a",
          sesori: SesoriState(profiles: [mainProfile], eligibleHarnesses: []),
          openProfile: mainProfile,
        ),
      );
      addTearDown(shown.close);
      when(() => profiles.computer).thenAnswer((_) => shown);
      notes = TodoNoteDraftRepository(authSession: FakeAuthSession(initialState: const AuthState.initial()));
      inbox = InboxCubit(
        profileService: profiles,
        inboxRepository: InboxRepository(
          api: InboxApi(client: computers.client),
          connectionService: computers.connection,
        ),
        connectionService: computers.connection,
        productAnalyticsService: stubbedProductAnalyticsService(),
        noteDrafts: notes,
        fileReferenceOpener: MockFileReferenceOpenService(),
        failureReporter: MockFailureReporter(),
        notificationCanceller: MockNotificationCanceller(),
      );
      addTearDown(inbox.close);
      await pumpEventQueue();
      expect(inbox.state, isA<InboxLoaded>());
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
          const SesoriComputerState.ready(
            bridgeId: "b",
            sesori: SesoriState(profiles: [mainProfile], eligibleHarnesses: []),
            openProfile: mainProfile,
          ),
        );
        await pumpEventQueue();
        expect(inbox.state, isA<InboxLoaded>().having((state) => state.openTodos, "To-dos", isEmpty));

        await act();
        await pumpEventQueue();

        expect(computers.changes, {"a": isEmpty, "b": isEmpty});
        expect(notes.get(todoId: "dns"), "done it");
      });
    }
  });
}
