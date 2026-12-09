import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit;

PageQuestion _question({required String id, required PageQuestionKind kind}) =>
    PageQuestion(id: id, title: id, body: null, images: const [], kind: kind, isRequired: true);

PageOption _option({required String id}) =>
    PageOption(id: id, label: id, description: null, image: null, recommended: false);

SesoriInboxPage _page({
  required String id,
  required List<PageQuestion> questions,
  SesoriInboxPageState state = const SesoriInboxPageState.pending(),
}) => SesoriInboxPage(
  page: PendingPage(
    id: id,
    sessionId: "orchestrator",
    displaySessionId: null,
    title: "Title of $id",
    intro: null,
    sections: [PageSection(heading: null, body: null, images: const [], questions: questions)],
  ),
  priority: SesoriInboxPriority.urgent,
  forAgent: const SesoriInboxAgentTag(id: "billing", name: "Billing"),
  createdAt: DateTime.now().millisecondsSinceEpoch,
  openedAt: null,
  updatedAt: null,
  revision: 0,
  state: state,
);

final _refund = _page(
  id: "refund",
  questions: [
    _question(
      id: "approve",
      kind: PageQuestionKind.single(
        options: [
          _option(id: "Yes"),
          _option(id: "No"),
        ],
      ),
    ),
  ],
);
final _compare = _page(
  id: "compare",
  questions: [
    _question(id: "which", kind: const PageQuestionKind.text()),
    _question(id: "when", kind: const PageQuestionKind.text()),
  ],
);
final _logo = _page(
  id: "logo",
  questions: [
    _question(
      id: "use",
      kind: PageQuestionKind.single(
        options: [
          _option(id: "Yes"),
          _option(id: "No"),
        ],
      ),
    ),
  ],
  state: const SesoriInboxPageState.answered(
    answers: [
      PageAnswer(
        questionId: "use",
        value: PageAnswerValue.choice(optionId: "Yes"),
        note: null,
      ),
    ],
    note: null,
    settledAt: 1,
  ),
);
const _dns = SesoriInboxTodo(
  id: "dns",
  title: "Add a DNS record: `blog CNAME`",
  details: "Open Cloudflare",
  summary: null,
  priority: SesoriInboxPriority.high,
  forAgent: SesoriInboxAgentTag(id: "seo", name: "SEO"),
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: SesoriInboxTodoState.open(),
);

Future<bool> _noLinks({required Uri url, required UrlLaunchMode mode}) async => true;

