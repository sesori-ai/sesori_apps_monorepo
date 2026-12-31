import "dart:async";
import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/repositories/models/analytics_delivery_result.dart";
import "package:sesori_dart_core/src/testing/test_helpers.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

class _MockRelayCryptoService() extends Mock implements RelayCryptoService;

class _MockAuthTokenProvider() extends Mock implements AuthTokenProvider;

class _MockAuthSession() extends Mock implements AuthSession;

class _MockLifecycleSource() extends Mock implements LifecycleSource;

class _MockRelayClient() extends Mock implements RelayClient;

class _MockAnalytics() extends Mock implements ProductAnalyticsService {
  this {
    when(
      () => logEvent(
        event: any(named: "event"),
        occurredAtUtc: any(named: "occurredAtUtc"),
      ),
    ).thenAnswer((_) async => AnalyticsDeliveryResult.acceptedBySdk);
  }
}

class _MockPreviews() extends Mock implements FilePreviewRepository;

class _MockFileOpener() extends Mock implements FileReferenceOpenService;

/// One computer behind the relay: what reached it, and what it answers.
class _Computer({required final String id}) {
  final List<({String path, String? body})> received = [];
  final Map<String, FutureOr<Object> Function()> answers = {};

  /// The writes that arrived, without the reads.
  List<({String path, String? body})> get writes => [
    for (final request in received)
      if (request.body != null) request,
  ];

