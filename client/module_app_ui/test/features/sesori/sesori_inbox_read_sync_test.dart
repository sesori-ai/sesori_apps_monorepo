import "dart:async";

import "package:flutter/gestures.dart" show PointerDeviceKind, kSecondaryButton;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockSesoriProfileService() extends Mock implements SesoriProfileService;

class _MockInboxRepository() extends Mock implements InboxRepository;

class _MockConnectionService() extends Mock implements ConnectionService;

class _MockProductAnalyticsService() extends Mock implements ProductAnalyticsService;

class _MockFailureReporter() extends Mock implements FailureReporter;

class _MockNotificationCanceller() extends Mock implements NotificationCanceller;

class _MockFileReferenceOpenService() extends Mock implements FileReferenceOpenService;

const _profile = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
  openCount: 1,
  agentCount: 0,
  skillCount: 0,
  orchestrator: null,
);

SesoriInboxTodo _todo({required int? readAt, required int? updatedAt}) => SesoriInboxTodo(
  id: "dns",
  title: "Add the blog CNAME record",
  details: "Open Cloudflare",
  summary: null,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  updatedAt: updatedAt,
  question: null,
  state: const SesoriInboxTodoState.open(),
  kind: const SesoriInboxTodoOrdinary(),
  lastReadAt: null,
  readAt: readAt,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
);

SesoriInbox _inbox({required int? readAt, int? updatedAt}) => SesoriInbox(
  pages: const [],
  todos: [_todo(readAt: readAt, updatedAt: updatedAt)],
  settledPageCount: 0,
  settledTodoCount: 0,
  olderPages: null,
  olderTodos: null,
  unread: readAt == null ? 1 : 0,
  handedOverPages: null,
  handedOverTodos: null,
);

