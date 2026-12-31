import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

class _MockInboxRepository() extends Mock implements InboxRepository;

const _page = PendingPage(
  id: "page",
  sessionId: "orchestrator",
  displaySessionId: null,
  title: "Ship it?",
  intro: null,
  sections: [
    PageSection(
      heading: null,
      body: null,
      images: [],
      questions: [
        PageQuestion(
          id: "ship",
          title: "Ship it?",
          body: null,
          images: [],
          kind: PageQuestionKind.single(
            options: [PageOption(id: "yes", label: "Yes", description: null, image: null, recommended: false)],
          ),
          isRequired: true,
        ),
        PageQuestion(
          id: "why",
          title: "Why?",
          body: null,
          images: [],
          kind: PageQuestionKind.text(),
          isRequired: false,
        ),
      ],
    ),
  ],
);

SesoriInboxPage _entry({
  required int? openedAt,
  required SesoriInboxPageState state,
  int revision = 0,
  int? readAt,
}) => SesoriInboxPage(
  page: _page,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: openedAt,
  updatedAt: null,
  revision: revision,
  state: state,
  lastReadAt: null,
  readAt: readAt,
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

/// [page] as the repository finds it, from a bridge that keeps read state
/// when [tracksRead].
InboxPageFound? _found({required SesoriInboxPage? page, required bool tracksRead}) => switch (page) {
  final page? => (page: page, tracksRead: tracksRead),
  null => null,
};

void main() {
  late _MockInboxRepository repository;
  late InboxQuestionPageSource source;
  late MockProductAnalyticsService analytics;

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

  void inboxHas({required List<SesoriInboxPage> pages, bool tracksRead = false}) => when(
    () => repository.findPage(profileId: "main", pageId: "page"),
  ).thenAnswer((_) async => ApiResponse.success(_found(page: pages.firstOrNull, tracksRead: tracksRead)));

  setUpAll(registerAllFallbackValues);

  setUp(() {
    repository = _MockInboxRepository();
    analytics = stubbedProductAnalyticsService();
    source = InboxQuestionPageSource(
      repository: repository,
      productAnalyticsService: analytics,
      connectionService: MockConnectionService(),
      profileId: "main",
      pageId: "page",
    );
    when(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
  });

  test("opens a waiting page the first time only", () async {
    inboxHas(pages: [_entry(openedAt: null, state: const SesoriInboxPageState.pending())]);
    expect(await source.lookup(), const QuestionPageLookup.pending(round: QuestionPageRound.whole, page: _page));
    verify(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    ).called(1);
    expect(reported(), [
      const ProductAnalyticsEvent.inboxQuestionPageOpened(questionCount: AnalyticsQuestionCountBucket.twoToFive),
    ]);

    inboxHas(pages: [_entry(openedAt: 2, state: const SesoriInboxPageState.pending())]);
    expect(await source.lookup(), const QuestionPageLookup.pending(round: QuestionPageRound.whole, page: _page));
    verifyNever(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    );
    expectNothingReported();
  });

  test("reads an opened page that is unread again, without reporting a new open", () async {
    inboxHas(pages: [_entry(openedAt: 2, state: const SesoriInboxPageState.pending())], tracksRead: true);
    expect(await source.lookup(), const QuestionPageLookup.pending(round: QuestionPageRound.whole, page: _page));
    verify(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    ).called(1);
    expectNothingReported();

    inboxHas(pages: [_entry(openedAt: 2, readAt: 3, state: const SesoriInboxPageState.pending())], tracksRead: true);
    expect(await source.lookup(), const QuestionPageLookup.pending(round: QuestionPageRound.whole, page: _page));
    verifyNever(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    );
  });

  test("still shows an unread page when reading it fails", () async {
    inboxHas(pages: [_entry(openedAt: 2, state: const SesoriInboxPageState.pending())], tracksRead: true);
    when(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    expect(await source.lookup(), const QuestionPageLookup.pending(round: QuestionPageRound.whole, page: _page));
  });

  test("reports the open even when the load after opening fails", () async {
    var loads = 0;
    when(() => repository.findPage(profileId: "main", pageId: "page")).thenAnswer((_) async {
      loads++;
      return loads == 1
          ? ApiResponse.success(
              _found(page: _entry(openedAt: null, state: const SesoriInboxPageState.pending()), tracksRead: false),
            )
          : ApiResponse.error(ApiError.generic());
    });
    await expectLater(source.lookup(), throwsA(isA<ApiError>()));
    expect(reported(), [
      const ProductAnalyticsEvent.inboxQuestionPageOpened(questionCount: AnalyticsQuestionCountBucket.twoToFive),
    ]);
  });

  test("reports no open when opening the page fails", () async {
    inboxHas(pages: [_entry(openedAt: null, state: const SesoriInboxPageState.pending())]);
    when(
      () => repository.openPage(
        computer: any(named: "computer"),
        pageId: "page",
      ),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    await expectLater(source.lookup(), throwsA(isA<ApiError>()));
    expectNothingReported();
  });

  test("shows the page as opening froze it, with questions added just before", () async {
    const frozen = PendingPage(
      id: "page",
      sessionId: "orchestrator",
      displaySessionId: null,
      title: "Ship it, and when?",
      intro: null,
      sections: [],
    );
    final loads = [
      _entry(openedAt: null, state: const SesoriInboxPageState.pending()),
      const SesoriInboxPage(
        page: frozen,
        priority: SesoriInboxPriority.normal,
        forAgent: null,
        createdAt: 1,
        openedAt: 2,
        updatedAt: null,
        revision: 0,
        state: SesoriInboxPageState.pending(),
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
      ),
    ];
    when(
      () => repository.findPage(profileId: "main", pageId: "page"),
    ).thenAnswer((_) async => ApiResponse.success(_found(page: loads.removeAt(0), tracksRead: false)));
    expect(await source.lookup(), const QuestionPageLookup.pending(round: QuestionPageRound.whole, page: frozen));
    // It counts the questions of the page the user sees.
    expect(reported(), [
      const ProductAnalyticsEvent.inboxQuestionPageOpened(questionCount: AnalyticsQuestionCountBucket.none),
    ]);
  });

  test("shows a page Sesori withdrew with its reason, and one the user rejected with the note", () async {
    for (final (state, response) in const [
      (
        SesoriInboxPageState.withdrawn(reason: "Answered in chat", settledAt: 3),
        QuestionPageLookup.withdrawn(page: _page, reason: "Answered in chat"),
      ),
      (
        SesoriInboxPageState.rejected(note: "Not now", settledAt: 3),
        QuestionPageLookup.rejected(sentEarlier: [], page: _page, note: "Not now", followUp: null),
      ),
    ]) {
      inboxHas(pages: [_entry(openedAt: 2, state: state)]);
      expect(await source.lookup(), response);
    }
  });

  test("a reject sends the note and hands back the bridge's answer", () async {
    expect(source.takesRejectNote, isTrue);
    when(
      () => repository.rejectPage(
        pageId: "page",
        note: "Not now",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.accepted()));
    expect(await source.reject(page: _page, note: "Not now"), const PageSubmitResult.accepted());
    expect(reported(), [
      const ProductAnalyticsEvent.inboxQuestionPageFinished(
        outcome: AnalyticsQuestionPageOutcome.dismissed,
        surface: AnalyticsInboxPageSurface.page,
        questionCount: AnalyticsQuestionCountBucket.twoToFive,
      ),
    ]);

    when(
      () => repository.rejectPage(
        pageId: "page",
        note: null,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.alreadySettled()));
    expect(await source.reject(page: _page, note: null), const PageSubmitResult.alreadySettled());
    expectNothingReported();
  });

  test("shows an answered page with its answers, and a page no longer listed as missing", () async {
    const answers = [
      PageAnswer(
        questionId: "ship",
        value: PageAnswerValue.choice(optionId: "yes"),
        note: null,
      ),
    ];
    inboxHas(
      pages: [
        _entry(
          openedAt: 2,
          state: const SesoriInboxPageState.answered(answers: answers, note: "Go", settledAt: 3),
        ),
      ],
    );
    expect(
      await source.lookup(),
      const QuestionPageLookup.answered(
        sentEarlier: [],
        page: _page,
        answers: answers,
        note: "Go",
        followUp: null,
      ),
    );

    inboxHas(pages: []);
    expect(await source.lookup(), const QuestionPageLookup.missing());
  });

  test("says whether Sesori still acts on a page, or what it did", () async {
    const answered = SesoriInboxPageState.answered(answers: [], note: null, settledAt: 3);
    const rejected = SesoriInboxPageState.rejected(note: null, settledAt: 3);
    inboxHas(pages: [_entry(openedAt: 2, state: answered).copyWith(handedOverAt: 3)]);
    expect(
      await source.lookup(),
      const QuestionPageLookup.answered(
        sentEarlier: [],
        page: _page,
        answers: [],
        note: null,
        followUp: QuestionPageFollowUp.withSesori(),
      ),
    );

    inboxHas(
      pages: [_entry(openedAt: 2, state: rejected).copyWith(result: "Dropped it")],
    );
    expect(
      await source.lookup(),
      const QuestionPageLookup.rejected(
        sentEarlier: [],
        page: _page,
        note: null,
        followUp: QuestionPageFollowUp.actedOn(result: "Dropped it"),
      ),
    );
  });

  test("a failed load throws, so the page can offer Try again", () async {
    when(
      () => repository.findPage(profileId: "main", pageId: "page"),
    ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    await expectLater(source.lookup(), throwsA(isA<ApiError>()));
  });

  test("sends only the answered questions, in page order, with the note and the version shown", () async {
    inboxHas(pages: [_entry(openedAt: 2, revision: 7, state: const SesoriInboxPageState.pending())]);
    await source.lookup();
    when(
      () => repository.submitPage(
        pageId: "page",
        revision: 7,
        answers: any(named: "answers"),
        note: "Soon",
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.accepted()));
    final draft = PageDraft.empty.withChoice(questionId: "ship", optionId: "yes").withNote(note: "Soon");

    expect(await source.submit(page: _page, draft: draft), const PageSubmitResult.accepted());
    final answers = verify(
      () => repository.submitPage(
        pageId: "page",
        revision: 7,
        answers: captureAny(named: "answers"),
        note: "Soon",
        computer: any(named: "computer"),
      ),
    ).captured.single;
    expect(answers, [
      const PageAnswer(
        questionId: "ship",
        value: PageAnswerValue.choice(optionId: "yes"),
        note: null,
      ),
    ]);
    expect(reported(), [
      const ProductAnalyticsEvent.inboxQuestionPageFinished(
        outcome: AnalyticsQuestionPageOutcome.answered,
        surface: AnalyticsInboxPageSurface.page,
        questionCount: AnalyticsQuestionCountBucket.twoToFive,
      ),
    ]);
  });

  test("a submit sends the revision of the version it answers, even after a newer lookup", () async {
    final revised = PendingPage(
      id: _page.id,
      sessionId: _page.sessionId,
      displaySessionId: null,
      title: "Ship it now?",
      intro: null,
      sections: _page.sections,
    );
    inboxHas(pages: [_entry(openedAt: 2, revision: 3, state: const SesoriInboxPageState.pending())]);
    await source.lookup();
    // A reconnect lookup lands while the user still answers the older version.
    inboxHas(
      pages: [
        _entry(openedAt: 2, revision: 4, state: const SesoriInboxPageState.pending()).copyWith(page: revised),
      ],
    );
    await source.lookup();
    when(
      () => repository.submitPage(
        pageId: "page",
        revision: any(named: "revision"),
        answers: any(named: "answers"),
        note: any(named: "note"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.changed()));

    await source.submit(page: _page, draft: PageDraft.empty);
    await source.submit(page: revised, draft: PageDraft.empty);
    final revisions = verify(
      () => repository.submitPage(
        pageId: "page",
        revision: captureAny(named: "revision"),
        answers: any(named: "answers"),
        note: any(named: "note"),
        computer: any(named: "computer"),
      ),
    ).captured;
    expect(revisions, [3, 4]);
  });

  test("a submit of a version no lookup returned sends nothing and reads as changed", () async {
    expect(await source.submit(page: _page, draft: PageDraft.empty), const PageSubmitResult.changed());
    verifyNever(
      () => repository.submitPage(
        pageId: any(named: "pageId"),
        revision: any(named: "revision"),
        answers: any(named: "answers"),
        note: any(named: "note"),
        computer: any(named: "computer"),
      ),
    );
    expectNothingReported();
  });
}
