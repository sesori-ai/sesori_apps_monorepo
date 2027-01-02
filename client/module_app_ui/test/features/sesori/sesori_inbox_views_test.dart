import "dart:async";
import "dart:io";

import "package:bloc_test/bloc_test.dart";
import "package:clock/clock.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/file_preview/file_preview_screen.dart";
import "package:sesori_app_ui/src/widgets/choice_row.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/components/menus/more_below_fade.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/computer_platform_fixture.dart";
import "../../support/image_actions_fixture.dart";
import "../../support/voice_input_fixture.dart";

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit {
  @override
  VoiceSurface todoVoiceSurface({required String todoId}) =>
      VoiceSurface(item: todoId, take: ({required field, required words}) => false, round: () => null);
}

class _MockProfileService() extends Mock implements SesoriProfileService;

class _MockInboxRepository() extends Mock implements InboxRepository;

class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

class _MockNoteDrafts() extends Mock implements TodoNoteDraftRepository;

class _MockNotificationCanceller() extends Mock implements NotificationCanceller;

class _MockPageDrafts() extends Mock implements PageDraftRepository;

/// The real Inbox, which shows what [spy] says, and keeps notes and sends there.
class _InboxCubit({
  required final InboxCubit spy,
  required super.profileService,
  required super.inboxRepository,
  required super.connectionService,
}) extends InboxCubit {
  this
    : super(
        productAnalyticsService: _MockProductAnalyticsService(),
        noteDrafts: _MockNoteDrafts(),
        pageDrafts: _MockPageDrafts(),
        fileReferenceOpener: MockFileReferenceOpenService(),
        failureReporter: MockFailureReporter(),
        notificationCanceller: _MockNotificationCanceller(),
      ) {
    emit(spy.state);
    spy.stream.listen(emit);
  }

  static _InboxCubit of({required InboxCubit spy}) {
    final profiles = _MockProfileService();
    final repository = _MockInboxRepository();
    final connection = MockConnectionService();
    when(() => profiles.computer).thenAnswer((_) => BehaviorSubject());
    when(() => repository.countChanges).thenAnswer((_) => const Stream.empty());
    when(() => connection.status).thenAnswer((_) => BehaviorSubject.seeded(const ConnectionStatus.disconnected()));
    return _InboxCubit(
      spy: spy,
      profileService: profiles,
      inboxRepository: repository,
      connectionService: connection,
    );
  }

  @override
  String? todoNote({required String todoId}) => spy.todoNote(todoId: todoId);

  @override
  void setTodoNote({required String todoId, required String note}) => spy.setTodoNote(todoId: todoId, note: note);

  @override
  void dropClosedTodoNote({required String todoId}) => spy.dropClosedTodoNote(todoId: todoId);

  @override
  Future<void> markTodoRead({required String todoId}) => spy.markTodoRead(todoId: todoId);

  @override
  Future<TodoOutcomeResult> markDone({required String todoId, required String note}) =>
      spy.markDone(todoId: todoId, note: note);
}

class _MockMcpSignInCubit() extends MockCubit<McpSignInState> implements McpSignInCubit;

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _MockLargeFileLoadService() extends Mock implements LargeFileLoadService;

class _MockVideoStreamService() extends Mock implements VideoStreamService;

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
  returnedAt: null,
  notificationId: null,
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
  returnedAt: null,
  notificationId: null,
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
    reason: null,
    timeOffer: null,
  ),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
);

const _draft = SesoriInboxIssueReport(
  excerpt: "Error: fixture",
  versions: IssueReportVersions(bridgeVersion: "2.0.1", harness: "claude", harnessVersion: null, os: "macOS"),
);

Future<bool> _noLinks({required Uri url, required UrlLaunchMode mode}) async => true;
FilePreviewCubit _noPreview({required FileReference reference, required OnlyComputer computer}) =>
    throw UnimplementedError();
McpSignInCubit _noMcp({required McpInventoryRequest inventory, required String serverKey}) =>
    throw UnimplementedError();
McpServerSetupCubit _noSetup({required OnlyComputer computer, required String todoId}) => throw UnimplementedError();
void _noSender({required SesoriInboxAgentTag? agent}) {}

Future<void> _noIssueReport({required BuildContext context, required IssueReportFromAgent origin}) async {}

/// Grows small text most and leaves large sizes alone, as Android does at
/// 200 %.
class const _UnevenTextScaler() extends TextScaler {
  @override
  double scale(double fontSize) => fontSize >= 100 ? fontSize : fontSize * (2 - fontSize / 100);

  @override
  double get textScaleFactor => 2;
}

