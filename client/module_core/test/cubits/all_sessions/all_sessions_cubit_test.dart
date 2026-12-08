import "dart:async";

import "package:fake_async/fake_async.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

class _MockProjectInventory() extends Mock implements ProjectInventoryService;

const _one = ProjectSummary(id: "one", name: "One", path: "/one", time: null);
const _two = ProjectSummary(id: "two", name: "Two", path: "/two", time: null);
const _scratch = ProjectSummary(id: "scratch", name: "No project", path: "/scratch", time: null);

const _running = SessionActivityInfo(
  sending: null,
  mainAgentRunning: true,
  isRunning: true,
  lastUserActivityAt: null,
  updatedAt: null,
);

Session _session({required String id, required int updatedAt, String projectId = "one", String? title}) =>
    testSession(id: id, updatedAt: updatedAt, title: title ?? "Session $id").copyWith(projectID: projectId);

/// [count] sessions in one, from s0000, the newest, down.
List<Session> _sessions({required int count}) => [
  for (var index = 0; index < count; index++)
    _session(id: "s${index.toString().padLeft(4, "0")}", updatedAt: 1000000 - index),
];

/// A bridge serving `/sessions/page` for one mode over [sessions], the cursor
/// being the next row's index.
class _FakeBridge() {
  List<Session> sessions = const [];
  final List<SessionPageRequest> requests = [];

  /// The folded All count; null as from a bridge before folded counts.
  int? allFolded;

  /// Answers in place of the bridge, when set.
  Future<SessionPageResult> Function(SessionPageRequest request)? answer;

  Future<SessionPageResult> serve(SessionPageRequest request) async {
    requests.add(request);
    if (answer case final answer?) return await answer(request);
    final query = request.query;
    final listed = [
      for (final session in sessions)
        if ((request.projectId == null || session.projectID == request.projectId) &&
            (query == null ||
                searchWords(query: query).every((word) => (session.title ?? "").toLowerCase().contains(word))))
          session,
    ];
    final start = int.parse(request.cursor ?? "0");
    final end = (start + request.limit).clamp(0, listed.length);
    return SessionPageLoaded(
      page: SessionPageResponse(
        items: listed.sublist(start, end),
        nextCursor: end >= listed.length ? null : "$end",
        counts: SessionPageCounts(all: listed.length, allFolded: allFolded, running: 0, unread: 0),
      ),
    );
  }
}

