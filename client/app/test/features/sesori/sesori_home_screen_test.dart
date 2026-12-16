import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart"
    show AppLocalizations, ConnectionBanner, HomeComputerButton, SesoriChatActions, SesoriInboxView, SesoriTodoDetail;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/features/sesori/onboarding/bridge_onboarding.dart"
    show ConnectBridgeChecklist, NeedHelpMenu;
import "package:sesori_mobile/features/sesori/sesori_home_screen.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart" show PregoDesignSystem;

import "../../helpers/test_helpers.dart" show StubConnectionOverlayCubit, testDesktopRestartOfferCubit;

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit;

class _MockBridgeIdentityCubit() extends MockCubit<BridgeIdentityState> implements BridgeIdentityCubit;

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit {
  @override
  Future<void> refreshWaitingCounts() async {}
}

class _MockSesoriPullRequestsCubit() extends MockCubit<SesoriPullRequestsState> implements SesoriPullRequestsCubit;

class _MutableConnectionOverlayCubit() extends StubConnectionOverlayCubit {
  int reconnectCalls = 0;

  void show(ConnectionOverlayState next) => emit(next);

  @override
  void reconnect() => reconnectCalls++;
}

const _profile = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "codex",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(agentId: "sesori", projectId: "project-1", sessionId: "orchestrator"),
);