void main() {
  test("an item opened from its notification says why it no longer waits", () {
    final loc = lookupAppLocalizations(const Locale("en"));
    String? noteOn({required InboxOpenItem item}) => inboxItemLookupNote(
      lookup: InboxItemFound(item: item),
      loc: loc,
    );
    InboxOpenPage page({required SesoriInboxPageState state}) => InboxOpenPage(page: _refund.copyWith(state: state));
    const done = SesoriInboxTodoState.done(note: null, settledAt: 1);

    expect(noteOn(item: InboxOpenPage(page: _refund)), isNull);
    expect(noteOn(item: InboxOpenPage(page: _logo)), "This page is already answered.");
    for (final state in const [
      SesoriInboxPageState.rejected(note: null, settledAt: 1),
      SesoriInboxPageState.withdrawn(reason: "", settledAt: 1),
    ]) {
      expect(noteOn(item: page(state: state)), "This page is already closed.");
    }
    expect(
      noteOn(item: InboxOpenPage(page: _logo.copyWith(handedOverAt: 1))),
      "Sesori is already working on this.",
    );
    expect(noteOn(item: const InboxOpenTodo(todo: _dns)), isNull);
    expect(
      noteOn(
        item: InboxOpenTodo(todo: _dns.copyWith(state: done)),
      ),
      "This To-do is already closed.",
    );
    expect(
      noteOn(
        item: InboxOpenTodo(todo: _approval.copyWith(state: done)),
      ),
      "This approval is already answered.",
    );
  });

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
          body: MultiBlocProvider(
            providers: [
              BlocProvider<InboxCubit>.value(value: cubit),
              computerRunning(platform: BridgePlatform.macos),
            ],
            child: child,
          ),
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
    McpServerSetupCubitFactory createMcpServerSetupCubit = _noSetup,
    IssueReportEditorOpener openIssueReportEditor = _noIssueReport,
    PageFilePreviewCubitFactory createFilePreviewCubit = _noPreview,
    SesoriSenderOpener openSender = _noSender,
    ImageSaver? imageSaver,
    String? spoken,
    Future<String>? transcript,
    BridgePlatform platform = BridgePlatform.macos,
  }) async {
    final inbox = spoken == null ? cubit : _InboxCubit.of(spy: cubit);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => imageActionsScope(
          saver: imageSaver ?? RecordingImageSaver(),
          child: MultiBlocProvider(
            providers: [
              BlocProvider<InboxCubit>.value(value: inbox),
              computerRunning(platform: platform),
            ],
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
    final detail = SesoriTodoDetail(
      todo: todo,
      openExternalLink: openExternalLink,
      createFilePreviewCubit: createFilePreviewCubit,
      knownClosed: knownClosed,
      createMcpSignInCubit: createMcpSignInCubit,
      createMcpServerSetupCubit: createMcpServerSetupCubit,
      openIssueReportEditor: openIssueReportEditor,
      openSender: openSender,
    );
    state.push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SesoriTodoDetail.scrollsItself(todo: todo) ? detail : SingleChildScrollView(child: detail),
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
    InboxFilter filter = InboxFilter.open,
  }) => InboxLoaded(
    olderPages: const InboxOlder.none(),
    olderTodos: olderTodos,
    filter: filter,
    itemFilter: InboxItemFilter.none,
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

  setUpAll(() {
    registerFallbackValue(InboxFilter.open);
    registerFallbackValue(InboxItemFilter.none);
  });

  setUp(() {
    cubit = _MockInboxCubit();
    when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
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
        olderPages: const InboxOlder.none(),
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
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
    expect(find.text("Open 3"), findsOneWidget);
    expect(find.text("from Billing"), findsNWidgets(2));
    expect(find.text("2 questions"), findsOneWidget);
    expect(find.text("approve"), findsOneWidget, reason: "the one question's title, which says more than the page's");
    expect(find.text("for SEO"), findsOneWidget);
    expect(
      find.descendant(of: find.byType(PregoAnimatedSliverList), matching: find.byType(PregoButtonsSolid)),
      findsNothing,
      reason: "pages answer only once opened",
    );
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
    expect(find.byKey(const Key("sesori-question-logo")), findsNothing, reason: "it is under Done");
    expect(openedPages, ["refund"]);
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
      expect(find.text("Snooze".toUpperCase()), findsOneWidget);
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
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<InboxCubit>.value(value: cubit),
                  computerRunning(platform: BridgePlatform.macos),
                ],
                child: view,
              ),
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

    testWidgets("a snoozed item is counted and listed under Snoozed only, and says when it comes back", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: [read, snoozed], tracksRead: true));
      await pump(tester, child: view);
      expect(find.text("Open 1"), findsOneWidget);
      expect(find.text("Snoozed 1"), findsOneWidget);
      expect(find.text("Snoozed one"), findsNothing);

      when(() => cubit.state).thenReturn(
        loaded(open: [read, snoozed], tracksRead: true, filter: InboxFilter.snoozed),
      );
      await tester.pumpWidget(const SizedBox());
      await pump(tester, child: view);
      final row = find.byKey(const Key("sesori-todo-later"));
      expect(find.descendant(of: row, matching: find.text("Snoozed one")), findsOneWidget);
      expect(find.descendant(of: row, matching: find.textContaining("Back tomorrow")), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text("High")), findsOneWidget);
      expect(find.byKey(const Key("sesori-inbox-time-later")), findsNothing, reason: "its tag says the time");
      expect(find.byKey(const Key("sesori-priority-bar-later")), findsNothing);
      expect(find.byKey(const Key("prego-grouped-row-icon-dot")), findsNothing, reason: "a snoozed item is not unread");
      expect(find.byKey(const Key("sesori-todo-read")), findsNothing);
    });
  });

  group("filters", () {
    Widget view({bool showsHeading = true}) => SesoriInboxView(
      onOpenPage: ({required page}) {},
      onOpenTodo: ({required todo}) {},
      showsHeading: showsHeading,
    );
    final done = [
      for (var i = 0; i < 30; i++)
        _dns.copyWith(
          id: "done-$i",
          title: "Done $i",
          state: SesoriInboxTodoState.done(note: null, settledAt: 100 - i),
        ),
    ];

    testWidgets("each has its count but Done, and a tap chooses it", (tester) async {
      await pump(tester, child: view());

      for (final label in ["Open 3", "With Sesori 0", "Snoozed 0", "Done"]) {
        expect(find.text(label), findsOneWidget);
      }
      final open = find.byKey(const Key("sesori-inbox-filter-open"));
      expect(tester.getSemantics(open), isSemantics(isSelected: true, isButton: true, label: "Open 3"));
      expect(tester.getSize(open).height, greaterThanOrEqualTo(44));
      await tester.tap(find.byKey(const Key("sesori-inbox-filter-done")));
      verify(() => cubit.showFilter(filter: InboxFilter.done)).called(1);
    });

    testWidgets("each says when it has nothing", (tester) async {
      for (final (filter, text) in [
        (InboxFilter.open, "Nothing waits for you."),
        (InboxFilter.withSesori, "Nothing is with Sesori."),
        (InboxFilter.snoozed, "Nothing is snoozed."),
        (InboxFilter.done, "Nothing is done yet."),
      ]) {
        when(() => cubit.state).thenReturn(loaded(open: const [], filter: filter));
        await tester.pumpWidget(const SizedBox());
        await pump(tester, child: view());
        expect(find.text(text), findsOneWidget);
      }
    });

    testWidgets("another one fades in from its top, at once with reduced motion", (tester) async {
      for (final reduced in [false, true]) {
        tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
          disableAnimations: reduced,
        );
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        final emitted = StreamController<InboxState>();
        addTearDown(emitted.close);
        whenListen(
          cubit,
          emitted.stream,
          initialState: loaded(settled: done, filter: InboxFilter.done),
        );
        await tester.pumpWidget(const SizedBox());
        await pump(tester, child: view());
        final list = find.byWidgetPredicate((widget) => widget is Scrollable && widget.axis == Axis.vertical);
        await tester.drag(list, const Offset(0, -900));
        await tester.pumpAndSettle();
        expect(find.text("Inbox"), findsNothing, reason: "the heading scrolled away");

        emitted.add(loaded(settled: done));
        await tester.pump();
        await tester.pump();
        expect(find.text("Inbox"), findsOneWidget);
        double opacity() => tester.widget<SliverOpacity>(find.byType(SliverOpacity)).opacity;
        expect(opacity(), reduced ? 1 : lessThan(0.5));
        await tester.pumpAndSettle();
        expect(opacity(), 1);
        expect(find.byKey(const Key("sesori-todo-dns")), findsOneWidget);
      }
    });

    testWidgets("they scroll sideways at 320 wide with large text, and nothing overflows", (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, child: view());

      final last = find.byKey(const Key("sesori-inbox-filter-done"));
      expect(tester.getTopLeft(last).dx, greaterThan(320));
      await tester.ensureVisible(last);
      await tester.pumpAndSettle();
      await tester.tap(last);
      verify(() => cubit.showFilter(filter: InboxFilter.done)).called(1);
    });

    testWidgets("Done loads more only as its end scrolls near", (tester) async {
      when(() => cubit.showOlder(list: InboxDoneList.todos)).thenAnswer((_) async {});
      when(() => cubit.state).thenReturn(
        loaded(
          settled: done,
          olderTodos: const InboxOlder.available(cursor: "older"),
          filter: InboxFilter.done,
        ),
      );
      await pump(tester, child: view());
      verifyNever(() => cubit.showOlder(list: InboxDoneList.todos));

      final list = find.byWidgetPredicate((widget) => widget is Scrollable && widget.axis == Axis.vertical);
      await tester.drag(list, const Offset(0, -10000));
      await tester.pump();
      await tester.pump();
      verify(() => cubit.showOlder(list: InboxDoneList.todos)).called(1);
      expect(find.byKey(const Key("sesori-older-loading")), findsOneWidget);
    });

    testWidgets("Done's end tries again only on a tap after a failure, and goes once all is loaded", (tester) async {
      when(() => cubit.showOlder(list: InboxDoneList.pages)).thenAnswer((_) async {});
      final failed = loaded(answered: [_logo], filter: InboxFilter.done).copyWith(
        olderPages: const InboxOlder.failed(cursor: "older"),
      );
      final emitted = StreamController<InboxState>();
      addTearDown(emitted.close);
      whenListen(cubit, emitted.stream, initialState: failed);
      await pump(tester, child: view());

      verifyNever(() => cubit.showOlder(list: InboxDoneList.pages));
      await tester.tap(find.text("Couldn't load older ones. Try again"));
      verify(() => cubit.showOlder(list: InboxDoneList.pages)).called(1);

      emitted.add(failed.copyWith(olderPages: const InboxOlder.none()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("sesori-older-retry")), findsNothing);
      expect(find.byKey(const Key("sesori-question-logo")), findsOneWidget);
    });

    testWidgets("Done mixes questions, To-dos and approvals by when they ended, each with its own icon", (
      tester,
    ) async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
      final approved = _approval.copyWith(state: SesoriInboxTodoState.done(note: null, settledAt: today));
      final page = _page(
        id: "page",
        questions: const [],
        state: SesoriInboxPageState.rejected(note: "Not now", settledAt: today - 1000),
      );
      final todo = _dns.copyWith(
        state: SesoriInboxTodoState.done(note: "Paid", settledAt: today - 2000),
      );
      when(() => cubit.state).thenReturn(
        loaded(open: const [], answered: [page], settled: [approved, todo], filter: InboxFilter.done),
      );
      await pump(tester, child: view());

      final rows = [
        (find.byKey(const Key("sesori-todo-run")), TablerRegular.shield_check, "Approved"),
        (find.byKey(const Key("sesori-question-page")), TablerRegular.help, "Rejected"),
        (find.byKey(const Key("sesori-todo-dns")), TablerRegular.checklist, "Done"),
      ];
      for (final (row, icon, tag) in rows) {
        expect(find.descendant(of: row, matching: find.byIcon(icon)), findsOneWidget);
        expect(find.descendant(of: row, matching: find.text(tag)), findsOneWidget);
      }
      final tops = [for (final (row, _, _) in rows) tester.getTopLeft(row).dy];
      expect(tops, [...tops]..sort());
      expect(find.text("12:00\u202fAM"), findsOneWidget, reason: "the time it ended, today");
      expect(find.text("Not now"), findsOneWidget);
      expect(find.text("High"), findsNothing, reason: "a priority says nothing once it is done");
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

  group("a row that turns read", () {
    // The app's own font, whose bold is wider than its regular.
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in ["Regular", "Bold"]) {
        final file = File("../module_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf");
        font.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
      }
      await font.load();
    });

    final light = PregoDesignSystem.light.colors;
    final row = find.byKey(const Key("sesori-todo-turning"));
    final item = _dns.copyWith(
      id: "turning",
      title: "Call baker",
      summary: "Six cakes",
      priority: SesoriInboxPriority.urgent,
    );
    final next = _dns.copyWith(id: "next", title: "Next one", createdAt: 0, readAt: 5);

    TextStyle? styleOf(WidgetTester tester, {required String text}) =>
        tester.widget<Text>(find.descendant(of: row, matching: find.text(text))).style;
    Color? fillOf(WidgetTester tester, {required Finder box}) => switch (tester.widget<DecoratedBox>(box).decoration) {
      BoxDecoration(:final color) => color,
      _ => null,
    };

    /// Shows [unread] over another row, and returns what makes it read.
    Future<VoidCallback> pumpUnread(WidgetTester tester, {required SesoriInboxTodo unread}) async {
      final states = StreamController<InboxState>();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: loaded(open: [unread, next], tracksRead: true));
      await pump(
        tester,
        child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
      );
      return () => states.add(
        loaded(open: [unread.copyWith(readAt: 50, lastReadAt: 50), next], tracksRead: true),
      );
    }

    testWidgets("fades from bold and full strength to regular and grey, its priority toned down", (tester) async {
      final turnRead = await pumpUnread(tester, unread: item);
      final time = find.byKey(const Key("sesori-inbox-time-turning"));
      final bar = find.byKey(const Key("sesori-priority-bar-turning"));
      final urgent = find.ancestor(of: find.text("Urgent"), matching: find.byType(DecoratedBox)).first;
      for (final text in ["Call baker", "Six cakes"]) {
        expect(styleOf(tester, text: text)?.fontWeight, FontWeight.w700, reason: text);
        expect(styleOf(tester, text: text)?.color, light.textPrimary, reason: text);
      }
      expect(tester.widget<Text>(time).style?.color, light.textSecondary);
      expect(styleOf(tester, text: "for SEO")?.color, light.textSecondary);
      expect(fillOf(tester, box: bar)?.a, 1);
      expect(fillOf(tester, box: urgent)?.a, 1);
      expect(find.bySemanticsLabel(RegExp("Call baker, unread")), findsOneWidget);

      turnRead();
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(styleOf(tester, text: "Call baker")?.color, isNot(anyOf(light.textPrimary, light.textSecondary)));

      await tester.pumpAndSettle();
      for (final text in ["Call baker", "Six cakes"]) {
        expect(styleOf(tester, text: text)?.fontWeight, FontWeight.w400, reason: text);
        expect(styleOf(tester, text: text)?.color, light.textSecondary, reason: text);
      }
      expect(tester.widget<Text>(time).style?.color, light.textTertiary);
      expect(styleOf(tester, text: "for SEO")?.color, light.textTertiary);
      expect(fillOf(tester, box: bar)?.a, closeTo(0.4, 0.01));
      expect(fillOf(tester, box: urgent)?.a, 0);
      expect(find.bySemanticsLabel(RegExp("unread")), findsNothing);
      expect(find.bySemanticsLabel(RegExp("Call baker")), findsOneWidget);
    });

    for (final (showsHeading, barStart) in [(true, PregoSpacing.xs), (false, 0.0)]) {
      testWidgets("loses its lighter background, from edge to edge, heading: $showsHeading", (tester) async {
        final states = StreamController<InboxState>();
        addTearDown(states.close);
        whenListen(cubit, states.stream, initialState: loaded(open: [item, next], tracksRead: true));
        await pump(
          tester,
          child: SesoriInboxView(
            onOpenPage: ({required page}) {},
            onOpenTodo: ({required todo}) {},
            showsHeading: showsHeading,
          ),
        );
        final background = find.ancestor(of: row, matching: find.byType(Material)).first;
        expect(tester.widget<Material>(background).color, light.bgSurface2);
        final list = tester.getRect(find.byType(SesoriInboxView));
        expect(
          (tester.getRect(background).left, tester.getRect(background).right),
          (list.left, list.right),
        );
        expect(tester.getRect(find.byKey(const Key("sesori-priority-bar-turning"))).left, list.left + barStart);

        states.add(loaded(open: [item.copyWith(readAt: 50, lastReadAt: 50), next], tracksRead: true));
        await tester.pumpAndSettle();
        expect(tester.widget<Material>(background).color?.a, 0);
      });
    }

    testWidgets("switches at once with reduced motion", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final turnRead = await pumpUnread(tester, unread: item);
      turnRead();
      await tester.pump();
      await tester.pump();
      expect(styleOf(tester, text: "Call baker")?.color, light.textSecondary);
      expect(styleOf(tester, text: "Call baker")?.fontWeight, FontWeight.w400);
    });

    for (final scale in [1.0, 1.3, 3.12]) {
      for (final (name, unread) in [
        ("new", item),
        ("updated", item.copyWith(lastReadAt: 2, updatedAt: 3)),
        (
          "updated, with no other tag",
          item.copyWith(
            lastReadAt: 2,
            updatedAt: 3,
            priority: SesoriInboxPriority.normal,
            forAgent: null,
          ),
        ),
        ("back from a snooze", item.copyWith(lastReadAt: 2, returnedAt: 3)),
      ]) {
        testWidgets("keeps its height and place at text size $scale: $name", (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.physicalSize = const Size(390, 2400);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          // From short to cut off; at the largest size one fits a line in regular but not in bold.
          for (var length = 8; length < 40; length++) {
            final turnRead = await pumpUnread(tester, unread: unread.copyWith(title: "Pay ${"i" * length}"));
            final before = tester.getRect(row);
            final nextBefore = tester.getRect(find.byKey(const Key("sesori-todo-next")));
            turnRead();
            await tester.pumpAndSettle();
            expect(tester.getRect(row), before, reason: "$length letters");
            expect(tester.getRect(find.byKey(const Key("sesori-todo-next"))), nextBefore, reason: "$length letters");
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
          }
          expect(find.bySemanticsLabel(RegExp("Updated|Back from snooze")), findsNothing);
        });
      }
    }

    testWidgets("at the largest text size a title takes the lines it needs in regular, bold no more", (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.12;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.physicalSize = const Size(390, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ({double height, bool cut}) title({required String text}) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: find.text(text), matching: find.byType(RichText)),
        );
        return (height: paragraph.size.height, cut: paragraph.didExceedMaxLines);
      }

      final heights = <String, double>{};
      for (final (text, cutInBold, cutInRegular) in [
        ("Pay", false, false),
        ("Pay ${"i" * 19}", true, false),
        ("Pay the florist's invoice before the end of the week", true, true),
      ]) {
        final turnRead = await pumpUnread(tester, unread: item.copyWith(title: text));
        final bold = title(text: text);
        expect(bold.cut, cutInBold, reason: text);
        turnRead();
        await tester.pumpAndSettle();
        expect(title(text: text), (height: bold.height, cut: cutInRegular), reason: text);
        heights[text] = bold.height;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
      final [short, justFits, long] = heights.values.toList();
      expect(justFits, short, reason: "no empty or extra line");
      expect(long, greaterThan(short * 1.5));
    });
  });

  testWidgets("snoozed items have the read look, opened before or not", (tester) async {
    final snoozed = _dns.copyWith(snoozedUntil: DateTime.now().millisecondsSinceEpoch + 3600000);
    when(() => cubit.state).thenReturn(
      loaded(
        open: [
          snoozed.copyWith(title: "Never opened"),
          snoozed.copyWith(id: "opened", title: "Opened", readAt: 5, lastReadAt: 5),
        ],
        tracksRead: true,
        filter: InboxFilter.snoozed,
      ),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );
    for (final title in ["Never opened", "Opened"]) {
      final style = tester.widget<Text>(find.text(title)).style;
      expect((style?.fontWeight, style?.color), (FontWeight.w400, PregoDesignSystem.light.colors.textSecondary));
    }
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

  testWidgets("open items are one list, newest first, with priority only as a tag and a bar", (tester) async {
    SesoriInboxTodo todo({required String id, required SesoriInboxPriority priority, required int createdAt}) =>
        _dns.copyWith(id: id, title: "Title of $id", priority: priority, createdAt: createdAt);
    when(() => cubit.state).thenReturn(
      loaded(
        open: [
          todo(id: "high", priority: SesoriInboxPriority.high, createdAt: 2),
          todo(id: "normal", priority: SesoriInboxPriority.normal, createdAt: 5),
          todo(id: "unknown", priority: SesoriInboxPriority.unknown, createdAt: 3),
          todo(id: "later", priority: SesoriInboxPriority.whenever, createdAt: 4),
        ],
        tracksRead: true,
      ).copyWith(waitingPages: [_refund.copyWith(createdAt: 1)]),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );

    final rows = ["sesori-todo-normal", "sesori-todo-later", "sesori-todo-unknown", "sesori-todo-high"];
    final tops = [
      for (final key in [...rows, "sesori-question-refund"]) tester.getTopLeft(find.byKey(Key(key))).dy,
    ];
    expect(tops, [...tops]..sort(), reason: "newest first");
    Finder tag({required String row, required String label}) =>
        find.descendant(of: find.byKey(Key(row)), matching: find.text(label));
    expect(tag(row: "sesori-question-refund", label: "Urgent"), findsOneWidget);
    expect(tag(row: "sesori-todo-high", label: "High"), findsOneWidget);
    expect(tag(row: "sesori-todo-later", label: "Whenever"), findsOneWidget);
    for (final label in ["Urgent", "High", "Whenever"]) {
      expect(find.text(label), findsOneWidget, reason: "a normal or unknown priority has no tag");
    }
    expect(find.text("Normal"), findsNothing);

    final light = PregoDesignSystem.light.colors;
    Color? bar(String id) =>
        (tester.widget<DecoratedBox>(find.byKey(Key("sesori-priority-bar-$id"))).decoration as BoxDecoration).color;
    expect(bar("refund"), light.pointerWarningFill);
    expect(bar("high"), light.fgBrandPrimary);
    for (final id in ["normal", "unknown", "later"]) {
      expect(find.byKey(Key("sesori-priority-bar-$id")), findsNothing);
    }
  });

  testWidgets("a row back from a snooze is on top, says so and shows when it came back", (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    when(() => cubit.state).thenReturn(
      loaded(
        open: [
          _dns.copyWith(id: "new", createdAt: 5),
          _dns.copyWith(id: "back", createdAt: 1, returnedAt: today),
        ],
      ).copyWith(tracksRead: true),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );

    final back = find.byKey(const Key("sesori-todo-back"));
    final time = find.byKey(const Key("sesori-inbox-time-back"));
    expect(tester.getTopLeft(back).dy, lessThan(tester.getTopLeft(find.byKey(const Key("sesori-todo-new"))).dy));
    expect(find.descendant(of: back, matching: find.text("Back from snooze")), findsOneWidget);
    expect(find.text("Back from snooze"), findsOneWidget);
    expect(tester.widget<Text>(time).data, tester.element(time).formatTimeOfDay(today));
  });

  testWidgets("a row says when its item was filed: the time today, else the date", (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final lastYear = DateTime(now.year - 1, 3, 5, 10);
    when(() => cubit.state).thenReturn(
      loaded(
        open: [
          _dns.copyWith(id: "today", createdAt: today.millisecondsSinceEpoch, updatedAt: now.millisecondsSinceEpoch),
          _dns.copyWith(id: "old", createdAt: lastYear.millisecondsSinceEpoch),
        ],
      ),
    );
    Future<void> show({required TextScaler scaler}) => pump(
      tester,
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: SesoriInboxView(
            onOpenPage: ({required page}) {},
            onOpenTodo: ({required todo}) {},
            showsHeading: false,
          ),
        ),
      ),
    );
    Finder time(String id) => find.byKey(Key("sesori-inbox-time-$id"));

    await show(scaler: TextScaler.noScaling);
    final context = tester.element(time("today"));
    expect(tester.widget<Text>(time("today")).data, context.formatTimeOfDay(today.millisecondsSinceEpoch));
    expect(
      tester.widget<Text>(time("old")).data,
      context.dateFormatFor(skeleton: "yMMMd").format(lastYear),
      reason: "another year is named",
    );
    final title = find.text("Add a DNS record: blog CNAME").first;
    expect(tester.getTopLeft(time("today")).dy, lessThan(tester.getBottomLeft(title).dy));

    await show(scaler: const TextScaler.linear(2));
    expect(
      tester.getTopLeft(time("today")).dy,
      greaterThan(tester.getBottomLeft(title).dy),
      reason: "at large text it leaves the title its room",
    );
    expect(tester.takeException(), isNull);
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
        olderPages: const InboxOlder.none(),
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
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

  testWidgets("settled pages say who closed them and why", (tester) async {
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
        olderPages: const InboxOlder.none(),
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.done,
        itemFilter: InboxItemFilter.none,
        waitingPages: const [],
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

    expect(find.text("Rejected"), findsNWidgets(2));
    expect(find.text("Not now"), findsOneWidget);
    expect(find.text("Withdrawn by Sesori"), findsOneWidget);
    expect(find.text("Answered in chat"), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining(" · Ship it"), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining(" · Ship it"), findsOneWidget, reason: "an answered page's note follows its answers");
  });

  testWidgets("a host whose tab strip names the tab leaves the heading out", (tester) async {
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
    );

    expect(find.text("Inbox"), findsNothing);
    expect(find.text("Open 3"), findsOneWidget);
    expect(find.byKey(const Key("sesori-question-refund")), findsOneWidget);
  });

  testWidgets("To-dos list as compact rows that open the To-do", (tester) async {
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
        olderPages: const InboxOlder.none(),
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
        waitingPages: const [],
        answeredPages: const [],
        openTodos: [_dns, asked, unsummarised],
        settledTodos: const [],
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

    expect(find.text("Open 3"), findsOneWidget);
    expect(find.text("Add a DNS record: blog CNAME"), findsNWidgets(3));
    expect(
      find.text("Open Cloudflare"),
      findsOneWidget,
      reason: "the details' first line stands in for a summary",
    );
    expect(find.text("Turn on billing"), findsOneWidget);
    expect(find.text("Open the registrar for blog CNAME"), findsOneWidget, reason: "as plain text");
    expect(find.text("Open the console"), findsNothing, reason: "the list leaves the details out");
    expect(find.text("Refining"), findsOneWidget);
    expect(find.text("Updated"), findsNothing);
    expect(find.text("for SEO"), findsNWidgets(3));
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing, reason: "the list has no actions");

    await tester.tap(find.byKey(const Key("sesori-todo-asked")));
    expect(opened, ["asked"]);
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

  testWidgets("a To-do changed without a reply says so, whole at the largest text", (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3.12;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final changed = _dns.copyWith(
      question: const SesoriInboxTodoQuestion.answered(
        question: "Which zone?",
        askedAt: 2,
        reply: null,
        answeredAt: 3,
      ),
      updatedAt: 3,
    );
    when(() => cubit.state).thenReturn(loaded(open: [changed]));
    await pumpDetail(tester, todo: changed);

    final line = find.text("This To-do was updated.");
    expect(tester.renderObject<RenderParagraph>(line).didExceedMaxLines, isFalse);
    expect(tester.getRect(line).left, greaterThanOrEqualTo(0));
    expect(tester.getRect(line).right, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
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
        olderPages: const InboxOlder.none(),
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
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
        olderPages: const InboxOlder.none(),
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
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
        olderPages: const InboxOlder.none(),
        olderTodos: const InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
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
      expect(origin.bridgeId, "bridge-a");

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

  testWidgets("a bug report waits in the list by date with its chip, and Open counts it", (tester) async {
    final report = _dns.copyWith(id: "bug", title: "Script duties can't use a secret", kind: _draft, createdAt: 2);
    when(() => cubit.state).thenReturn(
      loaded(
        open: [
          _dns.copyWith(id: "older", createdAt: 1),
          report,
          _dns.copyWith(id: "newer", createdAt: 3),
        ],
      ),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.text("Open 3"), findsOneWidget);
    expect(find.byKey(const Key("sesori-issue-report-tag")), findsOneWidget);
    expect(find.text("Filed by SEO"), findsOneWidget);
    final row = find.byKey(const Key("sesori-todo-bug"));
    expect(find.descendant(of: row, matching: find.text("High")), findsNothing);
    expect(find.byKey(const Key("sesori-priority-bar-bug")), findsNothing);
    double top(String id) => tester.getTopLeft(find.byKey(Key("sesori-todo-$id"))).dy;
    expect(top("newer"), lessThan(top("bug")));
    expect(top("bug"), lessThan(top("older")));
  });

  testWidgets("a snoozed bug report keeps its chip and filer", (tester) async {
    final report = _dns.copyWith(
      kind: _draft,
      snoozedUntil: DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch,
      returnedAt: null,
      notificationId: null,
    );
    when(() => cubit.state).thenReturn(
      loaded(open: [report], filter: InboxFilter.snoozed),
    );
    await pump(
      tester,
      child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: true),
    );

    expect(find.byKey(const Key("sesori-todo-dns")), findsOneWidget);
    expect(find.byKey(const Key("sesori-issue-report-tag")), findsOneWidget);
    expect(find.text("Filed by SEO"), findsOneWidget);
    expect(find.text("Open 0"), findsOneWidget);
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
    when(() => cubit.state).thenReturn(loaded(open: const [], settled: [sent, kept], filter: InboxFilter.done));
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

  testWidgets("a link in an open To-do is for the computer that last listed it", (tester) async {
    const video = "/Users/me/prototypes/calm.mp4";
    final todo = _dns.copyWith(details: "Watch [calm.mp4]($video).");
    final states = StreamController<InboxState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: loaded(open: [todo]));
    final asked = <Object?>[];
    when(
      () => cubit.openFileReference(
        raw: video,
        computer: any(named: "computer"),
      ),
    ).thenAnswer((invocation) async {
      asked.add(invocation.namedArguments[#computer]);
      return const FileReferenceOpenedLocally();
    });
    await pumpDetail(tester, todo: todo);

    // Another computer's lists do not hold it; the same one under a new id does.
    when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-b"));
    for (final open in [
      <SesoriInboxTodo>[],
      [todo],
    ]) {
      states.add(loaded(open: open));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining("calm.mp4", findRichText: true));
      await tester.pumpAndSettle();
    }

    expect(asked, const [OnlyComputer(bridgeId: "bridge-a"), OnlyComputer(bridgeId: "bridge-b")]);
  });

  testWidgets("a link to a file on the bridge's computer in a To-do previews it from the bridge", (tester) async {
    const video = "/Users/me/prototypes/calm.mp4";
    const reference = FileReference(absolutePath: video, line: null);
    when(() => cubit.state).thenReturn(loaded(open: [_dns.copyWith(details: "Watch [calm.mp4]($video).")]));
    when(
      () => cubit.openFileReference(
        raw: video,
        computer: const OnlyComputer(bridgeId: "bridge-a"),
      ),
    ).thenAnswer(
      (_) async => const FileReferenceNeedsPreview(
        computer: OnlyComputer(bridgeId: "bridge-a"),
        reference: reference,
      ),
    );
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
      createFilePreviewCubit: ({required reference, required computer}) {
        previewed.add(reference);
        return FilePreviewCubit(
          repository: previews,
          largeFiles: _MockLargeFileLoadService(),
          videos: _MockVideoStreamService(),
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
    when(
      () => cubit.openFileReference(
        raw: poster,
        computer: const OnlyComputer(bridgeId: "bridge-a"),
      ),
    ).thenAnswer(
      (_) async => const FileReferenceNeedsPreview(
        computer: OnlyComputer(bridgeId: "bridge-a"),
        reference: FileReference(absolutePath: poster, line: null),
      ),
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
      createFilePreviewCubit: ({required reference, required computer}) => FilePreviewCubit(
        repository: previews,
        largeFiles: _MockLargeFileLoadService(),
        videos: _MockVideoStreamService(),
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

  // A session can end with the next frame, which closes the To-do.
  testWidgets("each letter of the note is kept as it is typed, not at the next frame", (tester) async {
    await pumpDetail(tester, todo: _dns);
    await tester.showKeyboard(note);

    tester.testTextInput.updateEditingValue(const TextEditingValue(text: "Added i"));
    await tester.idle();

    verify(() => cubit.setTodoNote(todoId: "dns", note: "Added i")).called(1);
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

  group("after the user left the To-do,", () {
    late StreamController<InboxState> states;
    late Completer<String> transcript;

    Future<NavigatorState> leaveWhileSpeaking(WidgetTester tester) async {
      states = StreamController<InboxState>();
      addTearDown(states.close);
      transcript = Completer<String>();
      whenListen(cubit, states.stream, initialState: loaded());
      notes["dns"] = "Added it";
      final navigator = await pumpDetail(tester, todo: _dns, spoken: "at nine", transcript: transcript.future);
      final gesture = await holdMicrophone(tester: tester, field: note);
      navigator.pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pump();
      expect(detail, findsNothing);
      return navigator;
    }

    testWidgets("words go into its unsent note while it is open", (tester) async {
      await leaveWhileSpeaking(tester);
      transcript.complete("at nine");
      await tester.pumpAndSettle();
      expect(notes["dns"], "Added it at nine");
      expect(find.text("Copy text"), findsNothing);
    });

    testWidgets("words are offered to copy when it closed, also when it came back", (tester) async {
      await leaveWhileSpeaking(tester);
      states
        ..add(
          loaded(
            open: const [],
            settled: [_dns.copyWith(state: const SesoriInboxTodoState.withdrawn(reason: "Done", settledAt: 5))],
          ),
        )
        ..add(loaded(open: [_dns.copyWith(updatedAt: 9)]));
      await tester.pump();
      transcript.complete("at nine");
      await tester.pumpAndSettle();
      expect(notes["dns"], "Added it");
      expect(find.text("Copy text"), findsOneWidget);
      expect(find.text("This To-do has changed. What you said wasn't added."), findsOneWidget);
    });

    Future<void> openAgain(WidgetTester tester, {required NavigatorState navigator}) async {
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(
            body: SingleChildScrollView(
              child: SesoriTodoDetail(
                todo: _dns,
                openExternalLink: _noLinks,
                createFilePreviewCubit: _noPreview,
                knownClosed: false,
                createMcpSignInCubit: _noMcp,
                createMcpServerSetupCubit: _noSetup,
                openIssueReportEditor: _noIssueReport,
                openSender: _noSender,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets("words go into its note when it is open again", (tester) async {
      final navigator = await leaveWhileSpeaking(tester);
      await openAgain(tester, navigator: navigator);
      expect(find.descendant(of: note, matching: find.text("Transcribing...")), findsOneWidget);
      transcript.complete("at nine");
      await tester.pumpAndSettle();
      expect(notes["dns"], "Added it at nine");
      expect(find.text("Copy text"), findsNothing);
    });

    testWidgets("words are offered to copy when it is open again and Sesori changed it in place", (tester) async {
      final navigator = await leaveWhileSpeaking(tester);
      states.add(loaded(open: [_dns.copyWith(details: "Add it at another host.", updatedAt: 9)]));
      await tester.pump();
      await openAgain(tester, navigator: navigator);
      transcript.complete("at nine");
      await tester.pumpAndSettle();
      expect(notes["dns"], "Added it");
      expect(find.text("Copy text"), findsOneWidget);
      expect(find.text("This To-do has changed. What you said wasn't added."), findsOneWidget);
    });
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
    void open({required InboxState inbox, required String todoId}) {
      when(() => cubit.state).thenReturn(inbox);
      openInboxTodo(
        inbox: cubit,
        todoId: todoId,
        openTodo: ({required todo}) => opened.add(todo.id),
        showInbox: () => opened.add("list"),
        showGone: () => opened.add("gone"),
      );
    }

    open(inbox: loaded(), todoId: "dns");
    open(inbox: loaded(), todoId: "missing");
    // Lists not loaded yet cannot say the To-do is gone: the list shows its spinner or Retry.
    open(inbox: const InboxState.loading(), todoId: "dns");
    open(inbox: const InboxState.loadFailed(), todoId: "dns");
    verifyNever(() => cubit.showFilter(filter: any(named: "filter")));
    // Older closed To-dos still to load may hold it: Done reaches it.
    open(
      inbox: loaded(olderTodos: const InboxOlder.available(cursor: "c")),
      todoId: "missing",
    );
    verify(() => cubit.showFilter(filter: InboxFilter.done)).called(1);
    expect(opened, ["dns", "gone", "list", "list", "list"]);
  });

  test("an answers card's one To-do opens, a gone one says so, and several show Done", () {
    final opened = <String>[];
    void open({required InboxState inbox, required List<String> todoIds}) {
      when(() => cubit.state).thenReturn(inbox);
      openSettledInboxTodos(
        inbox: cubit,
        todoIds: todoIds,
        openTodo: ({required todo}) => opened.add(todo.id),
        showInbox: () => opened.add("list"),
        showGone: () => opened.add("gone"),
      );
    }

    open(inbox: loaded(), todoIds: ["dns"]);
    open(inbox: loaded(), todoIds: ["missing"]);
    verifyNever(() => cubit.showFilter(filter: any(named: "filter")));
    // A settled card's To-do is closed: lists not loaded yet show Done with its spinner or Retry.
    open(inbox: const InboxState.loading(), todoIds: ["dns"]);
    open(inbox: loaded(), todoIds: ["dns", "missing"]);
    verify(() => cubit.showFilter(filter: InboxFilter.done)).called(2);
    // Narrowed lists could hide what the card names.
    verify(() => cubit.filterItems(itemFilter: InboxItemFilter.none)).called(2);
    expect(opened, ["dns", "gone", "list", "list"]);
  });

  group("the item filter", () {
    // The test font is wider than the app's, which the buttons' widths are for.
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in ["Regular", "Medium", "Bold"]) {
        font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
      }
      await font.load();
    });

    const todos = InboxItemFilter(type: InboxItemType.todo, agent: InboxAgentFilter.everyone(), priority: null);
    const gone = InboxAgentFilter.agent(
      agent: SesoriInboxAgentTag(id: "gone", name: "Gone"),
    );
    final report = _dns.copyWith(id: "report", title: "Sideways photos", kind: _draft);
    final button = find.byKey(const Key("sesori-inbox-item-filter"));
    final show = find.byKey(const Key("sesori-inbox-item-filter-show"));
    final clear = find.byKey(const Key("sesori-inbox-item-filter-clear"));

    /// Shows [initial] in a list whose choices take effect.
    Future<void> pumpList(
      WidgetTester tester, {
      required InboxLoaded initial,
      required bool compact,
      TextScaler textScaler = TextScaler.noScaling,
    }) async {
      final states = StreamController<InboxState>.broadcast();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: initial);
      when(() => cubit.filterItems(itemFilter: any(named: "itemFilter"))).thenAnswer((invocation) {
        states.add(initial.copyWith(itemFilter: invocation.namedArguments[#itemFilter] as InboxItemFilter));
      });
      // The sheet closes through the app's router.
      final router = GoRouter(
        routes: [
          GoRoute(
            path: "/",
            builder: (_, _) => Scaffold(
              body: BlocProvider<InboxCubit>.value(
                value: cubit,
                child: SesoriInboxView(
                  onOpenPage: ({required page}) {},
                  onOpenTodo: ({required todo}) {},
                  showsHeading: !compact,
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: child ?? const SizedBox(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final compact in [false, true]) {
      testWidgets("is chosen in a ${compact ? "popover" : "sheet"}, and its choices show and go one by one", (
        tester,
      ) async {
        final initial = loaded(open: [_dns, report]);
        await pumpList(tester, initial: initial, compact: compact);
        expect(clear, findsNothing);

        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text("Show 2 items"), findsOneWidget);
        await tester.tap(find.widgetWithText(PregoFilterChip, "To-dos"));
        await tester.tap(find.widgetWithText(PregoFilterChip, "High"));
        await tester.pumpAndSettle();
        expect(find.text("Show 1 item"), findsOneWidget);
        verifyNever(() => cubit.filterItems(itemFilter: any(named: "itemFilter")));
        await tester.tap(show);
        await tester.pumpAndSettle();

        expect(show, findsNothing, reason: "it closed");
        verify(() => cubit.filterItems(itemFilter: todos.copyWith(priority: SesoriInboxPriority.high))).called(1);
        expect(find.text("Open 1"), findsOneWidget);
        expect(find.byKey(const Key("sesori-todo-report")), findsNothing);
        expect(find.descendant(of: find.byType(MergeSemantics), matching: find.text("2")), findsOneWidget);

        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: Offset.zero);
        for (final control in [find.bySemanticsLabel("Remove filter: High"), clear]) {
          await mouse.moveTo(tester.getCenter(control));
          await tester.pump();
          expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);
        }
        await mouse.removePointer();

        await tester.tap(find.bySemanticsLabel("Remove filter: High"));
        await tester.pumpAndSettle();
        verify(() => cubit.filterItems(itemFilter: todos)).called(1);
        expect(find.bySemanticsLabel("Remove filter: High"), findsNothing);

        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(clear, findsNothing);
        expect(find.byKey(const Key("sesori-todo-report")), findsOneWidget);
      });
    }

    testWidgets("stays as it was when its choices close without their button", (tester) async {
      for (final (compact, close) in [
        (false, () => tester.tapAt(const Offset(10, 10))),
        (true, () => tester.tapAt(const Offset(10, 10))),
        (true, () => tester.sendKeyEvent(LogicalKeyboardKey.escape)),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await pumpList(tester, initial: loaded(), compact: compact);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text("Questions"));
        await close();
        await tester.pumpAndSettle();
        expect(show, findsNothing);
      }
      verifyNever(() => cubit.filterItems(itemFilter: any(named: "itemFilter")));
    });

    testWidgets("says why nothing shows, and Clear filter brings everything back", (tester) async {
      await pumpList(
        tester,
        initial: loaded(open: [_dns, report]).copyWith(
          itemFilter: const InboxItemFilter(type: InboxItemType.bugReport, agent: gone, priority: null),
        ),
        compact: false,
      );
      expect(find.text("No bug reports from Gone"), findsOneWidget);
      expect(find.text("Your filter hides 2 open items."), findsOneWidget);
      expect(find.bySemanticsLabel("Remove filter: Gone"), findsOneWidget, reason: "an agent that is gone");

      await tester.tap(find.text("Clear filter"));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("sesori-todo-dns")), findsOneWidget);
    });

    testWidgets("a list that is empty without it says only that", (tester) async {
      await pumpList(
        tester,
        initial: loaded(filter: InboxFilter.snoozed).copyWith(itemFilter: todos),
        compact: false,
      );
      expect(find.text("Nothing is snoozed."), findsOneWidget);
      expect(find.text("Clear filter"), findsNothing);
    });

    testWidgets("Done loads on until a match shows or it ends", (tester) async {
      var state =
          loaded(
            filter: InboxFilter.done,
            settled: [_dns.copyWith(id: "done-0", state: const SesoriInboxTodoState.done(note: null, settledAt: 100))],
            olderTodos: const InboxOlder.available(cursor: "0"),
          ).copyWith(
            itemFilter: const InboxItemFilter(type: InboxItemType.bugReport, agent: gone, priority: null),
          );
      final states = StreamController<InboxState>.broadcast();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: state);
      var loads = 0;
      when(() => cubit.showOlder(list: InboxDoneList.todos)).thenAnswer((_) async {
        // As the cubit: one slice at a time.
        if (state.olderTodos is! InboxOlderAvailable) return;
        loads++;
        states.add(state = state.copyWith(olderTodos: InboxOlder.loading(cursor: "$loads")));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        states.add(
          state = state.copyWith(
            settledTodos: [
              ...state.settledTodos,
              _dns.copyWith(
                id: "done-$loads",
                state: SesoriInboxTodoState.done(note: null, settledAt: 100 - loads),
              ),
            ],
            olderTodos: loads == 3 ? const InboxOlder.none() : InboxOlder.available(cursor: "$loads"),
          ),
        );
      });
      await pump(
        tester,
        child: SesoriInboxView(
          onOpenPage: ({required page}) {},
          onOpenTodo: ({required todo}) {},
          showsHeading: true,
        ),
      );

      expect(loads, 3);
      expect(find.text("Your filter hides 4 done items."), findsOneWidget);
    });

    for (final compact in [false, true]) {
      testWidgets("Clear in the ${compact ? "popover" : "sheet"} is off until something is chosen, and keeps it open", (
        tester,
      ) async {
        await pumpList(
          tester,
          initial: loaded(open: [_dns, report]),
          compact: compact,
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        final reset = find.descendant(
          of: find.byKey(const Key("sesori-inbox-item-filter-reset")),
          matching: find.byType(PregoButtonsSolid),
        );
        void expectClear({required bool on}) {
          expect(
            tester.getSemantics(find.descendant(of: reset, matching: find.text("Clear"))),
            isSemantics(label: "Clear", isButton: true, hasEnabledState: true, isEnabled: on, hasTapAction: on),
          );
          final label = tester.widget<Text>(find.descendant(of: reset, matching: find.text("Clear")));
          final colors = PregoDesignSystem.light.colors;
          expect(label.style?.color, on ? colors.textPrimary : colors.fgDisabled);
        }

        expectClear(on: false);
        for (final choice in ["To-dos", "Sesori", "High"]) {
          await tester.tap(find.widgetWithText(PregoFilterChip, choice));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(reset, findsNWidgets(2), reason: "one fades into the other");
          await tester.pumpAndSettle();
          expectClear(on: true);

          await tester.tap(reset);
          await tester.pumpAndSettle();
          expectClear(on: false);
          expect(find.text("Show 2 items"), findsOneWidget, reason: "it stays open, without a choice");
        }
        verifyNever(() => cubit.filterItems(itemFilter: any(named: "itemFilter")));
      });
    }

    testWidgets("its choices fit 320 wide with large text, its buttons one below the other", (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final textScaler in const [TextScaler.linear(2), _UnevenTextScaler()]) {
        await tester.pumpWidget(const SizedBox());
        await pumpList(tester, initial: loaded(), compact: false, textScaler: textScaler);
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.ensureVisible(show);
        await tester.pumpAndSettle();
        final reset = find.byKey(const Key("sesori-inbox-item-filter-reset"));
        expect(tester.getTopLeft(reset).dy, greaterThan(tester.getBottomLeft(show).dy), reason: "$textScaler");
        await tester.tap(show);
        await tester.pumpAndSettle();
      }
      verify(() => cubit.filterItems(itemFilter: InboxItemFilter.none)).called(2);
    });

    testWidgets("its button wraps where the largest text leaves no room for one line", (tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpList(
        tester,
        initial: loaded(open: [for (var i = 0; i < 120; i++) _dns.copyWith(id: "$i")]),
        compact: true,
        textScaler: const TextScaler.linear(3.12),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      final label = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.text("Show 120 items"), matching: find.byType(RichText)),
      );
      expect(label.didExceedMaxLines, isFalse);
      expect(label.size.height, greaterThan(label.getMaxIntrinsicHeight(double.infinity)), reason: "two lines");
    });

    testWidgets("its button is never cut, whatever its count and the text size", (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final (width, compact) in [(320.0, false), (390.0, false), (800.0, true)]) {
        tester.view.physicalSize = Size(width, 900);
        for (final count in [4, 75, 120]) {
          for (final textScaler in const [TextScaler.noScaling, TextScaler.linear(1.3), _UnevenTextScaler()]) {
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
            await pumpList(
              tester,
              initial: loaded(open: [for (var i = 0; i < count; i++) _dns.copyWith(id: "$i")]),
              compact: compact,
              textScaler: textScaler,
            );
            await tester.tap(button);
            await tester.pumpAndSettle();
            final label = tester.renderObject<RenderParagraph>(
              find.descendant(of: find.text("Show $count items"), matching: find.byType(RichText)),
            );
            expect(
              label.getMaxIntrinsicWidth(double.infinity),
              lessThanOrEqualTo(label.constraints.maxWidth),
              reason: "$count items, $width wide, $textScaler",
            );
          }
        }
      }
    });
  });

  group("With Sesori", () {
    final sentPage = _logo.copyWith(handedOverAt: 5);
    final sentTodo = _dns.copyWith(
      state: const SesoriInboxTodoState.done(note: "Zone moved", settledAt: 6),
      handedOverAt: 6,
    );
    final sentRow = find.byKey(const Key("sesori-todo-dns"));

    Widget list({List<String>? opened}) => SesoriInboxView(
      onOpenPage: ({required page}) => opened?.add(page.page.id),
      onOpenTodo: ({required todo}) => opened?.add(todo.id),
      showsHeading: false,
    );

    testWidgets("lists pages and To-dos apart from Open and Done, and each opens", (tester) async {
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
          filter: InboxFilter.withSesori,
        ),
      );
      await pump(tester, child: list(opened: opened));

      expect(find.text("With Sesori 2"), findsOneWidget);
      final logoRow = find.byKey(const Key("sesori-question-logo"));
      expect(
        tester.getTopLeft(sentRow).dy,
        lessThan(tester.getTopLeft(logoRow).dy),
        reason: "newest handed over first",
      );
      expect(find.byKey(const Key("sesori-todo-other")), findsNothing);
      expect(find.byKey(const Key("sesori-todo-closed")), findsNothing);
      expect(find.descendant(of: sentRow, matching: find.text("Zone moved")), findsOneWidget);
      expect(find.descendant(of: sentRow, matching: find.text("for SEO")), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key("sesori-inbox-time-dns"))).data,
        contains("1970"),
        reason: "when it went to Sesori",
      );
      expect(find.text("Sesori is working on it"), findsOneWidget, reason: "the page left no note");

      await tester.tap(sentRow);
      await tester.tap(logoRow);
      expect(opened, ["dns", "logo"]);

      when(() => cubit.state).thenReturn(
        loaded(
          settled: [sentTodo, closed],
          answered: [sentPage],
          handedOverPages: [sentPage],
          handedOverTodos: [sentTodo],
          filter: InboxFilter.done,
        ),
      );
      await tester.pumpWidget(const SizedBox());
      await pump(tester, child: list());
      expect(find.byKey(const Key("sesori-todo-closed")), findsOneWidget);
      expect(sentRow, findsNothing);
      expect(logoRow, findsNothing);
      expect(find.text("Checked: the office has it"), findsOneWidget);
      expect(find.text("Paid by card"), findsNothing);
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
      when(() => cubit.state).thenReturn(
        loaded(
          open: const [],
          answered: [sentPage],
          handedOverPages: [refined, part, sentPage],
          filter: InboxFilter.withSesori,
        ),
      );
      await pump(tester, child: list());

      expect(find.text("With Sesori 3"), findsOneWidget);
      Finder inRow(String id, String text) =>
          find.descendant(of: find.byKey(Key("sesori-question-$id")), matching: find.text(text));
      expect(inRow("refund", "Refining"), findsOneWidget);
      expect(inRow("refund", "Add the date"), findsOneWidget);
      expect(inRow("compare", "Part answered"), findsOneWidget);
      expect(inRow("compare", "Sesori is working on it"), findsOneWidget);
    });

    testWidgets("an item closes in Open as it goes to Sesori, and opens in Done once finished, without a jump", (
      tester,
    ) async {
      final done = sentTodo.copyWith(handedOverAt: null, result: "Checked");
      final last = _dns.copyWith(id: "last", state: const SesoriInboxTodoState.done(note: null, settledAt: 1));
      final waiting = _dns.copyWith(id: "waiting", createdAt: 0);
      final emitted = StreamController<InboxState>();
      addTearDown(emitted.close);
      final sent = loaded(open: [waiting], settled: [sentTodo, last], handedOverTodos: [sentTodo]);
      final finished = loaded(open: [waiting], settled: [done, last]);
      whenListen(
        cubit,
        emitted.stream,
        initialState: loaded(open: [_dns, waiting], settled: [last]),
      );
      await pump(tester, child: list());

      for (final (before, state, last) in [
        (null, sent, "waiting"),
        (sent, finished.copyWith(filter: InboxFilter.done), "last"),
      ]) {
        final below = find.byKey(Key("sesori-todo-$last"));
        if (before != null) {
          emitted.add(before.copyWith(filter: InboxFilter.done));
          await tester.pumpAndSettle();
        }
        var top = tester.getTopLeft(below).dy;
        emitted.add(state);
        await tester.pump();
        await tester.pump();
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
        loaded(open: const [], settled: [closed], handedOverTodos: [refined], filter: InboxFilter.withSesori),
      );
      await pump(tester, child: list());
      expect(find.text("With Sesori 1"), findsOneWidget);
      expect(find.text("Refining"), findsOneWidget);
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

    test("the chat's cards open what is with Sesori, and several show With Sesori when it holds them all", () {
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
      verifyNever(() => cubit.showFilter(filter: any(named: "filter")));
      openPages(["logo", "dns"]);
      verify(() => cubit.showFilter(filter: InboxFilter.withSesori)).called(1);
      openPages(["logo", "gone"]);
      openSettledInboxTodos(
        inbox: cubit,
        todoIds: ["dns", "gone"],
        openTodo: ({required todo}) => opened.add(todo.id),
        showInbox: () => opened.add("list"),
        showGone: () => opened.add("gone"),
      );
      verify(() => cubit.showFilter(filter: InboxFilter.done)).called(2);
      expect(opened, ["logo", "list", "list", "list"]);
    });
  });

  group("approvals", () {
    Finder inRow({required String text}) =>
        find.descendant(of: find.byKey(const Key("sesori-todo-run")), matching: find.text(text));

    testWidgets("pin on top of Open as rows that open the request, with no answers of their own", (tester) async {
      final unread = _approval.copyWith(readAt: null);
      // Filed long before the To-do, and still above it.
      final newer = _dns.copyWith(createdAt: DateTime.now().millisecondsSinceEpoch);
      when(() => cubit.state).thenReturn(loaded(open: [newer, unread], tracksRead: true));
      final opened = <String>[];
      await pump(
        tester,
        child: SesoriInboxView(
          onOpenPage: ({required page}) {},
          onOpenTodo: ({required todo}) => opened.add(todo.id),
          showsHeading: false,
        ),
      );

      final row = find.byKey(const Key("sesori-todo-run"));
      expect(find.text("Waiting for your approval"), findsOneWidget);
      expect(find.text("Open 2"), findsOneWidget);
      expect(tester.getTopLeft(row).dy, lessThan(tester.getTopLeft(find.byKey(const Key("sesori-todo-dns"))).dy));
      expect(inRow(text: "sentry-cli  releases list"), findsOneWidget, reason: "the command, as written");
      expect(inRow(text: "Approval"), findsOneWidget);
      expect(inRow(text: "for Builder"), findsOneWidget);
      expect(find.descendant(of: row, matching: find.byIcon(TablerRegular.shield_check)), findsWidgets);
      expect(find.byKey(const Key("sesori-inbox-time-run")), findsOneWidget);
      expect(find.byKey(const Key("sesori-priority-bar-run")), findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.byKey(const Key("prego-grouped-row-icon-dot"))),
        findsOneWidget,
      );
      for (final answer in ["Approve", "Allow once", "Deny", "Always allow"]) {
        expect(find.text(answer), findsNothing);
      }

      await tester.longPress(row);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("sesori-inbox-snooze-tomorrow")), findsNothing, reason: "an approval has no menu");
      opened.clear();
      await tester.tap(find.text("Run a command with Sentry auth token"));
      expect(opened, ["run"]);
    });

    testWidgets("rows and the opened request fit 320 wide with large text, every button in reach", (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const command = "./tools/export-sales --day yesterday --output /Users/ana/Documents/reports/sales-of-the-day.csv";
      const folder = "/Users/ana/Documents/projects/bakery-booking-site";
      const session = "Send the daily sales report to the accountant";
      final run = _approval.copyWith(
        priority: SesoriInboxPriority.urgent,
        forAgent: const SesoriInboxAgentTag(id: "long", name: "Newsletter and customer announcements"),
      );
      for (final (kind, answers) in [
        (
          const SesoriInboxApproval.secretRun(
            command: command,
            folder: folder,
            secretId: "s1",
            secretTitle: "Read-only sales database password",
            form: PageSecretForm.usernamePassword,
            retention: PageSecretRetention.persistent,
            sessionId: "ses",
            sessionTitle: session,
            reason: "Reads yesterday's sales, once for each of the four shops.",
            timeOffer: SesoriSecretTimeOffer(askedMinutes: 1440, secretExpiresAt: null),
          ),
          ["allow-for-time", "approve", "deny", "always-allow"],
        ),
        (
          const SesoriInboxApproval.secretSave(
            command: command,
            folder: folder,
            secretTitle: "Read-only sales database password",
            retention: PageSecretRetention.persistent,
            sessionId: "ses",
            sessionTitle: session,
          ),
          ["approve", "deny"],
        ),
        (
          const SesoriInboxApproval.replyTokenCommand(command: command, sessionId: "ses", sessionTitle: session),
          ["approve", "deny"],
        ),
        (const SesoriInboxApproval.unknown(), <String>[]),
      ]) {
        final todo = run.copyWith(kind: kind);
        when(() => cubit.state).thenReturn(
          loaded(
            open: [
              todo,
              run.copyWith(id: "high", priority: SesoriInboxPriority.high),
            ],
          ),
        );
        await tester.pumpWidget(const SizedBox());
        await pump(
          tester,
          child: Builder(
            builder: (context) => SesoriInboxView(
              onOpenPage: ({required page}) {},
              onOpenTodo: ({required todo}) => unawaited(
                showSesoriTodo(
                  context: context,
                  todo: todo,
                  openExternalLink: _noLinks,
                  createFilePreviewCubit: _noPreview,
                  knownClosed: false,
                  createMcpSignInCubit: _noMcp,
                  createMcpServerSetupCubit: _noSetup,
                  openIssueReportEditor: _noIssueReport,
                  openSender: _noSender,
                ),
              ),
              showsHeading: true,
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: "$kind: the row");

        await tester.tap(find.byKey(const Key("sesori-todo-run")));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: "$kind: the request");
        if (answers.contains("allow-for-time")) {
          // A finger over the answers brings up the last of them.
          when(
            () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny, allowFor: null),
          ).thenAnswer((_) async => TodoOutcomeResult.sent);
          final deny = find.byKey(const Key("sesori-approval-deny-run")).hitTestable();
          expect(deny, findsNothing);
          await tester.dragFrom(
            tester.getTopLeft(find.textContaining("For 24 hours, every command")) + const Offset(40, 10),
            const Offset(0, -2000),
          );
          await tester.pumpAndSettle();
          await tester.tap(deny);
          await tester.pumpAndSettle();
          verify(
            () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny, allowFor: null),
          ).called(1);
          await tester.tap(find.byKey(const Key("sesori-todo-run")));
          await tester.pumpAndSettle();
        }
        for (final answer in answers) {
          final button = find.byKey(Key("sesori-approval-$answer-run"));
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          expect(button.hitTestable(), findsOneWidget, reason: "$kind: $answer");
          final rect = tester.getRect(button);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(320));
        }
        if (answers.isEmpty) expect(find.byKey(const Key("sesori-approval-unsupported")), findsOneWidget);
        if (answers.contains("allow-for-time")) {
          final stop = find.text("You can stop it in Settings › Secrets.");
          await tester.ensureVisible(stop);
          await tester.pumpAndSettle();
          expect(stop.hitTestable(), findsOneWidget, reason: "it scrolls with the request at this size");
        }
      }
    });

    testWidgets("a failed answer says so under the actions", (tester) async {
      when(() => cubit.state).thenReturn(
        loaded(
          open: const [_approval],
        ).copyWith(todoOutcomes: {"run": const InboxSendFailed(choice: TodoOutcomeKind.approve)}),
      );
      await pumpDetail(tester, todo: _approval);
      expect(find.text("Couldn't reach your computer. Try again."), findsOneWidget);
    });

    testWidgets("an approval this app does not know can't be answered", (tester) async {
      final unknown = _approval.copyWith(kind: const SesoriInboxApproval.unknown());
      when(() => cubit.state).thenReturn(loaded(open: [unknown]));
      await pumpDetail(tester, todo: unknown);
      expect(find.text("Update the Sesori app to answer this."), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-approve-run")), findsNothing);
    });

    testWidgets("in full it says what runs and closes once answered", (tester) async {
      when(() => cubit.state).thenReturn(loaded(open: const [_approval]));
      when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny, allowFor: null),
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

    group("a time", () {
      SesoriInboxTodo asking({required int? askedMinutes, required int? secretExpiresAt, String command = "make"}) =>
          _approval.copyWith(
            kind: SesoriInboxApproval.secretRun(
              command: command,
              folder: "/Users/ana/code/app",
              secretId: "s1",
              secretTitle: "Sentry auth token",
              form: PageSecretForm.key,
              retention: PageSecretRetention.persistent,
              sessionId: "ses",
              sessionTitle: "Release notes",
              reason: "Checks the new release every ten minutes.",
              timeOffer: SesoriSecretTimeOffer(askedMinutes: askedMinutes, secretExpiresAt: secretExpiresAt),
            ),
          );
      Finder answer(String key) => find.byKey(Key("sesori-approval-$key-run"));
      Finder labelled(String key, String label) => find.descendant(of: answer(key), matching: find.text(label));

      // Wider than a phone, as the test font is wider than the real one.
      Future<void> open(WidgetTester tester, {required SesoriInboxTodo todo}) async {
        tester.view.physicalSize = const Size(520, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        when(() => cubit.state).thenReturn(loaded(open: [todo]));
        await pumpDetail(tester, todo: todo);
      }

      void sends({required Duration? allowFor}) => when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.allowForTime, allowFor: allowFor),
      ).thenAnswer((_) async => TodoOutcomeResult.sent);

      testWidgets("asked for leads, with once and always side by side and Deny apart", (tester) async {
        await open(tester, todo: asking(askedMinutes: 1440, secretExpiresAt: null));

        expect(find.text("Checks the new release every ten minutes."), findsOneWidget);
        expect(labelled("allow-for-time", "Allow for 24 hours"), findsOneWidget);
        expect(labelled("approve", "Allow once"), findsOneWidget);
        expect(
          find.textContaining(
            "For 24 hours, every command from Builder with this secret runs without asking, also those waiting now.",
          ),
          findsOneWidget,
        );
        final main = tester.getRect(answer("allow-for-time"));
        final once = tester.getRect(answer("approve"));
        final always = tester.getRect(answer("always-allow"));
        final deny = tester.getRect(answer("deny"));
        expect(once.top, greaterThan(main.bottom));
        expect((once.top, once.height, once.width), (always.top, always.height, always.width));
        expect(deny.top - once.bottom, greaterThan(once.top - main.bottom));

        sends(allowFor: const Duration(hours: 24));
        await tester.tap(answer("allow-for-time"));
        await tester.pumpAndSettle();
        expect(detail, findsNothing);
      });

      testWidgets("not asked for is picked after Allow for a time", (tester) async {
        await open(tester, todo: asking(askedMinutes: null, secretExpiresAt: null));
        expect(
          tester.getTopLeft(answer("approve")).dy,
          lessThan(tester.getTopLeft(answer("allow-for-time")).dy),
          reason: "Allow once leads",
        );

        await tester.tap(answer("allow-for-time"));
        await tester.pumpAndSettle();
        for (final label in ["1 hour", "4 hours", "24 hours", "7 days"]) {
          expect(find.text(label), findsOneWidget);
        }
        await tester.tap(find.text("4 hours"));
        await tester.pumpAndSettle();
        sends(allowFor: const Duration(hours: 4));
        await tester.tap(find.text("Allow for 4 hours"));
        await tester.pumpAndSettle();
        expect(detail, findsNothing);
      });

      testWidgets("shows its end from now on, also while the choice stays open", (tester) async {
        var now = DateTime(2026, 5, 4, 9, 0, 30);
        await withClock(Clock(() => now), () async {
          await open(tester, todo: asking(askedMinutes: null, secretExpiresAt: null));
          await tester.tap(answer("allow-for-time"));
          await tester.pumpAndSettle();
          expect(find.textContaining(RegExp("10:00.* today")), findsOneWidget);

          now = DateTime(2026, 5, 4, 9, 1);
          await tester.pump(const Duration(seconds: 30));
          expect(find.textContaining(RegExp("10:01.* today")), findsOneWidget);
          now = DateTime(2026, 5, 4, 9, 2);
          await tester.pump(const Duration(minutes: 1));
          expect(find.textContaining(RegExp("10:02.* today")), findsOneWidget);

          sends(allowFor: const Duration(hours: 1));
          await tester.tap(find.byKey(const Key("sesori-secret-time-allow")));
          // A timer left behind would fail the test here.
          await tester.pumpAndSettle();
          expect(detail, findsNothing);
        });
      });

      testWidgets("is cut to the secret's own life", (tester) async {
        final now = DateTime.utc(2026, 5, 4, 10);
        final deletedAt = now.add(const Duration(minutes: 40)).millisecondsSinceEpoch;
        await withClock(Clock.fixed(now), () async {
          await open(tester, todo: asking(askedMinutes: 1440, secretExpiresAt: deletedAt));
          expect(labelled("allow-for-time", "Allow for 40 minutes"), findsOneWidget);

          await tester.pumpWidget(const SizedBox());
          await open(tester, todo: asking(askedMinutes: null, secretExpiresAt: deletedAt));
          await tester.tap(answer("allow-for-time"));
          await tester.pumpAndSettle();
          expect(find.byType(ChoiceRow), findsOneWidget);
          expect(find.text("40 minutes"), findsOneWidget);
        });
      });

      testWidgets("a long command scrolls to its end while every answer stays in place", (tester) async {
        final command = [for (var line = 0; line < 60; line++) "echo line $line"].join("\n");
        await open(tester, todo: asking(askedMinutes: 60, secretExpiresAt: null, command: command));
        final keys = ["allow-for-time", "approve", "always-allow", "deny"];
        final before = [for (final key in keys) tester.getRect(answer(key))];
        double fade() => tester
            .widget<AnimatedOpacity>(
              find.descendant(of: find.byType(MoreBelowFade), matching: find.byType(AnimatedOpacity)),
            )
            .opacity;
        expect(fade(), 1, reason: "more of the command follows");
        for (final key in keys) {
          expect(answer(key).hitTestable(), findsOneWidget);
        }

        await tester.drag(find.byType(MoreBelowFade), const Offset(0, -5000));
        await tester.pumpAndSettle();
        expect(fade(), 0);
        expect(tester.getBottomLeft(find.text(command)).dy, lessThan(before.first.top));
        expect([for (final key in keys) tester.getRect(answer(key))], before);
      });
    });

    testWidgets("one another answer covered shows why it closed", (tester) async {
      final covered = _approval.copyWith(
        state: const SesoriInboxTodoState.done(note: "Covered by your answer to another request.", settledAt: 5),
      );
      when(() => cubit.state).thenReturn(loaded(open: const [], settled: [covered]));
      await pumpDetail(tester, todo: covered);
      expect(find.textContaining("Covered by your answer to another request."), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-approve-run")), findsNothing);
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
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.approve, allowFor: null),
      ).thenAnswer((_) async => TodoOutcomeResult.sent);
      await pump(
        tester,
        child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
      );
      expect(inRow(text: "~/bin/mint-token.sh --owner {owner}"), findsOneWidget);

      await pumpDetail(tester, todo: token);
      expect(find.text("Posting PR replies with the token's account"), findsOneWidget);
      expect(
        find.text(
          "Runs on your computer as you, outside the agent's own permission checks. "
          "The token it prints is used for the reply and never shown in the chat.",
        ),
        findsOneWidget,
      );
      expect(find.text("Builder · Release notes"), findsWidgets);
      expect(find.byKey(const Key("sesori-approval-deny-run")), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-always-allow-run")), findsNothing);
      await tester.tap(find.byKey(const Key("sesori-approval-approve-run")));
      await tester.pumpAndSettle();
      verify(() => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.approve, allowFor: null))
          .called(1);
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
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny, allowFor: null),
      ).thenAnswer((_) async => TodoOutcomeResult.sent);
      await pump(
        tester,
        child: SesoriInboxView(onOpenPage: ({required page}) {}, onOpenTodo: ({required todo}) {}, showsHeading: false),
      );
      expect(inRow(text: "Save a command's output as the secret “Prod token”"), findsOneWidget);
      expect(inRow(text: "sops -d --extract '[\"TOKEN\"]' env/prod.env"), findsOneWidget);

      await pumpDetail(tester, todo: save);
      expect(find.text("Prod token · Key · Kept until you remove it"), findsOneWidget);
      expect(
        find.text(
          "Runs once on your computer as you, outside the agent's own permission checks. What it prints is saved as "
          "this secret; the agent gets only the secret's id, title and length, never its value.",
        ),
        findsOneWidget,
      );
      expect(find.text("~/work/app"), findsOneWidget);
      expect(find.text("Builder · Deploys"), findsWidgets);
      expect(find.byKey(const Key("sesori-approval-approve-run")), findsOneWidget);
      expect(find.byKey(const Key("sesori-approval-always-allow-run")), findsNothing);
      await tester.tap(find.byKey(const Key("sesori-approval-deny-run")));
      await tester.pumpAndSettle();
      verify(() => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.deny, allowFor: null))
          .called(1);
    });

    testWidgets("saving a lasting secret on Linux says it is not encrypted", (tester) async {
      for (final (platform, retention, says) in [
        (BridgePlatform.linux, PageSecretRetention.persistent, findsOneWidget),
        (BridgePlatform.linux, PageSecretRetention.ephemeral, findsNothing),
        (BridgePlatform.macos, PageSecretRetention.persistent, findsNothing),
        (BridgePlatform.unknown, PageSecretRetention.persistent, findsNothing),
      ]) {
        final save = _approval.copyWith(
          kind: SesoriInboxApproval.secretSave(
            command: "print-token",
            folder: "/Users/ada/work/app",
            secretTitle: "Prod token",
            retention: retention,
            sessionId: "session-1",
            sessionTitle: "Deploys",
          ),
        );
        when(() => cubit.state).thenReturn(loaded(open: [save]));
        await tester.pumpWidget(const SizedBox());
        await pumpDetail(tester, todo: save, platform: platform);
        expect(
          find.text("Kept in a file only your account can read. Not encrypted."),
          says,
          reason: "${platform.name}, ${retention.name}",
        );
      }
    });

    testWidgets("an approval answered elsewhere says so and shows how it ended", (tester) async {
      final states = StreamController<InboxState>();
      addTearDown(states.close);
      when(
        () => cubit.answerApproval(todoId: "run", decision: SesoriApprovalDecision.approve, allowFor: null),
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