void main() {
  late MockSessionRepository sessionRepository;
  late MockProjectRepository projectRepository;
  late MockConnectionService connection;
  late MockSseEventTracker activity;
  late FakeSessionUnseenTracker unseen;
  late SessionSendTracker sendTracker;
  late FakeCatalogRescanService catalog;
  late _MockProjectInventory projectInventory;
  late BehaviorSubject<ProjectListState> inventory;
  late StreamController<SseEvent> events;
  late BehaviorSubject<ConnectionStatus> status;
  late ProjectListService projectListService;
  late SessionListFilterTracker filterTracker;
  late _FakeBridge bridge;

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(
      const SessionPageRequest(
        mode: SessionPageMode.active,
        projectId: null,
        query: null,
        filter: SessionPageFilter.all,
        cursor: null,
        limit: 0,
      ),
    );
  });

  setUp(() {
    sessionRepository = MockSessionRepository();
    projectRepository = MockProjectRepository();
    connection = MockConnectionService();
    activity = MockSseEventTracker();
    unseen = FakeSessionUnseenTracker();
    sendTracker = SessionSendTracker();
    catalog = FakeCatalogRescanService();
    projectInventory = _MockProjectInventory();
    events = StreamController.broadcast(sync: true);
    status = BehaviorSubject.seeded(
      ConnectionStatus.connected(
        config: const ServerConnectionConfig(relayHost: "relay", authToken: "t", bridgeId: "a"),
        health: testHealthResponse(),
      ),
    );
    bridge = _FakeBridge();
    when(() => connection.events).thenAnswer((_) => events.stream);
    when(() => connection.status).thenAnswer((_) => status.stream);
    when(() => connection.currentStatus).thenAnswer((_) => status.value);
    inventory = BehaviorSubject.seeded(
      const ProjectListState.loaded(
        projects: [_one, _two, _scratch],
        folderProjects: [_one, _two],
        scratchProject: _scratch,
      ),
    );
    when(() => projectInventory.state).thenAnswer((_) => inventory.value);
    when(() => projectInventory.stateStream).thenAnswer((_) => inventory.stream);
    when(
      () => sessionRepository.getSessionPage(request: any(named: "request")),
    ).thenAnswer((invocation) => bridge.serve(invocation.namedArguments[#request] as SessionPageRequest));
    projectListService = ProjectListService(repository: MockProjectRepository());
    filterTracker = SessionListFilterTracker(connectionService: connection, projectListService: projectListService);
  });

  tearDown(() async {
    await filterTracker.dispose();
    await projectListService.dispose();
    await events.close();
    await status.close();
    await inventory.close();
    await activity.onDispose();
    await unseen.onDispose();
    await catalog.onDispose();
    sendTracker.onDispose();
  });

  /// Runs [body] in fake time over a cubit on a new [mode] window, then
  /// disposes both there.
  void withCubit(
    void Function(AllSessionsCubit cubit, FakeAsync async) body, {
    AllSessionsMode mode = AllSessionsMode.active,
  }) => fakeAsync((async) {
    final window = SessionWindowService(
      mode: mode,
      projectInventory: projectInventory,
      sessionRepository: sessionRepository,
      projectRepository: projectRepository,
      connectionService: connection,
      sseEventTracker: activity,
      sessionUnseenTracker: unseen,
      productAnalyticsService: stubbedProductAnalyticsService(),
      catalogRescanService: catalog,
    );
    final cubit = AllSessionsCubit(
      sessionSendTracker: sendTracker,
      window: window,
      projectInventory: projectInventory,
      filterTracker: filterTracker,
      sseEventTracker: activity,
      sessionUnseenTracker: unseen,
    );
    async.flushMicrotasks();
    // Live changes reach the list a timer later.
    async.elapse(Duration.zero);
    body(cubit, async);
    unawaited(cubit.close());
    unawaited(window.dispose());
    async.flushMicrotasks();
  });

  List<String> ids(AllSessionsCubit cubit) => [for (final row in cubit.state.rows) row.session.id];

  test("the rows are the window's first page, each with its project and live state", () {
    bridge.sessions = [
      _session(id: "b", updatedAt: 3, projectId: "two"),
      _session(id: "a", updatedAt: 2),
      // A project the inventory does not list has nothing to name.
      _session(id: "stray", updatedAt: 1, projectId: "gone"),
    ];
    activity.emitSessionActivity({
      "one": {"a": _running},
    });
    withCubit((cubit, async) {
      expect(ids(cubit), ["b", "a"]);
      expect(cubit.state.rows.first.project, _two);
      expect(cubit.state.rows.last.isRunning, isTrue);
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.loadMore, isNull);
      expect(cubit.state.counts, const SessionListChipCounts(all: 3, running: 0, unread: 0));

      activity.emitSessionActivity(const {});
      async.elapse(Duration.zero);
      expect(cubit.state.rows.last.isRunning, isFalse);
    });
  });

  test("a row shows a send the bridge reports from any device, and this device's own send first", () {
    bridge.sessions = [_session(id: "a", updatedAt: 2)];
    activity.emitSessionActivity({
      "one": {
        "a": const SessionActivityInfo(
          mainAgentRunning: true,
          isRunning: true,
          lastUserActivityAt: null,
          updatedAt: null,
          sending: SessionSending(targetTitle: "From the bridge"),
        ),
      },
    });
    withCubit((cubit, async) {
      expect(cubit.state.rows.single.sending, const SessionSending(targetTitle: "From the bridge"));

      const own = SessionSending(targetTitle: "Mine");
      sendTracker.start(sourceSessionId: "a", sending: own);
      async.elapse(Duration.zero);
      expect(cubit.state.rows.single.sending, own);

      sendTracker.end(sourceSessionId: "a", sending: own);
      activity.emitSessionActivity({
        "one": {"a": _running},
      });
      async.elapse(Duration.zero);
      expect(cubit.state.rows.single.sending, isNull);
    });
  });

  test("near the end a page is appended, and the loader row leaves with the last one", () {
    bridge.sessions = _sessions(count: 250);
    withCubit((cubit, async) {
      expect(ids(cubit), hasLength(200));
      expect(cubit.state.loadMore, SessionWindowLoadMore.idle);

      unawaited(cubit.loadMore());
      async.elapse(Duration.zero);
      expect(ids(cubit), hasLength(250));
      expect(ids(cubit).take(200), [for (final session in bridge.sessions.take(200)) session.id]);
      expect(cubit.state.loadMore, isNull);
    });
  });

  test("hidden sessions leave the rows, and stay counted until the bridge says otherwise", () {
    bridge.sessions = [_session(id: "a", updatedAt: 2), _session(id: "b", updatedAt: 1)];
    withCubit((cubit, async) {
      cubit.setHiddenSessionIds(sessionIds: {"a"});
      expect(ids(cubit), ["b"]);
      expect(cubit.state.counts.all, 2);
    });
  });

  test("a query narrows the loaded rows at once, then the bridge's answer replaces them", () {
    bridge.sessions = [
      ..._sessions(count: 200),
      _session(id: "old", updatedAt: 1, title: "Deploy old"),
    ];
    withCubit((cubit, async) {
      cubit.setQuery(query: "deploy");
      expect(cubit.state.query, "deploy");
      expect(ids(cubit), isEmpty);
      expect(cubit.state.awaitingAnswer, isTrue);

      async.elapse(SessionWindowService.queryDelay);
      expect(bridge.requests.last.query, "deploy");
      expect(ids(cubit), ["old"]);
      expect(cubit.state.awaitingAnswer, isFalse);

      // A cleared query asks at once.
      cubit.setQuery(query: " ");
      async.elapse(Duration.zero);
      expect(bridge.requests.last.query, isNull);
      expect(ids(cubit), hasLength(200));
    });
  });

  test("a row is interrupted while its interruption is unacknowledged and the session is not running", () {
    SessionInterruption interruption({required bool unacknowledged}) =>
        SessionInterruption(afterMessageId: "m1", unacknowledged: unacknowledged);
    bridge.sessions = [
      _session(id: "c", updatedAt: 3).copyWith(interruption: interruption(unacknowledged: true)),
      _session(id: "b", updatedAt: 2).copyWith(interruption: interruption(unacknowledged: false)),
      _session(id: "a", updatedAt: 1).copyWith(interruption: interruption(unacknowledged: true)),
    ];
    activity.emitSessionActivity({
      "one": {"a": _running},
    });
    withCubit((cubit, async) {
      expect([for (final row in cubit.state.rows) row.isInterrupted], [true, false, false]);
    });
  });

  group("recurring task runs", () {
    Session run({
      required String id,
      required int createdAt,
      int? updatedAt,
      String taskId = "daily",
      ScheduledTaskKind kind = ScheduledTaskKind.recurring,
    }) => testSession(id: id, createdAt: createdAt, updatedAt: updatedAt ?? createdAt, title: "Run $id").copyWith(
      projectID: "one",
      scheduledTask: SessionScheduledTaskMark(taskId: taskId, name: "Task $taskId", kind: kind),
    );

    test("fold into the newest run's row, which stands for the task", () {
      bridge.sessions = [
        // Continued by the user, so listed first, but not the newest run.
        run(id: "r1", createdAt: 10, updatedAt: 40),
        run(id: "r3", createdAt: 30),
        _session(id: "plain", updatedAt: 25),
        run(id: "w2", createdAt: 22, taskId: "weekly"),
        run(id: "r2", createdAt: 20),
        run(id: "o2", createdAt: 15, taskId: "once", kind: ScheduledTaskKind.once),
        run(id: "o1", createdAt: 12, taskId: "once", kind: ScheduledTaskKind.once),
      ];
      withCubit((cubit, async) {
        expect(ids(cubit), ["r3", "plain", "w2", "o2", "o1"]);
        expect([for (final row in cubit.state.rows) row.taskFold?.taskId], ["daily", null, "weekly", null, null]);
        // Archiving the task's row archives these with it.
        expect(
          [for (final run in cubit.state.rows.first.taskFold?.foldedRuns ?? const <Session>[]) run.id],
          [
            "r1",
            "r2",
          ],
        );
      });
    });

    test("an older run keeps its own row while pinned, working, waiting or cut off, then folds back", () {
      bridge.sessions = [
        run(id: "r5", createdAt: 50),
        run(id: "r4", createdAt: 40),
        run(id: "r3", createdAt: 30),
        run(id: "r2", createdAt: 20).copyWith(
          interruption: const SessionInterruption(afterMessageId: "m1", unacknowledged: true),
        ),
        run(id: "r1", createdAt: 10).copyWith(pinOrder: 1),
        run(id: "r0", createdAt: 5),
      ];
      activity.emitSessionActivity({
        "one": {
          "r4": _running,
          "r3": const SessionActivityInfo(
            sending: null,
            mainAgentRunning: false,
            awaitingInput: true,
            isRunning: false,
            lastUserActivityAt: null,
            updatedAt: null,
          ),
        },
      });
      withCubit((cubit, async) {
        expect(ids(cubit), ["r5", "r4", "r3", "r2", "r1"]);
        // Only the newest run stands for the task; a pinned run never does.
        expect([for (final row in cubit.state.rows) row.taskFold?.taskId], ["daily", null, null, null, null]);

        List<String> foldedRuns() => [
          for (final run in cubit.state.rows.first.taskFold?.foldedRuns ?? const <Session>[]) run.id,
        ];
        expect(foldedRuns(), ["r0"]);

        activity.emitSessionActivity(const {});
        async.elapse(Duration.zero);
        expect(ids(cubit), ["r5", "r2", "r1"]);
        expect(foldedRuns(), ["r4", "r3", "r0"]);
      });
    });

    test("All counts a recurring task once, unless a query lists every run", () {
      bridge
        ..sessions = [run(id: "r2", createdAt: 20), run(id: "r1", createdAt: 10)]
        ..allFolded = 1;
      withCubit((cubit, async) {
        expect(cubit.state.counts.all, 1);

        cubit.setQuery(query: "run");
        async.elapse(SessionWindowService.queryDelay);
        expect(cubit.state.counts.all, 2);
      });
    });

    test("a query or a chip lists every matching run", () {
      bridge.sessions = [run(id: "r2", createdAt: 20), run(id: "r1", createdAt: 10)];
      withCubit((cubit, async) {
        expect(ids(cubit), ["r2"]);

        cubit.setQuery(query: "run");
        async.elapse(SessionWindowService.queryDelay);
        expect(ids(cubit), ["r2", "r1"]);
        expect([for (final row in cubit.state.rows) row.taskFold?.taskId], [null, null]);

        cubit.setQuery(query: "");
        cubit.setQuickFilter(filter: SessionListQuickFilter.unread);
        async.elapse(Duration.zero);
        expect(ids(cubit), ["r2", "r1"]);
      });
    });
  });

  test("a chip and a project filter are the window's key", () {
    bridge.sessions = [_session(id: "b", updatedAt: 2, projectId: "two"), _session(id: "a", updatedAt: 1)];
    withCubit((cubit, async) {
      cubit.selectProject(projectId: "two");
      expect(ids(cubit), ["b"]);
      cubit.setQuickFilter(filter: SessionListQuickFilter.running);
      async.elapse(Duration.zero);
      expect(bridge.requests.last.projectId, "two");
      expect(bridge.requests.last.filter, SessionPageFilter.running);
    });
  });

  test("a session waiting on the user counts whatever the list shows, unless hidden or in an unlisted project", () {
    const waiting = SessionActivityInfo(
      sending: null,
      awaitingInput: true,
      isRunning: false,
      lastUserActivityAt: null,
      updatedAt: null,
    );
    bridge.sessions = [_session(id: "b", updatedAt: 2, projectId: "two"), _session(id: "a", updatedAt: 1)];
    withCubit((cubit, async) {
      expect(cubit.state.anySessionAwaitingInput, isFalse);

      // Filtered away from its project and searched for something else.
      cubit.selectProject(projectId: "one");
      cubit.setQuery(query: "nothing matches");
      activity.emitSessionActivity({
        "two": {"b": waiting},
      });
      async.elapse(SessionWindowService.queryDelay);
      expect(ids(cubit), isEmpty);
      expect(cubit.state.anySessionAwaitingInput, isTrue);

      // Inside its archive's Undo window.
      cubit.setHiddenSessionIds(sessionIds: {"b"});
      expect(cubit.state.anySessionAwaitingInput, isFalse);

      // On a page the list never loaded.
      activity.emitSessionActivity({
        "one": {"unloaded": waiting},
      });
      async.elapse(Duration.zero);
      expect(cubit.state.anySessionAwaitingInput, isTrue);

      // In a project the inventory does not list.
      activity.emitSessionActivity({
        "gone": {"stray": waiting},
      });
      async.elapse(Duration.zero);
      expect(cubit.state.anySessionAwaitingInput, isFalse);
    });
  });

  test("the default project is the filter, otherwise No project, otherwise the newest session's", () {
    const noScratch = ProjectListState.loaded(
      projects: [_one, _two],
      folderProjects: [_one, _two],
      scratchProject: null,
    );
    inventory.add(noScratch);
    bridge.sessions = [
      _session(id: "b", updatedAt: 2, projectId: "two", title: "Beta"),
      _session(id: "a", updatedAt: 1, title: "Alpha"),
    ];
    withCubit((cubit, async) {
      expect(cubit.state.defaultProjectId, "two");

      // A search keeps the newest session read before it.
      cubit.setQuery(query: "alpha");
      async.elapse(SessionWindowService.queryDelay);
      expect(ids(cubit), ["a"]);
      expect(cubit.state.defaultProjectId, "two");

      cubit.selectProject(projectId: "one");
      expect(cubit.state.defaultProjectId, "one");

      inventory.add(
        const ProjectListState.loaded(
          projects: [_one, _two, _scratch],
          folderProjects: [_one, _two],
          scratchProject: _scratch,
        ),
      );
      cubit.selectProject(projectId: null);
      async.elapse(Duration.zero);
      expect(cubit.state.defaultProjectId, "scratch");
    });
  });

  test("the default project is No project even when the newest session started in a folder project", () {
    // A session just started in "two" is the newest listed one.
    bridge.sessions = [_session(id: "b", updatedAt: 2, projectId: "two"), _session(id: "a", updatedAt: 1)];
    withCubit((cubit, async) {
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.defaultProjectId, "scratch");

      // The filter is explicit context, so it wins while it is set.
      cubit.selectProject(projectId: "two");
      expect(cubit.state.defaultProjectId, "two");
      cubit.selectProject(projectId: null);
      expect(cubit.state.defaultProjectId, "scratch");
    });
  });

  test("the newest session of a project the inventory lacks is never the default", () {
    inventory.add(const ProjectListState.loaded(projects: [_one], folderProjects: [_one], scratchProject: null));
    bridge.sessions = [
      _session(id: "b", updatedAt: 2, projectId: "gone"),
      _session(id: "a", updatedAt: 1),
    ];
    withCubit((cubit, async) {
      expect(ids(cubit), ["a"]);
      expect(cubit.state.defaultProjectId, "one");
    });
  });

  test("a failed load is the list's failure, and Retry loads while it asks again", () {
    var fail = true;
    bridge.sessions = [_session(id: "a", updatedAt: 1)];
    bridge.answer = (request) async => fail
        ? SessionPageFailure(error: ApiError.generic())
        : await (_FakeBridge()..sessions = bridge.sessions).serve(request);
    withCubit((cubit, async) {
      expect(cubit.state.failure, isNotNull);
      expect(cubit.state.isLoading, isFalse);

      fail = false;
      unawaited(cubit.retry());
      expect(cubit.state.failure, isNull);
      expect(cubit.state.isLoading, isTrue);
      async.elapse(Duration.zero);
      expect(cubit.state.isLoading, isFalse);
      expect(ids(cubit), ["a"]);
    });
  });

  test("an archived list pages its own archived window", () {
    bridge.sessions = [
      testSession(id: "x", updatedAt: 1, archivedAt: DateTime(2026, 2)).copyWith(projectID: "one"),
    ];
    withCubit(mode: AllSessionsMode.archived, (cubit, async) {
      expect(cubit.mode, AllSessionsMode.archived);
      expect(bridge.requests.single.mode, SessionPageMode.archived);
      expect(ids(cubit), ["x"]);
    });
  });

  test("on a bridge without pages every project's sessions are listed", () {
    bridge.answer = (_) async => const SessionPageUnsupported();
    for (final (projectId, sessions) in [
      ("one", [_session(id: "a", updatedAt: 1)]),
      ("two", [_session(id: "b", updatedAt: 2, projectId: "two")]),
      ("scratch", <Session>[]),
    ]) {
      when(
        () => projectRepository.listSessions(projectId: projectId),
      ).thenAnswer((_) async => ApiResponse.success(SessionListResponse(items: sessions)));
    }
    withCubit((cubit, async) {
      expect(ids(cubit), ["b", "a"]);
      expect(cubit.state.loadMore, isNull);
      expect(cubit.state.counts.all, 2);

      // A typed query narrows once typing pauses; until then the rows stay
      // the same list.
      final rows = cubit.state.rows;
      cubit.setQuery(query: "Session a");
      expect(cubit.state.query, "Session a");
      expect(cubit.state.rows, same(rows));
      async.elapse(SessionWindowService.queryDelay);
      expect(ids(cubit), ["a"]);
    });
  });

  test("on a bridge without pages a project that fails to list is the list's failure, and Retry lists it", () {
    bridge.answer = (_) async => const SessionPageUnsupported();
    var fail = true;
    when(
      () => projectRepository.listSessions(projectId: "one"),
    ).thenAnswer((_) async => ApiResponse.success(SessionListResponse(items: [_session(id: "a", updatedAt: 1)])));
    when(() => projectRepository.listSessions(projectId: "two")).thenAnswer(
      (_) async => fail
          ? ApiResponse.error(ApiError.generic())
          : ApiResponse.success(
              SessionListResponse(
                items: [_session(id: "b", updatedAt: 2, projectId: "two")],
              ),
            ),
    );
    when(
      () => projectRepository.listSessions(projectId: "scratch"),
    ).thenAnswer((_) async => ApiResponse.success(const SessionListResponse(items: [])));
    withCubit((cubit, async) {
      expect(ids(cubit), ["a"]);
      expect(cubit.state.failure, isNotNull);

      fail = false;
      unawaited(cubit.retry());
      async.elapse(Duration.zero);
      expect(ids(cubit), ["b", "a"]);
      expect(cubit.state.failure, isNull);
    });
  });

  test("an unchanged resolve emits nothing", () {
    bridge.sessions = [_session(id: "a", updatedAt: 1)];
    withCubit((cubit, async) {
      final emitted = <AllSessionsState>[];
      final subscription = cubit.stream.listen(emitted.add);
      activity.emitSessionActivity(const {"two": {}});
      async.elapse(Duration.zero);
      expect(emitted, isEmpty);
      unawaited(subscription.cancel());
    });
  });
}
