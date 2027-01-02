import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/sesori_inbox_fixture.dart";
import "../../helpers/test_helpers.dart";

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockInboxRepository() extends Mock implements InboxRepository;

class _MockNotificationCanceller() extends Mock implements NotificationCanceller;

const _main = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);
const _work = SesoriProfileSummary(
  id: "work",
  name: "Work",
  pluginId: "claude",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);

SesoriComputerState _ready({required SesoriProfileSummary profile, String bridgeId = "computer-a"}) =>
    SesoriComputerState.ready(
      bridgeId: bridgeId,
      sesori: const SesoriState(profiles: [_main, _work], eligibleHarnesses: []),
      openProfile: profile,
    );

ConnectionStatus _connected() => const ConnectionStatus.connected(
  config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
  health: HealthResponse(healthy: true, version: "2.0.0", filesystemAccessDegraded: false, bridgeKind: BridgeKind.cli),
);

SesoriInboxPage _page({
  required String id,
  required SesoriInboxPriority priority,
  required int createdAt,
  SesoriInboxPageState state = const SesoriInboxPageState.pending(),
}) => SesoriInboxPage(
  page: PendingPage(id: id, sessionId: "orchestrator", displaySessionId: null, title: id, intro: null, sections: []),
  priority: priority,
  forAgent: null,
  createdAt: createdAt,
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

SesoriInboxTodo _todo({
  required String id,
  required SesoriInboxPriority priority,
  required int createdAt,
  SesoriInboxTodoState state = const SesoriInboxTodoState.open(),
}) => SesoriInboxTodo(
  id: id,
  title: id,
  details: "",
  summary: null,
  priority: priority,
  forAgent: null,
  createdAt: createdAt,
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

final _answered = _page(
  id: "answered",
  priority: SesoriInboxPriority.urgent,
  createdAt: 1,
  state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 5),
);
final _normalOld = _page(id: "normal-old", priority: SesoriInboxPriority.normal, createdAt: 1);
final _urgentNew = _page(id: "urgent-new", priority: SesoriInboxPriority.urgent, createdAt: 3);
final _normalNew = _page(id: "normal-new", priority: SesoriInboxPriority.normal, createdAt: 2);
final _whenever = _todo(id: "whenever", priority: SesoriInboxPriority.whenever, createdAt: 1);
final _high = _todo(id: "high", priority: SesoriInboxPriority.high, createdAt: 2);
final _settled = _todo(
  id: "settled",
  priority: SesoriInboxPriority.urgent,
  createdAt: 1,
  state: const SesoriInboxTodoState.done(note: null, settledAt: 4),
);
const _report = SesoriInboxIssueReport(
  excerpt: "Error: fixture",
  versions: IssueReportVersions(bridgeVersion: "2.0.1", harness: "claude", harnessVersion: null, os: "macOS"),
);
final _withdrawn = _todo(
  id: "withdrawn",
  priority: SesoriInboxPriority.normal,
  createdAt: 1,
  state: const SesoriInboxTodoState.withdrawn(reason: "Not needed", settledAt: 6),
);

void main() {
  late _MockSesoriProfileService profileService;
  late _MockInboxRepository inboxRepository;
  late MockConnectionService connectionService;
  late BehaviorSubject<SesoriComputerState> computer;
  late BehaviorSubject<ConnectionStatus> status;
  late StreamController<InboxCounts> countChanges;
  late Map<String, SesoriInbox> inboxes;
  late MockProductAnalyticsService analytics;
  late TodoNoteDraftRepository noteDrafts;
  late PageDraftRepository pageDrafts;
  late MockFileReferenceOpenService fileOpener;
  late MockFailureReporter failureReporter;
  late _MockNotificationCanceller notificationCanceller;

  InboxCubit createCubit({ClockProvider clock = const ClockProvider()}) {
    final cubit = InboxCubit(
      profileService: profileService,
      inboxRepository: inboxRepository,
      connectionService: connectionService,
      productAnalyticsService: analytics,
      noteDrafts: noteDrafts,
      pageDrafts: pageDrafts,
      fileReferenceOpener: fileOpener,
      failureReporter: failureReporter,
      notificationCanceller: notificationCanceller,
      clock: clock,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(const SesoriTodoOutcome.done(note: null));
    registerFallbackValue(SesoriInboxItemKind.todo);
    registerFallbackValue(DateTime(2000));
  });

  List<ProductAnalyticsEvent> reported() => verify(
    () => analytics.logEvent(
      event: captureAny(named: "event"),
      occurredAtUtc: any(named: "occurredAtUtc"),
    ),
  ).captured.cast<ProductAnalyticsEvent>();

  void expectNothingReported() => verifyNever(
    () => analytics.logEvent(
      event: any(named: "event"),
      occurredAtUtc: any(named: "occurredAtUtc"),
    ),
  );

  setUp(() {
    analytics = stubbedProductAnalyticsService();
    profileService = _MockSesoriProfileService();
    inboxRepository = _MockInboxRepository();
    final authSession = FakeAuthSession(initialState: const AuthState.initial());
    noteDrafts = inMemoryTodoNoteDraftRepository(authSession: authSession);
    pageDrafts = inMemoryPageDraftRepository(authSession: authSession);
    fileOpener = MockFileReferenceOpenService();
    failureReporter = MockFailureReporter();
    notificationCanceller = _MockNotificationCanceller();
    when(
      () => notificationCanceller.cancelForInboxItem(notificationId: any(named: "notificationId")),
    ).thenAnswer((_) async {});
    when(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: any(named: "uniqueIdentifier"),
        fatal: any(named: "fatal"),
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).thenAnswer((_) async {});
    connectionService = MockConnectionService();
    computer = BehaviorSubject.seeded(_ready(profile: _main));
    status = BehaviorSubject.seeded(_connected());
    countChanges = StreamController<InboxCounts>.broadcast();
    inboxes = {
      "main": completeInbox(
        pages: [_normalOld, _answered, _urgentNew, _normalNew],
        todos: [_whenever, _settled, _high, _withdrawn],
      ),
      "work": completeInbox(
        pages: [],
        todos: [],
      ),
    };
    when(() => profileService.computer).thenAnswer((_) => computer.stream);
    when(() => connectionService.status).thenAnswer((_) => status.stream);
    when(() => inboxRepository.countChanges).thenAnswer((_) => countChanges.stream);
    when(() => inboxRepository.loadInbox(profileId: any(named: "profileId"))).thenAnswer(
      (invocation) async =>
          ApiResponse.success(inboxes[invocation.namedArguments[#profileId]] ?? fail("No inbox for this profile")),
    );
  });

  tearDown(() async {
    await computer.close();
    await status.close();
    await countChanges.close();
  });

  group("pages marked for the chat's opening", () {
    SesoriInboxPage marked({required String id, required SesoriOpeningPage opening}) =>
        _page(id: id, priority: SesoriInboxPriority.normal, createdAt: 1).copyWith(opening: opening);

    List<String> reportedOpeningFailures() => verify(
      () => failureReporter.recordFailure(
        error: any(named: "error"),
        stackTrace: any(named: "stackTrace"),
        uniqueIdentifier: captureAny(named: "uniqueIdentifier"),
        fatal: false,
        reason: any(named: "reason"),
        information: any(named: "information"),
      ),
    ).captured.cast<String>();

    test("an unknown marker, or a marked page that isn't one question, is reported once and stays waiting", () async {
      final unknown = marked(id: "newer", opening: SesoriOpeningPage.unknown);
      // No questions at all: not a one-tap card.
      final empty = marked(id: "empty", opening: SesoriOpeningPage.offer);
      inboxes["main"] = completeInbox(pages: [unknown, empty], todos: []);
      final cubit = createCubit();
      await pumpEventQueue();
      countChanges.add(const InboxCounts(profileId: "main", questions: 2, todos: 0, unread: null));
      await pumpEventQueue();

      expect(reportedOpeningFailures(), ["sesori_opening_page_invalid", "sesori_opening_page_invalid"]);
      expect((cubit.state as InboxLoaded).waitingPages.map((page) => page.page.id), containsAll(["newer", "empty"]));
    });

    test("ordinary pages are not reported", () async {
      createCubit();
      await pumpEventQueue();

      verifyNever(
        () => failureReporter.recordFailure(
          error: any(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: any(named: "uniqueIdentifier"),
          fatal: any(named: "fatal"),
          reason: any(named: "reason"),
          information: any(named: "information"),
        ),
      );
    });

    test("an opened page the card can't show is reported once, however often the card sees it", () async {
      final cubit = createCubit();
      await pumpEventQueue();

      for (var i = 0; i < 2; i++) {
        cubit.reportInvalidOpeningPage(
          pageId: "page-past",
          opening: SesoriOpeningPage.pastSessions,
          reason: "the opened page isn't one single-choice question with options",
        );
      }
      await pumpEventQueue();

      expect(reportedOpeningFailures(), ["sesori_opening_page_invalid"]);
    });
  });

  test("loads the open profile's lists, waiting items most urgent then oldest first, settled newest first", () async {
    final cubit = createCubit();
    expect(cubit.state, const InboxState.loading());
    await pumpEventQueue();

    expect(
      cubit.state,
      InboxState.loaded(
        waitingPages: [_urgentNew, _normalOld, _normalNew],
        answeredPages: [_answered],
        olderPages: const InboxOlder.none(),
        openTodos: [_high, _whenever],
        settledTodos: [_withdrawn, _settled],
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
  });

  group("notifications of handled items", () {
    int filing({required String id}) => inboxNotificationId(itemId: id, announcedAt: null);

    List<int> cleared() => verify(
      () => notificationCanceller.cancelForInboxItem(notificationId: captureAny(named: "notificationId")),
    ).captured.cast<int>();

    void expectNothingCleared() => verifyNever(
      () => notificationCanceller.cancelForInboxItem(notificationId: any(named: "notificationId")),
    );

    test("a load clears settled, handed over and snoozed items, not waiting ones", () async {
      inboxes["main"] = completeInbox(
        pages: [_answered.copyWith(notificationId: 11), _urgentNew.copyWith(notificationId: 12)],
        todos: [_settled, _high.copyWith(notificationId: 13), _whenever.copyWith(snoozedUntil: 9, notificationId: 14)],
      ).copyWith(handedOverPages: [_normalOld.copyWith(handedOverAt: 8, notificationId: 15)], handedOverTodos: []);
      createCubit();
      await pumpEventQueue();

      expect(
        cleared(),
        unorderedEquals([
          filing(id: "answered"),
          11,
          filing(id: "settled"),
          filing(id: "whenever"),
          14,
          filing(id: "normal-old"),
          15,
        ]),
      );
    });

    test("a later load clears only what is new, and a reconnect everything again", () async {
      inboxes["main"] = completeInbox(pages: [_answered, _normalOld], todos: []);
      createCubit();
      await pumpEventQueue();
      expect(cleared(), [filing(id: "answered")]);

      countChanges.add(const InboxCounts(profileId: "main", questions: 1, todos: 0, unread: null));
      await pumpEventQueue();
      expectNothingCleared();

      inboxes["main"] = completeInbox(
        pages: [
          _answered,
          _normalOld.copyWith(state: _answered.state),
        ],
        todos: [],
      );
      countChanges.add(const InboxCounts(profileId: "main", questions: 0, todos: 0, unread: null));
      await pumpEventQueue();
      expect(cleared(), [filing(id: "normal-old")]);

      status.add(_connected());
      await pumpEventQueue();
      expect(cleared(), unorderedEquals([filing(id: "answered"), filing(id: "normal-old")]));
    });

    test("an item that came back and is handled again clears its new number", () async {
      inboxes["main"] = completeInbox(pages: [_answered.copyWith(notificationId: 11)], todos: []);
      createCubit();
      await pumpEventQueue();
      cleared();

      inboxes["main"] = completeInbox(pages: [_answered.copyWith(notificationId: 21)], todos: []);
      countChanges.add(const InboxCounts(profileId: "main", questions: 0, todos: 0, unread: null));
      await pumpEventQueue();
      expect(cleared(), [21]);
    });
  });

  group("open items", () {
    InboxLoaded loadedWith({required List<SesoriInboxPage> pages, required List<SesoriInboxTodo> todos}) => InboxLoaded(
      waitingPages: pages,
      answeredPages: const [],
      olderPages: const InboxOlder.none(),
      openTodos: todos,
      settledTodos: const [],
      olderTodos: const InboxOlder.none(),
      filter: InboxFilter.open,
      itemFilter: InboxItemFilter.none,
      todoOutcomes: const {},
      tracksRead: true,
      handsOver: false,
      handedOverPages: const [],
      handedOverTodos: const [],
    );
    List<String> ids({required InboxLoaded loaded}) => [for (final item in loaded.openItems) item.id];

    test("list pages, To-dos and bug reports together, newest first whatever their priority, without approvals", () {
      final approval = _todo(id: "approval", priority: SesoriInboxPriority.urgent, createdAt: 9).copyWith(
        kind: const SesoriInboxApproval.unknown(),
      );
      final report = _todo(id: "report", priority: SesoriInboxPriority.normal, createdAt: 4).copyWith(kind: _report);
      final loaded = loadedWith(
        pages: [_normalOld, _urgentNew, _normalNew],
        todos: [approval, _whenever, _high, report],
      );

      expect(
        ids(loaded: loaded),
        ["report", "urgent-new", "high", "normal-new", "normal-old", "whenever"],
        reason: "filed at the same moment, they keep a fixed order by id",
      );
    });

    test("Open counts what it lists: approvals and bug reports, but nothing snoozed", () {
      final approval = _todo(id: "approval", priority: SesoriInboxPriority.urgent, createdAt: 9).copyWith(
        kind: const SesoriInboxApproval.unknown(),
      );
      final report = _todo(id: "report", priority: SesoriInboxPriority.normal, createdAt: 4).copyWith(kind: _report);
      final loaded = loadedWith(
        pages: [_normalOld, _urgentNew.copyWith(snoozedUntil: 99)],
        todos: [approval, report, _high.copyWith(snoozedUntil: 98)],
      );

      expect([for (final todo in loaded.openApprovals) todo.id], ["approval"]);
      expect(ids(loaded: loaded), ["report", "normal-old"]);
      expect(loaded.openCount, 3);
      expect([for (final item in loaded.snoozedItems) item.id], ["high", "urgent-new"]);
    });

    test("an update turns an item unread without moving it", () {
      final read = _normalOld.copyWith(readAt: 5, lastReadAt: 5);
      final before = loadedWith(pages: [read, _urgentNew], todos: [_high]);
      final after = loadedWith(pages: [read.copyWith(readAt: null, updatedAt: 9), _urgentNew], todos: [_high]);

      expect(ids(loaded: before), ["urgent-new", "high", "normal-old"]);
      expect(ids(loaded: after), ids(loaded: before));
      expect(before.markOf(item: before.openItems.last), InboxItemMark.none);
      expect(after.markOf(item: after.openItems.last), InboxItemMark.changed);
    });

    test("an item back from a snooze is on top and marked, until it is read or changed", () {
      final returned = _normalOld.copyWith(readAt: null, lastReadAt: 5, updatedAt: 6, returnedAt: 9);
      InboxLoaded show({required SesoriInboxPage page}) => loadedWith(pages: [page, _urgentNew], todos: [_high]);
      InboxItemMark mark({required SesoriInboxPage page}) => show(page: page).markOf(item: InboxOpenPage(page: page));

      expect(ids(loaded: show(page: returned)), ["normal-old", "urgent-new", "high"]);
      expect(mark(page: returned), InboxItemMark.returned, reason: "changed before it came back");
      expect(mark(page: returned.copyWith(lastReadAt: null)), InboxItemMark.returned, reason: "never read");
      expect(mark(page: returned.copyWith(updatedAt: 10)), InboxItemMark.changed);

      final read = returned.copyWith(readAt: 10, lastReadAt: 10);
      expect(mark(page: read), InboxItemMark.none);
      expect(
        ids(loaded: show(page: read)).first,
        "normal-old",
        reason: "reading does not move it",
      );
      expect(mark(page: read.copyWith(readAt: null)), InboxItemMark.unread, reason: "marked unread by the user");

      final fromOlderBridge = returned.copyWith(updatedAt: null, returnedAt: null);
      expect(ids(loaded: show(page: fromOlderBridge)).last, "normal-old");
      expect(mark(page: fromOlderBridge), InboxItemMark.unread);
    });
  });

  test("reloads on its profile's count changes, on reconnect, and on a profile switch", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    clearInteractions(inboxRepository);

    countChanges.add(
      const InboxCounts(
        profileId: "work",
        questions: 1,
        todos: 0,
        unread: null,
      ),
    );
    await pumpEventQueue();
    verifyNever(() => inboxRepository.loadInbox(profileId: any(named: "profileId")));

    countChanges.add(
      const InboxCounts(
        profileId: "main",
        questions: 1,
        todos: 0,
        unread: null,
      ),
    );
    await pumpEventQueue();
    status.add(_connected());
    await pumpEventQueue();
    verify(() => inboxRepository.loadInbox(profileId: "main")).called(2);

    final states = <InboxState>[];
    final subscription = cubit.stream.listen(states.add);
    addTearDown(subscription.cancel);
    computer.add(_ready(profile: _work));
    await pumpEventQueue();
    expect(states, [
      const InboxState.loading(),
      const InboxState.loaded(
        waitingPages: [],
        answeredPages: [],
        olderPages: InboxOlder.none(),
        openTodos: [],
        settledTodos: [],
        olderTodos: InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
        todoOutcomes: {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: [],
        handedOverTodos: [],
      ),
    ]);
  });

  test("only the newest load lands", () async {
    final slow = Completer<ApiResponse<SesoriInbox>>();
    var calls = 0;
    when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) {
      calls++;
      return calls == 2 ? slow.future : Future.value(ApiResponse.success(inboxes["main"] ?? fail("missing")));
    });
    final cubit = createCubit();
    await pumpEventQueue();

    countChanges.add(
      const InboxCounts(
        profileId: "main",
        questions: 0,
        todos: 0,
        unread: null,
      ),
    );
    await pumpEventQueue();
    inboxes["main"] = completeInbox(
      pages: [],
      todos: [],
    );
    countChanges.add(
      const InboxCounts(
        profileId: "main",
        questions: 0,
        todos: 0,
        unread: null,
      ),
    );
    await pumpEventQueue();
    slow.complete(
      ApiResponse.success(
        completeInbox(
          pages: [_normalOld],
          todos: const [],
        ),
      ),
    );
    await pumpEventQueue();

    expect((cubit.state as InboxLoaded).waitingPages, isEmpty);
  });

  test("closing the profile drops its lists and the load still on its way", () async {
    final slow = Completer<ApiResponse<SesoriInbox>>();
    when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) => slow.future);
    final cubit = createCubit();
    await pumpEventQueue();

    computer.add(const SesoriComputerState.pending());
    await pumpEventQueue();
    slow.complete(
      ApiResponse.success(
        completeInbox(
          pages: [_normalOld],
          todos: const [],
        ),
      ),
    );
    await pumpEventQueue();

    expect(cubit.state, const InboxState.loading());
  });

  test("a filter chosen while the lists load shows once they land", () async {
    final slow = Completer<ApiResponse<SesoriInbox>>();
    when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) => slow.future);
    final cubit = createCubit();
    await pumpEventQueue();

    cubit.showFilter(filter: InboxFilter.done);
    slow.complete(ApiResponse.success(completeInbox(pages: [_answered], todos: const [])));
    await pumpEventQueue();

    expect((cubit.state as InboxLoaded).filter, InboxFilter.done);
  });

  test("starts on Open, keeps the chosen filter through a reload, and is back on Open in another profile", () async {
    final cubit = createCubit();
    await pumpEventQueue();
    expect((cubit.state as InboxLoaded).filter, InboxFilter.open);

    cubit.showFilter(filter: InboxFilter.snoozed);
    countChanges.add(const InboxCounts(profileId: "main", questions: 1, todos: 0, unread: null));
    await pumpEventQueue();
    verify(() => inboxRepository.loadInbox(profileId: "main")).called(2);
    expect((cubit.state as InboxLoaded).filter, InboxFilter.snoozed);

    computer.add(_ready(profile: _work));
    await pumpEventQueue();
    expect((cubit.state as InboxLoaded).filter, InboxFilter.open);
  });

  group("the item filter", () {
    const orders = SesoriInboxAgentTag(id: "orders", name: "Orders");
    const site = SesoriInboxAgentTag(id: "site", name: "booking site");
    const byOrders = InboxAgentFilter.agent(agent: orders);
    final approval = _todo(id: "approval", priority: SesoriInboxPriority.urgent, createdAt: 9).copyWith(
      kind: const SesoriInboxApproval.unknown(),
      forAgent: orders,
    );
    final report = _todo(id: "report", priority: SesoriInboxPriority.urgent, createdAt: 4).copyWith(
      kind: _report,
      forAgent: orders,
    );
    final sent = _answered.copyWith(handedOverAt: 5, forAgent: site);
    final loaded = InboxLoaded(
      waitingPages: [
        _urgentNew.copyWith(forAgent: orders),
        _normalNew,
      ],
      answeredPages: [
        _page(
          id: "old",
          priority: SesoriInboxPriority.urgent,
          createdAt: 1,
          state: const SesoriInboxPageState.rejected(note: null, settledAt: 7),
        ).copyWith(forAgent: orders),
        sent,
      ],
      olderPages: const InboxOlder.none(),
      openTodos: [approval, _high.copyWith(snoozedUntil: 9), report, _whenever],
      settledTodos: [_settled],
      olderTodos: const InboxOlder.none(),
      filter: InboxFilter.open,
      itemFilter: InboxItemFilter.none,
      todoOutcomes: const {},
      tracksRead: true,
      handsOver: true,
      handedOverPages: [sent],
      handedOverTodos: const [],
    );
    List<String> shown({InboxItemType? type, InboxAgentFilter? agent, SesoriInboxPriority? priority}) {
      final narrowed = loaded.copyWith(
        itemFilter: InboxItemFilter(
          type: type,
          agent: agent ?? const InboxAgentFilter.everyone(),
          priority: priority,
        ),
      );
      expect(
        [for (final filter in InboxFilter.values) narrowed.countOf(filter: filter)],
        [
          narrowed.openApprovals.length + narrowed.openItems.length,
          narrowed.withSesoriItems.length,
          narrowed.snoozedItems.length,
          narrowed.doneItems.length,
        ],
        reason: "the counts follow it",
      );
      return [
        for (final todo in narrowed.openApprovals) todo.id,
        for (final item in [
          ...narrowed.openItems,
          ...narrowed.withSesoriItems,
          ...narrowed.snoozedItems,
          ...narrowed.doneItems,
        ])
          item.id,
      ];
    }

    test("narrows every list by kind, agent and priority together", () {
      expect(shown(type: InboxItemType.question), unorderedEquals(["urgent-new", "normal-new", "answered", "old"]));
      expect(shown(type: InboxItemType.todo), unorderedEquals(["whenever", "high", "settled"]));
      expect(shown(type: InboxItemType.approval), ["approval"]);
      expect(shown(agent: byOrders), unorderedEquals(["approval", "report", "urgent-new", "old"]));
      expect(
        shown(agent: const InboxAgentFilter.sesori()),
        unorderedEquals(["normal-new", "whenever", "high", "settled"]),
      );
      expect(
        shown(type: InboxItemType.question, agent: byOrders, priority: SesoriInboxPriority.urgent),
        ["urgent-new", "old"],
      );
      expect(shown(type: InboxItemType.bugReport, agent: const InboxAgentFilter.sesori()), isEmpty);
      expect(
        shown(type: InboxItemType.bugReport, priority: SesoriInboxPriority.normal),
        ["report"],
        reason: "a bug report's own priority is not the user's",
      );
    });

    test("keeps an item with Sesori out of Done, and known as such, when it leaves that item out", () {
      final narrowed = loaded.copyWith(
        itemFilter: const InboxItemFilter(type: InboxItemType.todo, agent: byOrders, priority: null),
      );
      expect(narrowed.withSesoriItems, isEmpty);
      expect(narrowed.isWithSesori(id: "answered"), isTrue);
    });

    test("offers Sesori and the agents items name, and a chosen one that is gone", () {
      expect(loaded.agentChoices, const [
        InboxAgentFilter.sesori(),
        InboxAgentFilter.agent(agent: site),
        byOrders,
      ]);
      const gone = InboxAgentFilter.agent(
        agent: SesoriInboxAgentTag(id: "gone", name: "Gone"),
      );
      expect(
        loaded.copyWith(itemFilter: const InboxItemFilter(type: null, agent: gone, priority: null)).agentChoices,
        contains(gone),
      );
    });

    test("stays through a reload and goes with the profile", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      const chosen = InboxItemFilter(type: InboxItemType.todo, agent: byOrders, priority: null);

      cubit.filterItems(itemFilter: chosen);
      countChanges.add(const InboxCounts(profileId: "main", questions: 1, todos: 0, unread: null));
      await pumpEventQueue();
      expect((cubit.state as InboxLoaded).itemFilter, chosen);

      computer.add(_ready(profile: _work));
      await pumpEventQueue();
      expect((cubit.state as InboxLoaded).itemFilter, InboxItemFilter.none);
    });
  });

  test("a failed first load fails, and Try again loads again", () async {
    when(
      () => inboxRepository.loadInbox(profileId: "main"),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = createCubit();
    await pumpEventQueue();
    expect(cubit.state, const InboxState.loadFailed());

    when(
      () => inboxRepository.loadInbox(profileId: "main"),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        completeInbox(
          pages: [],
          todos: [],
        ),
      ),
    );
    final refresh = cubit.refresh();
    expect(cubit.state, const InboxState.loading());
    await refresh;
    expect(cubit.state, isA<InboxLoaded>());
  });

  group("a first load that fails while the connection reconnects", () {
    const config = ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a");
    late bool online;

    setUp(() {
      online = false;
      when(() => inboxRepository.loadInbox(profileId: "work")).thenAnswer(
        (_) async =>
            online ? ApiResponse.success(completeInbox(pages: [], todos: [])) : ApiResponse.error(ApiError.generic()),
      );
    });

    /// Opens Work while the app, back from the background, reconnects.
    Future<(InboxCubit, List<InboxState>)> openWorkReconnecting() async {
      final cubit = createCubit();
      await pumpEventQueue();
      final states = <InboxState>[];
      final subscription = cubit.stream.listen(states.add);
      addTearDown(subscription.cancel);
      status.add(const ConnectionStatus.reconnecting(config: config));
      computer.add(_ready(profile: _work));
      await pumpEventQueue();
      return (cubit, states);
    }

    test("keeps loading, and the connect brings the lists", () async {
      final (cubit, states) = await openWorkReconnecting();
      expect(states, [const InboxState.loading()]);

      online = true;
      status.add(_connected());
      await pumpEventQueue();
      expect(cubit.state, isA<InboxLoaded>());
      expect(states, isNot(contains(const InboxState.loadFailed())));
    });

    for (final ended in const [
      ConnectionStatus.connectionLost(config: config),
      ConnectionStatus.bridgeOffline(config: config),
      ConnectionStatus.disconnected(),
    ]) {
      test("fails once the reconnect ends in ${ended.runtimeType}", () async {
        final (cubit, states) = await openWorkReconnecting();
        expect(states, [const InboxState.loading()]);

        status.add(ended);
        await pumpEventQueue();
        expect(cubit.state, const InboxState.loadFailed());
      });
    }

    test("one that failed just before the reconnect loads again, and fails again once that is lost", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      status.add(const ConnectionStatus.connectionLost(config: config));
      computer.add(_ready(profile: _work));
      await pumpEventQueue();
      expect(cubit.state, const InboxState.loadFailed());

      status.add(const ConnectionStatus.reconnecting(config: config));
      await pumpEventQueue();
      expect(cubit.state, const InboxState.loading());

      status.add(const ConnectionStatus.connectionLost(config: config));
      await pumpEventQueue();
      expect(cubit.state, const InboxState.loadFailed());

      status.add(const ConnectionStatus.reconnecting(config: config));
      online = true;
      status.add(_connected());
      await pumpEventQueue();
      expect(cubit.state, isA<InboxLoaded>());
    });

    test("leaves lists already shown in place", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final shown = cubit.state;
      expect(shown, isA<InboxLoaded>());

      for (final next in const [
        ConnectionStatus.reconnecting(config: config),
        ConnectionStatus.connectionLost(config: config),
        ConnectionStatus.reconnecting(config: config),
      ]) {
        status.add(next);
        await pumpEventQueue();
        expect(cubit.state, shown);
      }
    });
  });

  group("To-dos", () {
    test("Done moves the To-do to history once the bridge takes it", () async {
      final reload = Completer<ApiResponse<SesoriInbox>>();
      var calls = 0;
      when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) {
        calls++;
        return calls == 1 ? Future.value(ApiResponse.success(inboxes["main"] ?? fail("missing"))) : reload.future;
      });
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: const SesoriTodoOutcome.done(note: null),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();

      // A blank note is none.
      expect(await cubit.markDone(todoId: "high", note: " \n"), TodoOutcomeResult.sent);

      final loaded = cubit.state as InboxLoaded;
      expect(loaded.openTodos, [_whenever]);
      expect(loaded.settledTodos.map((todo) => todo.id), ["high", "withdrawn", "settled"]);
      expect(loaded.settledTodos.first.state, isA<SesoriInboxTodoDone>());
      expect(reported(), [const ProductAnalyticsEvent.inboxTodoFinished(outcome: AnalyticsInboxTodoOutcome.done)]);
    });

    test("a Done whose reload landed first shows the To-do once", () async {
      final settle = Completer<ApiResponse<TodoSettleResult>>();
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: const SesoriTodoOutcome.done(note: null),
        ),
      ).thenAnswer((_) => settle.future);
      final cubit = createCubit();
      await pumpEventQueue();

      final done = cubit.markDone(todoId: "high", note: "");
      inboxes["main"] = completeInbox(
        pages: const [],
        todos: [
          _whenever,
          _high.copyWith(state: const SesoriInboxTodoState.done(note: null, settledAt: 9)),
        ],
      );
      countChanges.add(
        const InboxCounts(
          profileId: "main",
          questions: 0,
          todos: 1,
          unread: null,
        ),
      );
      await pumpEventQueue();
      settle.complete(ApiResponse.success(const TodoSettleResult.accepted()));

      expect(await done, TodoOutcomeResult.sent);
      final loaded = cubit.state as InboxLoaded;
      expect(loaded.settledTodos.where((todo) => todo.id == "high"), hasLength(1));
    });

    test("Reject sends the trimmed note as can't do, and a failure keeps the To-do with its failure", () async {
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: any(named: "outcome"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.reject(todoId: "high", note: "  No card\n"), TodoOutcomeResult.failed);
      await pumpEventQueue();

      verify(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: const SesoriTodoOutcome.cantDo(note: "No card"),
        ),
      ).called(1);
      final loaded = cubit.state as InboxLoaded;
      expect(loaded.openTodos, contains(_high));
      expect(loaded.todoOutcomes, {"high": const InboxSendFailed(choice: TodoOutcomeKind.reject)});
      expectNothingReported();
    });

    test("Approve settles the approval as done, unreported", () async {
      when(
        () => inboxRepository.answerApproval(
          computer: any(named: "computer"),
          todoId: "high",
          decision: SesoriApprovalDecision.alwaysAllow,
          allowFor: null,
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(
        await cubit.answerApproval(todoId: "high", decision: SesoriApprovalDecision.alwaysAllow, allowFor: null),
        TodoOutcomeResult.sent,
      );

      final loaded = cubit.state as InboxLoaded;
      expect(loaded.settledTodos.first.id, "high");
      expect(loaded.settledTodos.first.state, isA<SesoriInboxTodoDone>());
      expectNothingReported();
    });

    test("Deny settles the approval as can't do; an answered one says so", () async {
      when(
        () => inboxRepository.answerApproval(
          computer: any(named: "computer"),
          todoId: "high",
          decision: SesoriApprovalDecision.deny,
          allowFor: null,
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.alreadySettled()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(
        await cubit.answerApproval(todoId: "high", decision: SesoriApprovalDecision.deny, allowFor: null),
        TodoOutcomeResult.alreadySettled,
      );
    });

    test("a failed approval answer keeps it open with its failure", () async {
      when(
        () => inboxRepository.answerApproval(
          computer: any(named: "computer"),
          todoId: "high",
          decision: SesoriApprovalDecision.approve,
          allowFor: null,
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(
        await cubit.answerApproval(todoId: "high", decision: SesoriApprovalDecision.approve, allowFor: null),
        TodoOutcomeResult.failed,
      );
      final loaded = cubit.state as InboxLoaded;
      expect(loaded.openTodos, contains(_high));
      expect(loaded.todoOutcomes, {"high": const InboxSendFailed(choice: TodoOutcomeKind.approve)});
    });

    test("a Done the bridge accepts after the user left the screen is still reported", () async {
      final settle = Completer<ApiResponse<TodoSettleResult>>();
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: const SesoriTodoOutcome.done(note: null),
        ),
      ).thenAnswer((_) => settle.future);
      final cubit = createCubit();
      await pumpEventQueue();

      final done = cubit.markDone(todoId: "high", note: "");
      await cubit.close();
      settle.complete(ApiResponse.success(const TodoSettleResult.accepted()));
      await done;

      expect(reported(), [const ProductAnalyticsEvent.inboxTodoFinished(outcome: AnalyticsInboxTodoOutcome.done)]);
    });

    test("an accepted Reject reports the To-do dismissed", () async {
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: const SesoriTodoOutcome.cantDo(note: ""),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.reject(todoId: "high", note: ""), TodoOutcomeResult.sent);
      expect(reported(), [
        const ProductAnalyticsEvent.inboxTodoFinished(outcome: AnalyticsInboxTodoOutcome.dismissed),
      ]);
    });

    test("an already settled To-do reports it, and shows how it closed once reloaded", () async {
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: any(named: "outcome"),
        ),
      ).thenAnswer((_) async {
        // Sesori withdrew it before the user's outcome reached the computer.
        inboxes["main"] = completeInbox(
          pages: const [],
          todos: [
            _whenever,
            _high.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Fixed it", settledAt: 9)),
          ],
        );
        return ApiResponse.success(const TodoSettleResult.alreadySettled());
      });
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.reject(todoId: "high", note: ""), TodoOutcomeResult.alreadySettled);

      final loaded = cubit.state as InboxLoaded;
      expect(loaded.openTodos, [_whenever]);
      expect(
        loaded.todoById(id: "high")?.state,
        const SesoriInboxTodoState.withdrawn(reason: "Fixed it", settledAt: 9),
      );
      expect(loaded.todoOutcomes, isEmpty);
      expectNothingReported();
    });

    test("Done sends its note, trimmed", () async {
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: const SesoriTodoOutcome.done(note: "Paid"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.markDone(todoId: "high", note: " Paid "), TodoOutcomeResult.sent);
      expect(
        (cubit.state as InboxLoaded).todoById(id: "high")?.state,
        isA<SesoriInboxTodoDone>().having((state) => state.note, "note", "Paid"),
      );
    });

    test("Refine shows the request on the open To-do once the bridge takes it", () async {
      final reload = Completer<ApiResponse<SesoriInbox>>();
      var calls = 0;
      when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) {
        calls++;
        return calls == 1 ? Future.value(ApiResponse.success(inboxes["main"] ?? fail("missing"))) : reload.future;
      });
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: "Which card?",
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();

      final refined = cubit.refine(todoId: "high", note: " Which card? ");
      expect((cubit.state as InboxLoaded).todoOutcomes, {"high": const InboxSending(choice: TodoOutcomeKind.refine)});
      expect(await refined, TodoRefineResult.sent);
      expect((cubit.state as InboxLoaded).todoOutcomes, isEmpty);

      final high = (cubit.state as InboxLoaded).openTodos.firstWhere((todo) => todo.id == "high");
      expect(high.question, isA<SesoriInboxTodoQuestionAsked>().having((q) => q.question, "question", "Which card?"));
      expect(reported(), [const ProductAnalyticsEvent.inboxTodoRefineRequested()]);
    });

    test("Refine sends an empty note when the user left none", () async {
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: "",
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.refine(todoId: "high", note: "  "), TodoRefineResult.sent);
      final high = (cubit.state as InboxLoaded).openTodos.firstWhere((todo) => todo.id == "high");
      expect(high.question, isA<SesoriInboxTodoQuestionAsked>().having((q) => q.question, "question", ""));
    });

    test("Refine whose reload brought Sesori's answer first keeps the answer", () async {
      final ask = Completer<ApiResponse<TodoSettleResult>>();
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: "Which card?",
        ),
      ).thenAnswer((_) => ask.future);
      final cubit = createCubit();
      await pumpEventQueue();

      final asked = cubit.refine(todoId: "high", note: "Which card?");
      const answer = SesoriInboxTodoQuestion.answered(
        question: "Which card?",
        askedAt: 3,
        reply: "The blue one",
        answeredAt: 4,
      );
      inboxes["main"] = completeInbox(
        pages: const [],
        todos: [
          _whenever,
          _high.copyWith(question: answer),
        ],
      );
      countChanges.add(
        const InboxCounts(
          profileId: "main",
          questions: 0,
          todos: 2,
          unread: null,
        ),
      );
      await pumpEventQueue();
      ask.complete(ApiResponse.success(const TodoSettleResult.accepted()));

      expect(await asked, TodoRefineResult.sent);
      final high = (cubit.state as InboxLoaded).openTodos.firstWhere((todo) => todo.id == "high");
      expect(high.question, answer);
    });

    test("Refine again after Sesori answered the same request shows it waiting, not the old answer", () async {
      const earlier = SesoriInboxTodoQuestion.answered(question: "", askedAt: 1, reply: "Clearer now", answeredAt: 2);
      final first = completeInbox(
        pages: const [],
        todos: [
          _whenever,
          _high.copyWith(question: earlier),
        ],
      );
      final reload = Completer<ApiResponse<SesoriInbox>>();
      var calls = 0;
      when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) {
        calls++;
        return calls == 1 ? Future.value(ApiResponse.success(first)) : reload.future;
      });
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: "",
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.refine(todoId: "high", note: ""), TodoRefineResult.sent);
      final high = (cubit.state as InboxLoaded).openTodos.firstWhere((todo) => todo.id == "high");
      expect(high.question, isA<SesoriInboxTodoQuestionAsked>().having((q) => q.question, "question", ""));
    });

    test("an unsent note outlives the cubit and a failed send, and goes once Done is taken", () async {
      TodoSettleResult? taken;
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: any(named: "outcome"),
        ),
      ).thenAnswer((_) async {
        final result = taken;
        return result == null ? ApiResponse.error(ApiError.generic()) : ApiResponse.success(result);
      });
      final first = createCubit();
      await pumpEventQueue();
      first.setTodoNote(todoId: "high", note: "Paid ");
      expect(await first.markDone(todoId: "high", note: "Paid"), TodoOutcomeResult.failed);
      await first.close();

      final second = createCubit();
      await pumpEventQueue();
      expect(second.todoNote(todoId: "high"), "Paid ");
      expect(second.todoNote(todoId: "whenever"), isNull);
      taken = const TodoSettleResult.accepted();
      final done = second.markDone(todoId: "high", note: "Paid");
      // Closing the screen while it sends leaves no note behind either.
      await second.close();
      await done;
      expect(noteDrafts.get(todoId: "high"), isNull);
    });

    test("a load drops what is unsent only for items closed for good", () async {
      const state = SesoriInboxPageState.answered(answers: [], note: null, settledAt: 5);
      SesoriInboxPage page({required String id, required SesoriInboxPageState state, required int? handedOverAt}) =>
          _page(
            id: id,
            priority: SesoriInboxPriority.normal,
            createdAt: 1,
            state: state,
          ).copyWith(handedOverAt: handedOverAt);
      final pages = [
        page(id: "waiting", state: const SesoriInboxPageState.pending(), handedOverAt: null),
        page(id: "refining", state: const SesoriInboxPageState.pending(), handedOverAt: 5),
        page(id: "answered, with Sesori", state: state, handedOverAt: 5),
        page(id: "answered", state: state, handedOverAt: null),
        page(
          id: "withdrawn",
          state: const SesoriInboxPageState.withdrawn(reason: "Not needed", settledAt: 5),
          handedOverAt: null,
        ),
      ];
      final todos = [_high, _settled.copyWith(id: "with Sesori", handedOverAt: 5), _settled, _withdrawn];
      for (final page in pages) {
        pageDrafts.save(
          requestId: page.page.id,
          draft: PageDraft.empty.withNote(note: "Mine"),
        );
      }
      for (final todo in [...todos, _whenever]) {
        noteDrafts.save(todoId: todo.id, note: "Mine");
      }
      inboxes["main"] = SesoriInbox(
        pages: pages,
        todos: todos,
        settledPageCount: 0,
        settledTodoCount: 0,
        olderPages: null,
        olderTodos: null,
        unread: null,
        handedOverPages: null,
        handedOverTodos: null,
      );
      createCubit();
      await pumpEventQueue();
      expect(
        [
          for (final page in pages)
            if (pageDrafts.get(requestId: page.page.id) != null) page.page.id,
        ],
        ["waiting", "refining", "answered, with Sesori"],
      );
      expect(
        [
          for (final todo in [...todos, _whenever])
            if (noteDrafts.get(todoId: todo.id) != null) todo.id,
        ],
        // The last one isn't in the lists at all.
        ["high", "with Sesori", "whenever"],
      );
    });

    test("a load never drops the note of a To-do open here, or whose outcome is sending or failed", () async {
      final settledHigh = _settled.copyWith(id: "high");
      Future<void> loadAsClosed() async {
        inboxes["main"] = inboxes.values.first.copyWith(todos: [settledHigh]);
        countChanges.add(const InboxCounts(profileId: "main", questions: 0, todos: 0, unread: 0));
        await pumpEventQueue();
      }

      final answer = Completer<ApiResponse<TodoSettleResult>>();
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: any(named: "outcome"),
        ),
      ).thenAnswer((_) => answer.future);
      final cubit = createCubit();
      await pumpEventQueue();
      cubit.setTodoNote(todoId: "high", note: "Paid");
      String insert({required VoiceFieldKind kind, required String id, required String words}) => words;
      cubit.attachTodoNote(todoId: "high", insertAtCursor: insert);
      await loadAsClosed();
      expect(cubit.todoNote(todoId: "high"), "Paid", reason: "open");
      final sending = cubit.markDone(todoId: "high", note: "Paid");
      cubit.detachTodoNote(todoId: "high", insertAtCursor: insert);
      await loadAsClosed();
      expect(cubit.todoNote(todoId: "high"), "Paid", reason: "sending");
      answer.complete(ApiResponse.error(ApiError.generic()));
      await sending;
      await loadAsClosed();
      expect(cubit.todoNote(todoId: "high"), "Paid", reason: "failed");

      final reopened = createCubit();
      await pumpEventQueue();
      expect(reopened.todoNote(todoId: "high"), "Paid", reason: "failed before the Inbox was opened again");
    });

    test("a note written while an earlier Refine was on its way stays", () async {
      final answer = Completer<ApiResponse<TodoSettleResult>>();
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: any(named: "question"),
        ),
      ).thenAnswer((_) => answer.future);
      final cubit = createCubit();
      await pumpEventQueue();
      cubit.setTodoNote(todoId: "high", note: "Which card?");
      final sending = cubit.refine(todoId: "high", note: "Which card?");
      cubit.setTodoNote(todoId: "high", note: "And by when?");
      answer.complete(ApiResponse.success(const TodoSettleResult.accepted()));
      await sending;
      expect(cubit.todoNote(todoId: "high"), "And by when?");
    });

    test("a sent Refine drops the note it sent, not one a sign-in's request for help left unsent", () async {
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: any(named: "question"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
      final cubit = createCubit();
      await pumpEventQueue();
      cubit.setTodoNote(todoId: "high", note: "Which card? ");
      await cubit.refine(todoId: "high", note: "The sign-in failed");
      expect(cubit.todoNote(todoId: "high"), "Which card? ");
      await cubit.refine(todoId: "high", note: "Which card?");
      expect(cubit.todoNote(todoId: "high"), isNull);
    });

    test("a note waits for its own computer: another one neither shows it nor drops it", () async {
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: any(named: "outcome"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null)),
      );
      final cubit = createCubit();
      await pumpEventQueue();
      cubit.setTodoNote(todoId: "high", note: "Paid");

      final here = inboxes["main"] ?? fail("No inbox on this computer");
      inboxes["main"] = completeInbox(pages: const [], todos: [_whenever]);
      computer.add(_ready(profile: _main, bridgeId: "computer-b"));
      await pumpEventQueue();
      expect(cubit.state, isA<InboxLoaded>().having((loaded) => loaded.todoById(id: "high"), "To-do", isNull));
      expect(cubit.todoNote(todoId: "whenever"), isNull);
      // The other computer knows no such To-do.
      expect(await cubit.markDone(todoId: "high", note: "Paid"), TodoOutcomeResult.failed);
      await pumpEventQueue();

      inboxes["main"] = here;
      computer.add(_ready(profile: _main));
      await pumpEventQueue();
      expect(cubit.state, isA<InboxLoaded>().having((loaded) => loaded.todoById(id: "high"), "To-do", isNotNull));
      expect(cubit.todoNote(todoId: "high"), "Paid");
    });

    test("what the user types survives a late Show older answer that still lists the To-do as closed", () async {
      final answer = Completer<ApiResponse<SesoriInboxSettledTodos>>();
      when(
        () => inboxRepository.loadOlderTodos(profileId: "main", before: "cursor"),
      ).thenAnswer((_) => answer.future);
      inboxes["main"] = completeInbox(pages: const [], todos: [_whenever]).copyWith(olderTodos: "cursor");
      final cubit = createCubit();
      await pumpEventQueue();
      final showing = cubit.showOlder(list: InboxDoneList.todos);
      // Meanwhile Sesori gives it back.
      inboxes["main"] = completeInbox(pages: const [], todos: [_high, _whenever]);
      await cubit.refresh();
      cubit.setTodoNote(todoId: "high", note: "Paid");
      answer.complete(
        ApiResponse.success(
          SesoriInboxSettledTodos(
            todos: [_high.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Fixed it", settledAt: 9))],
            older: null,
          ),
        ),
      );
      await showing;
      cubit.dropClosedTodoNote(todoId: "high");
      expect(cubit.todoNote(todoId: "high"), "Paid");
    });

    test("the open To-do's unsent note goes once the lists hold it as closed, not while they don't know", () async {
      final cubit = createCubit()
        ..setTodoNote(todoId: "high", note: "Paid")
        ..setTodoNote(todoId: "elsewhere", note: "Later")
        ..dropClosedTodoNote(todoId: "high");
      await pumpEventQueue();
      cubit
        ..attachTodoNote(todoId: "high", insertAtCursor: ({required kind, required id, required words}) => words)
        ..dropClosedTodoNote(todoId: "high")
        ..dropClosedTodoNote(todoId: "elsewhere");
      expect((cubit.todoNote(todoId: "high"), cubit.todoNote(todoId: "elsewhere")), ("Paid", "Later"));

      inboxes["main"] = completeInbox(
        pages: const [],
        todos: [
          _whenever,
          _high.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Fixed it", settledAt: 9)),
        ],
      );
      await cubit.refresh();
      expect(cubit.todoNote(todoId: "high"), "Paid", reason: "Its detail is open.");
      cubit.dropClosedTodoNote(todoId: "high");
      expect(cubit.todoNote(todoId: "high"), isNull);
    });

    test(
      "words for a note go to its box, after it closed to the unsent note, and nowhere once the To-do closed",
      () async {
        final cubit = createCubit();
        await pumpEventQueue();
        bool speak(VoiceSurface surface, String words) =>
            surface.take(field: (surface: surface, kind: VoiceFieldKind.note, id: "high"), words: words);
        String insert({required VoiceFieldKind kind, required String id, required String words}) =>
            "$words, in the box";

        cubit.attachTodoNote(todoId: "high", insertAtCursor: insert);
        final first = cubit.todoVoiceSurface(todoId: "high");
        expect(speak(first, "Paid"), isTrue);
        expect(cubit.todoNote(todoId: "high"), "Paid, in the box");

        cubit.detachTodoNote(todoId: "high", insertAtCursor: insert);
        expect(speak(first, "today"), isTrue);
        expect(cubit.todoNote(todoId: "high"), "Paid, in the box today");

        cubit.attachTodoNote(todoId: "high", insertAtCursor: insert);
        final second = cubit.todoVoiceSurface(todoId: "high");
        expect(second.round, const VoiceRound.todo(updatedAt: null));
        expect(first.round, second.round);
        final open = inboxes["main"] ?? fail("No inbox on this computer");
        inboxes["main"] = completeInbox(pages: const [], todos: [_whenever]);
        await cubit.refresh();
        inboxes["main"] = open;
        await cubit.refresh();
        expect(speak(second, "late"), isFalse, reason: "The To-do closed and came back.");
        expect(second.round, isNull);
        expect(cubit.todoNote(todoId: "high"), "Paid, in the box today");
      },
    );

    test("a late answer to Done leaves a To-do that came back open, with the note written since", () async {
      final answer = Completer<ApiResponse<TodoSettleResult>>();
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: any(named: "outcome"),
        ),
      ).thenAnswer((_) => answer.future);
      final cubit = createCubit();
      await pumpEventQueue();
      final open = inboxes["main"] ?? fail("No inbox on this computer");
      // As the open detail does.
      final detail = cubit.stream.listen((_) => cubit.dropClosedTodoNote(todoId: "high"));
      addTearDown(detail.cancel);

      cubit.setTodoNote(todoId: "high", note: "first");
      final sending = cubit.markDone(todoId: "high", note: "first");
      inboxes["main"] = completeInbox(
        pages: const [],
        todos: [
          _high.copyWith(state: const SesoriInboxTodoState.done(note: "first", settledAt: 9)),
          _whenever,
        ],
      );
      await cubit.refresh();
      inboxes["main"] = open;
      await cubit.refresh();
      cubit.setTodoNote(todoId: "high", note: "second");
      answer.complete(ApiResponse.success(const TodoSettleResult.accepted()));
      await sending;
      await pumpEventQueue();
      expect(
        cubit.state,
        isA<InboxLoaded>().having((loaded) => loaded.todoById(id: "high")?.state, "To-do", isA<SesoriInboxTodoOpen>()),
      );
      expect(cubit.todoNote(todoId: "high"), "second");
    });

    test("an answer that the To-do was closed already drops the note it had, not one written since", () async {
      late Completer<ApiResponse<TodoSettleResult>> answer;
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: any(named: "question"),
        ),
      ).thenAnswer((_) => answer.future);
      when(
        () => inboxRepository.settleTodo(
          computer: any(named: "computer"),
          todoId: "high",
          outcome: any(named: "outcome"),
        ),
      ).thenAnswer((_) => answer.future);
      for (final (send, since) in <(Future<Object> Function(InboxCubit cubit), String?)>[
        ((cubit) => cubit.refine(todoId: "high", note: "Paid"), null),
        ((cubit) => cubit.refine(todoId: "high", note: "Paid"), "Paid twice"),
        ((cubit) => cubit.markDone(todoId: "high", note: "Paid"), null),
        ((cubit) => cubit.markDone(todoId: "high", note: "Paid"), "Paid twice"),
      ]) {
        answer = Completer();
        final cubit = createCubit();
        await pumpEventQueue();
        cubit.setTodoNote(todoId: "high", note: "Paid");
        final sending = send(cubit);
        await cubit.close();
        if (since != null) noteDrafts.save(todoId: "high", note: since);
        answer.complete(ApiResponse.success(const TodoSettleResult.alreadySettled()));
        await sending;
        expect(noteDrafts.get(todoId: "high"), since);
      }
    });

    test("Refine on a To-do settled meanwhile reports it settled, and a failure marks it failed", () async {
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "high",
          question: any(named: "question"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.alreadySettled()));
      when(
        () => inboxRepository.askTodo(
          computer: any(named: "computer"),
          todoId: "whenever",
          question: any(named: "question"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();

      expect(await cubit.refine(todoId: "high", note: "Why?"), TodoRefineResult.settled);
      expect(await cubit.refine(todoId: "whenever", note: "Why?"), TodoRefineResult.failed);
      await pumpEventQueue();
      final loaded = cubit.state as InboxLoaded;
      expect(loaded.openTodos.every((todo) => todo.question == null), isTrue);
      expect(loaded.todoOutcomes, {"whenever": const InboxSendFailed(choice: TodoOutcomeKind.refine)});
      expectNothingReported();
    });
  });

  group("read state", () {
    final approval = _todo(id: "approval", priority: SesoriInboxPriority.high, createdAt: 3).copyWith(
      kind: const SesoriInboxApproval.replyTokenCommand(command: "gh auth token", sessionId: "s", sessionTitle: null),
    );
    final read = _todo(id: "read", priority: SesoriInboxPriority.normal, createdAt: 4).copyWith(readAt: 9);

    void inboxWithReadState({required int? unread}) {
      inboxes["main"] = completeInbox(pages: [_normalOld], todos: [_high, approval, read]).copyWith(unread: unread);
    }

    test("an item shows unread only from a bridge that keeps read state", () async {
      inboxWithReadState(unread: 2);
      final cubit = createCubit();
      await pumpEventQueue();
      final loaded = cubit.state as InboxLoaded;
      expect(loaded.tracksRead, isTrue);
      expect(
        [for (final item in loaded.openItems) loaded.isUnread(item: item)],
        [false, true, true],
        reason: "read, high, normal-old: unread unless read",
      );

      inboxWithReadState(unread: null);
      await cubit.refresh();
      final older = cubit.state as InboxLoaded;
      expect(older.tracksRead, isFalse);
      expect(older.openItems.any((item) => older.isUnread(item: item)), isFalse);
    });

    test("opening an unread To-do reads it at once and on the bridge; approvals and read ones are left", () async {
      inboxWithReadState(unread: 2);
      when(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: true,
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
      final cubit = createCubit();
      await pumpEventQueue();

      await cubit.markTodoRead(todoId: "high");
      final loaded = cubit.state as InboxLoaded;
      expect(
        loaded.isUnread(
          item: InboxOpenTodo(todo: loaded.todoById(id: "high") ?? fail("gone")),
        ),
        isFalse,
      );
      verify(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: true,
        ),
      ).called(1);

      await cubit.markTodoRead(todoId: "approval");
      await cubit.markTodoRead(todoId: "read");
      await cubit.markTodoRead(todoId: "high");
      verifyNever(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          read: any(named: "read"),
        ),
      );
    });

    test("nothing is marked read on a bridge without read state", () async {
      inboxWithReadState(unread: null);
      final cubit = createCubit();
      await pumpEventQueue();
      await cubit.markTodoRead(todoId: "high");
      verifyNever(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          read: any(named: "read"),
        ),
      );
    });

    test("a failed read with a failed reload shows the To-do unread, and opening it again retries", () async {
      inboxWithReadState(unread: 2);
      when(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: true,
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();
      when(
        () => inboxRepository.loadInbox(profileId: any(named: "profileId")),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

      await cubit.markTodoRead(todoId: "high");
      await pumpEventQueue();
      final loaded = cubit.state as InboxLoaded;
      expect(
        loaded.isUnread(
          item: InboxOpenTodo(todo: loaded.todoById(id: "high") ?? fail("gone")),
        ),
        isTrue,
      );

      await cubit.markTodoRead(todoId: "high");
      verify(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: true,
        ),
      ).called(2);
    });

    test("a read that fails after the cubit closed changes nothing and throws nothing", () async {
      inboxWithReadState(unread: 2);
      final pending = Completer<ApiResponse<SuccessEmptyResponse>>();
      when(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: true,
        ),
      ).thenAnswer((_) => pending.future);
      final cubit = createCubit();
      await pumpEventQueue();

      final read = cubit.markTodoRead(todoId: "high");
      await cubit.close();
      pending.complete(ApiResponse.error(ApiError.generic()));
      await expectLater(read, completes);
    });

    test("a failed read reloads, so the To-do shows unread again as the bridge has it", () async {
      inboxWithReadState(unread: 2);
      when(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: true,
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();

      await cubit.markTodoRead(todoId: "high");
      await pumpEventQueue();
      final loaded = cubit.state as InboxLoaded;
      expect(
        loaded.isUnread(
          item: InboxOpenTodo(todo: loaded.todoById(id: "high") ?? fail("gone")),
        ),
        isTrue,
      );
    });
  });

  group("mark unread and snooze", () {
    final read = _todo(id: "read", priority: SesoriInboxPriority.normal, createdAt: 4).copyWith(readAt: 9);
    final snoozed = _todo(id: "snoozed", priority: SesoriInboxPriority.high, createdAt: 5).copyWith(snoozedUntil: 50);
    final readPage = _normalOld.copyWith(readAt: 9);
    // A Wednesday.
    final now = DateTime(2026, 12, 16, 14, 30);

    setUp(() {
      inboxes["main"] = completeInbox(pages: [readPage], todos: [_high, read, snoozed]).copyWith(unread: 1);
      when(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          read: any(named: "read"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
      when(
        () => inboxRepository.snooze(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          until: any(named: "until"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    });

    List<String> ids(List<InboxOpenItem> items) => [for (final item in items) item.id];

    test("snoozed items leave the open list for the Snoozed list and never show unread", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final loaded = cubit.state as InboxLoaded;
      expect(ids(loaded.openItems), ["read", "high", "normal-old"]);
      expect(ids(loaded.snoozedItems), ["snoozed"]);
      expect(loaded.isUnread(item: loaded.snoozedItems.single), isFalse);
    });

    test("mark unread shows the item unread at once and tells the bridge", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final page = (cubit.state as InboxLoaded).openItems.firstWhere((item) => item.id == "normal-old");

      expect(await cubit.markUnread(item: page), InboxItemChangeResult.sent);
      final loaded = cubit.state as InboxLoaded;
      expect(loaded.isUnread(item: loaded.openItems.firstWhere((item) => item.id == "normal-old")), isTrue);
      verify(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.page,
          id: "normal-old",
          read: false,
        ),
      ).called(1);
    });

    test("snoozing moves the item to the Snoozed list until the chosen local time", () async {
      final cubit = createCubit(clock: _FixedClock(now: now));
      await pumpEventQueue();
      final item = (cubit.state as InboxLoaded).openItems.firstWhere((item) => item.id == "read");

      expect(await cubit.snooze(item: item, choice: InboxSnoozeChoice.tomorrow), InboxItemChangeResult.sent);
      final loaded = cubit.state as InboxLoaded;
      expect(ids(loaded.openItems), ["high", "normal-old"]);
      expect(ids(loaded.snoozedItems), ["snoozed", "read"]);
      verify(
        () => inboxRepository.snooze(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "read",
          until: DateTime(2026, 12, 17, 9),
        ),
      ).called(1);
    });

    test("a failed snooze reloads, so the item waits again as the bridge has it", () async {
      when(
        () => inboxRepository.snooze(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          until: any(named: "until"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();
      final item = (cubit.state as InboxLoaded).openItems.first;

      expect(await cubit.snooze(item: item, choice: InboxSnoozeChoice.inAnHour), InboxItemChangeResult.failed);
      await pumpEventQueue();
      expect(ids((cubit.state as InboxLoaded).openItems), ["read", "high", "normal-old"]);
    });

    test("a second change to an item waits for the first to settle, and a gone item is left alone", () async {
      final pending = Completer<ApiResponse<SuccessEmptyResponse>>();
      when(
        () => inboxRepository.snooze(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          until: any(named: "until"),
        ),
      ).thenAnswer((_) => pending.future);
      final cubit = createCubit();
      await pumpEventQueue();
      final item = (cubit.state as InboxLoaded).openItems.firstWhere((item) => item.id == "read");

      final first = cubit.snooze(item: item, choice: InboxSnoozeChoice.inAnHour);
      expect(await cubit.markUnread(item: item), InboxItemChangeResult.busy);
      verifyNever(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          read: any(named: "read"),
        ),
      );
      pending.complete(ApiResponse.success(const SuccessEmptyResponse()));
      expect(await first, InboxItemChangeResult.sent);
      expect(await cubit.markUnread(item: item), InboxItemChangeResult.sent);

      final gone = InboxOpenTodo(todo: _high);
      inboxes["main"] = completeInbox(pages: [readPage], todos: [read, snoozed]).copyWith(unread: 1);
      await cubit.refresh();
      expect(await cubit.markUnread(item: gone), InboxItemChangeResult.gone);
      verifyNever(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: false,
        ),
      );
    });

    test("a failed mark unread with a failed reload shows the item read again", () async {
      when(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: any(named: "kind"),
          id: any(named: "id"),
          read: any(named: "read"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();
      when(
        () => inboxRepository.loadInbox(profileId: any(named: "profileId")),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final item = (cubit.state as InboxLoaded).openItems.firstWhere((item) => item.id == "read");

      expect(await cubit.markUnread(item: item), InboxItemChangeResult.failed);
      await pumpEventQueue();
      final loaded = cubit.state as InboxLoaded;
      expect(loaded.isUnread(item: loaded.openItems.firstWhere((item) => item.id == "read")), isFalse);
    });

    test("Mark as unread waits for the read of opening the item, while a snooze goes ahead", () async {
      final read = Completer<ApiResponse<SuccessEmptyResponse>>();
      when(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: true,
        ),
      ).thenAnswer((_) => read.future);
      final cubit = createCubit();
      await pumpEventQueue();

      final reading = cubit.markTodoRead(todoId: "high");
      final item = (cubit.state as InboxLoaded).openItems.firstWhere((item) => item.id == "high");
      expect(await cubit.markUnread(item: item), InboxItemChangeResult.busy);
      verifyNever(
        () => inboxRepository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "high",
          read: false,
        ),
      );
      expect(await cubit.snooze(item: item, choice: InboxSnoozeChoice.inAnHour), InboxItemChangeResult.sent);

      read.complete(ApiResponse.success(const SuccessEmptyResponse()));
      await reading;
      expect(await cubit.markUnread(item: item), InboxItemChangeResult.sent);
    });

    // Opening the To-do reads it outside the one-change guard, so a snooze
    // can overlap that read; each failure must undo only its own field.
    for (final (name, readSettlesFirst, readFails) in [
      ("the read fails, then the snooze", true, true),
      ("the snooze fails, then the read", false, true),
      ("only the snooze fails", true, false),
    ]) {
      test("a snooze overlapping the read of opening the item never stays shown unsaved: $name", () async {
        final read = Completer<ApiResponse<SuccessEmptyResponse>>();
        final snooze = Completer<ApiResponse<SuccessEmptyResponse>>();
        when(
          () => inboxRepository.setRead(
            computer: any(named: "computer"),
            kind: SesoriInboxItemKind.todo,
            id: "high",
            read: true,
          ),
        ).thenAnswer((_) => read.future);
        when(
          () => inboxRepository.snooze(
            computer: any(named: "computer"),
            kind: any(named: "kind"),
            id: any(named: "id"),
            until: any(named: "until"),
          ),
        ).thenAnswer((_) => snooze.future);
        final cubit = createCubit();
        await pumpEventQueue();
        when(
          () => inboxRepository.loadInbox(profileId: any(named: "profileId")),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));

        final reading = cubit.markTodoRead(todoId: "high");
        final item = (cubit.state as InboxLoaded).openItems.firstWhere((item) => item.id == "high");
        final snoozing = cubit.snooze(item: item, choice: InboxSnoozeChoice.inAnHour);
        expect(ids((cubit.state as InboxLoaded).snoozedItems), ["snoozed", "high"]);

        final readResult = readFails ? ApiResponse<SuccessEmptyResponse>.error(ApiError.generic()) : null;
        void settleRead() => read.complete(readResult ?? ApiResponse.success(const SuccessEmptyResponse()));
        if (readSettlesFirst) {
          settleRead();
          await reading;
          snooze.complete(ApiResponse.error(ApiError.generic()));
          expect(await snoozing, InboxItemChangeResult.failed);
        } else {
          snooze.complete(ApiResponse.error(ApiError.generic()));
          expect(await snoozing, InboxItemChangeResult.failed);
          settleRead();
          await reading;
        }
        await pumpEventQueue();

        final loaded = cubit.state as InboxLoaded;
        expect(ids(loaded.snoozedItems), ["snoozed"]);
        final high = loaded.openItems.firstWhere((item) => item.id == "high");
        expect(high.snoozedUntil, isNull);
        expect(loaded.isUnread(item: high), readFails, reason: "the read stamp is undone only when its send failed");
      });
    }
  });

  group("settled lists", () {
    final older = _page(
      id: "older",
      priority: SesoriInboxPriority.normal,
      createdAt: 0,
      state: const SesoriInboxPageState.rejected(note: null, settledAt: 2),
    );
    final oldest = _todo(
      id: "oldest",
      priority: SesoriInboxPriority.normal,
      createdAt: 0,
      state: const SesoriInboxTodoState.done(note: null, settledAt: 1),
    );

    setUp(() {
      inboxes["main"] = SesoriInbox(
        pages: [_normalOld, _answered],
        todos: [_settled],
        settledPageCount: 2,
        settledTodoCount: 3,
        olderPages: "pages-1",
        olderTodos: "todos-1",
        unread: null,
        handedOverPages: null,
        handedOverTodos: null,
      );
    });

    group("as one list", () {
      InboxLoaded loadedWith({
        required List<int> pages,
        required InboxOlder olderPages,
        required List<int> todos,
        required InboxOlder olderTodos,
      }) => InboxLoaded(
        waitingPages: const [],
        answeredPages: [
          for (final at in pages)
            _page(
              id: "page-$at",
              priority: SesoriInboxPriority.normal,
              createdAt: 0,
              state: SesoriInboxPageState.rejected(note: null, settledAt: at),
            ),
        ],
        olderPages: olderPages,
        openTodos: const [],
        settledTodos: [
          for (final at in todos)
            _settled.copyWith(
              id: "todo-$at",
              state: SesoriInboxTodoState.done(note: null, settledAt: at),
            ),
        ],
        olderTodos: olderTodos,
        filter: InboxFilter.done,
        itemFilter: InboxItemFilter.none,
        todoOutcomes: const {},
        tracksRead: true,
        handsOver: true,
        handedOverPages: const [],
        handedOverTodos: const [],
      );
      List<String> ids({required InboxLoaded loaded}) => [for (final item in loaded.doneItems) item.id];
      const more = InboxOlder.available(cursor: "c");

      test("holds back what lies below the end of the list that reaches back the least", () {
        final loaded = loadedWith(pages: [90, 70], olderPages: more, todos: [80, 60, 40], olderTodos: more);

        expect(ids(loaded: loaded), ["page-90", "todo-80", "page-70"]);
        expect(loaded.olderDone, (list: InboxDoneList.pages, older: more));

        final next = loadedWith(pages: [90, 70, 50, 30], olderPages: more, todos: [80, 60, 40], olderTodos: more);
        expect(
          ids(loaded: next),
          ["page-90", "todo-80", "page-70", "todo-60", "page-50", "todo-40"],
          reason: "the slice only adds below what was shown",
        );
        expect(next.olderDone?.list, InboxDoneList.todos);
      });

      test("a list with nothing older has no end", () {
        final loaded = loadedWith(
          pages: [90],
          olderPages: const InboxOlder.none(),
          todos: [80, 60],
          olderTodos: const InboxOlder.failed(cursor: "c"),
        );
        expect(ids(loaded: loaded), ["page-90", "todo-80", "todo-60"]);
        expect(loaded.olderDone, (list: InboxDoneList.todos, older: const InboxOlder.failed(cursor: "c")));

        final whole = loadedWith(
          pages: [50],
          olderPages: const InboxOlder.none(),
          todos: [80],
          olderTodos: const InboxOlder.none(),
        );
        expect(ids(loaded: whole), ["todo-80", "page-50"]);
        expect(whole.olderDone, isNull);
      });

      test("an item with Sesori marks its list's end without being shown", () {
        final loaded = loadedWith(pages: [90, 70], olderPages: more, todos: [80, 60], olderTodos: more);
        final withSesori = loaded.copyWith(handedOverPages: [loaded.answeredPages.last]);

        expect(ids(loaded: withSesori), ["page-90", "todo-80"]);
        expect(withSesori.olderDone?.list, InboxDoneList.pages);
      });
    });

    test("the next slice lands below, and a failure can be tried again", () async {
      final pages = Completer<ApiResponse<SesoriInboxSettledPages>>();
      when(
        () => inboxRepository.loadOlderPages(profileId: "main", before: "pages-1"),
      ).thenAnswer((_) => pages.future);
      when(
        () => inboxRepository.loadOlderTodos(profileId: "main", before: "todos-1"),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final cubit = createCubit();
      await pumpEventQueue();

      unawaited(cubit.showOlder(list: InboxDoneList.pages));
      expect((cubit.state as InboxLoaded).olderPages, const InboxOlder.loading(cursor: "pages-1"));
      pages.complete(ApiResponse.success(SesoriInboxSettledPages(pages: [older], older: null)));
      await pumpEventQueue();
      var loaded = cubit.state as InboxLoaded;
      expect(loaded.answeredPages, [_answered, older]);
      expect(loaded.olderPages, const InboxOlder.none());

      await cubit.showOlder(list: InboxDoneList.todos);
      loaded = cubit.state as InboxLoaded;
      expect(loaded.settledTodos, [_settled]);
      expect(loaded.olderTodos, const InboxOlder.failed(cursor: "todos-1"));

      when(() => inboxRepository.loadOlderTodos(profileId: "main", before: "todos-1")).thenAnswer(
        (_) async => ApiResponse.success(SesoriInboxSettledTodos(todos: [oldest], older: "todos-2")),
      );
      await cubit.showOlder(list: InboxDoneList.todos);
      loaded = cubit.state as InboxLoaded;
      expect(loaded.settledTodos, [_settled, oldest]);
      expect(loaded.olderTodos, const InboxOlder.available(cursor: "todos-2"));
    });

    test(
      "an item that is open again shows once, in Open, though a slice asked for before holds it as settled",
      () async {
        final slice = Completer<ApiResponse<SesoriInboxSettledTodos>>();
        when(
          () => inboxRepository.loadOlderTodos(profileId: "main", before: "todos-1"),
        ).thenAnswer((_) => slice.future);
        final cubit = createCubit();
        await pumpEventQueue();
        unawaited(cubit.showOlder(list: InboxDoneList.todos));

        void reload({required SesoriInboxTodo changed}) {
          inboxes["main"] = SesoriInbox(
            pages: [_answered],
            todos: [changed, _settled],
            settledPageCount: 1,
            settledTodoCount: 3,
            olderPages: null,
            olderTodos: "todos-1",
            unread: null,
            handedOverPages: null,
            handedOverTodos: null,
          );
          countChanges.add(const InboxCounts(profileId: "main", questions: 0, todos: 1, unread: null));
        }

        // It comes back while the slice that still has it settled is on its way.
        reload(changed: oldest.copyWith(state: const SesoriInboxTodoState.open()));
        await pumpEventQueue();
        slice.complete(ApiResponse.success(SesoriInboxSettledTodos(todos: [oldest], older: null)));
        await pumpEventQueue();
        var loaded = cubit.state as InboxLoaded;
        expect(loaded.olderTodos, const InboxOlder.none(), reason: "the slice landed");
        expect(loaded.openItems.map((item) => item.id), [oldest.id]);
        expect(loaded.doneItems.map((item) => item.id), isNot(contains(oldest.id)));

        // Settled again, it is under Done once, as it ended now.
        reload(
          changed: oldest.copyWith(state: const SesoriInboxTodoState.done(note: "Now", settledAt: 90)),
        );
        await pumpEventQueue();
        loaded = cubit.state as InboxLoaded;
        expect(loaded.openItems, isEmpty);
        final shown = loaded.doneItems.where((item) => item.id == oldest.id);
        expect(shown.map((item) => item.settledAt), [90]);
      },
    );

    test("a reload keeps the older items already shown, with newly settled ones on top", () async {
      when(() => inboxRepository.loadOlderPages(profileId: "main", before: "pages-1")).thenAnswer(
        (_) async => ApiResponse.success(SesoriInboxSettledPages(pages: [older], older: "pages-2")),
      );
      final cubit = createCubit();
      await pumpEventQueue();
      await cubit.showOlder(list: InboxDoneList.pages);

      final justSettled = _normalOld.copyWith(
        state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 9),
      );
      inboxes["main"] = SesoriInbox(
        pages: [justSettled, _answered],
        todos: [_settled],
        settledPageCount: 4,
        settledTodoCount: 3,
        olderPages: "pages-1b",
        olderTodos: "todos-1",
        unread: null,
        handedOverPages: null,
        handedOverTodos: null,
      );
      countChanges.add(
        const InboxCounts(
          profileId: "main",
          questions: 0,
          todos: 0,
          unread: null,
        ),
      );
      await pumpEventQueue();

      final loaded = cubit.state as InboxLoaded;
      expect(loaded.answeredPages, [justSettled, _answered, older]);
      // The list still reaches back to the slice it loaded, so it continues there.
      expect(loaded.olderPages, const InboxOlder.available(cursor: "pages-2"));
    });

    test("a reload sharing nothing with the shown list starts over, so no settled item is skipped", () async {
      when(() => inboxRepository.loadOlderPages(profileId: "main", before: "pages-1")).thenAnswer(
        (_) async => ApiResponse.success(SesoriInboxSettledPages(pages: [older], older: null)),
      );
      final cubit = createCubit();
      await pumpEventQueue();
      await cubit.showOlder(list: InboxDoneList.pages);
      expect((cubit.state as InboxLoaded).olderPages, const InboxOlder.none());

      // More than a slice settled while away: the newest slice no longer reaches the shown ones.
      final newer = _page(
        id: "newer",
        priority: SesoriInboxPriority.normal,
        createdAt: 0,
        state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 30),
      );
      inboxes["main"] = SesoriInbox(
        pages: [newer],
        todos: [_settled],
        settledPageCount: 30,
        settledTodoCount: 3,
        olderPages: "pages-new",
        olderTodos: "todos-1",
        unread: null,
        handedOverPages: null,
        handedOverTodos: null,
      );
      countChanges.add(
        const InboxCounts(
          profileId: "main",
          questions: 0,
          todos: 0,
          unread: null,
        ),
      );
      await pumpEventQueue();

      final loaded = cubit.state as InboxLoaded;
      expect(loaded.answeredPages, [newer]);
      expect(loaded.olderPages, const InboxOlder.available(cursor: "pages-new"));
    });

    test("items settled in the same millisecond keep the bridge's order, highest id first", () async {
      SesoriInboxTodo at({required String id}) => _todo(
        id: id,
        priority: SesoriInboxPriority.normal,
        createdAt: 0,
        state: const SesoriInboxTodoState.done(note: null, settledAt: 7),
      );
      inboxes["main"] = completeInbox(
        pages: const [],
        todos: [
          at(id: "a"),
          at(id: "c"),
          at(id: "b"),
        ],
      );
      final cubit = createCubit();
      await pumpEventQueue();
      expect([for (final todo in (cubit.state as InboxLoaded).settledTodos) todo.id], ["c", "b", "a"]);
    });

    group("With Sesori", () {
      final sent = _answered.copyWith(handedOverAt: 5);
      final done = _settled.copyWith(handedOverAt: 6);

      SesoriInbox inbox({
        required List<SesoriInboxPage> pages,
        required List<SesoriInboxPage>? handedOverPages,
        required List<SesoriInboxTodo>? handedOverTodos,
        String? olderPages,
      }) => SesoriInbox(
        pages: pages,
        todos: [_high, _settled],
        settledPageCount: 2,
        settledTodoCount: 1,
        olderPages: olderPages,
        olderTodos: null,
        unread: null,
        handedOverPages: handedOverPages,
        handedOverTodos: handedOverTodos,
      );

      Future<InboxLoaded> reload(InboxCubit cubit) async {
        countChanges.add(const InboxCounts(profileId: "main", questions: 0, todos: 0, unread: null));
        await pumpEventQueue();
        return cubit.state as InboxLoaded;
      }

      test("holds what was handed over, newest first, apart from the closed lists", () async {
        inboxes["main"] = inbox(pages: [sent, older], handedOverPages: [sent], handedOverTodos: [done]);
        final cubit = createCubit();
        await pumpEventQueue();

        final loaded = cubit.state as InboxLoaded;
        expect([for (final item in loaded.withSesoriItems) item.id], ["settled", "answered"]);
        expect([for (final item in loaded.doneItems) item.id], ["older"]);
        expect(loaded.isWithSesori(id: "answered"), isTrue);
        expect(loaded.settledPageById(id: "answered"), sent);

        // Its owner settles it: it moves to the closed ones, with what they did.
        final closed = _answered.copyWith(result: "Booked");
        inboxes["main"] = inbox(pages: [closed, older], handedOverPages: [], handedOverTodos: [done]);
        final after = await reload(cubit);
        expect([for (final item in after.withSesoriItems) item.id], ["settled"]);
        expect([for (final item in after.doneItems) item.id], ["answered", "older"]);
      });

      test("a page sent back is there, and waits for the user no more", () async {
        final waiting = _page(id: "waiting", priority: SesoriInboxPriority.normal, createdAt: 1);
        final sentBack = _page(id: "sent-back", priority: SesoriInboxPriority.normal, createdAt: 2).copyWith(
          handedOverAt: 7,
          refineNote: "Ask less",
        );
        inboxes["main"] = inbox(pages: [waiting, sentBack], handedOverPages: [sentBack], handedOverTodos: []);
        final cubit = createCubit();
        await pumpEventQueue();

        final loaded = cubit.state as InboxLoaded;
        expect(loaded.waitingPages, [waiting]);
        expect([for (final item in loaded.withSesoriItems) item.id], ["sent-back"]);
      });

      test("stays empty with a bridge that doesn't say, so every settled item is closed", () async {
        inboxes["main"] = inbox(pages: [_answered, older], handedOverPages: null, handedOverTodos: null);
        when(
          () => inboxRepository.settleTodo(
            computer: any(named: "computer"),
            todoId: "high",
            outcome: const SesoriTodoOutcome.done(note: null),
          ),
        ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
        final cubit = createCubit();
        await pumpEventQueue();
        final reload = Completer<ApiResponse<SesoriInbox>>();
        when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) => reload.future);
        await cubit.markDone(todoId: "high", note: "");

        final loaded = cubit.state as InboxLoaded;
        expect(loaded.withSesoriItems, isEmpty);
        expect([for (final item in loaded.doneItems) item.id], ["high", "answered", "settled", "older"]);
      });

      test("takes a To-do the user is done with at once, without passing Done", () async {
        inboxes["main"] = inbox(pages: [], handedOverPages: [], handedOverTodos: []);
        when(
          () => inboxRepository.settleTodo(
            computer: any(named: "computer"),
            todoId: "high",
            outcome: const SesoriTodoOutcome.done(note: "Paid"),
          ),
        ).thenAnswer((_) async => ApiResponse.success(const TodoSettleResult.accepted()));
        final cubit = createCubit();
        await pumpEventQueue();
        final reload = Completer<ApiResponse<SesoriInbox>>();
        when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer((_) => reload.future);
        await cubit.markDone(todoId: "high", note: "Paid");

        final loaded = cubit.state as InboxLoaded;
        expect([for (final item in loaded.withSesoriItems) item.id], ["high"]);
        expect([for (final item in loaded.doneItems) item.id], ["settled"]);
      });

      test("an old item finishing lands on top, and keeps the older ones already shown", () async {
        final newer = _page(
          id: "newer",
          priority: SesoriInboxPriority.normal,
          createdAt: 0,
          state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 30),
        );
        when(() => inboxRepository.loadOlderPages(profileId: "main", before: "pages-1")).thenAnswer(
          (_) async => ApiResponse.success(SesoriInboxSettledPages(pages: [sent, older], older: null)),
        );
        inboxes["main"] = inbox(pages: [newer], handedOverPages: [sent], handedOverTodos: [], olderPages: "pages-1");
        final cubit = createCubit();
        await pumpEventQueue();
        await cubit.showOlder(list: InboxDoneList.pages);
        expect([for (final item in (cubit.state as InboxLoaded).doneItems) item.id], ["newer", "settled", "older"]);

        final finished = sent.copyWith(
          state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 40),
          handedOverAt: null,
          result: "Shipped",
        );
        inboxes["main"] = inbox(
          pages: [finished, newer],
          handedOverPages: [],
          handedOverTodos: [],
          olderPages: "pages-1b",
        );
        var after = await reload(cubit);
        expect([for (final item in after.doneItems) item.id], ["answered", "newer", "settled", "older"]);
        expect(after.olderPages, const InboxOlder.none());

        // Alone it says nothing about what settled in between: the list starts over.
        final again = finished.copyWith(
          state: const SesoriInboxPageState.answered(answers: [], note: null, settledAt: 90),
        );
        inboxes["main"] = inbox(pages: [again], handedOverPages: [], handedOverTodos: [], olderPages: "pages-1c");
        after = await reload(cubit);
        expect([for (final item in after.doneItems) item.id], ["answered"]);
        expect(after.olderPages, const InboxOlder.available(cursor: "pages-1c"));
      });

      test("an open To-do Sesori finishes is found with what it did, whatever closed since", () async {
        final sentTodo = _high.copyWith(
          state: const SesoriInboxTodoState.done(note: null, settledAt: 1),
          handedOverAt: 1,
        );
        SesoriInboxTodo closed(int index) => _settled.copyWith(
          id: "closed-$index",
          state: SesoriInboxTodoState.done(note: null, settledAt: 100 - index),
        );
        SesoriInbox closing({required List<SesoriInboxTodo> todos, required List<SesoriInboxTodo> withSesori}) => inbox(
          pages: [],
          handedOverPages: [],
          handedOverTodos: withSesori,
        ).copyWith(todos: todos, olderTodos: "todos-1");
        inboxes["main"] = closing(todos: [for (var i = 0; i < 20; i++) closed(i)], withSesori: [sentTodo]);
        final cubit = createCubit();
        await pumpEventQueue();
        expect((cubit.state as InboxLoaded).todoById(id: "high"), sentTodo);

        final finished = sentTodo.copyWith(
          state: const SesoriInboxTodoState.done(note: null, settledAt: 200),
          handedOverAt: null,
          result: "Paid",
        );
        inboxes["main"] = closing(todos: [finished, for (var i = 0; i < 19; i++) closed(i)], withSesori: []);
        final after = await reload(cubit);
        expect(after.todoById(id: "high")?.result, "Paid");
        expect([for (final item in after.doneItems) item.id], ["high", for (var i = 0; i < 20; i++) "closed-$i"]);
      });

      test("one given back waits again and leaves the closed list", () async {
        inboxes["main"] = inbox(pages: [sent, older], handedOverPages: [sent], handedOverTodos: []);
        final cubit = createCubit();
        await pumpEventQueue();

        final back = sent.copyWith(state: const SesoriInboxPageState.pending(), handedOverAt: null);
        inboxes["main"] = inbox(pages: [back, older], handedOverPages: [], handedOverTodos: []);
        final after = await reload(cubit);
        expect(after.waitingPages, [back]);
        expect(after.answeredPages, [older]);
        expect(after.withSesoriItems, isEmpty);
      });

      test("a To-do sent back to refine is with Sesori only, though it is still open", () async {
        final refined = _high.copyWith(
          question: const SesoriInboxTodoQuestion.asked(question: "Split it", askedAt: 4),
          handedOverAt: 4,
        );
        inboxes["main"] = inbox(pages: [], handedOverPages: [], handedOverTodos: [refined]);
        final cubit = createCubit();
        await pumpEventQueue();

        final loaded = cubit.state as InboxLoaded;
        expect(loaded.openTodos, isEmpty);
        expect([for (final item in loaded.withSesoriItems) item.id], ["high"]);
        expect(loaded.todoById(id: "high"), refined);
      });
    });

    test("a slice landing after another profile opened is dropped", () async {
      final pages = Completer<ApiResponse<SesoriInboxSettledPages>>();
      when(
        () => inboxRepository.loadOlderPages(profileId: "main", before: "pages-1"),
      ).thenAnswer((_) => pages.future);
      final cubit = createCubit();
      await pumpEventQueue();
      unawaited(cubit.showOlder(list: InboxDoneList.pages));

      computer.add(_ready(profile: _work));
      await pumpEventQueue();
      pages.complete(ApiResponse.success(SesoriInboxSettledPages(pages: [older], older: null)));
      await pumpEventQueue();

      expect((cubit.state as InboxLoaded).answeredPages, isEmpty);
    });
  });

  group("findItem", () {
    Future<InboxItemLookup?> find({required InboxCubit cubit, required SesoriInboxItemKind kind, required String id}) =>
        cubit.findItem(kind: kind, id: id);

    test("finds waiting, settled and handed-over items in lists loaded for it", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      // Filed after the lists shown were loaded.
      final fresh = _todo(id: "fresh", priority: SesoriInboxPriority.normal, createdAt: 9);
      final sent = _page(id: "sent", priority: SesoriInboxPriority.normal, createdAt: 1).copyWith(handedOverAt: 4);
      inboxes["main"] = completeInbox(
        pages: [_answered, sent],
        todos: [fresh],
      ).copyWith(handedOverPages: [sent], handedOverTodos: []);

      final results = [
        await find(cubit: cubit, kind: SesoriInboxItemKind.todo, id: "fresh"),
        await find(cubit: cubit, kind: SesoriInboxItemKind.page, id: "answered"),
        await find(cubit: cubit, kind: SesoriInboxItemKind.page, id: "sent"),
      ];
      expect(
        [
          for (final result in results)
            if (result case InboxItemFound(:final item)) (item.id, item.handedOverAt),
        ],
        [("fresh", null), ("answered", null), ("sent", 4)],
      );
      expect(await find(cubit: cubit, kind: SesoriInboxItemKind.todo, id: "nowhere"), isA<InboxItemGone>());
    });

    test("waits out a failed load until a retry brings the lists", () async {
      var online = false;
      when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer(
        (_) async => online
            ? ApiResponse.success(completeInbox(pages: [_urgentNew], todos: []))
            : ApiResponse.error(ApiError.generic()),
      );
      final cubit = createCubit();
      await pumpEventQueue();
      InboxItemLookup? found;
      unawaited(
        find(cubit: cubit, kind: SesoriInboxItemKind.page, id: "urgent-new").then((lookup) => found = lookup),
      );
      await pumpEventQueue();
      expect(cubit.state, const InboxState.loadFailed());
      expect(found, isNull);

      online = true;
      await cubit.refresh();
      await pumpEventQueue();
      expect(found, isA<InboxItemFound>());
    });

    test("with lists shown, says a failed load at once, and offline waits for the connect", () async {
      final cubit = createCubit();
      await pumpEventQueue();
      final lists = inboxes["main"] ?? fail("No main inbox");
      var online = false;
      when(() => inboxRepository.loadInbox(profileId: "main")).thenAnswer(
        (_) async => online ? ApiResponse.success(lists) : ApiResponse.error(ApiError.generic()),
      );
      expect(await find(cubit: cubit, kind: SesoriInboxItemKind.todo, id: "high"), isA<InboxItemLookupFailed>());

      status.add(const ConnectionStatus.disconnected());
      await pumpEventQueue();
      InboxItemLookup? found;
      unawaited(find(cubit: cubit, kind: SesoriInboxItemKind.todo, id: "high").then((lookup) => found = lookup));
      await pumpEventQueue();
      expect(found, isNull);
      online = true;
      status.add(_connected());
      await pumpEventQueue();
      expect(found, isA<InboxItemFound>());
    });

    test("looks for a To-do past the loaded ones in the older slices, and says when it can't", () async {
      inboxes["main"] = completeInbox(pages: [], todos: [_settled]).copyWith(olderTodos: "cursor-1");
      final responses = [
        ApiResponse<SesoriInboxTodo?>.success(_withdrawn),
        ApiResponse<SesoriInboxTodo?>.error(ApiError.generic()),
      ];
      when(
        () => inboxRepository.findOlderTodo(profileId: "main", todoId: "withdrawn", before: "cursor-1"),
      ).thenAnswer((_) async => responses.removeAt(0));
      final cubit = createCubit();

      expect(await find(cubit: cubit, kind: SesoriInboxItemKind.todo, id: "withdrawn"), isA<InboxItemFound>());
      expect(await find(cubit: cubit, kind: SesoriInboxItemKind.todo, id: "withdrawn"), isA<InboxItemLookupFailed>());
    });

    test("ends without an answer once the home is gone", () async {
      final cubit = createCubit();
      final found = find(cubit: cubit, kind: SesoriInboxItemKind.todo, id: "high");
      await cubit.close();
      expect(await found, isNull);
    });
  });

  group("openFileReference", () {
    test("opens an absolute path and ignores a relative one", () async {
      const reference = FileReference(absolutePath: "/Users/me/proto/calm.mp4", line: null);
      when(
        () => fileOpener.open(
          computer: any(named: "computer"),
          reference: reference,
        ),
      ).thenAnswer((_) async => const FileReferenceOpenedLocally());
      final cubit = createCubit();

      expect(
        await cubit.openFileReference(raw: "/Users/me/proto/calm.mp4", computer: cubit.computer),
        isA<FileReferenceOpenedLocally>(),
      );
      expect(await cubit.openFileReference(raw: "proto/calm.mp4", computer: cubit.computer), isNull);
      verify(
        () => fileOpener.open(
          computer: any(named: "computer"),
          reference: reference,
        ),
      ).called(1);
    });
  });
}

class _FixedClock({required final DateTime now}) extends ClockProvider {
  @override
  DateTime call() => now;
}
