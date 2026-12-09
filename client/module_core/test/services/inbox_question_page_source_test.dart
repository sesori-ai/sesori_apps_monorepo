import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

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

SesoriInboxPage _entry({required int? openedAt, required SesoriInboxPageState state, int revision = 0}) =>
    SesoriInboxPage(
      page: _page,
      priority: SesoriInboxPriority.normal,
      forAgent: null,
      createdAt: 1,
      openedAt: openedAt,
      updatedAt: null,
      revision: revision,
      state: state,
    );

void main() {
  late _MockInboxRepository repository;
  late InboxQuestionPageSource source;

  void inboxHas({required List<SesoriInboxPage> pages}) => when(
    () => repository.loadInbox(profileId: "main"),
  ).thenAnswer((_) async => ApiResponse.success(SesoriInbox(pages: pages, todos: const [])));

  setUp(() {
    repository = _MockInboxRepository();
    source = InboxQuestionPageSource(repository: repository, profileId: "main", pageId: "page");
    when(() => repository.openPage(pageId: "page"))
        .thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
  });

  test("opens a waiting page the first time only", () async {
    inboxHas(pages: [_entry(openedAt: null, state: const SesoriInboxPageState.pending())]);
    expect(await source.lookup(), const QuestionPageLookup.pending(page: _page));
    verify(() => repository.openPage(pageId: "page")).called(1);

    inboxHas(pages: [_entry(openedAt: 2, state: const SesoriInboxPageState.pending())]);
    expect(await source.lookup(), const QuestionPageLookup.pending(page: _page));
    verifyNever(() => repository.openPage(pageId: "page"));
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
      ),
    ];
    when(() => repository.loadInbox(profileId: "main")).thenAnswer(
      (_) async => ApiResponse.success(SesoriInbox(pages: [loads.removeAt(0)], todos: const [])),
    );
    expect(await source.lookup(), const QuestionPageLookup.pending(page: frozen));
  });

  test("shows a page Sesori withdrew with its reason, and one the user rejected with the note", () async {
    for (final (state, response) in const [
      (
        SesoriInboxPageState.withdrawn(reason: "Answered in chat", settledAt: 3),
        QuestionPageLookup.withdrawn(page: _page, reason: "Answered in chat"),
      ),
      (
        SesoriInboxPageState.rejected(note: "Not now", settledAt: 3),
        QuestionPageLookup.rejected(page: _page, note: "Not now"),
      ),
    ]) {
      inboxHas(pages: [_entry(openedAt: 2, state: state)]);
      expect(await source.lookup(), response);
    }
  });

  test("a reject sends the note and hands back the bridge's answer", () async {
    expect(source.takesRejectNote, isTrue);
    when(
      () => repository.rejectPage(pageId: "page", note: "Not now"),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.accepted()));
    expect(await source.dismiss(page: _page, note: "Not now"), const PageSubmitResult.accepted());

    when(
      () => repository.rejectPage(pageId: "page", note: null),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.alreadySettled()));
    expect(await source.dismiss(page: _page, note: null), const PageSubmitResult.alreadySettled());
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
    expect(await source.lookup(), const QuestionPageLookup.answered(page: _page, answers: answers, note: "Go"));

    inboxHas(pages: []);
    expect(await source.lookup(), const QuestionPageLookup.missing());
  });

  test("a failed load throws, so the page can offer Try again", () async {
    when(() => repository.loadInbox(profileId: "main")).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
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
      ),
    ).captured.single;
    expect(answers, [
      const PageAnswer(
        questionId: "ship",
        value: PageAnswerValue.choice(optionId: "yes"),
        note: null,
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
      ),
    );
  });
}
