import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/sesori_inbox_fixture.dart";

class _MockInboxApi() extends Mock implements InboxApi;

SesoriInboxPage _page({required String id, required SesoriInboxPageState state}) => SesoriInboxPage(
  page: PendingPage(
    id: id,
    sessionId: "orchestrator",
    displaySessionId: null,
    title: "Page",
    intro: null,
    sections: [],
  ),
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: null,
  updatedAt: null,
  revision: 0,
  state: state,
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
  sentParts: null,
  refineNote: null,
  replyMode: null,
  opening: null,
);

SesoriInboxTodo _todo({required String id, required SesoriInboxTodoState state}) => SesoriInboxTodo(
  id: id,
  title: "To-do",
  details: "",
  summary: null,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: state,
  kind: const SesoriInboxTodoOrdinary(),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockInboxApi api;
  late MockConnectionService connectionService;
  late StreamController<SseEvent> events;
  late InboxRepository repository;

  setUp(() {
    api = _MockInboxApi();
    connectionService = MockConnectionService();
    events = StreamController<SseEvent>.broadcast();
    when(() => connectionService.events).thenAnswer((_) => events.stream);
    repository = InboxRepository(api: api, connectionService: connectionService);
  });

  tearDown(() => events.close());

  test("counts the pages and To-dos that still wait for the user, issue reports left out", () async {
    when(() => api.getInbox(profileId: "main", settledLimit: 20)).thenAnswer(
      (_) async => ApiResponse.success(
        completeInbox(
          pages: [
            _page(id: "p1", state: const SesoriInboxPageState.pending()),
            _page(id: "p2", state: const SesoriInboxPageState.pending()),
            _page(id: "with-sesori", state: const SesoriInboxPageState.pending()).copyWith(handedOverAt: 5),
            _page(
              id: "p3",
              state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 2),
            ),
          ],
          todos: [
            _todo(id: "t1", state: const SesoriInboxTodoState.open()),
            _todo(id: "with-sesori", state: const SesoriInboxTodoState.open()).copyWith(handedOverAt: 5),
            _todo(id: "report", state: const SesoriInboxTodoState.open()).copyWith(
              kind: const SesoriInboxIssueReport(
                excerpt: null,
                versions: IssueReportVersions(
                  bridgeVersion: "2.0.1",
                  harness: "claude",
                  harnessVersion: null,
                  os: "macOS",
                ),
              ),
            ),
            _todo(id: "t2", state: const SesoriInboxTodoState.done(note: null, settledAt: 2)),
            _todo(
              id: "t3",
              state: const SesoriInboxTodoState.cantDo(note: "No access", settledAt: 2),
            ),
          ],
        ),
      ),
    );

    final response = await repository.loadCounts(profileId: "main");

    expect(
      response,
      ApiResponse.success(
        const InboxCounts(
          profileId: "main",
          questions: 2,
          todos: 1,
          unread: null,
        ),
      ),
    );
  });

  test("sends a page back with its version, answers and note", () async {
    const answer = PageAnswer(
      questionId: "when",
      value: PageChoiceAnswer(optionId: "a"),
      note: null,
    );
    const request = ReturnInboxPageRequest(pageId: "p1", revision: 3, answers: [answer], note: "Rest later");
    when(
      () => api.returnPage(
        request: request,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.accepted()));
    final response = await repository.returnPage(
      pageId: "p1",
      revision: 3,
      answers: [answer],
      note: "Rest later",
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    expect(response, ApiResponse.success(const PageSubmitResult.accepted()));
  });

  test("passes a failed load on", () async {
    final failure = ApiResponse<SesoriInbox>.error(ApiError.generic());
    when(() => api.getInbox(profileId: "main", settledLimit: 20)).thenAnswer((_) async => failure);

    expect(await repository.loadCounts(profileId: "main"), isA<ErrorResponse<InboxCounts>>());
  });

  test("loads the settled items in slices of 20", () async {
    const pages = SesoriInboxSettledPages(pages: [], older: null);
    const todos = SesoriInboxSettledTodos(todos: [], older: "next");
    when(
      () => api.getSettledPages(profileId: "main", before: "p-cursor", limit: 20),
    ).thenAnswer((_) async => ApiResponse.success(pages));
    when(
      () => api.getSettledTodos(profileId: "main", before: "t-cursor", limit: 20),
    ).thenAnswer((_) async => ApiResponse.success(todos));

    expect(await repository.loadOlderPages(profileId: "main", before: "p-cursor"), ApiResponse.success(pages));
    expect(await repository.loadOlderTodos(profileId: "main", before: "t-cursor"), ApiResponse.success(todos));
  });

  test("finds a settled page older than the newest slice in the older slices, and none past the last", () async {
    final rejected = _page(
      id: "old",
      state: const SesoriInboxPageState.rejected(note: "No", settledAt: 3),
    );
    when(() => api.getInbox(profileId: "main", settledLimit: 20)).thenAnswer(
      (_) async => ApiResponse.success(
        const SesoriInbox(
          pages: [],
          todos: [],
          settledPageCount: 1,
          settledTodoCount: 0,
          olderPages: "cursor-1",
          olderTodos: null,
          unread: null,
          handedOverPages: null,
          handedOverTodos: null,
        ),
      ),
    );
    when(() => api.getSettledPages(profileId: "main", before: "cursor-1", limit: 20)).thenAnswer(
      (_) async => ApiResponse.success(const SesoriInboxSettledPages(pages: [], older: "cursor-2")),
    );
    when(() => api.getSettledPages(profileId: "main", before: "cursor-2", limit: 20)).thenAnswer(
      (_) async => ApiResponse.success(SesoriInboxSettledPages(pages: [rejected], older: null)),
    );

    expect(
      await repository.findPage(profileId: "main", pageId: "old"),
      ApiResponse<InboxPageFound?>.success((page: rejected, tracksRead: false)),
    );
    expect(await repository.findPage(profileId: "main", pageId: "gone"), ApiResponse<InboxPageFound?>.success(null));
  });

  test("finds an older settled To-do slice by slice", () async {
    final old = _todo(id: "old", state: const SesoriInboxTodoState.done(note: null, settledAt: 3));
    for (final (before, todos, older) in [
      ("cursor-1", <SesoriInboxTodo>[], "cursor-2"),
      ("cursor-2", [old], null),
    ]) {
      when(
        () => api.getSettledTodos(profileId: "main", before: before, limit: 20),
      ).thenAnswer((_) async => ApiResponse.success(SesoriInboxSettledTodos(todos: todos, older: older)));
    }

    expect(
      await repository.findOlderTodo(profileId: "main", todoId: "old", before: "cursor-1"),
      ApiResponse<SesoriInboxTodo?>.success(old),
    );
    expect(
      await repository.findOlderTodo(profileId: "main", todoId: "gone", before: "cursor-1"),
      ApiResponse<SesoriInboxTodo?>.success(null),
    );
  });

  test("finds a page still handed over without the older slices", () async {
    final sent = _page(
      id: "old",
      state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 3),
    ).copyWith(handedOverAt: 3);
    when(() => api.getInbox(profileId: "main", settledLimit: 20)).thenAnswer(
      (_) async => ApiResponse.success(
        SesoriInbox(
          pages: [],
          todos: [],
          settledPageCount: 1,
          settledTodoCount: 0,
          olderPages: "cursor-1",
          olderTodos: null,
          unread: null,
          handedOverPages: [sent],
          handedOverTodos: [],
        ),
      ),
    );

    expect(
      await repository.findPage(profileId: "main", pageId: "old"),
      ApiResponse<InboxPageFound?>.success((page: sent, tracksRead: false)),
    );
    verifyNever(
      () => api.getSettledPages(
        profileId: any(named: "profileId"),
        before: any(named: "before"),
        limit: any(named: "limit"),
      ),
    );
  });

  test("turns the bridge's count events into counts and ignores other events", () async {
    final counts = <InboxCounts>[];
    final subscription = repository.countChanges.listen(counts.add);
    addTearDown(subscription.cancel);

    events
      ..add(SseEvent(data: const SesoriSseEvent.scheduledTasksChanged()))
      ..add(
        SseEvent(
          data: const SesoriSseEvent.sesoriInboxCounts(
            profileId: "main",
            questions: 3,
            todos: 0,
            unread: null,
          ),
        ),
      );
    await pumpEventQueue();

    expect(counts, const [
      InboxCounts(
        profileId: "main",
        questions: 3,
        todos: 0,
        unread: null,
      ),
    ]);
  });

  test("the badge counts unread items, or every waiting one from a bridge without read state", () {
    expect(const InboxCounts(profileId: "main", questions: 3, todos: 2, unread: 1).badge, 1);
    expect(const InboxCounts(profileId: "main", questions: 3, todos: 2, unread: 0).badge, 0);
    expect(const InboxCounts(profileId: "main", questions: 3, todos: 2, unread: null).badge, 5);
  });

  test("marks an item read or unread through the bridge's read route", () async {
    const request = SetInboxItemReadRequest(kind: SesoriInboxItemKind.page, id: "p1", read: false);
    when(
      () => api.setItemRead(
        computer: any(named: "computer"),
        request: request,
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    expect(
      await repository.setRead(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        kind: SesoriInboxItemKind.page,
        id: "p1",
        read: false,
      ),
      ApiResponse.success(const SuccessEmptyResponse()),
    );
  });

  test("snoozes an item until a time, sent in UTC milliseconds", () async {
    final until = DateTime.utc(2026, 12, 17, 7);
    final request = SnoozeInboxItemRequest(
      kind: SesoriInboxItemKind.todo,
      id: "t1",
      until: until.millisecondsSinceEpoch,
    );
    when(
      () => api.snoozeItem(
        computer: any(named: "computer"),
        request: request,
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    expect(
      await repository.snooze(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        kind: SesoriInboxItemKind.todo,
        id: "t1",
        until: until.toLocal(),
      ),
      ApiResponse.success(const SuccessEmptyResponse()),
    );
  });
}
