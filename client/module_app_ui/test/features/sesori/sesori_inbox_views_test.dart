import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/gestures.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/file_preview/file_preview_screen.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../support/image_actions_fixture.dart";
import "../../support/voice_input_fixture.dart";

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit;

class _MockMcpSignInCubit() extends MockCubit<McpSignInState> implements McpSignInCubit;

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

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
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  handedOverAt: null,
  result: null,
  sentParts: null,
  refineNote: null,
  replyMode: null,
  opening: null,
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
  kind: SesoriInboxTodoOrdinary(),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  handedOverAt: null,
  result: null,
);

const _approval = SesoriInboxTodo(
  id: "run",
  title: "Run a command with Sentry auth token",
  details: "Runs `sentry-cli releases list`",
  summary: null,
  priority: SesoriInboxPriority.high,
  forAgent: SesoriInboxAgentTag(id: "builder", name: "Builder"),
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: SesoriInboxTodoState.open(),
  kind: SesoriInboxApproval.secretRun(
    command: "sentry-cli  releases list",
    folder: "/Users/ana/code/app",
    secretId: "s1",
    secretTitle: "Sentry auth token",
    form: PageSecretForm.key,
    retention: PageSecretRetention.ephemeral,
    sessionId: "ses",
    sessionTitle: "Release notes",
  ),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  handedOverAt: null,
  result: null,
);

const _draft = SesoriInboxIssueReport(
  excerpt: "Error: fixture",
  versions: IssueReportVersions(bridgeVersion: "2.0.1", harness: "claude", harnessVersion: null, os: "macOS"),
);

Future<bool> _noLinks({required Uri url, required UrlLaunchMode mode}) async => true;
FilePreviewCubit _noPreview({required FileReference reference}) => throw UnimplementedError();
McpSignInCubit _noMcp({required McpInventoryRequest inventory, required String serverKey}) =>
    throw UnimplementedError();
void _noSender({required SesoriInboxAgentTag? agent}) {}