void main() {
  late _MockInboxCubit cubit;

  Future<void> pump(WidgetTester tester, {required Widget child}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<InboxCubit>.value(value: cubit, child: child),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    cubit = _MockInboxCubit();
    when(
      () => cubit.state,
    ).thenReturn(
      InboxState.loaded(
        waitingPages: [_refund, _compare],
        answeredPages: [_logo],
        openTodos: const [_dns],
        settledTodos: const [],
        quickAnswers: const {},
        todoOutcomes: const {},
      ),
    );
    when(
      () => cubit.quickAnswer(
        page: any(named: "page"),
        questionId: any(named: "questionId"),
        optionId: any(named: "optionId"),
      ),
    ).thenAnswer((_) async {});
  });

  setUpAll(() => registerFallbackValue(_refund));

  testWidgets("Questions offers one-tap answers for a single choice and opens the rest", (tester) async {
    final opened = <String>[];
    await pump(
      tester,
      child: SesoriQuestionsView(
        onOpenPage: ({required page}) => opened.add(page.page.id),
        openExternalLink: _noLinks,
        showsHeading: true,
      ),
    );

    expect(find.text("2 open"), findsOneWidget);
    expect(find.textContaining("from Billing"), findsNWidgets(2));
    expect(find.textContaining("2 questions"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-quick-refund-Yes")));
    verify(() => cubit.quickAnswer(page: _refund, questionId: "approve", optionId: "Yes")).called(1);

    await tester.tap(find.byKey(const Key("sesori-answer-compare")));
    await tester.tap(find.byKey(const Key("sesori-answered-logo")));
    expect(opened, ["compare", "logo"]);
    expect(find.text("Yes"), findsNWidgets(2), reason: "the quick answer, and the answered page's summary");
    expect(
      find.textContaining("approve", findRichText: true),
      findsOneWidget,
      reason: "the question beside its answers",
    );
  });

  testWidgets("a link in a quick-answer question opens on the web", (tester) async {
    final linked = _page(
      id: "linked",
      questions: [
        PageQuestion(
          id: "ok",
          title: "Ship it?",
          body: "See [the draft](https://example.com/draft).",
          images: const [],
          kind: PageQuestionKind.single(options: [_option(id: "Yes")]),
          isRequired: true,
        ),
      ],
    );
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: [linked],
        answeredPages: const [],
        openTodos: const [],
        settledTodos: const [],
        quickAnswers: const {},
        todoOutcomes: const {},
      ),
    );
    final opened = <Uri>[];
    await pump(
      tester,
      child: SesoriQuestionsView(
        onOpenPage: ({required page}) {},
        openExternalLink: ({required url, required mode}) async {
          opened.add(url);
          return true;
        },
        showsHeading: true,
      ),
    );

    await tester.tap(find.textContaining("the draft", findRichText: true));
    expect(opened, [Uri.parse("https://example.com/draft")]);
  });

  testWidgets("a page with more to read than its card shows opens instead of answering in one tap", (tester) async {
    final described = _page(
      id: "tone",
      questions: [
        _question(
          id: "tone",
          kind: const PageQuestionKind.single(
            options: [
              PageOption(id: "warm", label: "Warm", description: "Friendly", image: null, recommended: false),
            ],
          ),
        ),
      ],
    );
    final recommended = _page(
      id: "pick",
      questions: [
        _question(
          id: "pick",
          kind: const PageQuestionKind.single(
            options: [PageOption(id: "a", label: "A", description: null, image: null, recommended: true)],
          ),
        ),
      ],
    );
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: [described, recommended],
        answeredPages: const [],
        openTodos: const [],
        settledTodos: const [],
        quickAnswers: const {},
        todoOutcomes: const {},
      ),
    );
    await pump(
      tester,
      child: SesoriQuestionsView(onOpenPage: ({required page}) {}, openExternalLink: _noLinks, showsHeading: true),
    );

    expect(find.byKey(const Key("sesori-quick-tone-warm")), findsNothing);
    expect(find.byKey(const Key("sesori-answer-tone")), findsOneWidget);
    expect(
      find.byKey(const Key("sesori-quick-pick-a")),
      findsNothing,
      reason: "the card would hide the recommendation",
    );
    expect(find.byKey(const Key("sesori-answer-pick")), findsOneWidget);
  });

  testWidgets("a failed one-tap answer says so on its card", (tester) async {
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: [_refund],
        answeredPages: const [],
        openTodos: const [],
        settledTodos: const [],
        quickAnswers: const {"refund": InboxSend.failed(choice: "Yes")},
        todoOutcomes: const {},
      ),
    );
    await pump(
      tester,
      child: SesoriQuestionsView(onOpenPage: ({required page}) {}, openExternalLink: _noLinks, showsHeading: true),
    );

    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
  });

  testWidgets("a one-tap answer to a page Sesori changed says why it was not sent", (tester) async {
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: [_refund],
        answeredPages: const [],
        openTodos: const [],
        settledTodos: const [],
        quickAnswers: const {"refund": InboxSend.changed(choice: "Yes")},
        todoOutcomes: const {},
      ),
    );
    await pump(
      tester,
      child: SesoriQuestionsView(onOpenPage: ({required page}) {}, openExternalLink: _noLinks, showsHeading: true),
    );

    expect(
      find.text("Sesori updated this question, so your answer wasn't sent. Check it and answer again."),
      findsOneWidget,
    );
    expect(find.text("Couldn't reach your computer. Try again."), findsNothing);
  });

  testWidgets("a host whose tab strip names the tab leaves the heading out", (tester) async {
    await pump(
      tester,
      child: SesoriQuestionsView(onOpenPage: ({required page}) {}, openExternalLink: _noLinks, showsHeading: false),
    );

    expect(find.text("2 open"), findsNothing);
    expect(find.text("Questions"), findsNothing);
    expect(find.byKey(const Key("sesori-quick-refund-Yes")), findsOneWidget);
  });

  testWidgets("To-dos lists compact rows that open the To-do, then closed ones with who closed them", (tester) async {
    final asked = _dns.copyWith(
      id: "asked",
      summary: "Turn on billing",
      details: "1. Open the console\n2. Turn it on",
      question: const SesoriInboxTodoQuestion.asked(question: "Which project?", askedAt: 2),
      updatedAt: 3,
    );
    final unsummarised = _dns.copyWith(
      id: "steps",
      details: "\n## Open the [registrar](https://example.com) for **blog** `CNAME`\nThen add it",
    );
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: const [],
        answeredPages: const [],
        openTodos: [_dns, asked, unsummarised],
        settledTodos: [
          _dns.copyWith(
            id: "gone",
            state: const SesoriInboxTodoState.withdrawn(reason: "Not needed", settledAt: 5),
          ),
          _dns.copyWith(
            id: "cant",
            state: const SesoriInboxTodoState.cantDo(note: "No card", settledAt: 4),
          ),
        ],
        quickAnswers: const {},
        todoOutcomes: const {},
      ),
    );
    final opened = <String>[];
    await pump(
      tester,
      child: SesoriTodosView(onOpenTodo: ({required todo}) => opened.add(todo.id), showsHeading: true),
    );

    expect(find.text("3 open"), findsOneWidget);
    expect(find.text("Add a DNS record: blog CNAME"), findsNWidgets(5));
    expect(find.text("Open Cloudflare"), findsNWidgets(3), reason: "the details' first line stands in for a summary");
    expect(find.text("Turn on billing"), findsOneWidget);
    expect(find.text("Open the registrar for blog CNAME"), findsOneWidget, reason: "as plain text");
    expect(find.text("Open the console"), findsNothing, reason: "the list leaves the details out");
    expect(find.text("Asked"), findsOneWidget);
    expect(find.text("Updated"), findsOneWidget);
    expect(find.text("for SEO"), findsNWidgets(3));
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing, reason: "the list has no actions");
    expect(find.text("Closed"), findsOneWidget);
    expect(find.text("Withdrawn by Sesori · Not needed"), findsOneWidget);
    expect(find.text("Can't do · No card"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-todo-asked")));
    await tester.tap(find.byKey(const Key("sesori-todo-gone")));
    expect(opened, ["asked", "gone"]);
  });

  testWidgets("a To-do shows its details, the user's question and Sesori's reply", (tester) async {
    final answered = _dns.copyWith(
      details: "See [the zone](https://example.com/zone).",
      question: const SesoriInboxTodoQuestion.answered(
        question: "Which zone?",
        askedAt: 2,
        reply: "The blog one.",
        answeredAt: 3,
      ),
      updatedAt: 3,
    );
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: const [],
        answeredPages: const [],
        openTodos: [answered],
        settledTodos: const [],
        quickAnswers: const {},
        todoOutcomes: const {},
      ),
    );
    final links = <Uri>[];
    await pump(
      tester,
      child: SingleChildScrollView(
        child: SesoriTodoDetail(
          todo: _dns,
          openExternalLink: ({required url, required mode}) async {
            links.add(url);
            return true;
          },
          onClose: () {},
        ),
      ),
    );

    expect(find.text("Asked · Which zone?"), findsOneWidget);
    expect(find.text("The blog one.", findRichText: true), findsOneWidget);
    expect(find.text("Updated"), findsOneWidget);
    await tester.tap(find.textContaining("the zone", findRichText: true));
    expect(links, [Uri.parse("https://example.com/zone")]);
  });

  testWidgets("a closed To-do opens read-only with its outcome", (tester) async {
    final withdrawn = _dns.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Replaced", settledAt: 5));
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: const [],
        answeredPages: const [],
        openTodos: const [],
        settledTodos: [withdrawn],
        quickAnswers: const {},
        todoOutcomes: const {},
      ),
    );
    await pump(
      tester,
      child: SesoriTodoDetail(todo: _dns, openExternalLink: _noLinks, onClose: () {}),
    );

    expect(find.text("Withdrawn by Sesori · Replaced"), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-ask-dns")), findsNothing);
  });

  testWidgets("Done closes the To-do once the bridge takes it", (tester) async {
    when(() => cubit.markDone(todoId: "dns")).thenAnswer((_) async => true);
    var closed = 0;
    await pump(
      tester,
      child: SesoriTodoDetail(todo: _dns, openExternalLink: _noLinks, onClose: () => closed++),
    );

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pumpAndSettle();
    expect(closed, 1);
  });

  testWidgets("Can't do asks why before it sends, and closes once sent", (tester) async {
    when(() => cubit.cantDo(todoId: "dns", note: "No access")).thenAnswer((_) async => true);
    var closed = 0;
    await pump(
      tester,
      child: SesoriTodoDetail(todo: _dns, openExternalLink: _noLinks, onClose: () => closed++),
    );
    expect(
      find.text("Add a DNS record: blog CNAME", findRichText: true),
      findsOneWidget,
      reason: "the title's code span renders without its backticks",
    );

    expect(find.text("for SEO"), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-todo-cant-dns")));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("sesori-cant-do-send")));
    await tester.pumpAndSettle();
    expect(find.text("Tell the agent why, so it can plan around it."), findsOneWidget);
    verifyNever(
      () => cubit.cantDo(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );

    await tester.enterText(find.byType(TextFormField), " No access ");
    await tester.tap(find.byKey(const Key("sesori-cant-do-send")));
    await tester.pumpAndSettle();
    verify(() => cubit.cantDo(todoId: "dns", note: "No access")).called(1);
    expect(find.byKey(const Key("sesori-cant-do-send")), findsNothing);
    expect(closed, 1);
  });

  testWidgets("Ask sends the question and keeps the To-do open, or says why it could not", (tester) async {
    when(() => cubit.askTodo(todoId: "dns", question: "Which zone?")).thenAnswer((_) async => TodoAskResult.settled);
    when(() => cubit.askTodo(todoId: "dns", question: "Which one?")).thenAnswer((_) async => TodoAskResult.asked);
    var closed = 0;
    await pump(
      tester,
      child: SesoriTodoDetail(todo: _dns, openExternalLink: _noLinks, onClose: () => closed++),
    );

    await tester.tap(find.byKey(const Key("sesori-todo-ask-dns")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-todo-ask-send")));
    await tester.pumpAndSettle();
    expect(find.text("Write your question first."), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), "Which zone?");
    await tester.tap(find.byKey(const Key("sesori-todo-ask-send")));
    await tester.pumpAndSettle();
    expect(find.text("This To-do is already closed."), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), "Which one?");
    await tester.tap(find.byKey(const Key("sesori-todo-ask-send")));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-todo-ask-send")), findsNothing);
    expect(closed, 0, reason: "the To-do stays open while Sesori answers");
  });
}
