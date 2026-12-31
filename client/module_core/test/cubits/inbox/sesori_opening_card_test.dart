import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

const _learn = PageOption(
  id: "learn",
  label: "Learn from my past sessions",
  description: null,
  image: null,
  recommended: true,
);
const _fresh = PageOption(id: "fresh", label: "Start fresh", description: null, image: null, recommended: false);

PageQuestion _question({required PageQuestionKind kind}) => PageQuestion(
  id: "q",
  title: "Learn from your past sessions?",
  body: null,
  images: const [],
  kind: kind,
  isRequired: true,
);

SesoriInboxPage _page({
  required SesoriOpeningPage? opening,
  List<PageQuestion>? questions,
  String sessionId = "orchestrator",
}) => SesoriInboxPage(
  page: PendingPage(
    id: "page-${opening?.name}",
    sessionId: sessionId,
    displaySessionId: null,
    title: "Past sessions",
    intro: null,
    sections: [
      PageSection(
        heading: null,
        body: null,
        images: const [],
        questions:
            questions ??
            [
              _question(kind: const PageQuestionKind.single(options: [_learn, _fresh])),
            ],
      ),
    ],
  ),
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: null,
  updatedAt: null,
  revision: 0,
  state: const SesoriInboxPageState.pending(),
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
  opening: opening,
);

InboxState _inbox({required List<SesoriInboxPage> waiting}) => InboxState.loaded(
  waitingPages: waiting,
  answeredPages: const [],
  olderPages: const InboxOlder.none(),
  openTodos: const [],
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

void main() {
  test("the past-sessions question and the offer become cards with their options in order", () {
    for (final opening in [SesoriOpeningPage.pastSessions, SesoriOpeningPage.offer]) {
      final match = sesoriOpeningCardOf(page: _page(opening: opening));
      expect(
        match,
        isA<SesoriOpeningCard>().having((card) => card.question.suggested, "suggested", _learn).having(
          (card) => card.question.others,
          "others",
          [_fresh],
        ),
      );
    }
  });

  test("an ordinary page, contextual approvals included, stays in the Inbox", () {
    expect(sesoriOpeningCardOf(page: _page(opening: null)), isA<SesoriOpeningCardNone>());
  });

  test("an unknown marker, or a marked page that isn't one single-choice question, is invalid", () {
    expect(sesoriOpeningCardOf(page: _page(opening: SesoriOpeningPage.unknown)), isA<SesoriOpeningCardInvalid>());
    final single = _question(kind: const PageQuestionKind.single(options: [_learn]));
    for (final questions in [
      <PageQuestion>[],
      [single, single],
      [_question(kind: const PageQuestionKind.text())],
      [_question(kind: const PageQuestionKind.single(options: []))],
    ]) {
      expect(
        sesoriOpeningCardOf(
          page: _page(opening: SesoriOpeningPage.offer, questions: questions),
        ),
        isA<SesoriOpeningCardInvalid>(),
      );
    }
  });

  test("a chat's card is its first marked page; other chats and ordinary pages give none", () {
    final ordinary = _page(opening: null);
    final otherChat = _page(opening: SesoriOpeningPage.offer, sessionId: "agent");
    final past = _page(opening: SesoriOpeningPage.pastSessions);
    final card = sesoriOpeningCardIn(
      inbox: _inbox(waiting: [ordinary, otherChat, past]),
      sessionId: "orchestrator",
    );
    expect(card?.page, past);
    expect(
      sesoriOpeningCardIn(
        inbox: _inbox(waiting: [ordinary, otherChat]),
        sessionId: "orchestrator",
      ),
      isNull,
    );
    expect(sesoriOpeningCardIn(inbox: const InboxState.loading(), sessionId: "orchestrator"), isNull);
  });

  test("a snoozed question waits, as in the Inbox, until it comes back", () {
    final snoozed = _page(opening: SesoriOpeningPage.pastSessions).copyWith(snoozedUntil: 99);
    expect(
      sesoriOpeningCardIn(
        inbox: _inbox(waiting: [snoozed]),
        sessionId: "orchestrator",
      ),
      isNull,
    );
  });
}