const _withSettledMx = InboxState.loaded(
  settledPageCount: 0,
  olderPages: InboxOlder.none(),
  settledTodoCount: 0,
  olderTodos: InboxOlder.none(),
  expandedSections: {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
  waitingPages: [],
  answeredPages: [],
  openTodos: [],
  settledTodos: [
    SesoriInboxTodo(
      id: "mx",
      title: "Add an MX record",
      details: "Open Cloudflare",
      summary: null,
      priority: SesoriInboxPriority.normal,
      forAgent: null,
      createdAt: 1,
      updatedAt: null,
      question: null,
      state: SesoriInboxTodoState.done(note: null, settledAt: 3),
      kind: SesoriInboxTodoOrdinary(),
      readAt: null,
      snoozedUntil: null,
    ),
  ],
  todoOutcomes: {},
  tracksRead: false,
);

const _pullRequest = SesoriPullRequest(
  watch: SessionPullRequestWatch(
    repository: "octo/site",
    number: 1,
    title: "PR 1",
    url: "https://github.com/octo/site/pull/1",
    autoMerge: false,
    status: PullRequestWatchStatus.waiting(),
  ),
  owner: SesoriPullRequestOwner.sesori(),
  sessionId: "session-1",
  otherSessionIds: [],
);

void main() {
  late StreamController<SesoriPullRequestsState> pullRequestStates;
  late StreamController<ProjectListState> projectStates;
  late StreamController<SesoriHomeState> homeStates;
  late Widget app;
  late _MockSesoriPullRequestsCubit pullRequests;
  late _MockProjectListCubit projects;
  late _MutableConnectionOverlayCubit overlay;
  late _MockInboxCubit inbox;
  late _MockSesoriHomeCubit home;

  setUp(() {
    home = _MockSesoriHomeCubit();
    homeStates = StreamController<SesoriHomeState>();
    addTearDown(homeStates.close);
    whenListen(
      home,
      homeStates.stream,
      initialState: const SesoriHomeState.chat(profile: _profile, counts: null),
    );
    final switcher = _MockProfileSwitcherCubit();
    whenListen(
      switcher,
      const Stream<ProfileSwitcherState>.empty(),
      initialState: const ProfileSwitcherState.ready(profiles: [_profile], openProfileId: "main"),
    );
    inbox = _MockInboxCubit();
    when(() => inbox.markTodoRead(todoId: any(named: "todoId"))).thenAnswer((_) async {});
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: const InboxState.loadFailed());
    pullRequestStates = StreamController<SesoriPullRequestsState>();
    addTearDown(pullRequestStates.close);
    pullRequests = _MockSesoriPullRequestsCubit();
    whenListen(
      pullRequests,
      pullRequestStates.stream,
      initialState: const SesoriPullRequestsState.loaded(pullRequests: [_pullRequest]),
    );
    final identity = _MockBridgeIdentityCubit();
    whenListen(identity, const Stream<BridgeIdentityState>.empty(), initialState: const BridgeIdentityState.unnamed());
    projects = _MockProjectListCubit();
    projectStates = StreamController<ProjectListState>();
    addTearDown(projectStates.close);
    whenListen(projects, projectStates.stream, initialState: const ProjectListState.loading());
    final computers = _MockComputerSwitcherCubit();
    whenListen(
      computers,
      const Stream<ComputerSwitcherState>.empty(),
      initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null, waitingCounts: {}),
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: "/",
          builder: (_, _) => Scaffold(
            body: SesoriHomeView(
              chatBuilder: ({required projectId, required sessionId}) => Builder(
                // The real chat insets itself below the overlaid home header.
                builder: (context) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("the chat"),
                      // Stands in for a refine card whose To-do the lists no longer hold.
                      TextButton(
                        key: const Key("asked-about-gone"),
                        onPressed: () => SesoriChatActions.maybeOf(context)?.openTodo(todoId: "gone"),
                        child: const Text("You asked about a gone To-do"),
                      ),
                      // Stand in for answers cards that name only To-dos.
                      for (final todoId in ["dns", "mx", "gone"])
                        TextButton(
                          key: Key("settled-$todoId"),
                          onPressed: () => SesoriChatActions.maybeOf(context)?.openSettledTodos(todoIds: [todoId]),
                          child: Text("You settled $todoId"),
                        ),
                    ],
                  ),
                ),
              ),
              onSwitchComputer: ({required bridgeId, required source}) {},
              onManageComputers: ({required context}) {},
            ),
          ),
        ),
        GoRoute(path: AppRouteDef.settings.path, builder: (_, _) => const Text("settings-route")),
        GoRoute(path: AppRouteDef.settingsHarnesses.path, builder: (_, _) => const Text("harnesses-route")),
      ],
    );
    addTearDown(router.dispose);
    overlay = _MutableConnectionOverlayCubit();
    addTearDown(overlay.close);
    app = MultiBlocProvider(
      providers: [
        BlocProvider<ConnectionOverlayCubit>.value(value: overlay),
        BlocProvider<BridgeIdentityCubit>.value(value: identity),
        BlocProvider<ProjectListCubit>.value(value: projects),
        BlocProvider<ComputerSwitcherCubit>.value(value: computers),
        BlocProvider<DesktopRestartOfferCubit>(
          create: (_) => testDesktopRestartOfferCubit(state: const DesktopRestartOfferState.hidden()),
        ),
        BlocProvider<SesoriHomeCubit>.value(value: home),
        BlocProvider<ProfileSwitcherCubit>.value(value: switcher),
        BlocProvider<InboxCubit>.value(value: inbox),
        BlocProvider<WeeklyAllowanceCubit>.value(value: _noWeeklyAllowance()),
        BlocProvider<SesoriPullRequestsCubit>.value(value: pullRequests),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  });

  for (final (name, homeState) in [
    ("loading", const SesoriHomeState.loading()),
    (
      "an outdated bridge",
      const SesoriHomeState.bridgeUpdateRequired(bridgeVersion: "1.0.0", bridgeKind: BridgeKind.cli),
    ),
    ("a failed load", const SesoriHomeState.loadFailed()),
  ]) {
    testWidgets("while Sesori waits on $name, the computer switcher and Settings stay in reach", (tester) async {
      await tester.pumpWidget(app);
      homeStates.add(homeState);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HomeComputerButton), findsOneWidget);
      await tester.tap(find.byKey(const Key("sesori-open-settings")));
      await tester.pumpAndSettle();
      expect(find.text("settings-route"), findsOneWidget);
    });
  }

  testWidgets("the outdated-bridge page and the offline page's help stay centred beside a one-sided safe area", (
    tester,
  ) async {
    // A foldable's camera gives only the right side an inset.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    homeStates.add(const SesoriHomeState.bridgeUpdateRequired(bridgeVersion: "1.9.0", bridgeKind: BridgeKind.cli));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.getCenter(find.text("Update Sesori on this computer")).dx, 233);
    expect(tester.getCenter(find.text("How to update")).dx, 233);

    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(tester.getCenter(find.byType(NeedHelpMenu)).dx, 233);
  });

  testWidgets("a failed load's Try again reloads Sesori and a failed project list", (tester) async {
    when(home.refresh).thenAnswer((_) async {});
    when(projects.refreshIfFailed).thenAnswer((_) async {});
    await tester.pumpWidget(app);
    homeStates.add(const SesoriHomeState.loadFailed());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text("Try again"));
    await tester.pump();

    verify(home.refresh).called(1);
    verify(projects.refreshIfFailed).called(1);
  });

  testWidgets("with no computer ever paired, the setup checklist shows under the computer and Settings", (
    tester,
  ) async {
    await tester.pumpWidget(app);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(ConnectBridgeChecklist), findsOneWidget);
    expect(find.byType(HomeComputerButton), findsOneWidget);
    expect(find.byKey(const Key("sesori-open-settings")), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(ConnectBridgeChecklist)).dy,
      greaterThan(tester.getBottomLeft(find.byType(HomeComputerButton)).dy),
    );
  });

  testWidgets("the disconnected page's computer and Settings sit below the status bar", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 47);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const ValueKey("disconnected")), findsOneWidget);
    expect(tester.getTopLeft(find.byType(HomeComputerButton)).dy, greaterThanOrEqualTo(47));
    expect(tester.getTopLeft(find.byKey(const Key("sesori-open-settings"))).dy, greaterThanOrEqualTo(47));
  });

  testWidgets("pulling the disconnected page down reconnects the computer", (tester) async {
    when(projects.reconnectBridge).thenAnswer((_) async {});
    await tester.pumpWidget(app);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.fling(find.byType(CustomScrollView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    verify(projects.reconnectBridge).called(1);
  });

  testWidgets("the disconnected page says the computer is offline once, without the connection banner", (
    tester,
  ) async {
    await tester.pumpWidget(app);
    homeStates.add(const SesoriHomeState.loading());
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // Waiting on Sesori, the banner is what says the computer is offline.
    expect(find.byType(ConnectionBanner), findsOneWidget);

    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey("disconnected")), findsOneWidget);
    expect(find.byType(ConnectionBanner), findsNothing);
  });

  testWidgets("a refusal after the disconnected page shows its sentence and a working Reconnect", (tester) async {
    await tester.pumpWidget(app);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ConnectionBanner), findsNothing);

    // The reconnect to the same computer is refused; the project list stays disconnected.
    overlay.show(const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.secureConnectionRefused));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // The banner grows in over the frames after it starts.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey("disconnected")), findsOneWidget);
    expect(find.text("Sesori couldn't connect securely to your computer."), findsOneWidget);
    await tester.tap(find.text("Reconnect"));
    expect(overlay.reconnectCalls, 1);
  });

  testWidgets("a refusal's banner grows in and out over the disconnected page", (tester) async {
    await tester.pumpWidget(app);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final banner = find.byType(AnimatedSize).first;
    double height() => tester.getSize(banner).height;
    expect(height(), 0);

    Future<double> midway() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      return height();
    }

    Future<double> settled() async {
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      return height();
    }

    overlay.show(const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.computerNeedsUpdate));
    final growing = await midway();
    final open = await settled();
    expect(open, greaterThan(0));
    expect(growing, inExclusiveRange(0, open));

    overlay.show(const ConnectionOverlayState.bridgeOffline());
    expect(await midway(), inExclusiveRange(0, open));
    expect(await settled(), 0);
  });

  testWidgets("with reduced motion, the connection banner comes and goes at once without a layout error", (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(app);
    await tester.pump();
    expect(find.text("the chat"), findsOneWidget);

    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pump();
    expect(find.byType(ConnectionBanner), findsOneWidget);

    overlay.show(const ConnectionOverlayState.hidden(connected: true));
    await tester.pump();
    expect(find.byType(ConnectionBanner), findsNothing);
  });

  testWidgets("a computer lost once the chat has loaded gives the page to bringing one back", (tester) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text("the chat"), findsOneWidget);

    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("disconnected")), findsOneWidget);
    expect(find.text("the chat"), findsNothing);
  });

  testWidgets("the PRs tab stays, saying it is empty, while selected, and goes once the user leaves it", (
    tester,
  ) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-tab-pullRequests")).first);
    await tester.pumpAndSettle();
    expect(find.text("PR 1").hitTestable(), findsOneWidget);

    // The last watch ends while the user is on the tab.
    pullRequestStates.add(const SesoriPullRequestsState.loaded(pullRequests: []));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text("No watched pull requests.").hitTestable(), findsOneWidget);
    expect(find.byKey(const Key("sesori-tab-pullRequests")), findsWidgets);

    await tester.tap(find.byKey(const Key("sesori-tab-chat")).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-tab-pullRequests")), findsNothing);
  });

  testWidgets("a To-do's row opens it in a sheet", (tester) async {
    whenListen(
      inbox,
      const Stream<InboxState>.empty(),
      initialState: const InboxState.loaded(
        settledPageCount: 0,
        olderPages: InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: InboxOlder.none(),
        expandedSections: {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
        waitingPages: [],
        answeredPages: [],
        openTodos: [
          SesoriInboxTodo(
            id: "dns",
            title: "Add a DNS record",
            details: "Open Cloudflare",
            summary: null,
            priority: SesoriInboxPriority.high,
            forAgent: null,
            createdAt: 1,
            updatedAt: null,
            question: null,
            state: SesoriInboxTodoState.open(),
            kind: SesoriInboxTodoOrdinary(),
            readAt: null,
            snoozedUntil: null,
          ),
        ],
        settledTodos: [],
        todoOutcomes: {},
        tracksRead: false,
      ),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-tab-inbox")).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-refine-dns")), findsOneWidget);
  });

  testWidgets("an answers card naming one settled To-do opens it read-only in a sheet", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withSettledMx);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("settled-mx")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
    expect(find.text("Add an MX record"), findsWidgets);
    expect(find.byKey(const Key("sesori-todo-refine-mx")), findsNothing, reason: "a closed To-do takes no action");
  });

  testWidgets("an answers card naming a To-do the lists no longer hold says so", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withSettledMx);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("settled-gone")));
    await tester.pump();
    expect(find.text("This To-do is no longer in your lists"), findsOneWidget);
    expect(find.byType(SesoriTodoDetail), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets("an answers card's To-do the lists still hold open opens read-only", (tester) async {
    whenListen(
      inbox,
      const Stream<InboxState>.empty(),
      initialState: const InboxState.loaded(
        settledPageCount: 0,
        olderPages: InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: InboxOlder.none(),
        expandedSections: {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
        waitingPages: [],
        answeredPages: [],
        openTodos: [
          SesoriInboxTodo(
            id: "dns",
            title: "Add a DNS record",
            details: "Open Cloudflare",
            summary: null,
            priority: SesoriInboxPriority.high,
            forAgent: null,
            createdAt: 1,
            updatedAt: null,
            question: null,
            state: SesoriInboxTodoState.open(),
            kind: SesoriInboxTodoOrdinary(),
            readAt: null,
            snoozedUntil: null,
          ),
        ],
        settledTodos: [],
        todoOutcomes: {},
        tracksRead: false,
      ),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("settled-dns")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
    expect(find.text("This To-do is closed."), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
  });

  testWidgets("a refine card whose To-do the lists no longer hold says so", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withSettledMx);
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("asked-about-gone")));
    await tester.pump();
    expect(find.text("This To-do is no longer in your lists"), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets("a card's To-do while the lists failed to load shows the Inbox rather than calling it gone", (
    tester,
  ) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("asked-about-gone")));
    await tester.pumpAndSettle();
    expect(find.text("This To-do is no longer in your lists"), findsNothing);
    expect(find.byType(SesoriInboxView).hitTestable(), findsOneWidget);
  });

  testWidgets("the PRs tab gives way to the chat when another profile without any opens", (tester) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-tab-pullRequests")).first);
    await tester.pumpAndSettle();
    expect(find.text("PR 1").hitTestable(), findsOneWidget);

    pullRequestStates.add(const SesoriPullRequestsState.loading(showedTab: true));
    await tester.pumpAndSettle();
    pullRequestStates.add(const SesoriPullRequestsState.loaded(pullRequests: []));
    await tester.pumpAndSettle();
    expect(find.text("the chat").hitTestable(), findsOneWidget);
    // The tab bar drops the tab once nothing has touched the screen for a moment.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-tab-pullRequests")), findsNothing);
  });

  testWidgets("a PRs tab picked while another profile's list loads gives way once it loads empty", (tester) async {
    whenListen(
      pullRequests,
      pullRequestStates.stream,
      initialState: const SesoriPullRequestsState.loading(showedTab: true),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-tab-pullRequests")).first);
    await tester.pumpAndSettle();

    pullRequestStates.add(const SesoriPullRequestsState.loaded(pullRequests: []));
    await tester.pumpAndSettle();
    expect(find.text("the chat").hitTestable(), findsOneWidget);
  });

  testWidgets("the first run says a harness needs sign-in, and Sign in opens harness settings", (tester) async {
    when(home.refresh).thenAnswer((_) async {});
    await tester.pumpWidget(app);
    homeStates.add(
      const SesoriHomeState.firstRun(
        eligibleHarnesses: [
          SesoriEligibleHarness(
            pluginId: "codex",
            name: "Codex",
            available: false,
            unavailableReason: SesoriHarnessUnavailableReason.signInRequired,
          ),
        ],
        setup: SesoriFirstRunSetup.idle(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Needs sign-in"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-first-run-how-codex")));
    await tester.pumpAndSettle();

    expect(find.text("harnesses-route"), findsOneWidget);
  });
}

class _MockWeeklyAllowanceCubit() extends MockCubit<List<HarnessWeeklyAllowance>> implements WeeklyAllowanceCubit;

WeeklyAllowanceCubit _noWeeklyAllowance() {
  final cubit = _MockWeeklyAllowanceCubit();
  whenListen(cubit, const Stream<List<HarnessWeeklyAllowance>>.empty(), initialState: const <HarnessWeeklyAllowance>[]);
  return cubit;
}