  RelayClient connect() {
    final client = _MockRelayClient();
    when(client.connect).thenAnswer((_) async {});
    when(() => client.didResume).thenReturn(false);
    when(() => client.isConnected).thenReturn(true);
    when(() => client.connectionState).thenReturn(RelayClientConnectionState.connected);
    when(() => client.verifiedBridgeId).thenReturn(id);
    when(() => client.subscribeSse(any())).thenAnswer((_) => NeverStream());
    when(() => client.bridgeStatus).thenAnswer((_) => const Stream.empty());
    when(() => client.bridgePresence).thenAnswer((_) => const Stream.empty());
    when(client.disconnect).thenAnswer((_) async {});
    when(
      () => client.sendRequest(
        request: any(named: "request"),
        timeout: any(named: "timeout"),
      ),
    ).thenAnswer((call) async {
      final request = call.namedArguments[#request] as RelayRequest;
      final path = Uri.parse(request.path).path;
      if (path != "/health" && path != "/global/health") received.add((path: path, body: request.body));
      final answer = answers[path];
      if (answer == null && request.body != null) {
        return RelayResponse(id: request.id, status: 404, headers: const {}, body: "Page not found.");
      }
      final body = answer == null
          ? const HealthResponse(healthy: true, version: "2.0.1", filesystemAccessDegraded: false).toJson()
          : await answer();
      return RelayResponse(id: request.id, status: 200, headers: const {}, body: jsonEncode(body));
    });
    return client;
  }
}

class _Relay(final Map<String, _Computer> _computers) extends RelayClientFactory {
  @override
  RelayClient call({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required RelayDeviceSigner deviceSigner,
    required BridgeKeyLookup bridgeKeyLookup,
    required String? authToken,
    required String? bridgeId,
  }) => (_computers[bridgeId] ?? fail("no computer $bridgeId")).connect();
}

const _emptyInbox = SesoriInbox(
  pages: [],
  todos: [],
  settledPageCount: 0,
  settledTodoCount: 0,
  olderPages: null,
  olderTodos: null,
  unread: 0,
  handedOverPages: null,
  handedOverTodos: null,
);

const _page = SesoriInboxPage(
  page: PendingPage(
    id: "question-page-a",
    sessionId: "orchestrator-a",
    displaySessionId: null,
    title: "Deploy",
    intro: null,
    sections: [
      PageSection(
        heading: null,
        body: null,
        images: [],
        questions: [
          PageQuestion(
            id: "why",
            title: "Why",
            body: null,
            images: [],
            kind: PageTextInput(),
            isRequired: false,
          ),
          PageQuestion(
            id: "key",
            title: "API key",
            body: null,
            images: [],
            kind: PageSecretInput(
              form: PageSecretForm.key,
              retention: PageSecretRetention.persistent,
              name: null,
              note: null,
            ),
            isRequired: false,
          ),
        ],
      ),
    ],
  ),
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: 2,
  updatedAt: null,
  revision: 3,
  state: SesoriInboxPageState.pending(),
  lastReadAt: null,
  readAt: 2,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
  sentParts: [],
  refineNote: null,
  replyMode: SesoriInboxPageReplyMode.parts,
  opening: null,
);

void main() {
  late _Computer a;
  late _Computer b;
  late ConnectionService connection;
  late RelayHttpApiClient http;
  late InboxRepository inbox;
  late SelectedComputerService selected;
  late PageDraftRepository drafts;

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(DateTime.utc(2026));
    registerFallbackValue(const ProductAnalyticsEvent.sessionAbortSucceeded());
    registerFallbackValue(const RelayRequest(id: "fb", method: "GET", path: "/", headers: {}, body: null));
  });

  setUp(() async {
    a = _Computer(id: "a")..answers["/inbox"] = (() => _emptyInbox.copyWith(pages: [_page]).toJson());
    b = _Computer(id: "b")..answers["/inbox"] = (() => _emptyInbox.toJson());
    final auth = BehaviorSubject<AuthState>.seeded(const AuthState.initial());
    final lifecycle = BehaviorSubject.seeded(LifecycleState.resumed);
    final tokens = _MockAuthTokenProvider();
    when(() => tokens.getFreshAccessToken(minTtl: any(named: "minTtl"))).thenAnswer((_) async => "token");
    final session = _MockAuthSession();
    when(() => session.authStateStream).thenAnswer((_) => auth.stream);
    when(() => session.currentState).thenReturn(const AuthState.initial());
    final lifecycleSource = _MockLifecycleSource();
    when(() => lifecycleSource.lifecycleStateStream).thenAnswer((_) => lifecycle.stream);
    final storage = FakeTargetBridgeStorage();
    await storage.write(bridgeId: "a");
    connection = ConnectionService(
      _MockRelayCryptoService(),
      MockRoomKeyRecordStorage(),
      MockRelayDeviceSigner(),
      MockBridgeKeyLookup(),
      storage,
      tokens,
      session,
      lifecycleSource,
      MockFailureReporter(),
      relayClientFactory: _Relay({"a": a, "b": b}),
    );
    addTearDown(connection.dispose);
    addTearDown(auth.close);
    addTearDown(lifecycle.close);
    http = RelayHttpApiClient(connection);
    inbox = InboxRepository(
      api: InboxApi(client: http),
      connectionService: connection,
    );
    drafts = inMemoryPageDraftRepository(authSession: session);
    final bridges = MockRegisteredBridgesService()
      ..emitBridges(
        bridges: [testBridgeSummary(id: "b", name: "Other computer")],
      );
    selected = SelectedComputerService(
      connectionService: connection,
      registeredBridgesService: bridges,
      activeBridgeLocality: const FakeActiveBridgeLocality(),
      productAnalyticsService: _MockAnalytics(),
    );
    auth.add(
      const AuthState.authenticated(
        user: AuthUser(
          id: "u",
          provider: AuthProvider.github,
          providerUserId: "1",
          providerUsername: "u",
          email: null,
        ),
      ),
    );
    await connection.status.firstWhere((status) => status is ConnectionConnected);
  });

  Future<void> connectedToB() => connection.status.firstWhere(
    (status) => status is ConnectionConnected && status.targetBridgeId == "b",
  );

  Future<void> switchToB() async {
    await selected.select(bridgeId: "b", source: ComputerSwitchSource.menu);
    await connectedToB();
    await pumpEventQueue();
  }

  Future<void> switchToA() async {
    await selected.select(bridgeId: "a", source: ComputerSwitchSource.menu);
    await connection.status.firstWhere((status) => status is ConnectionConnected && status.targetBridgeId == "a");
    await pumpEventQueue();
  }

  PendingPageCubit newPage() {
    final cubit = PendingPageCubit(
      source: InboxQuestionPageSource(
        repository: inbox,
        productAnalyticsService: _MockAnalytics(),
        connectionService: connection,
        profileId: "profile-a",
        pageId: "question-page-a",
      ),
      drafts: drafts,
      filePreviews: _MockPreviews(),
      connectionService: connection,
      fileReferenceOpener: _MockFileOpener(),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<PendingPageCubit> openPage() async {
    final cubit = newPage();
    if (cubit.state is! PageEditing) await cubit.stream.firstWhere((state) => state is PageEditing);
    cubit
      ..setText(questionId: "why", text: "fixture note")
      ..setSecretKey(questionId: "key", key: "fixture-value");
    return cubit;
  }

  for (final (name, act) in <(String, Future<void> Function(PendingPageCubit))>[
    ("answers", (page) => page.submit()),
    ("partial answers", (page) => page.sendAnswers()),
    ("request for changes", (page) => page.refine(note: "fixture note")),
    ("rejection", (page) => page.reject(note: "fixture note")),
  ]) {
    test("a page's $name stay with its computer", () async {
      final page = await openPage();
      await switchToB();

      await act(page);
      await pumpEventQueue();

      expect(a.writes, isEmpty);
      expect(b.writes, isEmpty);
      expect(page.state, isA<PageMissing>());
      expect(
        drafts.get(requestId: "question-page-a")?.answers["why"]?.value,
        const PageTextAnswer(text: "fixture note"),
      );
    });
  }

  for (final (name, answer) in <(String, FutureOr<Object> Function())>[
    ("fails", () => const {"pages": "unreadable"}),
    ("never answers", () => Completer<Object>().future),
  ]) {
    test("a page is unavailable at once on another computer whose inbox $name, and comes back as it was", () async {
      b.answers["/inbox"] = answer;
      final page = await openPage();
      final moved = selected.select(bridgeId: "b", source: ComputerSwitchSource.menu);
      await pumpEventQueue(times: 1);
      expect(page.state, isA<PageMissing>());
      await moved;
      await connectedToB();
      await pumpEventQueue();
      expect(page.state, isA<PageMissing>());
      expect(b.received, isEmpty);
      page.setRefineNote(note: "written in a sheet still open");

      await switchToA();
      expect(
        page.state,
        isA<PageEditing>()
            .having((state) => state.feedback, "feedback", isA<PageFeedbackNone>())
            .having((state) => state.draft.answers["why"]?.value, "text", const PageTextAnswer(text: "fixture note"))
            .having((state) => state.draft.answers["key"]?.value, "secret", isA<PageSecretKeyAnswer>()),
      );
      expect(page.refineNote, "written in a sheet still open");
    });
  }

  test("a page whose computer can't show it again says so and can be tried again", () async {
    final page = await openPage();
    await switchToB();
    final inboxOfA = a.answers["/inbox"];
    a.answers["/inbox"] = () => const {"pages": "unreadable"};
    await switchToA();
    expect(page.state, isA<PageLoadFailed>());

    if (inboxOfA != null) a.answers["/inbox"] = inboxOfA;
    await page.retry();
    expect(
      page.state,
      isA<PageEditing>().having(
        (state) => state.draft.answers["why"]?.value,
        "answer",
        const PageTextAnswer(text: "fixture note"),
      ),
    );
  });

  test("a page being sent when the app moves is unavailable, and comes back with its answers", () async {
    final page = await openPage();
    final answer = Completer<Object>();
    a.answers["/inbox/page/submit"] = () => answer.future;
    final sent = page.submit();
    await pumpEventQueue();
    expect(page.state, isA<PageSubmitting>());
    await switchToB();
    // As the relay client ends its waiting requests when it disconnects.
    answer.completeError(StateError("disconnected"));
    await sent;
    expect(page.state, isA<PageMissing>());
    expect(b.received, isEmpty);

    await switchToA();
    expect(
      page.state,
      isA<PageEditing>()
          .having((state) => state.feedback, "feedback", isA<PageFeedbackFailed>())
          .having(
            (state) => state.draft.answers["why"]?.value,
            "answer",
            const PageTextAnswer(text: "fixture note"),
          ),
    );
  });

  test("a page left open comes back with its answers and can be sent", () async {
    final page = await openPage();
    await switchToB();
    expect(page.state, isA<PageMissing>());

    await switchToA();
    expect(
      page.state,
      isA<PageEditing>().having(
        (state) => state.draft.answers["why"]?.value,
        "answer",
        const PageTextAnswer(text: "fixture note"),
      ),
    );

    await page.submit();
    await pumpEventQueue();
    expect(a.writes, hasLength(1));
    expect(b.writes, isEmpty);
  });

  test("a page answered on another device meanwhile shows only on its computer", () async {
    final page = await openPage();
    await switchToB();
    final answered = _page.copyWith(
      state: const SesoriInboxPageState.answered(
        answers: [
          PageAnswer(
            questionId: "why",
            value: PageTextAnswer(text: "sent elsewhere"),
            note: null,
          ),
        ],
        note: null,
        settledAt: 3,
      ),
    );
    a.answers["/inbox"] = () => _emptyInbox.copyWith(pages: [answered], settledPageCount: 1).toJson();
    final showsSent = isA<PageReadOnly>().having(
      (state) => state.draft.answers["why"]?.value,
      "answer",
      const PageTextAnswer(text: "sent elsewhere"),
    );
    await switchToA();
    expect(page.state, showsSent);
    await switchToB();
    expect(page.state, isA<PageMissing>());
    await switchToA();
    expect(page.state, showsSent);
  });

  test("answers written on one computer wait there while another has no such page", () async {
    final page = await openPage();
    page.setNote(note: "fixture page note");
    await switchToB();
    expect(page.state, isA<PageMissing>());
    await page.close();

    final elsewhere = newPage();
    await pumpEventQueue();
    expect(elsewhere.state, isA<PageMissing>());
    await elsewhere.close();

    await selected.select(bridgeId: "a", source: ComputerSwitchSource.menu);
    await connection.status.firstWhere((status) => status is ConnectionConnected && status.targetBridgeId == "a");
    final again = newPage();
    await pumpEventQueue();
    expect(
      again.state,
      isA<PageEditing>()
          .having((state) => state.draft.answers["why"]?.value, "answer", const PageTextAnswer(text: "fixture note"))
          .having((state) => state.draft.note, "note", "fixture page note"),
    );
  });

  test("a send while the app still connects to the other computer is not sent later", () async {
    final page = await openPage();
    final moved = selected.select(bridgeId: "b", source: ComputerSwitchSource.menu);
    unawaited(page.submit());
    await moved;
    await connectedToB();
    await pumpEventQueue();

    expect(a.writes, isEmpty);
    expect(b.writes, isEmpty);
  });
}