/// The desktop panel as a second client: the read state another device sets
/// reaches it through the counts event and the reload that follows, and its
/// own right-click change goes to the bridge.
void main() {
  late _MockInboxRepository repository;
  late StreamController<InboxCounts> counts;
  late SesoriInbox bridgeInbox;
  late InboxCubit Function() createCubit;

  setUpAll(() {
    registerFallbackValue(SesoriInboxItemKind.todo);
    registerFallbackValue(const OnlyComputer(bridgeId: null));
  });

  setUp(() {
    final profiles = _MockSesoriProfileService();
    final connection = _MockConnectionService();
    final analytics = _MockProductAnalyticsService();
    repository = _MockInboxRepository();
    counts = StreamController<InboxCounts>.broadcast();
    final computer = BehaviorSubject.seeded(
      const SesoriComputerState.ready(
        bridgeId: "computer-a",
        sesori: SesoriState(profiles: [_profile], eligibleHarnesses: []),
        openProfile: _profile,
      ),
    );
    addTearDown(computer.close);
    addTearDown(counts.close);
    bridgeInbox = _inbox(readAt: 5);
    when(() => profiles.computer).thenAnswer((_) => computer.stream);
    final status = BehaviorSubject.seeded(
      const ConnectionStatus.connected(
        config: ServerConnectionConfig(relayUrl: "relay.test", authToken: "token", bridgeId: "computer-a"),
        health: HealthResponse(
          healthy: true,
          version: "2.0.0",
          filesystemAccessDegraded: false,
          bridgeKind: BridgeKind.cli,
        ),
      ),
    );
    addTearDown(status.close);
    when(() => connection.status).thenAnswer((_) => status.stream);
    when(() => repository.countChanges).thenAnswer((_) => counts.stream);
    when(
      () => repository.loadInbox(profileId: any(named: "profileId")),
    ).thenAnswer((_) async => ApiResponse.success(bridgeInbox));
    when(
      () => repository.setRead(
        computer: any(named: "computer"),
        kind: any(named: "kind"),
        id: any(named: "id"),
        read: any(named: "read"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SuccessEmptyResponse()));
    // Built inside the test, so its streams run on the test's fake clock.
    createCubit = () => InboxCubit(
      profileService: profiles,
      inboxRepository: repository,
      connectionService: connection,
      productAnalyticsService: analytics,
      noteDrafts: inMemoryTodoNoteDraftRepository(
        authSession: FakeAuthSession(initialState: const AuthState.initial()),
      ),
      pageDrafts: inMemoryPageDraftRepository(authSession: FakeAuthSession(initialState: const AuthState.initial())),
      fileReferenceOpener: _MockFileReferenceOpenService(),
      // No page here is marked for the opening, so nothing is reported.
      failureReporter: _MockFailureReporter(),
      // No item here is handled, so nothing is cleared.
      notificationCanceller: _MockNotificationCanceller(),
    );
  });

  Future<void> pumpDesktop(WidgetTester tester, {Widget? child}) async {
    final cubit = createCubit();
    addTearDown(cubit.close);
    tester.view.physicalSize = const Size(900, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.desktopLight]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<InboxCubit>.value(
              value: cubit,
              child:
                  child ??
                  SesoriInboxView(
                    onOpenPage: ({required page}) {},
                    onOpenTodo: ({required todo}) {},
                    showsHeading: false,
                  ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final dot = find.descendant(
    of: find.byKey(const Key("sesori-todo-dns")),
    matching: find.byKey(const Key("prego-grouped-row-icon-dot")),
  );

  testWidgets("another device marking an item unread shows here after the counts event", (tester) async {
    await pumpDesktop(tester);
    expect(find.byKey(const Key("sesori-todo-dns")), findsOneWidget);
    expect(dot, findsNothing, reason: "read on the bridge");

    bridgeInbox = _inbox(readAt: null);
    counts.add(const InboxCounts(profileId: "main", questions: 0, todos: 1, unread: 1));
    await tester.pumpAndSettle();
    expect(dot, findsOneWidget);
    verify(() => repository.loadInbox(profileId: "main")).called(2);
  });

  testWidgets("a right-click Mark as unread here goes to the bridge for the other devices", (tester) async {
    await pumpDesktop(tester);

    await tester.tapAt(
      tester.getCenter(find.text("Add the blog CNAME record")),
      buttons: kSecondaryButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-inbox-mark-unread")));
    await tester.pumpAndSettle();
    expect(dot, findsOneWidget);
    verify(
      () => repository.setRead(
        computer: any(named: "computer"),
        kind: SesoriInboxItemKind.todo,
        id: "dns",
        read: false,
      ),
    ).called(1);
  });

  group("an open To-do", () {
    final shown = ValueNotifier(true);

    Future<void> pumpDetail(WidgetTester tester) async {
      shown.value = true;
      await pumpDesktop(
        tester,
        child: ValueListenableBuilder(
          valueListenable: shown,
          builder: (_, enabled, child) => TickerMode(enabled: enabled, child: child ?? const SizedBox.shrink()),
          child: SingleChildScrollView(
            child: SesoriTodoDetail(
              todo: _todo(readAt: null, updatedAt: null),
              openExternalLink: ({required url, required mode}) async => true,
              createFilePreviewCubit: ({required reference, required computer}) => throw UnimplementedError(),
              knownClosed: false,
              createMcpSignInCubit: ({required inventory, required serverKey}) => throw UnimplementedError(),
              createMcpServerSetupCubit: ({required computer, required todoId}) => throw UnimplementedError(),
              openIssueReportEditor: ({required context, required origin}) async {},
              openSender: ({required agent}) {},
            ),
          ),
        ),
      );
    }

    Future<void> sesoriSends(WidgetTester tester, {required int? updatedAt}) async {
      bridgeInbox = _inbox(readAt: null, updatedAt: updatedAt);
      counts.add(const InboxCounts(profileId: "main", questions: 0, todos: 1, unread: 1));
      await tester.pumpAndSettle();
    }

    void verifyReads(int times) {
      final read = verify(
        () => repository.setRead(
          computer: any(named: "computer"),
          kind: SesoriInboxItemKind.todo,
          id: "dns",
          read: true,
        ),
      );
      read.called(times);
    }

    void verifyNoRead() => verifyNever(
      () => repository.setRead(
        computer: any(named: "computer"),
        kind: SesoriInboxItemKind.todo,
        id: "dns",
        read: true,
      ),
    );

    testWidgets("is read again when Sesori changes it in front of the user, once per change", (tester) async {
      bridgeInbox = _inbox(readAt: null);
      await pumpDetail(tester);
      verifyReads(1);

      await sesoriSends(tester, updatedAt: 9);
      verifyReads(1);

      // Another device marked it unread: that stays.
      await sesoriSends(tester, updatedAt: 9);
      verifyNoRead();
    });

    testWidgets("stays unread while its tab is hidden or the app is away, until it shows again", (tester) async {
      bridgeInbox = _inbox(readAt: null);
      await pumpDetail(tester);
      verifyReads(1);

      shown.value = false;
      await sesoriSends(tester, updatedAt: 9);
      verifyNoRead();
      shown.value = true;
      await tester.pumpAndSettle();
      verifyReads(1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await sesoriSends(tester, updatedAt: 12);
      verifyNoRead();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      verifyReads(1);
    });
  });
}
