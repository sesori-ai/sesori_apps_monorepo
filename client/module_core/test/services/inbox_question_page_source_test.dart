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

SesoriInboxPage _entry({required int? openedAt, required SesoriInboxPageState state}) => SesoriInboxPage(
  page: _page,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: openedAt,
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
    expect(await source.lookup(), const PageLookupResponse.pending(page: _page));
    verify(() => repository.openPage(pageId: "page")).called(1);

    inboxHas(pages: [_entry(openedAt: 2, state: const SesoriInboxPageState.pending())]);
    expect(await source.lookup(), const PageLookupResponse.pending(page: _page));
    verifyNever(() => repository.openPage(pageId: "page"));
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
    expect(await source.lookup(), const PageLookupResponse.answered(page: _page, answers: answers, note: "Go"));

    inboxHas(pages: []);
    expect(await source.lookup(), const PageLookupResponse.missing());
  });

  test("a failed load throws, so the page can offer Try again", () async {
    when(() => repository.loadInbox(profileId: "main")).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
    await expectLater(source.lookup(), throwsA(isA<ApiError>()));
  });

  test("sends only the answered questions, in page order, with the note", () async {
    when(
      () => repository.submitPage(
        pageId: "page",
        answers: any(named: "answers"),
        note: "Soon",
      ),
    ).thenAnswer((_) async => ApiResponse.success(const PageSubmitResult.accepted()));
    final draft = PageDraft.empty.withChoice(questionId: "ship", optionId: "yes").withNote(note: "Soon");

    expect(await source.submit(page: _page, draft: draft), const PageSubmitResult.accepted());
    final answers = verify(
      () => repository.submitPage(
        pageId: "page",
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
}
