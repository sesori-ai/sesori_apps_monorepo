import "dart:async";
import "dart:typed_data";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";
import "../../services/pending_page_service_test.dart" show answeredDraft, page, pageImage;

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _Locality({required final String? _localBridgeId}) implements ActiveBridgeLocality {
  @override
  String? get localBridgeId => _localBridgeId;

  @override
  Stream<String?> get localBridgeIdStream => Stream.value(_localBridgeId);

  @override
  bool isLocalBridge({required String bridgeId}) => bridgeId == _localBridgeId;
}

const _firstBridge = ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: "first");
const _connected = ConnectionStatus.connected(
  config: _firstBridge,
  health: HealthResponse(healthy: true, version: "1.14.2", filesystemAccessDegraded: false),
);
const _reconnecting = ConnectionStatus.reconnecting(
  config: ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: "first"),
);

void main() {
  setUpAll(registerAllFallbackValues);
  late MockSessionRepository repository;
  late MockProductAnalyticsService analytics;
  late MockConnectionService connection;
  late _MockFilePreviewRepository previews;
  late PageDraftRepository drafts;
  late MockUrlLauncher launcher;
  late FileReferenceOpenService fileOpener;
  late BehaviorSubject<ConnectionStatus> statuses;
  late StreamController<SseEvent> events;

  void lookupAnswers(PageLookupResponse response) => when(
    () => repository.lookupPage(request: any(named: "request")),
  ).thenAnswer((_) async => ApiResponse.success(response));

  const sentElsewhere = [
    PageAnswer(
      questionId: "plan",
      value: PageChoiceAnswer(optionId: "a"),
      note: null,
    ),
  ];

  void submitAnswers(PageSubmitResult result) => when(
    () => repository.submitPage(
      request: any(named: "request"),
      computer: any(named: "computer"),
    ),
  ).thenAnswer((_) async => ApiResponse.success(result));

  setUp(() {
    registerFallbackValue(const SubmitPageRequest(requestId: "r", sessionId: "s", answers: [], note: null));
    registerFallbackValue(const PageLookupRequest(sessionId: "s", requestId: "r"));
    repository = MockSessionRepository();
    analytics = stubbedProductAnalyticsService();
    connection = MockConnectionService();
    previews = _MockFilePreviewRepository();
    drafts = inMemoryPageDraftRepository(authSession: FakeAuthSession(initialState: const AuthState.initial()));
    launcher = MockUrlLauncher();
    when(() => connection.activeConfig).thenReturn(_firstBridge);
    fileOpener = FileReferenceOpenService(
      connectionService: connection,
      locality: _Locality(localBridgeId: "first"),
      urlLauncher: launcher,
    );
    statuses = BehaviorSubject.seeded(_connected);
    events = StreamController<SseEvent>.broadcast();
    when(() => connection.status).thenAnswer((_) => statuses);
    when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
    when(() => connection.events).thenAnswer((_) => events.stream);
    lookupAnswers(const PageLookupResponse.pending(page: page));
    addTearDown(statuses.close);
    addTearDown(events.close);
  });

  PendingPageCubit create() {
    final cubit = PendingPageCubit(
      source: AgentQuestionPageSource(
        service: PendingPageService(repository: repository, productAnalyticsService: analytics),
        connectionService: connection,
        requestId: page.id,
        sessionId: "root",
      ),
      drafts: drafts,
      filePreviews: previews,
      connectionService: connection,
      fileReferenceOpener: fileOpener,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<S> until<S extends PendingPageState>(PendingPageCubit cubit) async =>
      await awaitState(cubit: cubit, predicate: (state) => state is S, description: "$S") as S;

  Future<PageEditing> editing(PendingPageCubit cubit) => until<PageEditing>(cubit);

  void answerAll(PendingPageCubit cubit) {
    cubit
      ..setChoice(questionId: "plan", optionId: "a")
      ..setText(questionId: "why", text: "Faster")
      ..setNote(note: "Thanks");
  }

  int reportedEvents() {
    try {
      return verify(
        () => analytics.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).callCount;
    } on TestFailure {
      return 0;
    }
  }

  for (final sameAccount in [true, false]) {
    test("what is typed as the session ends is ${sameAccount ? "" : "not "}there for "
        "${sameAccount ? "the same" : "another"} account", () async {
      final authSession = FakeAuthSession(initialState: AuthState.authenticated(user: testAuthUser()));
      addTearDown(authSession.dispose);
      drafts = inMemoryPageDraftRepository(authSession: authSession);
      final first = create();
      await editing(first);

      answerAll(first);
      authSession.emit(const AuthState.unauthenticated(sessionEnded: true));
      await first.close();
      await pumpEventQueue();
      authSession.emit(
        AuthState.authenticated(user: sameAccount ? testAuthUser() : testAuthUser().copyWith(id: "user-2")),
      );
      await pumpEventQueue();

      final draft = (await editing(create())).draft;
      expect(draft.answers.keys, sameAccount ? ["plan", "why"] : isEmpty);
      expect(draft.note, sameAccount ? "Thanks" : null);
    });
  }

  test("a pending page opens for editing under the asked session, and its draft survives a close", () async {
    final first = create();
    expect((await editing(first)).draft.answers, isEmpty);
    verify(
      () => repository.lookupPage(
        request: PageLookupRequest(sessionId: "root", requestId: page.id),
      ),
    ).called(1);

    first
      ..setChoice(questionId: "plan", optionId: "b")
      ..setChoices(questionId: "extras", optionIds: ["x", "y"])
      ..setQuestionNote(questionId: "extras", note: "Both")
      ..setNote(note: "Later");
    await first.close();

    final reopened = await editing(create());
    expect(reopened.draft.answers, {
      "plan": const PageAnswer(
        questionId: "plan",
        value: PageChoiceAnswer(optionId: "b"),
        note: null,
      ),
      "extras": const PageAnswer(
        questionId: "extras",
        value: PageChoicesAnswer(optionIds: ["x", "y"]),
        note: "Both",
      ),
    });
    expect(reopened.draft.note, "Later");
  });

  test("a typed secret stays in memory only: the saved draft and the settled page drop it", () async {
    submitAnswers(const PageSubmitResult.accepted());
    final first = create();
    await editing(first);
    first
      ..setChoice(questionId: "plan", optionId: "a")
      ..setSecretKey(questionId: "token", key: " sk-123 ")
      ..setSecretLogin(questionId: "login", username: " ana ", password: " pw ");
    expect((first.state as PageEditing).draft.answers["token"]?.value, const PageSecretKeyAnswer(key: "sk-123"));
    expect(
      (first.state as PageEditing).draft.answers["login"]?.value,
      const PageSecretLoginAnswer(username: "ana", password: " pw "),
    );
    expect(drafts.get(requestId: page.id)?.answers.keys, ["plan"]);
    await first.close();

    final second = create();
    expect((await editing(second)).draft.answers.keys, ["plan"]);
    answerAll(second);
    second.setSecretKey(questionId: "token", key: "sk-123");
    await second.submit();
    final settled = second.state as PageSettledHere;
    expect(settled.draft.answers.keys, unorderedEquals(["plan", "why"]));
  });

  test("a multi-line key is trimmed at its ends only, keeping its inner line breaks", () async {
    final cubit = create();
    await editing(cubit);
    cubit.setSecretKey(questionId: "token", key: "\n-----BEGIN TEST KEY-----\nZmFrZQ==\n-----END TEST KEY-----\n");
    expect(
      (cubit.state as PageEditing).draft.answers["token"]?.value,
      const PageSecretKeyAnswer(key: "-----BEGIN TEST KEY-----\nZmFrZQ==\n-----END TEST KEY-----"),
    );
  });

  test("a login needs both its username and password", () async {
    final cubit = create();
    await editing(cubit);
    cubit.setSecretLogin(questionId: "login", username: "ana", password: "");
    expect((cubit.state as PageEditing).draft.answers, isEmpty);
  });

  test("clearing every pick and blank text leaves no answer behind", () async {
    final cubit = create();
    await editing(cubit);
    cubit
      ..setChoice(questionId: "plan", optionId: "a")
      ..setChoice(questionId: "plan", optionId: null)
      ..setText(questionId: "why", text: "   ")
      ..setNote(note: "");
    final state = cubit.state as PageEditing;
    expect(state.draft.answers, isEmpty);
    expect(state.draft.note, isNull);
  });

  test("an accepted submit is sent with its answers, drops the draft and reports once", () async {
    submitAnswers(const PageSubmitResult.accepted());
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    final submitting = cubit.submit();
    expect(cubit.state, isA<PageSubmitting>().having((s) => s.action, "action", PageAction.submit));
    await submitting;

    final state = cubit.state as PageSettledHere;
    expect(state.action, PageAction.submit);
    expect(state.draft.note, "Thanks");
    expect(drafts.get(requestId: page.id), isNull);
    expect(reportedEvents(), 1);
  });

  test("submitting one of three pages in a session leaves the other two pages' drafts alone", () async {
    submitAnswers(const PageSubmitResult.accepted());
    PendingPage pageWith({required String id}) => PendingPage(
      id: id,
      sessionId: page.sessionId,
      displaySessionId: page.displaySessionId,
      title: page.title,
      intro: page.intro,
      sections: page.sections,
    );
    when(() => repository.lookupPage(request: any(named: "request"))).thenAnswer((invocation) async {
      final request = invocation.namedArguments[#request] as PageLookupRequest;
      return ApiResponse.success(PageLookupResponse.pending(page: pageWith(id: request.requestId)));
    });
    PendingPageCubit open({required String requestId}) {
      final cubit = PendingPageCubit(
        source: AgentQuestionPageSource(
          service: PendingPageService(repository: repository, productAnalyticsService: analytics),
          connectionService: connection,
          requestId: requestId,
          sessionId: "root",
        ),
        drafts: drafts,
        filePreviews: previews,
        connectionService: connection,
        fileReferenceOpener: fileOpener,
      );
      addTearDown(cubit.close);
      return cubit;
    }

    final first = open(requestId: "page-1");
    final second = open(requestId: "page-2");
    final third = open(requestId: "page-3");
    await Future.wait([editing(first), editing(second), editing(third)]);
    first.setChoice(questionId: "plan", optionId: "a");
    third.setText(questionId: "why", text: "Later");
    answerAll(second);

    await second.submit();
    expect(second.state, isA<PageSettledHere>());
    verify(
      () => repository.submitPage(
        request: any(
          named: "request",
          that: isA<SubmitPageRequest>().having((r) => r.requestId, "requestId", "page-2"),
        ),
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(first.state, isA<PageEditing>().having((s) => s.draft.answers.keys, "answered", ["plan"]));
    expect(third.state, isA<PageEditing>().having((s) => s.draft.answers.keys, "answered", ["why"]));
    expect(drafts.get(requestId: "page-2"), isNull);
    expect(drafts.get(requestId: "page-1")?.answers.keys, ["plan"]);
    expect(drafts.get(requestId: "page-3")?.answers.keys, ["why"]);
  });

  test(
    "an already settled submit the lookup can't explain reads as closed elsewhere until a reconnect finds how",
    () async {
      submitAnswers(const PageSubmitResult.alreadySettled());
      final cubit = create();
      await editing(cubit);
      answerAll(cubit);
      await cubit.submit();

      final state = cubit.state as PageReadOnly;
      expect(state.reason, const PageClosedElsewhere());
      expect(state.draft.answers.keys, unorderedEquals(["plan", "why"]));
      expect(drafts.get(requestId: page.id), isNull);
      expect(reportedEvents(), 0);

      lookupAnswers(const PageLookupResponse.answered(page: page, answers: sentElsewhere, note: "Go"));
      connection.emitDataMayBeStale();
      final settled = await awaitState(
        cubit: cubit,
        predicate: (state) => state is PageReadOnly && state.reason is PageAnsweredElsewhere,
        description: "answered elsewhere",
      ) as PageReadOnly;
      expect([settled.draft.answers.values, settled.draft.note], [sentElsewhere, "Go"]);
    },
  );

  test("an already settled submit looks the page up, so a page withdrawn meanwhile reads as dismissed", () async {
    submitAnswers(const PageSubmitResult.alreadySettled());
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    lookupAnswers(const PageLookupResponse.dismissed(page: page));
    await cubit.submit();

    final state = cubit.state as PageReadOnly;
    expect(state.reason, isA<PageRejected>().having((r) => r.note, "note", isNull));
    expect(state.draft.note, "Thanks");
    expect(drafts.get(requestId: page.id), isNull);
    expect(reportedEvents(), 0);
  });

  test("unanswered required questions stay editable with the reason, which an answer clears", () async {
    final cubit = create();
    await editing(cubit);
    cubit.setChoice(questionId: "plan", optionId: "a");
    await cubit.submit();
    var state = cubit.state as PageEditing;
    expect((state.feedback as PageFeedbackInvalid).questionIds, ["why"]);
    verifyNever(
      () => repository.submitPage(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    );

    cubit.setText(questionId: "why", text: "Faster");
    state = cubit.state as PageEditing;
    expect(state.feedback, isA<PageFeedbackNone>());
  });

  test("the bridge refusing answers keeps the draft editable with its question ids", () async {
    submitAnswers(const PageSubmitResult.invalid(questionIds: ["plan"]));
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    await cubit.submit();
    final state = cubit.state as PageEditing;
    expect((state.feedback as PageFeedbackInvalid).questionIds, ["plan"]);
    expect(drafts.get(requestId: page.id), isNotNull);
    expect(reportedEvents(), 0);
  });

  test("a secret the computer couldn't keep says so and keeps the draft editable", () async {
    submitAnswers(const PageSubmitResult.secretNotKept());
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    await cubit.submit();
    final state = cubit.state;
    expect(state, isA<PageEditing>().having((s) => s.feedback, "feedback", isA<PageFeedbackSecretNotKept>()));
    expect(drafts.get(requestId: page.id), isNotNull);
  });

  test("a secret longer than the computer keeps says so and keeps the draft editable", () async {
    submitAnswers(const PageSubmitResult.secretTooLong(maxBytes: 2560));
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    await cubit.submit();
    final state = cubit.state;
    expect(
      state,
      isA<PageEditing>().having(
        (s) => s.feedback,
        "feedback",
        isA<PageFeedbackSecretTooLong>(),
      ),
    );
    expect(drafts.get(requestId: page.id), isNotNull);
  });

  test("a page changed since it was shown loads the new version and keeps the draft", () async {
    submitAnswers(const PageSubmitResult.changed());
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    lookupAnswers(
      PageLookupResponse.pending(
        page: PendingPage(
          id: page.id,
          sessionId: page.sessionId,
          displaySessionId: page.displaySessionId,
          title: "Revised",
          intro: page.intro,
          sections: page.sections,
        ),
      ),
    );
    await cubit.submit();
    final state = cubit.state as PageEditing;
    expect(state.feedback, isA<PageFeedbackChanged>());
    expect(state.page.title, "Revised");
    expect(state.draft.note, "Thanks");
    expect(drafts.get(requestId: page.id), isNotNull);
  });

  test("a failed submit whose lookup finds the page changed says both", () async {
    when(
      () => repository.submitPage(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    lookupAnswers(PageLookupResponse.pending(page: _revised));
    await cubit.submit();
    final state = cubit.state as PageEditing;
    expect(state.page.title, "Revised");
    expect(state.draft.note, "Thanks");
    expect(
      state.feedback,
      isA<PageFeedbackFailed>()
          .having((f) => f.action, "action", PageAction.submit)
          .having((f) => f.pageChanged, "pageChanged", isTrue),
    );
  });

  test("a failed submit keeps the draft editable with the failure", () async {
    when(
      () => repository.submitPage(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    await cubit.submit();
    final state = cubit.state as PageEditing;
    expect(state.feedback, isA<PageFeedbackFailed>().having((f) => f.action, "action", PageAction.submit));
    expect(state.draft.note, "Thanks");
  });

  test("a failed submit looks again and catches the page settling meanwhile", () async {
    when(
      () => repository.submitPage(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    lookupAnswers(const PageLookupResponse.answered(page: page, answers: sentElsewhere, note: "Go"));
    await cubit.submit();
    final state = cubit.state as PageReadOnly;
    expect(state.reason, isA<PageAnsweredElsewhere>());
    expect([state.draft.answers.values, state.draft.note], [sentElsewhere, "Go"]);
    expect(reportedEvents(), 0);
  });

  test("a confirmed dismiss settles here, drops the draft and reports once; a failed one stays editable", () async {
    when(
      () => repository.rejectQuestion(
        computer: any(named: "computer"),
        requestId: page.id,
        sessionId: "owner",
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = create();
    await editing(cubit);
    await cubit.reject(note: null);
    expect(
      (cubit.state as PageEditing).feedback,
      isA<PageFeedbackFailed>().having((f) => f.action, "action", PageAction.reject),
    );
    expect(reportedEvents(), 0);

    when(
      () => repository.rejectQuestion(
        computer: any(named: "computer"),
        requestId: page.id,
        sessionId: "owner",
      ),
    ).thenAnswer((_) async => ApiResponse.success(null));
    await cubit.reject(note: null);
    expect(cubit.state, isA<PageSettledHere>().having((s) => s.action, "action", PageAction.reject));
    expect(drafts.get(requestId: page.id), isNull);
    expect(reportedEvents(), 1);
  });

  test("a dismiss the bridge refuses for a page settled elsewhere turns read-only without the failure", () async {
    when(
      () => repository.rejectQuestion(
        computer: any(named: "computer"),
        requestId: page.id,
        sessionId: "owner",
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = create();
    await editing(cubit);
    lookupAnswers(const PageLookupResponse.dismissed(page: page));
    final states = <PendingPageState>[];
    final sub = cubit.stream.listen(states.add);
    await cubit.reject(note: null);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(states, [isA<PageSubmitting>(), isA<PageReadOnly>()]);
    expect((cubit.state as PageReadOnly).reason, isA<PageRejected>().having((r) => r.note, "note", isNull));
  });

  group("a page archived while open is refused with 409, then missing, without the failure", () {
    final archived = ApiError.nonSuccessCode(errorCode: 409, rawErrorString: null);

    Future<List<PendingPageState>> act({required Future<void> Function(PendingPageCubit cubit) action}) async {
      final cubit = create();
      await editing(cubit);
      answerAll(cubit);
      lookupAnswers(const PageLookupResponse.missing());
      final states = <PendingPageState>[];
      final sub = cubit.stream.listen(states.add);
      await action(cubit);
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(drafts.get(requestId: page.id), isNotNull);
      expect(reportedEvents(), 0);
      return states;
    }

    test("on submit", () async {
      when(
        () => repository.submitPage(
          request: any(named: "request"),
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(archived));

      expect(await act(action: (cubit) => cubit.submit()), [isA<PageSubmitting>(), isA<PageMissing>()]);
    });

    test("on dismiss", () async {
      when(
        () => repository.rejectQuestion(
          computer: any(named: "computer"),
          requestId: page.id,
          sessionId: "owner",
        ),
      ).thenAnswer((_) async => ApiResponse.error(archived));

      expect(await act(action: (cubit) => cubit.reject(note: null)), [isA<PageSubmitting>(), isA<PageMissing>()]);
    });
  });

  test("an answered page opens read-only with its answers filled in", () async {
    drafts.save(
      requestId: page.id,
      draft: PageDraft.empty.withNote(note: "stale"),
    );
    lookupAnswers(
      const PageLookupResponse.answered(
        page: page,
        answers: [
          PageAnswer(
            questionId: "why",
            value: PageTextAnswer(text: "Faster"),
            note: "Sure",
          ),
        ],
        note: "Thanks",
      ),
    );
    final state = await until<PageReadOnly>(create());
    expect(state.reason, isA<PageAnsweredBefore>().having((r) => r.followUp, "followUp", isNull));
    expect(state.draft.answers["why"]?.value, const PageTextAnswer(text: "Faster"));
    expect(state.draft.note, "Thanks");
    expect(drafts.get(requestId: page.id), isNull);
  });

  test("a dismissed page opens read-only with nothing filled in", () async {
    lookupAnswers(const PageLookupResponse.dismissed(page: page));
    final state = await until<PageReadOnly>(create());
    expect(state.reason, isA<PageRejected>().having((r) => r.note, "note", isNull));
    expect(state.draft.answers, isEmpty);
  });

  test("a missing page has a state of its own and keeps its draft", () async {
    drafts.save(requestId: page.id, draft: answeredDraft);
    lookupAnswers(const PageLookupResponse.missing());
    await until<PageMissing>(create());
    expect(drafts.get(requestId: page.id), answeredDraft);
  });

  test("a lookup shape this app doesn't know is unsupported", () async {
    lookupAnswers(const PageLookupResponse.unknown());
    await until<PageUnsupported>(create());
  });

  test("a failed open shows the failure and retries", () async {
    when(() => repository.lookupPage(request: any(named: "request")))
        .thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    final cubit = create();
    await until<PageLoadFailed>(cubit);
    lookupAnswers(const PageLookupResponse.pending(page: page));
    await cubit.retry();
    expect(cubit.state, isA<PageEditing>());
  });

  test("a page answered elsewhere while open locks at once, then shows the answers sent, not the picks here", () async {
    final cubit = create();
    await editing(cubit);
    cubit
      ..setChoice(questionId: "plan", optionId: "b")
      ..setSecretKey(questionId: "token", key: "sk-123");
    final slow = Completer<ApiResponse<PageLookupResponse>>();
    when(() => repository.lookupPage(request: any(named: "request"))).thenAnswer((_) => slow.future);
    events.add(
      SseEvent(
        data: SesoriSseEvent.questionReplied(requestID: page.id, sessionID: "owner", displaySessionId: "root"),
      ),
    );
    final locked = await until<PageReadOnly>(cubit);
    expect(locked.reason, const PageClosedElsewhere());
    expect(locked.draft.answers.keys, ["plan"]);
    expect(drafts.get(requestId: page.id), isNull);

    slow.complete(
      ApiResponse.success(const PageLookupResponse.answered(page: page, answers: sentElsewhere, note: "Go")),
    );
    await pumpEventQueue();
    final state = cubit.state as PageReadOnly;
    expect(state.reason, isA<PageAnsweredElsewhere>().having((r) => r.followUp, "followUp", isNull));
    expect([state.draft.answers.values, state.draft.note], [sentElsewhere, "Go"]);
  });

  for (final (event, reason) in [
    (
      SesoriSseEvent.questionReplied(requestID: page.id, sessionID: "owner", displaySessionId: "root"),
      const PageClosedElsewhere(),
    ),
    (
      SesoriSseEvent.questionRejected(requestID: page.id, sessionID: "owner", displaySessionId: "root"),
      const PageRejected(note: null, followUp: null),
    ),
  ]) {
    test("settling elsewhere without a known answer reads as ${reason.runtimeType}, with the local picks", () async {
      final cubit = create();
      await editing(cubit);
      cubit.setChoice(questionId: "plan", optionId: "a");
      events
        ..add(
          SseEvent(
            data: const SesoriSseEvent.questionReplied(requestID: "other", sessionID: "owner", displaySessionId: null),
          ),
        )
        ..add(SseEvent(data: event));
      final state = await until<PageReadOnly>(cubit);
      expect(state.reason, reason);
      expect(state.draft.answers["plan"]?.value, const PageChoiceAnswer(optionId: "a"));
      expect(drafts.get(requestId: page.id), isNull);
      cubit.setChoice(questionId: "plan", optionId: "b");
      expect(cubit.state, same(state));
    });
  }

  test("its own settlement event during a submit leaves the outcome to the bridge's answer", () async {
    final answer = Completer<ApiResponse<PageSubmitResult>>();
    when(
      () => repository.submitPage(
        request: any(named: "request"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) => answer.future);
    final cubit = create();
    await editing(cubit);
    answerAll(cubit);
    final submitting = cubit.submit();
    events.add(
      SseEvent(
        data: SesoriSseEvent.questionReplied(requestID: page.id, sessionID: "owner", displaySessionId: "root"),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isA<PageSubmitting>());
    answer.complete(ApiResponse.success(const PageSubmitResult.accepted()));
    await submitting;
    expect(cubit.state, isA<PageSettledHere>());
  });

  test("a page that settles elsewhere while it loads still shows how it settled", () async {
    final slow = Completer<ApiResponse<PageLookupResponse>>();
    when(() => repository.lookupPage(request: any(named: "request"))).thenAnswer((_) => slow.future);
    final cubit = create();
    await pumpEventQueue();
    events.add(
      SseEvent(
        data: SesoriSseEvent.questionReplied(requestID: page.id, sessionID: "owner", displaySessionId: "root"),
      ),
    );
    await pumpEventQueue();
    slow.complete(ApiResponse.success(const PageLookupResponse.answered(page: page, answers: [], note: null)));
    expect((await until<PageReadOnly>(cubit)).reason, isA<PageAnsweredBefore>());
  });

  test("a lookup from before the page settled elsewhere does not open it again", () async {
    final cubit = create();
    await editing(cubit);
    final slow = Completer<ApiResponse<PageLookupResponse>>();
    when(() => repository.lookupPage(request: any(named: "request"))).thenAnswer((_) => slow.future);
    statuses
      ..add(_reconnecting)
      ..add(_connected);
    await pumpEventQueue();
    events.add(
      SseEvent(
        data: SesoriSseEvent.questionReplied(requestID: page.id, sessionID: "owner", displaySessionId: "root"),
      ),
    );
    await pumpEventQueue();
    slow.complete(ApiResponse.success(const PageLookupResponse.pending(page: page)));
    await pumpEventQueue();
    expect(cubit.state, isA<PageReadOnly>());
  });

  test("a reconnect looks the open page up again and catches a settlement it missed", () async {
    final cubit = create();
    await editing(cubit);
    cubit.setChoice(questionId: "plan", optionId: "b");
    lookupAnswers(const PageLookupResponse.answered(page: page, answers: sentElsewhere, note: "Go"));
    statuses
      ..add(_reconnecting)
      ..add(_connected);
    final state = await until<PageReadOnly>(cubit);
    expect(state.reason, isA<PageAnsweredElsewhere>());
    expect([state.draft.answers.values, state.draft.note], [sentElsewhere, "Go"]);
  });

  test("a reconnect that finds the page still pending keeps the edits", () async {
    final cubit = create();
    await editing(cubit);
    cubit.setChoice(questionId: "plan", optionId: "b");
    connection.emitDataMayBeStale();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    verify(() => repository.lookupPage(request: any(named: "request"))).called(2);
    expect((cubit.state as PageEditing).draft.answers["plan"]?.value, const PageChoiceAnswer(optionId: "b"));
  });

  test("a reconnect that finds the page changed shows the new one, keeps the edits and says so", () async {
    final cubit = create();
    await editing(cubit);
    cubit.setChoice(questionId: "plan", optionId: "b");
    final revised = PendingPage(
      id: page.id,
      sessionId: page.sessionId,
      displaySessionId: page.displaySessionId,
      title: "Revised",
      intro: page.intro,
      sections: page.sections,
    );
    lookupAnswers(PageLookupResponse.pending(page: revised));
    connection.emitDataMayBeStale();
    final state = await awaitState(
      cubit: cubit,
      predicate: (state) => state is PageEditing && state.page == revised,
      description: "the revised page",
    ) as PageEditing;
    expect(state.feedback, isA<PageFeedbackChanged>());
    expect(state.draft.answers["plan"]?.value, const PageChoiceAnswer(optionId: "b"));
  });

  group("a page whose reject takes a note", () {
    late _FakeNotedSource source;

    PendingPageCubit createNoted() {
      final cubit = PendingPageCubit(
        source: source,
        drafts: drafts,
        filePreviews: previews,
        connectionService: connection,
        fileReferenceOpener: fileOpener,
      );
      addTearDown(cubit.close);
      return cubit;
    }

    setUp(() => source = _FakeNotedSource());

    test("a reconnect that finds the page withdrawn turns read-only with the reason and keeps the picks", () async {
      final cubit = createNoted();
      await editing(cubit);
      cubit.setChoice(questionId: "plan", optionId: "b");
      source.response = const QuestionPageLookup.withdrawn(page: page, reason: "Answered in chat");
      connection.emitDataMayBeStale();
      final state = await until<PageReadOnly>(cubit);
      expect(state.reason, isA<PageWithdrawn>().having((r) => r.reason, "reason", "Answered in chat"));
      expect(state.draft.answers["plan"]?.value, const PageChoiceAnswer(optionId: "b"));
      expect(drafts.get(requestId: page.id), isNull);
    });

    test("a rejected page opens read-only with the user's note", () async {
      source.response = const QuestionPageLookup.rejected(
        sentEarlier: [],
        page: page,
        note: "Not now",
        followUp: null,
      );
      final state = await until<PageReadOnly>(createNoted());
      expect(state.reason, isA<PageRejected>().having((r) => r.note, "note", "Not now"));
    });

    test("sends the note and settles here", () async {
      final cubit = createNoted();
      await editing(cubit);
      expect(cubit.takesRejectNote, isTrue);
      await cubit.reject(note: "Not now");
      expect(source.notes, ["Not now"]);
      expect(cubit.state, isA<PageSettledHere>().having((s) => s.action, "action", PageAction.reject));
    });

    test("one already settled elsewhere looks the page up to show how", () async {
      source.outcome = const PageSubmitResult.alreadySettled();
      final cubit = createNoted();
      await editing(cubit);
      source.response = const QuestionPageLookup.withdrawn(page: page, reason: "Stale");
      await cubit.reject(note: null);
      expect((cubit.state as PageReadOnly).reason, isA<PageWithdrawn>());
    });

    test(
      "an already settled reject whose lookup fails reads as closed elsewhere until a reconnect finds how",
      () async {
        source.outcome = const PageSubmitResult.alreadySettled();
        final cubit = createNoted();
        await editing(cubit);
        source.lookupFailure = ApiError.generic();
        await cubit.reject(note: null);
        expect((cubit.state as PageReadOnly).reason, isA<PageClosedElsewhere>());

        source.lookupFailure = null;
        source.response = const QuestionPageLookup.answered(
          sentEarlier: [],
          page: page,
          answers: [],
          note: null,
          followUp: null,
        );
        connection.emitDataMayBeStale();
        final state = await awaitState(
          cubit: cubit,
          predicate: (state) => state is PageReadOnly && state.reason is PageAnsweredElsewhere,
          description: "answered elsewhere",
        );
        expect(state, isA<PageReadOnly>());
      },
    );

    test("a reject answered Changed shows the new page, keeps the draft and says so", () async {
      source.outcome = const PageSubmitResult.changed();
      final cubit = createNoted();
      await editing(cubit);
      cubit.setChoice(questionId: "plan", optionId: "b");
      source.response = QuestionPageLookup.pending(round: QuestionPageRound.whole, page: _revised);
      await cubit.reject(note: "Not now");
      final state = cubit.state as PageEditing;
      expect(state.page.title, "Revised");
      expect(state.feedback, isA<PageFeedbackChanged>());
      expect(state.draft.answers["plan"]?.value, const PageChoiceAnswer(optionId: "b"));
    });

    test("a reject answered Invalid asks to update the app and keeps the page editable", () async {
      source.outcome = const PageSubmitResult.invalid(questionIds: []);
      final cubit = createNoted();
      await editing(cubit);
      await cubit.reject(note: null);
      expect((cubit.state as PageEditing).feedback, isA<PageFeedbackUnknownResult>());
    });

    test("a reject reply this app doesn't know keeps the page editable with its draft", () async {
      source.outcome = const PageSubmitResult.unknown();
      final cubit = createNoted();
      await editing(cubit);
      cubit.setChoice(questionId: "plan", optionId: "b");
      await cubit.reject(note: null);
      final state = cubit.state as PageEditing;
      expect(state.feedback, isA<PageFeedbackUnknownResult>());
      expect(state.draft.answers["plan"]?.value, const PageChoiceAnswer(optionId: "b"));
      expect(drafts.get(requestId: page.id), isNotNull);
    });

    test("a failed reject keeps saying so when the lookup after it finds the page changed", () async {
      source.failure = ApiError.generic();
      final cubit = createNoted();
      await editing(cubit);
      source.response = QuestionPageLookup.pending(round: QuestionPageRound.whole, page: _revised);
      await cubit.reject(note: "Not now");
      final state = cubit.state as PageEditing;
      expect(state.page.title, "Revised");
      expect(
        state.feedback,
        isA<PageFeedbackFailed>()
            .having((f) => f.action, "action", PageAction.reject)
            .having((f) => f.pageChanged, "pageChanged", isTrue),
      );
    });
  });

  test("images load once while open, and a failed read may load again", () async {
    final bytes = Uint8List.fromList([1, 2, 3]);
    var reads = 0;
    when(
      () => previews.load(
        path: pageImage.path,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async {
      reads++;
      return reads == 1
          ? FilePreviewFailed(innerError: StateError("offline"), stackTrace: StackTrace.current)
          : FilePreviewImageContent(bytes: bytes, mime: "image/png");
    });
    final cubit = create();
    expect(await cubit.loadImage(image: pageImage), isNull);
    expect((await cubit.loadImage(image: pageImage))?.bytes, bytes);
    expect((await cubit.loadImage(image: pageImage))?.bytes, bytes);
    expect(reads, 2);
  });

  group("a file link", () {
    const video = "/Users/me/prototypes/calm.mp4";

    setUpAll(() {
      registerFallbackValue(Uri());
      registerFallbackValue(UrlLaunchMode.externalApp);
    });

    test("opens its absolute path in this computer's default app when the bridge runs here", () async {
      when(() => launcher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => true);

      final outcome = await create().openFileReference(raw: video);

      expect(outcome, isA<FileReferenceOpenedLocally>());
      verify(() => launcher.launch(Uri.file(video), mode: UrlLaunchMode.externalApp)).called(1);
    });

    test("opens a file:// link to an absolute path too", () async {
      when(() => launcher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => true);

      await create().openFileReference(raw: "file://$video");

      verify(() => launcher.launch(Uri.file(video), mode: UrlLaunchMode.externalApp)).called(1);
    });

    test("opens a percent-encoded Markdown link at the decoded path", () async {
      when(() => launcher.launch(any(), mode: any(named: "mode"))).thenAnswer((_) async => true);

      await create().openFileReference(raw: "/Users/me/My%20Demo.mp4");

      verify(() => launcher.launch(Uri.file("/Users/me/My Demo.mp4"), mode: UrlLaunchMode.externalApp)).called(1);
    });

    test("asks for the bridge preview when the bridge runs on another computer", () async {
      fileOpener = FileReferenceOpenService(
        connectionService: connection,
        locality: _Locality(localBridgeId: null),
        urlLauncher: launcher,
      );

      final outcome = await create().openFileReference(raw: video);

      expect(
        outcome,
        isA<FileReferenceNeedsPreview>().having((o) => o.reference.absolutePath, "path", video),
      );
      verifyNever(() => launcher.launch(any(), mode: any(named: "mode")));
    });

    test("can't open a relative path, which a page has no directory for", () async {
      expect(await create().openFileReference(raw: "prototypes/calm.mp4"), isNull);
      verifyNever(() => launcher.launch(any(), mode: any(named: "mode")));
    });
  });
}

/// A Sesori page source: its reject carries a note. Lookups answer [response].
class _FakeNotedSource() implements RejectableQuestionPageSource {
  QuestionPageLookup response = const QuestionPageLookup.pending(round: QuestionPageRound.whole, page: page);
  final List<String?> notes = [];
  PageSubmitResult outcome = const PageSubmitResult.accepted();
  ApiError? failure;
  ApiError? lookupFailure;

  @override
  OnlyComputer get computer => const OnlyComputer(bridgeId: "first");

  @override
  String get pageId => page.id;

  @override
  bool get requiresAnswers => false;

  @override
  bool get takesRejectNote => true;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => const Stream.empty();

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<QuestionPageLookup> lookup() async {
    if (lookupFailure case final error?) throw error;
    return response;
  }

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) async =>
      const PageSubmitResult.accepted();

  @override
  Future<PageSubmitResult> reject({required PendingPage page, required String? note}) async {
    notes.add(note);
    if (failure case final error?) throw error;
    return outcome;
  }
}

/// [page] as Sesori revised it.
final _revised = PendingPage(
  id: page.id,
  sessionId: page.sessionId,
  displaySessionId: page.displaySessionId,
  title: "Revised",
  intro: page.intro,
  sections: page.sections,
);