Future<void> _noIssueReport({required BuildContext context, required IssueReportFromAgent origin}) async {}

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  late _MockInboxCubit cubit;

  /// The unsent notes, by To-do id, which the note field follows.
  late Map<String, String> notes;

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

  /// Shows the To-do in a route over a "home" page, as the apps do.
  Future<NavigatorState> pumpDetail(
    WidgetTester tester, {
    required SesoriInboxTodo todo,
    ExternalLinkOpener openExternalLink = _noLinks,
    bool knownClosed = false,
    McpSignInCubitFactory createMcpSignInCubit = _noMcp,
    IssueReportEditorOpener openIssueReportEditor = _noIssueReport,
    FilePreviewCubitFactory createFilePreviewCubit = _noPreview,
    SesoriSenderOpener openSender = _noSender,
    ImageSaver? imageSaver,
    String? spoken,
    Future<String>? transcript,
  }) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => imageActionsScope(
          saver: imageSaver ?? RecordingImageSaver(),
          child: BlocProvider<InboxCubit>.value(
            value: cubit,
            child: spoken == null
                ? child ?? const SizedBox()
                : voiceFieldsFixture(spoken: spoken, transcript: transcript, child: child ?? const SizedBox()),
          ),
        ),
        home: const Scaffold(body: Text("home")),
      ),
    );
    final state = navigator.currentState;
    if (state == null) throw StateError("no navigator");
    state.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SingleChildScrollView(
            child: SesoriTodoDetail(
              todo: todo,
              openExternalLink: openExternalLink,
              createFilePreviewCubit: createFilePreviewCubit,
              knownClosed: knownClosed,
              createMcpSignInCubit: createMcpSignInCubit,
              openIssueReportEditor: openIssueReportEditor,
              openSender: openSender,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return state;
  }

  InboxLoaded loaded({
    List<SesoriInboxTodo> open = const [_dns],
    List<SesoriInboxTodo> settled = const [],
    InboxOlder olderTodos = const InboxOlder.none(),
    bool tracksRead = false,
    List<SesoriInboxPage> answered = const [],
    List<SesoriInboxPage> handedOverPages = const [],
    List<SesoriInboxTodo> handedOverTodos = const [],
    Set<InboxSettledSection> expanded = const {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
  }) => InboxLoaded(
    settledPageCount: 0,
    olderPages: const InboxOlder.none(),
    settledTodoCount: 0,
    olderTodos: olderTodos,
    expandedSections: expanded,
    waitingPages: const [],
    answeredPages: answered,
    openTodos: open,
    settledTodos: settled,
    todoOutcomes: const {},
    tracksRead: tracksRead,
    handsOver: true,
    handedOverPages: handedOverPages,
    handedOverTodos: handedOverTodos,
  );

  final home = find.text("home");
  final detail = find.byType(SesoriTodoDetail);

  setUp(() {
    cubit = _MockInboxCubit();
    notes = {};
    when(() => cubit.todoNote(todoId: any(named: "todoId"))).thenAnswer(
      (invocation) => notes[invocation.namedArguments[#todoId]],
    );
    when(
      () => cubit.setTodoNote(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    ).thenAnswer((invocation) {
      notes[invocation.namedArguments[#todoId] as String] = invocation.namedArguments[#note] as String;
    });
    when(() => cubit.markTodoRead(todoId: any(named: "todoId"))).thenAnswer((_) async {});
    when(
      () => cubit.state,
    ).thenReturn(
      InboxState.loaded(
        settledPageCount: 0,
        olderPages: const InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
        waitingPages: [_refund, _compare],
        answeredPages: [_logo],
        openTodos: const [_dns],
        settledTodos: const [],
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
  });

  testWidgets("the Inbox lists pages and To-dos together as rows that open them", (tester) async {
    final openedPages = <String>[];
    final openedTodos = <String>[];
    await pump(
      tester,
      child: SesoriInboxView(
        onOpenPage: ({required page}) => openedPages.add(page.page.id),
        onOpenTodo: ({required todo}) => openedTodos.add(todo.id),
        showsHeading: true,
      ),
    );

    expect(find.text("Inbox"), findsOneWidget);
    expect(find.text("3 open"), findsOneWidget);
    expect(find.text("from Billing"), findsNWidgets(2));
    expect(find.text("2 questions"), findsOneWidget);
    expect(find.text("approve"), findsOneWidget, reason: "the one question's title, which says more than the page's");
    expect(find.text("for SEO"), findsOneWidget);
    expect(find.byType(PregoButtonsSolid), findsNothing, reason: "pages answer only once opened");
    expect(
      find.descendant(of: find.byKey(const Key("sesori-question-refund")), matching: find.byIcon(TablerRegular.help)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key("sesori-todo-dns")), matching: find.byIcon(TablerRegular.checklist)),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.byKey(const Key("sesori-todo-dns"))).dy,
      greaterThan(tester.getTopLeft(find.byKey(const Key("sesori-question-compare"))).dy),
      reason: "the high To-do follows the urgent pages",
    );

    await tester.tap(find.byKey(const Key("sesori-question-refund")));
    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    await tester.tap(find.byKey(const Key("sesori-answered-logo")));
    expect(openedPages, ["refund", "logo"]);
    expect(openedTodos, ["dns"]);
  });

  group("menu and Snoozed list", () {
    final read = _dns.copyWith(id: "read", title: "Read one", readAt: 5);
    final now = DateTime.now();
    final tomorrowNine = DateTime(now.year, now.month, now.day + 1, 9);
    final snoozed = _dns.copyWith(id: "later", title: "Snoozed one", snoozedUntil: tomorrowNine.millisecondsSinceEpoch);
    final view = SesoriInboxView(
      onOpenPage: ({required page}) {},
      onOpenTodo: ({required todo}) {},
      showsHeading: false,
    );
    final markUnread = find.byKey(const Key("sesori-inbox-mark-unread"));

    setUpAll(() {
      registerFallbackValue(InboxSnoozeChoice.inAnHour);
      registerFallbackValue(const InboxOpenTodo(todo: _dns));
    });

    setUp(() {
      when(() => cubit.markUnread(item: any(named: "item"))).thenAnswer((_) async => InboxItemChangeResult.sent);
      when(
        () => cubit.snooze(
          item: any(named: "item"),
          choice: any(named: "choice"),
        ),
      ).thenAnswer((_) async => InboxItemChangeResult.sent);
    });

    testWidgets("a long-press on a read row offers Mark as unread and the reminder times", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: [_dns, read], tracksRead: true));
      await pump(tester, child: view);

      await tester.longPress(find.text("Read one"));
      await tester.pumpAndSettle();
      expect(markUnread, findsOneWidget);
      expect(find.text("Remind me".toUpperCase()), findsOneWidget);
      for (final label in ["In 1 hour", "Tomorrow", "Next week"]) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(markUnread);
      await tester.pumpAndSettle();
      verify(
        () => cubit.markUnread(
          item: any(named: "item", that: isA<InboxOpenTodo>().having((i) => i.id, "id", "read")),
        ),
      ).called(1);

      await tester.longPress(find.text(_dns.title.replaceAll("`", "")));
      await tester.pumpAndSettle();
      expect(markUnread, findsNothing, reason: "an unread row is unread already");
      await tester.tap(find.byKey(const Key("sesori-inbox-snooze-tomorrow")));
      await tester.pumpAndSettle();
      verify(
        () => cubit.snooze(
          item: any(named: "item", that: isA<InboxOpenTodo>().having((i) => i.id, "id", _dns.id)),
          choice: InboxSnoozeChoice.tomorrow,
        ),
      ).called(1);
    });

    testWidgets("a secondary click opens the same menu on desktop", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: [read], tracksRead: true));
      await tester.pumpWidget(
        PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: MaterialApp(
            theme: ThemeData(extensions: [PregoDesignSystem.light]),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BlocProvider<InboxCubit>.value(value: cubit, child: view),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tapAt(
        tester.getCenter(find.text("Read one")),
        buttons: kSecondaryButton,
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(markUnread, findsOneWidget);
      await tester.tap(find.byKey(const Key("sesori-inbox-snooze-nextWeek")));
      await tester.pumpAndSettle();
      verify(
        () => cubit.snooze(
          item: any(named: "item"),
          choice: InboxSnoozeChoice.nextWeek,
        ),
      ).called(1);
    });

    testWidgets("a bridge without read state gives rows no menu", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: [read]));
      await pump(tester, child: view);

      await tester.longPress(find.text("Read one"));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("sesori-inbox-snooze-tomorrow")), findsNothing);
    });

    for (final (result, message) in [
      (InboxItemChangeResult.failed, "Couldn't reach your computer. Try again."),
      (InboxItemChangeResult.busy, "Still saving your last change to this. Try again in a moment."),
      (InboxItemChangeResult.gone, "This is no longer waiting in your Inbox."),
    ]) {
      testWidgets("a snooze that was not made says why: ${result.name}", (tester) async {
        when(
          () => cubit.snooze(
            item: any(named: "item"),
            choice: any(named: "choice"),
          ),
        ).thenAnswer((_) async => result);
        when(() => cubit.state).thenReturn(loaded(open: [read], tracksRead: true));
        await pump(tester, child: view);

        await tester.longPress(find.text("Read one"));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("sesori-inbox-snooze-inAnHour")));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      });
    }

    testWidgets("a row another device settles while its menu is open says so on a tap", (tester) async {
      final states = StreamController<InboxState>.broadcast();
      addTearDown(states.close);
      InboxState current = loaded(open: [_dns, read], tracksRead: true);
      when(() => cubit.state).thenAnswer((_) => current);
      when(() => cubit.stream).thenAnswer((_) => states.stream);
      when(
        () => cubit.snooze(
          item: any(named: "item"),
          choice: any(named: "choice"),
        ),
      ).thenAnswer((_) async => InboxItemChangeResult.gone);
      await pump(tester, child: view);

      await tester.longPress(find.text("Read one"));
      await tester.pumpAndSettle();
      current = loaded(open: [_dns], tracksRead: true);
      states.add(current);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("sesori-todo-read")), findsNothing, reason: "the row is gone under the menu");

      await tester.tap(find.byKey(const Key("sesori-inbox-snooze-tomorrow")));
      await tester.pumpAndSettle();
      expect(find.text("This is no longer waiting in your Inbox."), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets("snoozed items fold under Snoozed and say when they come back", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: [read, snoozed], tracksRead: true));
      await pump(tester, child: view);

      expect(find.text("Snoozed · 1"), findsOneWidget);
      expect(find.text("Snoozed one"), findsNothing, reason: "folded");
      expect(find.byKey(const Key("sesori-todo-read")), findsOneWidget);
    });

    testWidgets("an unfolded snoozed item says when it comes back and shows no unread cue", (tester) async {
      when(() => cubit.state).thenReturn(
        loaded(open: [read, snoozed], tracksRead: true).copyWith(expandedSections: {InboxSettledSection.snoozed}),
      );
      await pump(tester, child: view);
      expect(
        find.descendant(of: find.byKey(const Key("sesori-snoozed-later")), matching: find.text("Snoozed one")),
        findsOneWidget,
      );
      expect(find.textContaining("Back tomorrow"), findsOneWidget);
      expect(find.byKey(const Key("prego-grouped-row-icon-dot")), findsNothing, reason: "a snoozed item is not unread");
    });

    testWidgets("with only snoozed items the Inbox says nothing waits above them", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: [snoozed], tracksRead: true));
      await pump(tester, child: view);
      expect(find.text("Nothing waits for you."), findsOneWidget);
      expect(find.text("Snoozed · 1"), findsOneWidget);
    });
  });

  testWidgets("an unread To-do shows a dot and a bold title; read ones and old bridges show neither", (tester) async {
    final unread = _dns.copyWith(title: "Unread one");
    final read = _dns.copyWith(id: "read", title: "Read one", readAt: 5);
    final dot = find.byKey(const Key("prego-grouped-row-icon-dot"));
    FontWeight? weight(String title) => tester.widget<Text>(find.text(title)).style?.fontWeight;

    when(() => cubit.state).thenReturn(loaded(open: [unread, read], tracksRead: true));
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );
    expect(find.descendant(of: find.byKey(Key("sesori-todo-${_dns.id}")), matching: dot), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key("sesori-todo-read")), matching: dot), findsNothing);
    expect(weight("Unread one"), FontWeight.w700);
    expect(find.bySemanticsLabel(RegExp("Unread one, unread")), findsOneWidget, reason: "screen readers hear it");
    expect(find.bySemanticsLabel(RegExp("Read one, unread")), findsNothing);
    expect(weight("Read one"), isNot(FontWeight.w700));

    when(() => cubit.state).thenReturn(loaded(open: [unread, read]));
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );
    await tester.pumpAndSettle();
    expect(dot, findsNothing, reason: "a bridge without read state shows no cues");
    expect(weight("Unread one"), isNot(FontWeight.w700));
  });

  testWidgets("a To-do changed since the user read it has an orange dot and an Updated tag until it is read again", (
    tester,
  ) async {
    final never = _dns.copyWith(id: "never", title: "Never read", updatedAt: 9);
    final changed = _dns.copyWith(id: "changed", title: "Changed", updatedAt: 9, lastReadAt: 5);
    final byHand = _dns.copyWith(id: "by-hand", title: "Marked by hand", updatedAt: 9, lastReadAt: 12);
    final read = _dns.copyWith(id: "read", title: "Read again", updatedAt: 9, lastReadAt: 12, readAt: 12);
    when(() => cubit.state).thenReturn(loaded(open: [never, changed, byHand, read], tracksRead: true));
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );

    final prego = tester.element(find.byType(SesoriInboxView)).prego.colors;
    Finder inRow(String id, Finder of) => find.descendant(of: find.byKey(Key("sesori-todo-$id")), matching: of);
    Color? dot(String id) => tester.widget<PregoGroupedRow>(find.byKey(Key("sesori-todo-$id"))).iconDot;
    expect(
      [
        for (final id in ["never", "changed", "by-hand", "read"]) dot(id),
      ],
      [prego.fgErrorPrimary, prego.pointerWarningFill, prego.fgErrorPrimary, null],
    );
    final tag = find.widgetWithText(PregoTag, "Updated");
    expect(tag, findsOneWidget, reason: "only what changed since it was read says so");
    expect(tester.widget<PregoTag>(inRow("changed", tag)).accent, prego.smallWarningText);
    expect(find.bySemanticsLabel(RegExp("Changed, updated")), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp("Changed, unread")), findsNothing);
    expect(find.bySemanticsLabel(RegExp("Never read, unread")), findsOneWidget);
  });

  testWidgets("open items group under coloured priority headings, with a bar for urgent and high", (tester) async {
    SesoriInboxTodo todo({required String id, required SesoriInboxPriority priority}) =>
        _dns.copyWith(id: id, title: "Title of $id", priority: priority);
    when(() => cubit.state).thenReturn(
      loaded(
        open: [
          todo(id: "high", priority: SesoriInboxPriority.high),
          todo(id: "normal", priority: SesoriInboxPriority.normal),
          todo(id: "newer", priority: SesoriInboxPriority.unknown),
          todo(id: "later", priority: SesoriInboxPriority.whenever),
        ],
      ).copyWith(waitingPages: [_refund]),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );

    expect(find.text("Urgent · 1"), findsOneWidget);
    expect(find.text("High · 1"), findsOneWidget);
    expect(find.text("Normal · 2"), findsOneWidget, reason: "an unknown priority joins Normal");
    expect(find.text("Whenever · 1"), findsOneWidget);
    for (final chip in ["Urgent", "High", "Normal", "Whenever"]) {
      expect(find.text(chip), findsNothing, reason: "the rows carry no priority chip");
    }
    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
    expect(top("sesori-priority-heading-high"), greaterThan(top("sesori-question-refund")));
    expect(top("sesori-todo-newer"), lessThan(top("sesori-priority-heading-whenever")));

    final light = PregoDesignSystem.light.colors;
    Color? bar(String id) =>
        (tester.widget<DecoratedBox>(find.byKey(Key("sesori-priority-bar-$id"))).decoration as BoxDecoration).color;
    expect(bar("refund"), light.pointerWarningFill);
    expect(bar("high"), light.fgBrandPrimary);
    expect(find.byKey(const Key("sesori-priority-bar-normal")), findsNothing);
    expect(find.byKey(const Key("sesori-priority-bar-later")), findsNothing);
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(of: find.byKey(const Key("sesori-todo-later")), matching: find.byType(Opacity)).first,
          )
          .opacity,
      0.75,
    );
    expect(
      find.ancestor(of: find.byKey(const Key("sesori-todo-normal")), matching: find.byType(Opacity)),
      findsNothing,
    );
  });

  testWidgets("a page's row sums up its one question's choices, or says how many questions it asks", (tester) async {
    final choice = _page(
      id: "choice",
      questions: [
        PageQuestion(
          id: "ship",
          title: "Title of choice",
          body: null,
          images: const [],
          kind: PageQuestionKind.single(
            options: [
              _option(id: "Ship"),
              _option(id: "Wait"),
            ],
          ),
          isRequired: true,
        ),
      ],
    );
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        settledPageCount: 0,
        olderPages: const InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {},
        waitingPages: [choice, _compare],
        answeredPages: const [],
        openTodos: const [],
        settledTodos: const [],
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.text("Answer: Ship / Wait"), findsOneWidget);
    expect(find.text("2 questions"), findsOneWidget);
  });

  testWidgets("a To-do's text can be selected, and a link in it still opens", (tester) async {
    final draft = _dns.copyWith(
      title: "Send the launch email",
      // The middle paragraphs keep the link below the selection toolbar, which
      // opens under the long-pressed line and would otherwise take the tap.
      details:
          "Hi team, the launch is on.\n\nThe plan is ready.\n\nSee below.\n\n[the notes](https://example.com/notes)",
    );
    when(() => cubit.state).thenReturn(loaded(open: [draft]));
    final opened = <Uri>[];
    await pumpDetail(
      tester,
      todo: draft,
      openExternalLink: ({required url, required mode}) async {
        opened.add(url);
        return true;
      },
    );

    final details = find.textContaining("Hi team, the launch is on.", findRichText: true);
    final area = tester.state<PregoReadableSelectionAreaState>(
      find.ancestor(of: details, matching: find.byType(PregoReadableSelectionArea)),
    );
    expect(
      find.ancestor(of: find.text("Send the launch email", findRichText: true), matching: find.byWidget(area.widget)),
      findsOneWidget,
      reason: "the title selects with the details",
    );
    await tester.longPress(details);
    await tester.pumpAndSettle();
    expect(area.selectedText, isNotEmpty, reason: "a long press selects the details");
    expect(find.text("Copy"), findsOneWidget);

    await tester.tap(find.textContaining("the notes", findRichText: true));
    expect(opened, [Uri.parse("https://example.com/notes")]);
  });

  testWidgets("a page Sesori updated says so, and settled pages say who closed them and why", (tester) async {
    final updated = _refund.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch, revision: 1);
    final rejected = _page(
      id: "rejected",
      questions: const [],
      state: const SesoriInboxPageState.rejected(note: "Not now", settledAt: 2),
    );
    final quiet = _page(
      id: "quiet",
      questions: const [],
      state: const SesoriInboxPageState.rejected(note: null, settledAt: 2),
    );
    final withdrawn = _page(
      id: "withdrawn",
      questions: const [],
      state: const SesoriInboxPageState.withdrawn(reason: "Answered in chat", settledAt: 2),
    );
    final noted = _page(
      id: "noted",
      questions: const [],
      state: const SesoriInboxPageState.answered(answers: [], note: "Ship it", settledAt: 2),
    );
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        settledPageCount: 0,
        olderPages: const InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
        waitingPages: [updated, _compare],
        answeredPages: [rejected, quiet, withdrawn, noted],
        openTodos: const [],
        settledTodos: const [],
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.text("Updated"), findsNothing, reason: "an older bridge can't tell what changed since it was read");
    expect(find.text("Answered · 4"), findsOneWidget, reason: "the rows loaded count when the total lags behind");
    expect(find.text("Rejected"), findsNWidgets(2));
    expect(find.text("Not now"), findsOneWidget);
    expect(find.text("Withdrawn by Sesori"), findsOneWidget);
    expect(find.text("Answered in chat"), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining(" · Ship it"), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining(" · Ship it"), findsOneWidget, reason: "an answered page's note follows its answers");
  });

  testWidgets("Answered folds its rows under its count, and Show unfolds it", (tester) async {
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        waitingPages: [_refund],
        answeredPages: [_logo],
        settledPageCount: 12,
        olderPages: const InboxOlder.available(cursor: "older"),
        openTodos: const [],
        settledTodos: const [],
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {},
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.text("Answered · 12"), findsOneWidget);
    expect(find.byKey(const Key("sesori-answered-logo")), findsNothing);
    expect(find.byKey(const Key("sesori-show-older-answeredPages")), findsNothing);

    await tester.tap(find.text("Show"));
    verify(() => cubit.setExpanded(section: InboxSettledSection.answeredPages, expanded: true)).called(1);
  });

  testWidgets("an unfolded list that continues offers Show older, and Try again after a failure", (tester) async {
    InboxState withOlder({required InboxOlder older}) => InboxState.loaded(
      waitingPages: const [],
      answeredPages: [_logo],
      settledPageCount: 12,
      olderPages: older,
      openTodos: const [],
      settledTodos: const [],
      settledTodoCount: 0,
      olderTodos: const InboxOlder.none(),
      expandedSections: const {InboxSettledSection.answeredPages},
      todoOutcomes: const {},
      tracksRead: false,
      handsOver: false,
      handedOverPages: const [],
      handedOverTodos: const [],
    );
    Widget view() =>
        SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true);
    when(() => cubit.showOlder(section: InboxPagedSection.answeredPages)).thenAnswer((_) async {});
    when(() => cubit.state).thenReturn(withOlder(older: const InboxOlder.available(cursor: "older")));
    await pump(tester, child: view());

    expect(find.byKey(const Key("sesori-answered-logo")), findsOneWidget);
    expect(find.text("Hide"), findsOneWidget);
    await tester.tap(find.text("Show older"));
    verify(() => cubit.showOlder(section: InboxPagedSection.answeredPages)).called(1);

    when(() => cubit.state).thenReturn(withOlder(older: const InboxOlder.failed(cursor: "older")));
    await pump(tester, child: view());
    expect(find.text("Couldn't load older ones. Try again"), findsOneWidget);

    when(() => cubit.state).thenReturn(withOlder(older: const InboxOlder.none()));
    await pump(tester, child: view());
    expect(find.byKey(const Key("sesori-show-older-answeredPages")), findsNothing);
  });

  testWidgets("a host whose tab strip names the tab leaves the heading out", (tester) async {
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );

    expect(find.text("3 open"), findsNothing);
    expect(find.text("Inbox"), findsNothing);
    expect(find.byKey(const Key("sesori-question-refund")), findsOneWidget);
  });

  testWidgets("To-dos list as compact rows that open the To-do, then closed ones with who closed them", (tester) async {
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
        settledPageCount: 0,
        olderPages: const InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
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
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
    final opened = <String>[];
    await pump(
      tester,
      child: SesoriInboxView(
        onOpenPage: ({required page}) {},
        onOpenTodo: ({required todo}) => opened.add(todo.id),
        showsHeading: true,
      ),
    );

    expect(find.text("3 open"), findsOneWidget);
    expect(find.text("Add a DNS record: blog CNAME"), findsNWidgets(5));
    expect(
      find.text("Open Cloudflare"),
      findsOneWidget,
      reason: "the details' first line stands in for a summary, and closed rows leave it out",
    );
    expect(find.text("Turn on billing"), findsOneWidget);
    expect(find.text("Open the registrar for blog CNAME"), findsOneWidget, reason: "as plain text");
    expect(find.text("Open the console"), findsNothing, reason: "the list leaves the details out");
    expect(find.text("Refining"), findsOneWidget);
    expect(find.text("Updated"), findsNothing);
    expect(find.text("for SEO"), findsNWidgets(3));
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing, reason: "the list has no actions");
    expect(find.text("Closed · 2"), findsOneWidget);
    expect(find.text("Withdrawn by Sesori"), findsOneWidget);
    expect(find.text("Not needed"), findsOneWidget);
    expect(find.text("Rejected"), findsOneWidget);
    expect(find.text("No card"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-todo-asked")));
    await tester.tap(find.byKey(const Key("sesori-todo-gone")));
    expect(opened, ["asked", "gone"]);
  });

  testWidgets("the Inbox sheet opens pages and hands an opened To-do a way to close the list", (tester) async {
    when(() => cubit.state).thenReturn(
      loaded().copyWith(waitingPages: [_refund]),
    );
    final openedPages = <String>[];
    final closers = <VoidCallback>[];
    await pump(
      tester,
      child: Builder(
        builder: (context) => TextButton(
          onPressed: () => showSesoriInbox(
            context: context,
            onOpenPage: ({required page}) => openedPages.add(page.page.id),
            onOpenTodo: ({required todo, required closeList}) => closers.add(closeList),
          ),
          child: const Text("open list"),
        ),
      ),
    );
    await tester.tap(find.text("open list"));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriInboxView), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-question-refund")));
    expect(openedPages, ["refund"]);
    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    closers.single();
    await tester.pumpAndSettle();
    expect(find.byType(SesoriInboxView), findsNothing);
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
        settledPageCount: 0,
        olderPages: const InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
        waitingPages: const [],
        answeredPages: const [],
        openTodos: [answered],
        settledTodos: const [],
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
    final links = <Uri>[];
    await pumpDetail(
      tester,
      todo: _dns,
      openExternalLink: ({required url, required mode}) async {
        links.add(url);
        return true;
      },
    );

    expect(find.text("Refine · Which zone?"), findsOneWidget);
    expect(find.text("The blog one.", findRichText: true), findsOneWidget);
    expect(find.text("Updated"), findsNothing);
    await tester.tap(find.textContaining("the zone", findRichText: true));
    expect(links, [Uri.parse("https://example.com/zone")]);
  });

  testWidgets("a To-do Sesori renamed shows its new title, marked updated, in the list and when open", (tester) async {
    final renamed = _dns.copyWith(title: "Merge app #790", updatedAt: 3);
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        settledPageCount: 0,
        olderPages: const InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {},
        waitingPages: const [],
        answeredPages: const [],
        openTodos: [renamed],
        settledTodos: const [],
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );
    expect(find.text("Merge app #790"), findsOneWidget);
    expect(find.text("Add a DNS record: blog CNAME"), findsNothing);
    expect(find.text("Updated"), findsNothing);

    // A detail opened before the rename follows it.
    await pumpDetail(tester, todo: _dns);
    expect(find.text("Merge app #790", findRichText: true), findsOneWidget);
    expect(find.textContaining("Add a DNS record", findRichText: true), findsNothing);
    expect(find.text("Updated"), findsNothing);
  });

  testWidgets("a closed To-do opens read-only with its outcome", (tester) async {
    final withdrawn = _dns.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Replaced", settledAt: 5));
    when(() => cubit.state).thenReturn(
      InboxState.loaded(
        settledPageCount: 0,
        olderPages: const InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: const InboxOlder.none(),
        expandedSections: const {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
        waitingPages: const [],
        answeredPages: const [],
        openTodos: const [],
        settledTodos: [withdrawn],
        todoOutcomes: const {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: const [],
        handedOverTodos: const [],
      ),
    );
    await pumpDetail(tester, todo: _dns);

    expect(find.text("Withdrawn by Sesori · Replaced"), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-refine-dns")), findsNothing);
  });

  testWidgets("an open To-do the lists no longer hold says it left this profile's To-dos", (tester) async {
    when(() => cubit.state).thenReturn(loaded(open: const [], settled: const []));
    await pumpDetail(tester, todo: _dns);

    expect(find.text("This To-do is no longer in this profile's To-dos."), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
  });

  testWidgets("a To-do known closed stays read-only while the lists still hold it open", (tester) async {
    when(() => cubit.state).thenReturn(loaded(open: const [_dns], settled: const []));
    await pumpDetail(tester, todo: _dns, knownClosed: true);

    expect(find.text("This To-do is closed."), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-refine-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-note")), findsNothing);
  });

  testWidgets("an open MCP sign-in To-do offers Sign in, which opens its sheet, and Not now in place of Done; a "
      "closed one offers neither", (tester) async {
    const signIn = SesoriInboxTodoMcpSignIn(
      inventory: McpInventoryRequest(
        pluginId: "claude",
        scope: McpSessionScope(sessionId: "seo"),
      ),
      serverKey: "linear",
      serverName: null,
    );
    final mcp = _dns.copyWith(kind: signIn);
    when(() => cubit.state).thenReturn(loaded(open: [mcp], settled: const []));
    final signInCubit = _MockMcpSignInCubit();
    when(() => signInCubit.state).thenReturn(const McpSignInPreparing());
    when(signInCubit.cancel).thenAnswer((_) async {});
    when(() => signInCubit.canCancel).thenReturn(true);
    final created = <(McpInventoryRequest, String)>[];
    final navigator = await pumpDetail(
      tester,
      todo: mcp,
      createMcpSignInCubit: ({required inventory, required serverKey}) {
        created.add((inventory, serverKey));
        return signInCubit;
      },
    );

    expect(find.text("Opens linear in a browser. This To-do closes by itself once you're signed in."), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-not-now-dns")), findsOneWidget);

    await tester.tap(find.text("Sign in to linear"));
    await tester.pumpAndSettle();
    expect(created, [(signIn.inventory, "linear")]);
    expect(find.text("Getting your computer ready…"), findsOneWidget);
    expect(find.text("for SEO"), findsWidgets);
    await tester.tap(find.byKey(const Key("mcp-sign-in-cancel")));
    await tester.pumpAndSettle();
    verify(signInCubit.cancel).called(1);

    await tester.tap(find.byKey(const Key("sesori-todo-not-now-dns")));
    await tester.pumpAndSettle();
    expect(find.text("home"), findsOneWidget);
    expect(navigator.canPop(), isFalse);
    verifyNever(
      () => cubit.markDone(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );

    await pumpDetail(tester, todo: mcp, knownClosed: true);
    expect(find.byKey(const Key("sesori-todo-mcp-sign-in")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-not-now-dns")), findsNothing);
  });

  testWidgets("an MCP sign-in To-do names the server by its display name and signs in by its key", (tester) async {
    const signIn = SesoriInboxTodoMcpSignIn(
      inventory: McpInventoryRequest(
        pluginId: "claude",
        scope: McpSessionScope(sessionId: "seo"),
      ),
      serverKey: "plugin_acme_issues",
      serverName: "Acme Issues",
    );
    final mcp = _dns.copyWith(kind: signIn);
    when(() => cubit.state).thenReturn(loaded(open: [mcp], settled: const []));
    final signInCubit = _MockMcpSignInCubit();
    when(() => signInCubit.state).thenReturn(const McpSignInPreparing());
    when(() => signInCubit.canCancel).thenReturn(true);
    final created = <String>[];
    await pumpDetail(
      tester,
      todo: mcp,
      createMcpSignInCubit: ({required inventory, required serverKey}) {
        created.add(serverKey);
        return signInCubit;
      },
    );

    expect(find.textContaining("plugin_acme_issues"), findsNothing);
    await tester.tap(find.text("Sign in to Acme Issues"));
    await tester.pumpAndSettle();
    expect(created, ["plugin_acme_issues"]);
    expect(find.textContaining("Acme Issues"), findsWidgets);
    expect(find.textContaining("plugin_acme_issues"), findsNothing);
  });

  testWidgets(
    "an agent's bug report for Sesori names its agent and offers Send report to Sesori, which opens its draft in the "
    "editor, and Don't send",
    (tester) async {
      final report = _dns.copyWith(kind: _draft);
      when(() => cubit.state).thenReturn(loaded(open: [report], settled: const []));
      when(() => cubit.reject(todoId: "dns", note: "Not a bug")).thenAnswer((_) async => TodoOutcomeResult.sent);
      final opened = <IssueReportFromAgent>[];
      await pumpDetail(
        tester,
        todo: report,
        openIssueReportEditor: ({required context, required origin}) async => opened.add(origin),
      );

      expect(find.byKey(const Key("sesori-issue-report-tag")), findsOneWidget);
      expect(find.text("Agent bug report for Sesori"), findsOneWidget);
      expect(find.text("Filed by SEO"), findsOneWidget);
      expect(find.text("for SEO"), findsNothing);
      expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
      expect(find.byKey(const Key("sesori-todo-reject-dns")), findsNothing);
      expect(find.byKey(const Key("sesori-todo-refine-dns")), findsNothing);
      expect(find.text("Don't send"), findsOneWidget);

      await tester.tap(find.text("Send report to Sesori"));
      await tester.pump();
      final origin = opened.single;
      expect(
        (origin.todoId, origin.title, origin.description, origin.report),
        ("dns", report.title, report.details, _draft),
      );

      await tester.enterText(find.byKey(const Key("sesori-todo-note")), "Not a bug");
      await tester.tap(find.byKey(const Key("sesori-todo-discard-dns")));
      await tester.pumpAndSettle();
      verify(() => cubit.reject(todoId: "dns", note: "Not a bug")).called(1);
    },
  );

  testWidgets("Sesori's own bug report says Sesori filed it", (tester) async {
    final report = _dns.copyWith(kind: _draft, forAgent: null);
    when(() => cubit.state).thenReturn(loaded(open: [report]));
    await pumpDetail(tester, todo: report);

    expect(find.text("Filed by Sesori"), findsOneWidget);
  });

  testWidgets("bug reports wait in their own section, apart from the user's To-dos and their count", (tester) async {
    final report = _dns.copyWith(id: "bug", title: "Script duties can't use a secret", kind: _draft);
    when(() => cubit.state).thenReturn(loaded(open: [_dns, report]));
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.text("1 open"), findsOneWidget);
    expect(find.text("High · 1"), findsOneWidget);
    expect(find.byKey(const Key("sesori-issue-reports-heading")), findsOneWidget);
    expect(find.text("Agent bug reports for Sesori"), findsOneWidget);
    expect(find.byKey(const Key("sesori-issue-report-tag")), findsOneWidget);
    expect(find.text("Filed by SEO"), findsOneWidget);
    expect(find.byKey(const Key("sesori-priority-bar-bug")), findsNothing);
    final heading = tester.getTopLeft(find.byKey(const Key("sesori-issue-reports-heading"))).dy;
    expect(tester.getTopLeft(find.byKey(const Key("sesori-todo-dns"))).dy, lessThan(heading));
    expect(tester.getTopLeft(find.byKey(const Key("sesori-todo-bug"))).dy, greaterThan(heading));
  });

  testWidgets("a snoozed bug report keeps its chip and filer", (tester) async {
    final report = _dns.copyWith(
      kind: _draft,
      snoozedUntil: DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch,
    );
    when(() => cubit.state).thenReturn(
      loaded(open: [report]).copyWith(expandedSections: const {InboxSettledSection.snoozed}),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.byKey(const Key("sesori-snoozed-dns")), findsOneWidget);
    expect(find.byKey(const Key("sesori-issue-report-tag")), findsOneWidget);
    expect(find.text("Filed by SEO"), findsOneWidget);
    expect(find.text("0 open"), findsOneWidget);
  });

  testWidgets("with only bug reports waiting, nothing waits for the user", (tester) async {
    when(() => cubit.state).thenReturn(loaded(open: [_dns.copyWith(kind: _draft)]));
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.text("0 open"), findsOneWidget);
    expect(find.text("Nothing waits for you."), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-dns")), findsOneWidget);
  });

  testWidgets("a closed bug report says whether it was sent to Sesori", (tester) async {
    final sent = _dns.copyWith(
      id: "sent",
      kind: _draft,
      state: const SesoriInboxTodoState.done(note: null, settledAt: 1),
    );
    final kept = _dns.copyWith(
      id: "kept",
      kind: _draft,
      state: const SesoriInboxTodoState.cantDo(note: "Fixed already", settledAt: 1),
    );
    when(() => cubit.state).thenReturn(loaded(open: const [], settled: [sent, kept]));
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.text("Sent to Sesori"), findsOneWidget);
    expect(find.text("Not sent"), findsOneWidget);
  });

  testWidgets("a notification To-do says why it came and offers only Open chat and Dismiss", (tester) async {
    final notice = _dns.copyWith(
      kind: const SesoriInboxTodoNotification(kind: SesoriNotificationKind.urgent, reason: "Production is down"),
    );
    when(() => cubit.state).thenReturn(loaded(open: [notice]));
    await pumpDetail(tester, todo: notice);

    expect(find.text("Why: Production is down"), findsOneWidget);
    expect(find.text("from SEO"), findsOneWidget);
    expect(find.text("for SEO"), findsNothing);
    expect(find.text("Open chat"), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-dismiss-dns")), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-note")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-reject-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-refine-dns")), findsNothing);
  });

  testWidgets("Open chat closes a notification To-do and opens its sender, without settling it", (tester) async {
    final notice = _dns.copyWith(
      kind: const SesoriInboxTodoNotification(kind: SesoriNotificationKind.requested, reason: "You asked"),
    );
    when(() => cubit.state).thenReturn(loaded(open: [notice]));
    final opened = <SesoriInboxAgentTag?>[];
    await pumpDetail(tester, todo: notice, openSender: ({required agent}) => opened.add(agent));

    await tester.tap(find.text("Open chat"));
    await tester.pumpAndSettle();
    expect(opened, [const SesoriInboxAgentTag(id: "seo", name: "SEO")]);
    expect(detail, findsNothing);
    verifyNever(
      () => cubit.markDone(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );
  });

  testWidgets("Dismiss settles a notification To-do as done with no note, then closes it", (tester) async {
    final notice = _dns.copyWith(
      kind: const SesoriInboxTodoNotification(kind: SesoriNotificationKind.requested, reason: "You asked"),
    );
    when(() => cubit.state).thenReturn(loaded(open: [notice]));
    when(() => cubit.markDone(todoId: "dns", note: "")).thenAnswer((_) async => TodoOutcomeResult.sent);
    await pumpDetail(tester, todo: notice);

    await tester.tap(find.byKey(const Key("sesori-todo-dismiss-dns")));
    await tester.pumpAndSettle();
    verify(() => cubit.markDone(todoId: "dns", note: "")).called(1);
    expect(detail, findsNothing);
    expect(home, findsOneWidget);
  });

  group("a notification To-do's full-width actions", () {
    const platforms = TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.android});
    final notice = _dns.copyWith(
      kind: const SesoriInboxTodoNotification(kind: SesoriNotificationKind.requested, reason: "You asked"),
    );
    final openChat = find.byKey(const Key("sesori-todo-open-chat"));
    final dismiss = find.byKey(const Key("sesori-todo-dismiss-dns"));

    testWidgets("light up across the whole button, not just the label", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: [notice]));
      await pumpDetail(tester, todo: notice);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);

      for (final button in [openChat, dismiss]) {
        final box = tester.getRect(button);
        // The column stretches both buttons well past their labels.
        expect(
          box.width,
          greaterThan(tester.getSize(find.descendant(of: button, matching: find.byType(Text))).width * 3),
        );
        await mouse.moveTo(box.centerLeft + const Offset(4, 0));
        await tester.pump();
        expect(_interactionLayerWidth(tester, button: button), greaterThanOrEqualTo(box.width - 4));
      }
    }, variant: platforms);

    for (final edge in ["left", "right"]) {
      testWidgets("Open chat answers a tap at its $edge edge", (tester) async {
        when(() => cubit.state).thenReturn(loaded(open: [notice]));
        final opened = <SesoriInboxAgentTag?>[];
        await pumpDetail(tester, todo: notice, openSender: ({required agent}) => opened.add(agent));

        await tester.tapAt(_nearEdge(tester.getRect(openChat), edge: edge));
        await tester.pumpAndSettle();
        expect(opened, hasLength(1));
      }, variant: platforms);

      testWidgets("Dismiss answers a tap at its $edge edge", (tester) async {
        when(() => cubit.state).thenReturn(loaded(open: [notice]));
        when(() => cubit.markDone(todoId: "dns", note: "")).thenAnswer((_) async => TodoOutcomeResult.sent);
        await pumpDetail(tester, todo: notice);

        await tester.tapAt(_nearEdge(tester.getRect(dismiss), edge: edge));
        await tester.pumpAndSettle();
        verify(() => cubit.markDone(todoId: "dns", note: "")).called(1);
      }, variant: platforms);
    }
  });

  testWidgets("Done closes the To-do once the bridge takes it", (tester) async {
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => TodoOutcomeResult.sent);
    await pumpDetail(tester, todo: _dns);

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(home, findsOneWidget);
  });

  testWidgets("a Done that fails keeps the To-do open and says so", (tester) async {
    final states = StreamController<InboxState>();
    addTearDown(states.close);
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async {
      states.add(loaded().copyWith(todoOutcomes: const {"dns": InboxSend.failed(choice: TodoOutcomeKind.done)}));
      return TodoOutcomeResult.failed;
    });
    whenListen(cubit, states.stream, initialState: loaded());
    await pumpDetail(tester, todo: _dns);
    expect(find.text("Couldn't reach your computer. Try again."), findsNothing);

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pumpAndSettle();
    expect(detail, findsOneWidget);
    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
  });

  testWidgets("a Done on a To-do Sesori already closed keeps it open on how it closed, and says so", (tester) async {
    final states = StreamController<InboxState>();
    addTearDown(states.close);
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async {
      states.add(
        loaded(
          open: const [],
          settled: [_dns.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Fixed it", settledAt: 5))],
        ),
      );
      return TodoOutcomeResult.alreadySettled;
    });
    whenListen(cubit, states.stream, initialState: loaded());
    await pumpDetail(tester, todo: _dns);

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pump();
    await tester.pump();
    expect(find.text("This To-do is already closed."), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    expect(detail, findsOneWidget);
    expect(find.text("Withdrawn by Sesori · Fixed it"), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
  });

  testWidgets("a Done that lands after the To-do went closes nothing else", (tester) async {
    final done = Completer<TodoOutcomeResult>();
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) => done.future);
    final navigator = await pumpDetail(tester, todo: _dns);

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pump();
    navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => const Text("another To-do")));
    await tester.pumpAndSettle();
    done.complete(TodoOutcomeResult.sent);
    await tester.pumpAndSettle();
    expect(find.text("another To-do"), findsOneWidget, reason: "the To-do that replaced it stays");
  });

  testWidgets("a Done that lands after the To-do was dismissed is fine", (tester) async {
    final done = Completer<TodoOutcomeResult>();
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) => done.future);
    final navigator = await pumpDetail(tester, todo: _dns);

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pump();
    navigator.pop();
    await tester.pumpAndSettle();
    done.complete(TodoOutcomeResult.sent);
    await tester.pumpAndSettle();
    expect(home, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a To-do Sesori settles while it is open turns read-only", (tester) async {
    const settled = SesoriInboxTodoState.withdrawn(reason: "Replaced", settledAt: 5);
    whenListen(
      cubit,
      Stream<InboxState>.value(
        loaded(
          open: const [],
          settled: [_dns.copyWith(state: settled)],
        ),
      ),
      initialState: loaded(),
    );
    await pumpDetail(tester, todo: _dns);

    expect(find.text("Withdrawn by Sesori · Replaced"), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
  });

  testWidgets("a To-do no longer in the lists says so instead of offering its actions", (tester) async {
    when(() => cubit.state).thenReturn(loaded(open: const []));
    await pumpDetail(tester, todo: _dns);

    expect(find.byKey(const Key("sesori-todo-gone")), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
    expect(find.byKey(const Key("sesori-todo-refine-dns")), findsNothing);
  });

  testWidgets("while the lists load, a To-do's actions wait and say why", (tester) async {
    when(() => cubit.state).thenReturn(const InboxState.loading());
    await pumpDetail(tester, todo: _dns);

    expect(find.byKey(const Key("sesori-todo-loading")), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")), warnIfMissed: false);
    await tester.pumpAndSettle();
    verifyNever(
      () => cubit.markDone(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );
  });

  testWidgets("when the lists fail to load, a To-do's actions wait and it offers Retry", (tester) async {
    when(() => cubit.state).thenReturn(const InboxState.loadFailed());
    when(() => cubit.refresh()).thenAnswer((_) async {});
    await pumpDetail(tester, todo: _dns);

    expect(find.byKey(const Key("sesori-todo-load-failed")), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-loading")), findsNothing);
    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")), warnIfMissed: false);
    await tester.tap(find.byKey(const Key("sesori-todo-retry")));
    await tester.pumpAndSettle();
    verifyNever(
      () => cubit.markDone(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );
    verify(() => cubit.refresh()).called(1);
  });

  testWidgets("a link the app won't open answers the tap", (tester) async {
    when(() => cubit.state)
        .thenReturn(loaded(open: [_dns.copyWith(details: "See [the file](ftp://example.com/hosts).")]));
    final links = <Uri>[];
    await pumpDetail(
      tester,
      todo: _dns,
      openExternalLink: ({required url, required mode}) async {
        links.add(url);
        return true;
      },
    );

    await tester.tap(find.textContaining("the file", findRichText: true));
    await tester.pump();
    expect(find.text("This link can't be opened"), findsOneWidget);
    expect(links, isEmpty);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a link to a file on the bridge's computer in a To-do previews it from the bridge", (tester) async {
    const video = "/Users/me/prototypes/calm.mp4";
    const reference = FileReference(absolutePath: video, line: null);
    when(() => cubit.state).thenReturn(loaded(open: [_dns.copyWith(details: "Watch [calm.mp4]($video).")]));
    when(
      () => cubit.openFileReference(raw: video),
    ).thenAnswer((_) async => const FileReferenceNeedsPreview(reference: reference));
    final previews = _MockFilePreviewRepository();
    when(
      () => previews.load(
        path: video,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => const FilePreviewContentUnavailable(reason: FilePreviewUnavailableReason.tooLarge));
    final previewed = <FileReference>[];
    await pumpDetail(
      tester,
      todo: _dns,
      createFilePreviewCubit: ({required reference}) {
        previewed.add(reference);
        return FilePreviewCubit(
          repository: previews,
          reference: reference,
          computer: const OnlyComputer(bridgeId: "bridge"),
        );
      },
    );

    await tester.tap(find.textContaining("calm.mp4", findRichText: true));
    await tester.pumpAndSettle();

    expect(previewed, [reference]);
    verify(
      () => previews.load(
        path: video,
        computer: any(named: "computer"),
      ),
    ).called(1);
    expect(find.byType(FilePreviewScreen), findsOneWidget);
  });

  testWidgets("an image opened from a To-do can be saved, copied and shared", (tester) async {
    const poster = "/Users/me/prototypes/poster.png";
    when(() => cubit.state).thenReturn(loaded(open: [_dns.copyWith(details: "Check [poster.png]($poster).")]));
    when(() => cubit.openFileReference(raw: poster)).thenAnswer(
      (_) async => const FileReferenceNeedsPreview(reference: FileReference(absolutePath: poster, line: null)),
    );
    final previews = _MockFilePreviewRepository();
    when(
      () => previews.load(
        path: poster,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => FilePreviewImageContent(bytes: onePixelPng, mime: "image/png"));
    final saver = RecordingImageSaver();
    await pumpDetail(
      tester,
      todo: _dns,
      createFilePreviewCubit: ({required reference}) => FilePreviewCubit(
        repository: previews,
        reference: reference,
        computer: const OnlyComputer(bridgeId: "bridge"),
      ),
      imageSaver: saver,
    );

    await tester.tap(find.textContaining("poster.png", findRichText: true));
    await tester.pumpAndSettle();
    expect(find.byTooltip("Copy image"), findsOneWidget);
    expect(find.byTooltip("Share image"), findsOneWidget);
    await tester.tap(find.byTooltip("Save image"));
    await tester.pumpAndSettle();

    expect(saver.saved, [(bytes: onePixelPng, mime: "image/png", filename: "poster.png")]);
  });

  final note = find.byKey(const Key("sesori-todo-note"));

  testWidgets("the detail shows the optional note above its actions, and Done is one tap without one", (
    tester,
  ) async {
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => TodoOutcomeResult.sent);
    await pumpDetail(tester, todo: _dns);
    expect(
      find.text("Add a DNS record: blog CNAME", findRichText: true),
      findsOneWidget,
      reason: "the title's code span renders without its backticks",
    );
    expect(find.text("for SEO"), findsOneWidget);
    expect(find.text("Note (optional)"), findsOneWidget);
    expect(
      find.text("Each button sends your note. Refine sends the To-do back to Sesori to change it."),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pumpAndSettle();
    verify(() => cubit.markDone(todoId: "dns", note: "")).called(1);
    expect(detail, findsNothing);
  });

  testWidgets("Done sends the note and closes once sent", (tester) async {
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => TodoOutcomeResult.sent);
    await pumpDetail(tester, todo: _dns);

    await tester.enterText(note, " Added it at 9 ");
    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pumpAndSettle();
    verify(() => cubit.markDone(todoId: "dns", note: "Added it at 9")).called(1);
    expect(detail, findsNothing);
  });

  testWidgets("the note starts from the unsent one and saves what is typed", (tester) async {
    notes["dns"] = "Added it";
    await pumpDetail(tester, todo: _dns);
    expect(find.text("Added it"), findsOneWidget);
    await tester.enterText(note, "Added it at 9");
    verify(() => cubit.setTodoNote(todoId: "dns", note: "Added it at 9")).called(1);
  });

  testWidgets("the note is spoken, and nothing is sent until its words are in", (tester) async {
    notes["dns"] = "Added it";
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => TodoOutcomeResult.sent);
    await pumpDetail(tester, todo: _dns, spoken: "at nine");
    final gesture = await holdMicrophone(tester: tester, field: note);
    for (final action in ["done", "reject", "refine"]) {
      await tester.tap(find.byKey(Key("sesori-todo-$action-dns")));
      await tester.pump();
      expect(find.text("Finish recording first."), findsOneWidget);
    }
    await gesture.up();
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    expect(find.text("Added it at nine"), findsOneWidget);
    verify(() => cubit.setTodoNote(todoId: "dns", note: "Added it at nine")).called(1);
    verifyNever(
      () => cubit.markDone(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );

    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pumpAndSettle();
    verify(() => cubit.markDone(todoId: "dns", note: "Added it at nine")).called(1);
  });

  testWidgets("closing the To-do while the user speaks offers the words to copy", (tester) async {
    notes["dns"] = "Added it";
    final navigator = await pumpDetail(tester, todo: _dns, spoken: "at nine");
    final gesture = await holdMicrophone(tester: tester, field: note);
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(find.text("Copy text"), findsOneWidget);
    expect(notes["dns"], "Added it");
  });

  for (final isOffline in [false, true]) {
    testWidgets(
      "a To-do that comes back takes nothing said for its last round, ${isOffline ? "saved" : "written out"}",
      (
        tester,
      ) async {
        final states = StreamController<InboxState>();
        addTearDown(states.close);
        whenListen(cubit, states.stream, initialState: loaded());
        final transcript = Completer<String>();
        await pumpDetail(tester, todo: _dns, spoken: "at nine", transcript: transcript.future);
        await (await holdMicrophone(tester: tester, field: note)).up();
        await tester.pump();
        for (final state in [
          loaded(
            open: const [],
            settled: [_dns.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Done", settledAt: 5))],
          ),
          loaded(open: [_dns.copyWith(updatedAt: 9)]),
        ]) {
          states.add(state);
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
        }
        expect(note, findsOneWidget);
        if (isOffline) {
          transcript.completeError(VoiceTranscriptionError.networkError(innerError: null));
        } else {
          transcript.complete("at nine");
        }
        await tester.pumpAndSettle();
        expect(notes["dns"], isNull);
        expect(find.descendant(of: note, matching: find.text("Recording saved")), findsNothing);
        expect(find.text(isOffline ? "Retry" : "Copy text"), findsOneWidget);
      },
    );
  }

  testWidgets("words for a To-do closed elsewhere meanwhile are offered to copy", (tester) async {
    final states = StreamController<InboxState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: loaded());
    await pumpDetail(tester, todo: _dns, spoken: "at nine");
    final gesture = await holdMicrophone(tester: tester, field: note);
    states.add(
      loaded(
        open: const [],
        settled: [_dns.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Fixed it", settledAt: 5))],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text("This is already closed. What you said wasn't added."), findsOneWidget);
    await tester.tap(find.text("Copy text"));
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("Reject sends the note and closes once sent", (tester) async {
    when(
      () => cubit.reject(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => TodoOutcomeResult.sent);
    await pumpDetail(tester, todo: _dns);

    await tester.enterText(note, " No access ");
    await tester.tap(find.byKey(const Key("sesori-todo-reject-dns")));
    await tester.pumpAndSettle();
    verify(() => cubit.reject(todoId: "dns", note: "No access")).called(1);
    expect(detail, findsNothing);
  });

  testWidgets("a note over 4,000 characters is pointed out instead of sent", (tester) async {
    when(
      () => cubit.markDone(
        todoId: "dns",
        note: any(named: "note"),
      ),
    ).thenAnswer((_) async => TodoOutcomeResult.failed);
    await pumpDetail(tester, todo: _dns);

    await tester.enterText(note, " ${"a" * 4001} ");
    for (final action in ["done", "reject", "refine"]) {
      await tester.tap(find.byKey(Key("sesori-todo-$action-dns")));
      await tester.pumpAndSettle();
    }
    expect(find.text("Keep it to 4,000 characters or fewer."), findsOneWidget);
    verifyNever(
      () => cubit.markDone(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );
    verifyNever(
      () => cubit.reject(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );
    verifyNever(
      () => cubit.refine(
        todoId: any(named: "todoId"),
        note: any(named: "note"),
      ),
    );

    await tester.enterText(note, " ${"a" * 4000} ");
    await tester.tap(find.byKey(const Key("sesori-todo-done-dns")));
    await tester.pumpAndSettle();
    verify(() => cubit.markDone(todoId: "dns", note: "a" * 4000)).called(1);
  });

  testWidgets("a Reject on a To-do Sesori already closed keeps it open on how it closed, and says so", (
    tester,
  ) async {
    final states = StreamController<InboxState>();
    addTearDown(states.close);
    when(() => cubit.reject(todoId: "dns", note: "")).thenAnswer((_) async {
      states.add(
        loaded(
          open: const [],
          settled: [_dns.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Fixed it", settledAt: 5))],
        ),
      );
      return TodoOutcomeResult.alreadySettled;
    });
    whenListen(cubit, states.stream, initialState: loaded());
    await pumpDetail(tester, todo: _dns);

    await tester.tap(find.byKey(const Key("sesori-todo-reject-dns")));
    await tester.pump();
    await tester.pump();
    expect(find.text("This To-do is already closed."), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    expect(detail, findsOneWidget);
    expect(find.text("Withdrawn by Sesori · Fixed it"), findsOneWidget);
    expect(note, findsNothing);
  });

  testWidgets("Refine keeps the To-do open, clears the note once sent, and keeps it when the send fails", (
    tester,
  ) async {
    final states = StreamController<InboxState>();
    addTearDown(states.close);
    when(() => cubit.refine(todoId: "dns", note: "Which one?")).thenAnswer((_) async {
      states.add(loaded().copyWith(todoOutcomes: const {"dns": InboxSend.failed(choice: TodoOutcomeKind.refine)}));
      return TodoRefineResult.failed;
    });
    when(() => cubit.refine(todoId: "dns", note: "Which zone?")).thenAnswer((_) async {
      notes.remove("dns");
      states.add(loaded());
      return TodoRefineResult.sent;
    });
    whenListen(cubit, states.stream, initialState: loaded());
    await pumpDetail(tester, todo: _dns);

    await tester.enterText(note, "Which one?");
    await tester.tap(find.byKey(const Key("sesori-todo-refine-dns")));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    expect(find.text("Which one?"), findsOneWidget, reason: "the note stays to retry");

    await tester.enterText(note, "Which zone?");
    await tester.tap(find.byKey(const Key("sesori-todo-refine-dns")));
    await tester.pumpAndSettle();
    expect(detail, findsOneWidget, reason: "the To-do stays open while Sesori refines it");
    expect(find.text("Which zone?"), findsNothing, reason: "the sent note clears");
  });

  testWidgets("the open note follows the unsent one: a refresh leaves it, and a new round starts empty", (
    tester,
  ) async {
    final states = StreamController<InboxState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: loaded());
    await pumpDetail(tester, todo: _dns);
    verify(() => cubit.dropClosedTodoNote(todoId: "dns")).called(1);
    await tester.enterText(note, "Added it");
    states.add(loaded(open: [_dns.copyWith(updatedAt: 7)]));
    await tester.pumpAndSettle();
    expect(find.text("Added it"), findsOneWidget);

    // Done on another device, then given back by Sesori.
    when(() => cubit.dropClosedTodoNote(todoId: "dns")).thenAnswer((_) => notes.remove("dns"));
    states.add(
      loaded(
        open: const [],
        settled: [_dns.copyWith(state: const SesoriInboxTodoState.done(note: null, settledAt: 8))],
      ),
    );
    await tester.pumpAndSettle();
    expect(note, findsNothing);
    states.add(loaded(open: [_dns.copyWith(updatedAt: 9)]));
    await tester.pumpAndSettle();
    expect(note, findsOneWidget);
    expect(find.text("Added it"), findsNothing);
  });

  testWidgets("Refine with no note is allowed, and a To-do sent back without one says so", (tester) async {
    when(() => cubit.refine(todoId: "dns", note: "")).thenAnswer((_) async => TodoRefineResult.sent);
    await pumpDetail(tester, todo: _dns);
    await tester.tap(find.byKey(const Key("sesori-todo-refine-dns")));
    await tester.pumpAndSettle();
    verify(() => cubit.refine(todoId: "dns", note: "")).called(1);

    when(() => cubit.state).thenReturn(
      loaded(
        open: [_dns.copyWith(question: const SesoriInboxTodoQuestion.asked(question: "", askedAt: 2))],
      ),
    );
    await pumpDetail(tester, todo: _dns);
    expect(find.text("You asked Sesori to refine this"), findsOneWidget);
    expect(find.text("Refining"), findsOneWidget);
  });

  testWidgets("Refine on a To-do that closed meanwhile says why", (tester) async {
    when(() => cubit.refine(todoId: "dns", note: "Which zone?")).thenAnswer((_) async => TodoRefineResult.settled);
    await pumpDetail(tester, todo: _dns);

    await tester.enterText(note, "Which zone?");
    await tester.tap(find.byKey(const Key("sesori-todo-refine-dns")));
    await tester.pump();
    await tester.pump();
    expect(find.text("This To-do is already closed."), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a rejected To-do shows its note, or just that it was rejected", (tester) async {
    for (final (note, shown) in [("No access", "Rejected · No access"), ("", "Rejected")]) {
      final rejected = _dns.copyWith(state: SesoriInboxTodoState.cantDo(note: note, settledAt: 5));
      when(() => cubit.state).thenReturn(loaded(open: const [], settled: [rejected]));
      await pumpDetail(tester, todo: rejected);
      expect(find.text(shown), findsOneWidget);
    }
  });

  test("a card's To-do opens when the lists hold it, says it is gone when loaded without it, else shows the list", () {
    final opened = <String>[];
    void open({required InboxState inbox, required String todoId}) => openInboxTodo(
      inbox: inbox,
      todoId: todoId,
      openTodo: ({required todo}) => opened.add(todo.id),
      showInbox: () => opened.add("list"),
      showClosedTodos: () => opened.add("closed"),
      showGone: () => opened.add("gone"),
    );

    open(inbox: loaded(), todoId: "dns");
    open(inbox: loaded(), todoId: "missing");
    // Older closed To-dos still to load may hold it: Closed unfolds with Show older.
    open(
      inbox: loaded(olderTodos: const InboxOlder.available(cursor: "c")),
      todoId: "missing",
    );
    // Lists not loaded yet cannot say the To-do is gone: the list shows its spinner or Retry.
    open(inbox: const InboxState.loading(), todoId: "dns");
    open(inbox: const InboxState.loadFailed(), todoId: "dns");
    expect(opened, ["dns", "gone", "closed", "list", "list"]);
  });

  test("an answers card's one To-do opens, a gone one says so, and several show the Inbox", () {
    final opened = <String>[];
    void open({required InboxState inbox, required List<String> todoIds}) {
      when(() => cubit.state).thenReturn(inbox);
      openSettledInboxTodos(
        inbox: cubit,
        todoIds: todoIds,
        openTodo: ({required todo}) => opened.add(todo.id),
        showClosedTodos: () => opened.add("closed"),
        showGone: () => opened.add("gone"),
      );
    }

    open(inbox: loaded(), todoIds: ["dns"]);
    open(inbox: loaded(), todoIds: ["missing"]);
    // A settled card's To-do is closed: lists not loaded yet show Closed with its spinner or Retry.
    open(inbox: const InboxState.loading(), todoIds: ["dns"]);
    open(inbox: loaded(), todoIds: ["dns", "missing"]);
    expect(opened, ["dns", "gone", "closed", "closed"]);
  });

  group("With Sesori", () {
    const all = {...InboxSettledSection.values};
    final sentPage = _logo.copyWith(handedOverAt: 5);
    final sentTodo = _dns.copyWith(
      state: const SesoriInboxTodoState.done(note: "Zone moved", settledAt: 6),
      handedOverAt: 6,
    );
    final heading = find.byKey(const Key("sesori-settled-heading-withSesori"));
    final sentRow = find.byKey(const Key("sesori-with-sesori-dns"));
    final closedRow = find.byKey(const Key("sesori-todo-dns"));

    Widget list({List<String>? opened}) => SesoriInboxView(
      onOpenPage: ({required page}) => opened?.add(page.page.id),
      onOpenTodo: ({required todo}) => opened?.add(todo.id),
      showsHeading: false,
    );

    testWidgets("lists pages and To-dos between the waiting and the closed ones, and each opens", (tester) async {
      final opened = <String>[];
      final other = _dns.copyWith(id: "other", title: "Other");
      final closed = _dns.copyWith(
        id: "closed",
        state: const SesoriInboxTodoState.done(note: "Paid by card", settledAt: 1),
        result: "Checked: the **office** has it\n\nMore",
      );
      when(() => cubit.state).thenReturn(
        loaded(
          open: [other],
          settled: [sentTodo, closed],
          answered: [sentPage],
          handedOverPages: [sentPage],
          handedOverTodos: [sentTodo],
          expanded: all,
        ),
      );
      await pump(tester, child: list(opened: opened));

      expect(find.text("With Sesori · 2"), findsOneWidget);
      expect(find.text("Closed · 1"), findsOneWidget);
      expect(find.textContaining("Answered · "), findsNothing, reason: "its one page is with Sesori");
      final rows = [
        find.byKey(const Key("sesori-todo-other")),
        heading,
        sentRow,
        find.byKey(const Key("sesori-with-sesori-logo")),
        find.byKey(const Key("sesori-todo-closed")),
      ];
      final tops = [for (final row in rows) tester.getTopLeft(row).dy];
      expect(tops, [...tops]..sort());
      expect(find.descendant(of: sentRow, matching: find.text("Zone moved")), findsOneWidget);
      expect(find.text("Sesori is working on it"), findsOneWidget, reason: "the page left no note");
      expect(find.text("Checked: the office has it"), findsOneWidget);
      expect(find.text("Paid by card"), findsNothing);

      await tester.tap(sentRow);
      await tester.tap(find.byKey(const Key("sesori-with-sesori-logo")));
      expect(opened, ["dns", "logo"]);
    });

    testWidgets("a page sent back shows as refining with the message, or as part answered", (tester) async {
      final refined = _refund.copyWith(handedOverAt: 5, refineNote: "Add the date");
      final part = _compare.copyWith(
        handedOverAt: 5,
        sentParts: [
          SesoriInboxSentPart(
            question: _compare.page.sections.first.questions.first,
            answer: const PageAnswer(
              questionId: "which",
              value: PageTextAnswer(text: "The first"),
              note: null,
            ),
          ),
        ],
      );
      final closed = _logo.copyWith(
        page: PendingPage(
          id: "closed",
          sessionId: "orchestrator",
          displaySessionId: null,
          title: "Closed",
          intro: null,
          sections: _logo.page.sections,
        ),
      );
      when(() => cubit.state).thenReturn(
        loaded(
          open: const [],
          answered: [sentPage, closed],
          handedOverPages: [refined, part, sentPage],
          expanded: all,
        ).copyWith(settledPageCount: 2),
      );
      await pump(tester, child: list());

      expect(find.text("With Sesori · 3"), findsOneWidget);
      // Only a page the user ended leaves the settled count.
      expect(find.text("Answered · 1"), findsOneWidget);
      Finder inRow(String id, String text) =>
          find.descendant(of: find.byKey(Key("sesori-with-sesori-$id")), matching: find.text(text));
      expect(inRow("refund", "Refining"), findsOneWidget);
      expect(inRow("refund", "Add the date"), findsOneWidget);
      expect(inRow("compare", "Part answered"), findsOneWidget);
      expect(inRow("compare", "Sesori is working on it"), findsOneWidget);
    });

    testWidgets("folds behind its count, and is absent with nothing in it", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: const [], settled: [sentTodo], handedOverTodos: [sentTodo]));
      await pump(tester, child: list());
      expect(heading, findsOneWidget);
      expect(sentRow, findsNothing);
      await tester.tap(find.descendant(of: heading, matching: find.text("Show")));
      verify(() => cubit.setExpanded(section: InboxSettledSection.withSesori, expanded: true)).called(1);

      when(() => cubit.state).thenReturn(loaded(expanded: all));
      await pump(tester, child: list());
      await tester.pumpWidget(const SizedBox());
      await pump(tester, child: list());
      expect(heading, findsNothing);
    });

    testWidgets("an item moving from waiting to With Sesori to Closed never jumps", (tester) async {
      final done = sentTodo.copyWith(handedOverAt: null, result: "Checked");
      final last = _dns.copyWith(id: "last", state: const SesoriInboxTodoState.done(note: null, settledAt: 1));
      final states = [
        loaded(settled: [last], expanded: all),
        loaded(open: const [], settled: [sentTodo, last], handedOverTodos: [sentTodo], expanded: all),
        loaded(open: const [], settled: [done, last], expanded: all),
      ];
      final emitted = StreamController<InboxState>();
      addTearDown(emitted.close);
      whenListen(cubit, emitted.stream, initialState: states.first);
      await pump(tester, child: list());

      final below = find.byKey(const Key("sesori-todo-last"));
      for (final (state, row) in [(states[1], sentRow), (states[2], closedRow)]) {
        var top = tester.getTopLeft(below).dy;
        emitted.add(state);
        await tester.pump();
        await tester.pump();
        expect(row, findsOneWidget);
        expect(tester.getTopLeft(below).dy, closeTo(top, 1), reason: "nothing below it has moved yet");
        var moved = false;
        while (tester.binding.hasScheduledFrame) {
          await tester.pump(const Duration(milliseconds: 16));
          final next = tester.getTopLeft(below).dy;
          expect((next - top).abs(), lessThan(24), reason: "every frame moves it a little");
          moved |= next != top;
          top = next;
        }
        expect(moved, isTrue);
      }
    });

    testWidgets("an open To-do says it is with Sesori, then grows what Sesori did in place", (tester) async {
      final done = sentTodo.copyWith(handedOverAt: null, result: "Checked the zone");
      final emitted = StreamController<InboxState>();
      addTearDown(emitted.close);
      whenListen(
        cubit,
        emitted.stream,
        initialState: loaded(open: const [], settled: [sentTodo], handedOverTodos: [sentTodo]),
      );
      await pumpDetail(tester, todo: sentTodo);
      expect(find.text("With Sesori · Done · Zone moved"), findsOneWidget);
      expect(find.byKey(const Key("sesori-todo-note")), findsNothing);
      expect(find.text("What Sesori did"), findsNothing);
      final before = tester.getSize(detail).height;

      emitted.add(loaded(open: const [], settled: [done]));
      await tester.pump();
      await tester.pump();
      expect(find.text("Done · Zone moved"), findsOneWidget);
      expect(tester.getSize(detail).height, closeTo(before, 1));
      await tester.pump(const Duration(milliseconds: 100));
      final halfway = tester.getSize(detail).height;
      await tester.pumpAndSettle();
      expect(halfway, inExclusiveRange(before, tester.getSize(detail).height));
      expect(find.text("What Sesori did"), findsOneWidget);
      expect(find.textContaining("Checked the zone", findRichText: true), findsOneWidget);
    });

    testWidgets("a To-do sent back to refine is read-only with Sesori, and says once what Sesori did", (tester) async {
      final refined = _dns.copyWith(
        question: const SesoriInboxTodoQuestion.asked(question: "Split it", askedAt: 4),
        handedOverAt: 4,
      );
      final closed = _dns.copyWith(id: "closed", state: const SesoriInboxTodoState.done(note: null, settledAt: 1));
      when(() => cubit.state).thenReturn(
        loaded(open: const [], settled: [closed], handedOverTodos: [refined], expanded: all),
      );
      await pump(tester, child: list());
      expect(find.text("With Sesori · 1"), findsOneWidget);
      expect(find.text("Closed · 1"), findsOneWidget);
      expect(find.descendant(of: sentRow, matching: find.text("Sesori is working on it")), findsOneWidget);

      final emitted = StreamController<InboxState>();
      addTearDown(emitted.close);
      whenListen(
        cubit,
        emitted.stream,
        initialState: loaded(open: const [], handedOverTodos: [refined]),
      );
      await tester.pumpWidget(const SizedBox());
      await pumpDetail(tester, todo: refined);
      expect(find.text("With Sesori · Refining"), findsOneWidget);
      expect(find.byKey(const Key("sesori-todo-note")), findsNothing);

      final done = refined.copyWith(
        state: const SesoriInboxTodoState.withdrawn(reason: "Did it myself", settledAt: 9),
        handedOverAt: null,
        result: "Did it myself",
      );
      emitted.add(loaded(open: const [], settled: [done]));
      await tester.pumpAndSettle();
      expect(find.textContaining("Did it myself", findRichText: true), findsOneWidget);
    });

    testWidgets("an open To-do fades from With Sesori to its outcome", (tester) async {
      final emitted = StreamController<InboxState>();
      addTearDown(emitted.close);
      whenListen(
        cubit,
        emitted.stream,
        initialState: loaded(open: const [], settled: [sentTodo], handedOverTodos: [sentTodo]),
      );
      await pumpDetail(tester, todo: sentTodo);

      emitted.add(loaded(open: const [], settled: [sentTodo.copyWith(handedOverAt: null)]));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text("With Sesori · Done · Zone moved"), findsOneWidget);
      expect(find.text("Done · Zone moved"), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text("With Sesori · Done · Zone moved"), findsNothing);
      expect(find.text("Done · Zone moved"), findsOneWidget);
    });

    test("the chat's cards open what is with Sesori, and several unfold its list", () {
      when(() => cubit.state).thenReturn(
        loaded(open: const [], handedOverPages: [sentPage], handedOverTodos: [sentTodo]),
      );
      final opened = <String>[];
      void openPages(List<String> pageIds) => openAnsweredInboxPages(
        inbox: cubit,
        pageIds: pageIds,
        openPage: ({required page}) => opened.add(page.page.id),
        showInbox: () => opened.add("list"),
      );

      openPages(["logo"]);
      verifyNever(
        () => cubit.setExpanded(
          section: InboxSettledSection.withSesori,
          expanded: any(named: "expanded"),
        ),
      );
      openPages(["logo", "gone"]);
      openSettledInboxTodos(
        inbox: cubit,
        todoIds: ["dns", "gone"],
        openTodo: ({required todo}) => opened.add(todo.id),
        showClosedTodos: () => opened.add("closed"),
        showGone: () => opened.add("gone"),
      );
      expect(opened, ["logo", "list", "closed"]);
      verify(() => cubit.setExpanded(section: InboxSettledSection.withSesori, expanded: true)).called(2);
    });
  });

  group("approvals", () {
    testWidgets("pin on top of the Inbox with their command, folder and inline answers", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: const [_dns, _approval]));
      when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.alwaysAllow),
      ).thenAnswer((_) async => TodoOutcomeResult.sent);
      final opened = <String>[];
      await pump(
        tester,
        child: SesoriInboxView(
          onOpenPage: ({required page}) {},
          onOpenTodo: ({required todo}) => opened.add(todo.id),
          showsHeading: false,
        ),
      );

      expect(find.text("Waiting for your approval"), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key("sesori-approval-run"))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key("sesori-todo-dns"))).dy),
      );
      expect(find.text("Builder · Release notes"), findsOneWidget);
      // The command keeps its whitespace; the home folder reads as ~.
      expect(find.text("sentry-cli  releases list"), findsOneWidget);
      expect(find.text("in ~/code/app"), findsOneWidget);

      await tester.tap(find.byKey(const Key("sesori-approval-always-allow-run")));
      await tester.pump();
      verify(() => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.alwaysAllow)).called(1);
      expect(find.text("Always allow this secret"), findsOneWidget);
      expect(opened, isEmpty);

      await tester.tap(find.text("Run a command with Sentry auth token"));
      expect(opened, ["run"]);
    });

    testWidgets("a failed answer says so under the actions", (tester) async {
      when(() => cubit.state).thenReturn(
        loaded(
          open: const [_approval],
        ).copyWith(todoOutcomes: {"run": const InboxSendFailed(choice: TodoOutcomeKind.approve)}),
      );
      await pump(
        tester,
        child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
      );
      expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    });

    testWidgets("a sending answer spins and holds the others", (tester) async {
      when(() => cubit.state).thenReturn(
        loaded(open: const [_approval])
            .copyWith(todoOutcomes: {"run": const InboxSending(choice: TodoOutcomeKind.approve)}),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<InboxCubit>.value(
              value: cubit,
              child: SesoriInboxView(
                onOpenPage: ({required page}) {},
                onOpenTodo: ({required todo}) {},
                showsHeading: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.widget<PregoButtonsSolid>(find.byKey(const Key("sesori-approval-deny-run"))).onPressed, isNull);
      expect(tester.widget<PregoButtonsSolid>(find.byKey(const Key("sesori-approval-approve-run"))).isLoading, isTrue);
    });

    testWidgets("an approval this app does not know can't be answered", (tester) async {
      final unknown = _approval.copyWith(kind: const SesoriInboxApproval.unknown());
      when(() => cubit.state).thenReturn(loaded(open: [unknown]));
      await pump(
        tester,
        child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
      );
      expect(find.text("Update the Sesori app to answer this."), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-approve-run")), findsNothing);
    });

    testWidgets("in full it says what runs and closes once answered", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: const [_approval]));
      when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny),
      ).thenAnswer((_) async => TodoOutcomeResult.sent);
      await pumpDetail(tester, todo: _approval);

      expect(find.text("Sentry auth token · Key · Deleted after a day"), findsOneWidget);
      expect(find.text("~/code/app"), findsOneWidget);
      expect(
        find.text(
          "It runs once. Always allow lets later runs with this secret go ahead without asking, "
          "until you stop it in Settings › Secrets.",
        ),
        findsOneWidget,
      );
      expect(find.text("Always allow"), findsOneWidget);

      await tester.tap(find.byKey(const Key("sesori-approval-deny-run")));
      await tester.pumpAndSettle();
      expect(detail, findsNothing);
      expect(home, findsOneWidget);
    });

    testWidgets("a reply token command is approved or denied, with no Always allow", (tester) async {
      final token = _approval.copyWith(
        title: "Use a new reply token command",
        kind: const SesoriInboxApproval.replyTokenCommand(
          command: "~/bin/mint-token.sh --owner {owner}",
          sessionId: "session-1",
          sessionTitle: "Release notes",
        ),
      );
      when(() => cubit.state).thenReturn(loaded(open: [token]));
      when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.approve),
      ).thenAnswer((_) async => TodoOutcomeResult.sent);
      await pump(
        tester,
        child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
      );

      expect(find.text("Builder · Release notes"), findsOneWidget);
      expect(find.text("~/bin/mint-token.sh --owner {owner}"), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-always-allow-run")), findsNothing);
      await tester.tap(find.byKey(const Key("sesori-approval-approve-run")));
      await tester.pump();
      verify(() => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.approve)).called(1);

      await pumpDetail(tester, todo: token);
      expect(find.text("Posting PR replies with the token's account"), findsOneWidget);
      expect(
        find.text(
          "Runs on your computer as you, outside the agent's own permission checks. "
          "The token it prints is used for the reply and never shown in the chat.",
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key("sesori-approval-deny-run")), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-always-allow-run")), findsNothing);
    });

    testWidgets("a secret save shows its command, folder and secret, with no Always allow", (tester) async {
      final save = _approval.copyWith(
        title: "Save a command's output as the secret “Prod token”",
        kind: const SesoriInboxApproval.secretSave(
          command: "sops -d --extract '[\"TOKEN\"]' env/prod.env",
          folder: "/Users/ada/work/app",
          secretTitle: "Prod token",
          retention: PageSecretRetention.persistent,
          sessionId: "session-1",
          sessionTitle: "Deploys",
        ),
      );
      when(() => cubit.state).thenReturn(loaded(open: [save]));
      when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny),
      ).thenAnswer((_) async => TodoOutcomeResult.sent);
      await pump(
        tester,
        child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
      );

      expect(find.text("Save a command's output as the secret “Prod token”"), findsOneWidget);
      expect(find.text("sops -d --extract '[\"TOKEN\"]' env/prod.env"), findsOneWidget);
      expect(find.text("in ~/work/app"), findsOneWidget);
      expect(find.text("Builder · Deploys"), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-always-allow-run")), findsNothing);
      await tester.tap(find.byKey(const Key("sesori-approval-deny-run")));
      await tester.pump();
      verify(() => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny)).called(1);

      await pumpDetail(tester, todo: save);
      expect(find.text("Prod token · Key · Kept until you remove it"), findsOneWidget);
      expect(
        find.text(
          "Runs once on your computer as you, outside the agent's own permission checks. What it prints is saved as "
          "this secret; the agent gets only the secret's id, title and length, never its value.",
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key("sesori-approval-approve-run")), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-always-allow-run")), findsNothing);
    });

    testWidgets("an approval answered elsewhere says so and shows how it ended", (tester) async {
      final states = StreamController<InboxState>();
      addTearDown(states.close);
      when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.approve),
      ).thenAnswer((_) async {
        states.add(
          loaded(
            open: const [],
            settled: [_approval.copyWith(state: const SesoriInboxTodoState.cantDo(note: "", settledAt: 5))],
          ),
        );
        return TodoOutcomeResult.alreadySettled;
      });
      whenListen(cubit, states.stream, initialState: loaded(open: const [_approval]));
      await pumpDetail(tester, todo: _approval);

      await tester.tap(find.byKey(const Key("sesori-approval-approve-run")));
      await tester.pump();
      await tester.pump();
      expect(find.text("This approval is already answered."), findsOneWidget);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
      expect(find.text("Denied"), findsOneWidget);
    });
  });
}

/// A point just inside [box]'s left or right edge, at its vertical centre.
Offset _nearEdge(Rect box, {required String edge}) =>
    edge == "left" ? box.centerLeft + const Offset(4, 0) : box.centerRight - const Offset(4, 0);

/// How wide a hovered button's interaction layer draws: Android's ink well,
/// or the hover overlay a pointer platform paints under the label.
double _interactionLayerWidth(WidgetTester tester, {required Finder button}) {
  final ink = find.descendant(of: button, matching: find.byType(InkWell));
  final overlay = find.descendant(
    of: find.descendant(of: button, matching: find.byType(Positioned)),
    matching: find.byType(DecoratedBox),
  );
  return tester.getSize(ink.evaluate().isNotEmpty ? ink : overlay).width;
}
