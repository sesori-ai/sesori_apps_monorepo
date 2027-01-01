import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/routing/desktop_router.dart";
import "package:sesori_desktop/core/widgets/desktop_bridge_recovery_card.dart";
import "package:sesori_desktop/core/widgets/desktop_command_palette.dart";
import "package:sesori_desktop/core/widgets/desktop_connection_pill_slot.dart";
import "package:sesori_desktop/core/widgets/desktop_title_line.dart";
import "package:sesori_desktop/features/sesori/desktop_disconnected_status.dart";
import "package:sesori_desktop/features/sesori/desktop_sesori_screen.dart";
import "package:sesori_desktop/features/sesori/desktop_sesori_side_panel.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  late _Repository repository;
  late _MockSesoriHomeCubit home;
  late _MockSesoriFirstSetupCubit firstSetup;
  late _MockPluginManagementCubit management;
  late _MockProfileSwitcherCubit switcher;
  late _MockInboxCubit inbox;
  late DesktopTrailingPanelCover cover;
  late DesktopPageCommands pageCommands;
  late _MockAgentsCubit agents;
  late _MockAgentDetailCubit agent;
  late _MockSesoriPullRequestsCubit pullRequests;
  late _MockProjectListCubit projectList;
  late _MockFileAccessCubit fileAccess;
  late _MockBridgeControlCubit bridgeControl;
  late _MockComputerSwitcherCubit computers;
  late StreamController<SesoriHomeState> homeStates;
  late Map<String, bool> chatVisible;

  /// How many times the page asked to open New profile.
  late int newProfileOpens;

  /// The harnesses whose own settings page the page opened, in order.
  late List<String> harnessPages;

  /// Completes as the settings window closes.
  late Completer<void> harnessSettingsClosed;

  const seo = SesoriAgentSummary(
    id: "seo",
    name: "SEO",
    label: null,
    pluginId: "codex",
    sessionNumber: 1,
    sessionId: "seo-session",
    pause: null,
    retiredAt: null,
    outage: null,
  );

  const profile = SesoriProfileSummary(
    id: "main",
    name: "Main",
    pluginId: "codex",
    openCount: 0,
    agentCount: 0,
    skillCount: 0,
    orchestrator: SesoriOrchestratorSummary(
      agentId: "sesori",
      projectId: "project-1",
      sessionNumber: 1,
      sessionId: "orchestrator",
    ),
  );

  setUpAll(() {
    registerFallbackValue(const DesktopSidePanelLayout());
    registerFallbackValue(SesoriChatHome());
  });

  /// Whether Sesori's opening is done on this device: a return visit.
  var openingDone = true;

  /// How long that read takes.
  var openingRead = Duration.zero;

  /// The chats the user acts in, as the opening repository reports them.
  late StreamController<String> doneSessions;

  setUp(() {
    openingDone = true;
    openingRead = Duration.zero;
    doneSessions = StreamController<String>.broadcast();
    addTearDown(doneSessions.close);
    repository = _Repository();
    when(repository.readSidePanelLayout).thenAnswer((_) async => const DesktopSidePanelLayout(width: 400));
    when(() => repository.writeSidePanelLayout(layout: any(named: "layout"))).thenAnswer((_) async {});
    home = _MockSesoriHomeCubit();
    // Broadcast, so a test can start the home from another state.
    homeStates = StreamController<SesoriHomeState>.broadcast();
    addTearDown(homeStates.close);
    chatVisible = {};
    newProfileOpens = 0;
    harnessPages = [];
    harnessSettingsClosed = Completer<void>();
    whenListen(
      home,
      homeStates.stream,
      initialState: const SesoriHomeState.chat(
        profile: profile,
        counts: InboxCounts(
          profileId: "main",
          questions: 2,
          todos: 1,
          unread: null,
        ),
      ),
    );
    firstSetup = _MockSesoriFirstSetupCubit();
    whenListen(
      firstSetup,
      const Stream<SesoriFirstSetupState>.empty(),
      initialState: const SesoriFirstSetupState.closed(),
    );
    // Only a tool's settings can help, unless a test says otherwise.
    when(
      () => firstSetup.open(
        pluginId: any(named: "pluginId"),
        installsByHand: any(named: "installsByHand"),
      ),
    ).thenReturn(false);
    management = _MockPluginManagementCubit();
    whenListen(
      management,
      const Stream<PluginManagementState>.empty(),
      initialState: const PluginManagementState.loading(),
    );
    switcher = _MockProfileSwitcherCubit();
    whenListen(
      switcher,
      const Stream<ProfileSwitcherState>.empty(),
      initialState: const ProfileSwitcherState.ready(profiles: [profile], openProfileId: "main"),
    );
    inbox = _MockInboxCubit();
    when(() => inbox.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
    when(() => inbox.markTodoRead(todoId: any(named: "todoId"))).thenAnswer((_) async {});
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: const InboxState.loadFailed());
    // Not disposed: the page releases it as the test tears the tree down.
    cover = DesktopTrailingPanelCover();
    pageCommands = DesktopPageCommands();
    agents = _MockAgentsCubit();
    whenListen(
      agents,
      const Stream<AgentsState>.empty(),
      initialState: const AgentsState.loaded(
        sesori: SesoriAgentActivity.idle(),
        sesoriOutage: null,
        agents: [AgentsRow(agent: seo, activity: SesoriAgentActivity.idle(), nextDueAt: null)],
        retired: [],
      ),
    );
    agent = _MockAgentDetailCubit();
    whenListen(
      agent,
      const Stream<AgentDetailState>.empty(),
      initialState: const AgentDetailState.loaded(
        agent: seo,
        projectId: "project-1",
        ai: null,
        account: null,
        canSetModel: false,
        accounts: {},
        harnesses: [],
        activity: SesoriAgentActivity.idle(),
        openItems: [],
        blockedItems: [],
        doneItems: [],
        wakeUps: [],
        pullRequests: [],
        recurring: [],
        skills: SesoriAgentSkills(instructions: null, own: [], shared: []),
        worktrees: [],
      ),
    );
    pullRequests = _MockSesoriPullRequestsCubit();
    whenListen(
      pullRequests,
      const Stream<SesoriPullRequestsState>.empty(),
      initialState: const SesoriPullRequestsState.loaded(pullRequests: []),
    );
    projectList = _MockProjectListCubit();
    whenListen(
      projectList,
      const Stream<ProjectListState>.empty(),
      initialState: const ProjectListState.loaded(projects: []),
    );
    fileAccess = _MockFileAccessCubit();
    when(() => fileAccess.steps).thenReturn(FullDiskAccessSteps.addByHand);
    whenListen(
      fileAccess,
      const Stream<FileAccessState>.empty(),
      initialState: FileAccessState.unsupported,
    );
    bridgeControl = _MockBridgeControlCubit();
    whenListen(bridgeControl, const Stream<BridgeControlState>.empty(), initialState: _bridgeControlState);
    computers = _MockComputerSwitcherCubit();
    whenListen(
      computers,
      const Stream<ComputerSwitcherState>.empty(),
      initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null, waitingCounts: {}),
    );
  });

  SesoriOpeningRepository openingRepository() {
    final opening = _MockSesoriOpeningRepository();
    when(() => opening.isDone(sessionId: any(named: "sessionId")))
        .thenAnswer((_) => Future.delayed(openingRead, () => openingDone));
    when(() => opening.doneSessions).thenAnswer((_) => doneSessions.stream);
    return opening;
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    double width = 1200,
    List<BlocProvider<StateStreamableSource<Object?>>> extraProviders = const [],
    // As the desktop app runs it: a mouse drives it.
    bool asOnDesktop = false,
    // A page still loading shimmers until something lands, so it never settles.
    bool settle = true,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final calendar = _MockCalendarCubit();
    whenListen(calendar, const Stream<CalendarState>.empty(), initialState: const CalendarState.loadFailed());
    final sesoriWork = _MockSesoriWorkCubit();
    whenListen(
      sesoriWork,
      const Stream<SesoriWorkState>.empty(),
      initialState: const SesoriWorkState.loaded(openItems: [_sesoriItem], blockedItems: [], doneItems: []),
    );
    await tester.pumpWidget(
      MaterialApp(
        // As the desktop app's pages, the panel's included, its routes are
        // selection areas.
        theme: buildPregoThemeData(brightness: Brightness.light).copyWith(
          pageTransitionsTheme: PageTransitionsTheme(
            builders: {
              for (final platform in TargetPlatform.values)
                platform: const DesktopPageFade(transitionDuration: Duration.zero),
            },
          ),
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PregoInteractionScope(
          mode: asOnDesktop ? PregoInteractionMode.pointer : PregoInteractionMode.touch,
          child: MultiBlocProvider(
            providers: [
              RepositoryProvider.value(value: cover),
              BlocProvider(create: (_) => SesoriOpeningFlagsCubit(repository: openingRepository())),
              BlocProvider(create: (_) => DesktopSidePanelCubit(repository: repository)),
              BlocProvider<SesoriHomeCubit>.value(value: home),
              BlocProvider<SesoriFirstSetupCubit>.value(value: firstSetup),
              BlocProvider<PluginManagementCubit>.value(value: management),
              BlocProvider<ProfileSwitcherCubit>.value(value: switcher),
              BlocProvider<InboxCubit>.value(value: inbox),
              BlocProvider<WeeklyAllowanceCubit>.value(value: _noWeeklyAllowance()),
              BlocProvider<SesoriPullRequestsCubit>.value(value: pullRequests),
              BlocProvider<ProjectListCubit>.value(value: projectList),
              BlocProvider<FileAccessCubit>.value(value: fileAccess),
              BlocProvider<BridgeControlCubit>.value(value: bridgeControl),
              BlocProvider<ComputerSwitcherCubit>.value(value: computers),
              BlocProvider<AgentsCubit>.value(value: agents),
              RepositoryProvider.value(value: pageCommands),
              ...extraProviders,
            ],
            // As in the cockpit, which measures the title line for its pages and
            // what they push on its navigator.
            child: DesktopTitleLineScope(
              child: Navigator(
                onGenerateRoute: (_) => MaterialPageRoute<void>(
                  builder: (_) => DesktopSesoriView(
                    chatBuilder: ({required projectId, required sessionId}) => Builder(
                      builder: (context) {
                        chatVisible[sessionId] = SessionDetailRouteVisibility.isVisibleOf(context: context);
                        // Stands in for a talk with SEO in the chat.
                        return SizedBox.expand(
                          key: const Key("orchestrator-chat"),
                          // The real chat insets itself below the overlaid toolbar.
                          child: SafeArea(
                            child: Stack(
                              children: [
                                // Stands in for the opening's ring, centred above its lines.
                                Center(child: SesoriRingSlot(sessionId: sessionId)),
                                Align(
                                  alignment: Alignment.topLeft,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        key: const Key("talk-with-seo"),
                                        onPressed: () => SesoriAgentLinks.maybeOf(
                                          context,
                                        )?.openAgent(agentId: "seo", agentName: "SEO"),
                                        child: const Text("Talk with SEO"),
                                      ),
                                      // Stands in for a card about the user's question on a To-do.
                                      TextButton(
                                        key: const Key("asked-about-dns"),
                                        onPressed: () => SesoriChatActions.maybeOf(context)?.openTodo(todoId: "dns"),
                                        child: const Text("You asked about DNS"),
                                      ),
                                      // Stands in for a refine card whose To-do the lists no longer hold.
                                      TextButton(
                                        key: const Key("asked-about-gone"),
                                        onPressed: () => SesoriChatActions.maybeOf(context)?.openTodo(todoId: "gone"),
                                        child: const Text("You asked about a gone To-do"),
                                      ),
                                      // Stand in for answers cards that name only To-dos.
                                      for (final todoIds in [
                                        ["dns"],
                                        ["mx"],
                                        ["gone"],
                                        ["dns", "mx"],
                                      ])
                                        TextButton(
                                          key: Key("settled-${todoIds.join("-")}"),
                                          onPressed: () =>
                                              SesoriChatActions.maybeOf(context)?.openSettledTodos(todoIds: todoIds),
                                          child: Text("You settled ${todoIds.join(", ")}"),
                                        ),
                                      // Stands in for an answers card whose page the Answered list no longer holds.
                                      TextButton(
                                        key: const Key("answered-gone"),
                                        onPressed: () =>
                                            SesoriChatActions.maybeOf(context)?.openAnsweredPages(pageIds: ["gone"]),
                                        child: const Text("You answered a gone page"),
                                      ),
                                    ],
                                  ),
                                ),
                                // Stands in for the composer's hint, page text below and
                                // beside the panel's.
                                const Align(alignment: Alignment.bottomLeft, child: Text("Follow up...")),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    onOpenSettings: () {},
                    onOpenAccountSettings: () {},
                    onOpenHarness: ({required pluginId}) {
                      harnessPages.add(pluginId);
                      return harnessSettingsClosed.future;
                    },
                    onNewProfile: () => newProfileOpens++,
                    createPendingPageCubit: ({required profileId, required pageId}) => throw UnimplementedError(),
                    panelContent: DesktopSesoriPanelContent(
                      createFilePreviewCubit: ({required reference, required computer}) => throw UnimplementedError(),
                      createAgentCubit: ({required agentId}) => agent,
                      aiWritesOf: ({required agentId}) => testAiWrites(),
                      loadAgentModels: ({required projectId, required pluginId}) async => const [],
                      createCalendarCubit: () => calendar,
                      createSesoriWorkCubit: () => sesoriWork,
                      openSession: ({
                        required projectId,
                        required sessionId,
                        required sessionTitle,
                        required readOnly,
                      }) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  final chat = find.byKey(const Key("orchestrator-chat"));
  final placeholder = find.byKey(const ValueKey("pendingChat"));
  final panel = find.byKey(const Key("desktop-sesori-panel"));
  final resize = find.byKey(const Key("desktop-sesori-panel-resize"));
  final toggle = find.byKey(const Key("desktop-sesori-panel-toggle"));
  double chatWidth(WidgetTester tester) => tester.getSize(chat).width;

  testWidgets("a failed load's Try again reloads Sesori and a failed project list", (tester) async {
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loadFailed());
    when(home.refresh).thenAnswer((_) async {});
    when(projectList.refreshIfFailed).thenAnswer((_) async {});
    await pumpPage(tester);

    await tester.tap(find.text("Try again"));
    await tester.pump();

    verify(home.refresh).called(1);
    verify(projectList.refreshIfFailed).called(1);
  });

  testWidgets("the toolbar's search button comes and goes with the chat's offer, and nothing beside it moves", (
    tester,
  ) async {
    await pumpPage(tester);
    final search = find.byKey(const Key("desktop-sesori-search"));
    expect(search, findsNothing);
    final toggleAt = tester.getRect(toggle);

    final opened = <Offset>[];
    final offer = SesoriChatSearchHost.maybeOf(tester.element(chat)) ?? fail("no host over the chat");
    offer.value = ({required origin}) => opened.add(origin);
    await tester.pumpAndSettle();
    expect(tester.getRect(toggle), toggleAt);
    expect(tester.getRect(search).right, lessThan(toggleAt.left));
    await tester.tap(search);
    expect(opened, hasLength(1));

    offer.value = null;
    await tester.pumpAndSettle();
    expect(search, findsNothing);
    expect(tester.getRect(toggle), toggleAt);
  });

  /// The local bridge settled and the computer still unnamed, as a lost
  /// computer's recovery reads them.
  List<BlocProvider<StateStreamableSource<Object?>>> recoveryProviders() {
    final startup = _MockLocalBridgeStartupCubit();
    whenListen(startup, const Stream<LocalBridgeStartupState>.empty(), initialState: LocalBridgeStartupState.settled);
    final identity = _MockBridgeIdentityCubit();
    whenListen(identity, const Stream<BridgeIdentityState>.empty(), initialState: const BridgeIdentityState.unnamed());
    return [
      BlocProvider<LocalBridgeStartupCubit>.value(value: startup),
      BlocProvider<BridgeIdentityCubit>.value(value: identity),
    ];
  }

  group("the first run's tool actions", () {
    SesoriEligibleHarness harness({
      required String pluginId,
      required String name,
      required SesoriHarnessUnavailableReason? reason,
    }) => SesoriEligibleHarness(pluginId: pluginId, name: name, available: reason == null, unavailableReason: reason);

    /// Lets the page arrive. The first run's ring never settles.
    Future<void> pumpFrames(WidgetTester tester) async {
      for (var frame = 0; frame < 20; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    /// Shows the first run with [harnesses].
    Future<void> showFirstRun(WidgetTester tester, {required List<SesoriEligibleHarness> harnesses}) async {
      whenListen(
        home,
        homeStates.stream,
        initialState: SesoriHomeState.firstRun(eligibleHarnesses: harnesses, setup: const SesoriFirstRunSetup.idle()),
      );
      when(home.refresh).thenAnswer((_) async {});
      when(() => home.isClosed).thenReturn(false);
      // Made in the test's zone, so its pumps run what awaits the window.
      harnessSettingsClosed = Completer<void>();
      await pumpPage(tester, extraProviders: recoveryProviders(), settle: false);
      await pumpFrames(tester);
    }

    /// Closes the settings window: the first run reads its tools again.
    Future<void> closeSettings(WidgetTester tester) async {
      verifyNever(home.refresh);
      harnessSettingsClosed.complete();
      await tester.pump();
      verify(home.refresh).called(1);
      harnessSettingsClosed = Completer<void>();
    }

    testWidgets("Sign in opens that tool's own page, and closing it reads the tools again", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "claude", name: "Claude Code", reason: SesoriHarnessUnavailableReason.signInRequired),
        ],
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-sign-in-claude")));
      await tester.pump();

      expect(harnessPages, ["claude"]);
      await closeSettings(tester);
    });

    testWidgets("Sign in stays in the first setup when it can help", (tester) async {
      when(() => firstSetup.open(pluginId: "claude", installsByHand: true)).thenReturn(true);
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "claude", name: "Claude Code", reason: SesoriHarnessUnavailableReason.signInRequired),
        ],
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-sign-in-claude")));
      await tester.pump();

      verify(() => firstSetup.open(pluginId: "claude", installsByHand: true)).called(1);
      expect(harnessPages, isEmpty);
    });

    /// The app works on this Mac's own bridge.
    void viewThisComputer() => whenListen(
      computers,
      const Stream<ComputerSwitcherState>.empty(),
      initialState: const ComputerSwitcherState(computers: [], targetId: "mac", localId: "mac", waitingCounts: {}),
    );

    /// The first run's Full Disk Access screen, and the picker it stands in front of.
    final setupScreen = find.byKey(const Key("desktop-file-access-setup"));
    final grantedScreen = find.byKey(const Key("desktop-file-access-setup-granted"));
    final picker = find.byType(SesoriFirstRunView);

    /// Full Disk Access as [access] this run.
    void accessIs({
      required FileAccessState access,
      Stream<FileAccessState> changes = const Stream<FileAccessState>.empty(),
    }) => whenListen(
      fileAccess,
      changes,
      initialState: access,
    );

    testWidgets("asks nothing on another computer's first run, and asks again back on this Mac", (tester) async {
      accessIs(access: FileAccessState.denied);
      final switches = StreamController<ComputerSwitcherState>();
      addTearDown(switches.close);
      whenListen(
        computers,
        switches.stream,
        initialState: const ComputerSwitcherState(computers: [], targetId: "studio", localId: "mac", waitingCounts: {}),
      );
      await showFirstRun(
        tester,
        harnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
      );

      expect(setupScreen, findsNothing);
      expect(picker, findsOneWidget);
      expect(find.byKey(const Key("desktop-file-access-card")), findsNothing);

      switches.add(const ComputerSwitcherState(computers: [], targetId: "mac", localId: "mac", waitingCounts: {}));
      await pumpFrames(tester);
      expect(setupScreen, findsOneWidget);
      expect(picker, findsNothing);
    });

    testWidgets("asks nothing while it is not known whether the computer is this Mac", (tester) async {
      accessIs(access: FileAccessState.denied);
      await showFirstRun(
        tester,
        harnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
      );

      expect(setupScreen, findsNothing);
      expect(picker, findsOneWidget);
    });

    testWidgets("asks for Full Disk Access on its own screen before the picker, not in the docked card", (
      tester,
    ) async {
      accessIs(access: FileAccessState.denied);
      when(fileAccess.openSystemSettingsAndWait).thenAnswer((_) async => true);
      viewThisComputer();
      await showFirstRun(
        tester,
        harnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
      );

      expect(setupScreen, findsOneWidget);
      expect(picker, findsNothing);
      expect(find.byKey(const Key("desktop-file-access-card")), findsNothing);

      final open = find.byKey(const Key("desktop-file-access-setup-open"));
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();
      await tester.tap(open);
      verify(fileAccess.openSystemSettingsAndWait).called(1);
      final notNow = find.byKey(const Key("desktop-file-access-setup-not-now"));
      await tester.ensureVisible(notNow);
      await tester.pumpAndSettle();
      await tester.tap(notNow);
      verify(fileAccess.dismiss).called(1);
    });

    testWidgets("Not now leads to the picker and keeps the docked card away", (tester) async {
      accessIs(access: FileAccessState.dismissed);
      viewThisComputer();
      await showFirstRun(
        tester,
        harnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
      );

      expect(setupScreen, findsNothing);
      expect(picker, findsOneWidget);
      expect(find.byKey(const Key("desktop-file-access-card")), findsNothing);
    });

    testWidgets("a grant shows the granted state, which leads to the picker without a click", (tester) async {
      final changes = StreamController<FileAccessState>();
      addTearDown(changes.close);
      accessIs(access: FileAccessState.denied, changes: changes.stream);
      viewThisComputer();
      await showFirstRun(
        tester,
        harnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
      );
      expect(grantedScreen, findsNothing);

      changes.add(
        FileAccessState.justGranted,
      );
      await pumpFrames(tester);
      expect(grantedScreen, findsOneWidget);
      expect(picker, findsNothing);

      // The screen that waited is gone, so its wait ends.
      verify(fileAccess.stopWaiting).called(1);

      changes.add(
        FileAccessState.granted,
      );
      await pumpFrames(tester);
      expect(grantedScreen, findsNothing);
      expect(picker, findsOneWidget);
    });

    testWidgets("a denial that arrives after the picker shows takes the picker's place", (tester) async {
      final changes = StreamController<FileAccessState>();
      addTearDown(changes.close);
      accessIs(access: FileAccessState.unknown, changes: changes.stream);
      viewThisComputer();
      await showFirstRun(
        tester,
        harnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
      );
      expect(picker, findsOneWidget);

      changes.add(
        FileAccessState.denied,
      );
      await pumpFrames(tester);
      expect(setupScreen, findsOneWidget);
    });

    testWidgets("a pick that is setting up keeps Getting ready when a denial arrives", (tester) async {
      accessIs(access: FileAccessState.denied);
      viewThisComputer();
      whenListen(
        home,
        homeStates.stream,
        initialState: SesoriHomeState.firstRun(
          eligibleHarnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
          setup: const SesoriFirstRunSetup.settingUp(pluginId: "claude"),
        ),
      );
      when(home.refresh).thenAnswer((_) async {});
      when(() => home.isClosed).thenReturn(false);
      await pumpPage(tester, extraProviders: recoveryProviders(), settle: false);
      await pumpFrames(tester);

      expect(setupScreen, findsNothing);
      expect(picker, findsOneWidget);
    });

    for (final (reason, access) in [
      ("access was granted from the start", FileAccessState.granted),
      ("access can't be read", FileAccessState.unknown),
      ("the platform has no such gate", FileAccessState.unsupported),
    ]) {
      testWidgets("goes straight to the picker when $reason", (tester) async {
        accessIs(access: access);
        viewThisComputer();
        await showFirstRun(
          tester,
          harnesses: [harness(pluginId: "claude", name: "Claude Code", reason: null)],
        );

        expect(setupScreen, findsNothing);
        expect(picker, findsOneWidget);
      });
    }

    testWidgets("OpenCode's Set up opens OpenCode's own page", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "opencode", name: "OpenCode", reason: SesoriHarnessUnavailableReason.notInstalled),
        ],
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-set-up-opencode")));
      await tester.pump();

      expect(harnessPages, ["opencode"]);
      await closeSettings(tester);
    });

    testWidgets("Install and Set up in the Other options menu open that tool's own page", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "claude", name: "Claude Code", reason: null),
          harness(pluginId: "cursor", name: "Cursor", reason: SesoriHarnessUnavailableReason.notInstalled),
          harness(pluginId: "kiro", name: "Kiro", reason: SesoriHarnessUnavailableReason.outdated),
        ],
      );

      for (final pluginId in ["cursor", "kiro"]) {
        await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
        await pumpFrames(tester);
        await tester.tap(find.byKey(Key("sesori-first-run-other-$pluginId")));
        await pumpFrames(tester);
        await closeSettings(tester);
      }

      expect(harnessPages, ["cursor", "kiro"]);
    });

    testWidgets("the best pick's Set up opens the first setup, not settings", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "claude", name: "Claude Code", reason: SesoriHarnessUnavailableReason.notInstalled),
          harness(pluginId: "codex", name: "Codex", reason: SesoriHarnessUnavailableReason.notInstalled),
        ],
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-set-up-best")));
      await tester.pump();

      verify(firstSetup.choose).called(1);
      expect(harnessPages, isEmpty);
    });
  });

  testWidgets("a launch opens the chat's placeholder at once, then cross-fades into the chat", (tester) async {
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: false));
    await pumpPage(tester, settle: false);

    expect(placeholder, findsOneWidget);
    expect(find.byKey(SesoriChatPlaceholder.composerKey), findsOneWidget);
    expect(find.text("Waiting for your computer…"), findsNothing);
    // Once the saved layout is back, the panel sits beside the placeholder
    // as it does beside the live chat.
    await tester.pump(const Duration(seconds: 1));
    final composerX = tester.getCenter(find.byKey(SesoriChatPlaceholder.composerKey)).dx;
    expect(composerX, lessThan(600));
    final panelLeft = tester.getTopLeft(panel).dx;

    homeStates.add(const SesoriHomeState.chat(profile: profile, counts: null));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-fade, both are there.
    expect(placeholder, findsOneWidget);
    expect(chat, findsOneWidget);

    await tester.pumpAndSettle();
    expect(placeholder, findsNothing);
    expect(chat, findsOneWidget);
    // The live chat's column, where its composer centres, is where the
    // placeholder's was, and the panel has not moved.
    expect(tester.getCenter(chat).dx, composerX);
    expect(tester.getTopLeft(panel).dx, panelLeft);
  });

  testWidgets("reports the chat it shows, and forgets it once the chat is gone", (tester) async {
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.chat(profile: profile, counts: null));
    await pumpPage(tester);
    final reported = verify(
      () => home.setChatInFront(
        home: captureAny(named: "home"),
        sessionId: profile.orchestrator?.sessionId,
      ),
    ).captured;

    await tester.pumpWidget(const SizedBox());
    verify(() => home.removeHome(home: reported.last as SesoriChatHome)).called(1);
  });

  group("while the first setup may still be ahead", () {
    final checking = find.byKey(const ValueKey("checkingSetup"));

    /// The home before the computer answered, access denied, with this Mac's
    /// bridge in [startup] and the project list in [projects].
    Future<StreamController<LocalBridgeStartupState>> pumpUnconfirmed(
      WidgetTester tester, {
      required LocalBridgeStartupState startup,
      required ProjectListState projects,
    }) async {
      whenListen(
        fileAccess,
        const Stream<FileAccessState>.empty(),
        initialState: FileAccessState.denied,
      );
      whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: true));
      whenListen(projectList, const Stream<ProjectListState>.empty(), initialState: projects);
      final startups = StreamController<LocalBridgeStartupState>();
      addTearDown(startups.close);
      final startupCubit = _MockLocalBridgeStartupCubit();
      whenListen(startupCubit, startups.stream, initialState: startup);
      await pumpPage(
        tester,
        settle: false,
        extraProviders: [
          ...recoveryProviders(),
          BlocProvider<LocalBridgeStartupCubit>.value(value: startupCubit),
        ],
      );
      await tester.pump(const Duration(seconds: 1));
      return startups;
    }

    void expectNeutral() {
      expect(checking, findsOneWidget);
      expect(find.byType(PregoActivityIndicator), findsOneWidget);
      expect(placeholder, findsNothing);
      expect(panel, findsNothing);
      expect(toggle, findsNothing);
      expect(find.byKey(const Key("desktop-file-access-card")), findsNothing);
    }

    for (final (name, startup, projects) in [
      ("the computer has not answered", LocalBridgeStartupState.settled, const ProjectListState.loaded(projects: [])),
      (
        "this Mac's new bridge starts",
        LocalBridgeStartupState.starting,
        const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false),
      ),
      (
        "this Mac's bridge starts again after macOS reopened the app",
        LocalBridgeStartupState.starting,
        const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
      ),
    ]) {
      testWidgets("only a spinner shows while $name, then the setup", (tester) async {
        await pumpUnconfirmed(tester, startup: startup, projects: projects);
        expectNeutral();

        whenListen(
          projectList,
          const Stream<ProjectListState>.empty(),
          initialState: const ProjectListState.loaded(projects: []),
        );
        homeStates.add(
          const SesoriHomeState.firstRun(
            eligibleHarnesses: [
              SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
            ],
            setup: SesoriFirstRunSetup.idle(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(checking, findsNothing);
        expect(find.byType(SesoriFirstRunView), findsOneWidget);
      });
    }

    testWidgets("a slow bridge start says so, and a failed one offers its recovery", (tester) async {
      final startups = await pumpUnconfirmed(
        tester,
        startup: LocalBridgeStartupState.starting,
        projects: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false),
      );
      final line = find.text("Still starting this computer's bridge…");
      double lineOpacity() => tester
          .widget<FadeTransition>(find.ancestor(of: line, matching: find.byType(FadeTransition)).first)
          .opacity
          .value;
      expect(lineOpacity(), 0);
      await tester.pump(const Duration(seconds: 10));
      await tester.pump(const Duration(seconds: 1));
      expect(lineOpacity(), 1);

      startups.add(LocalBridgeStartupState.settled);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(checking, findsNothing);
      expect(find.text("Start the bridge"), findsOneWidget);
    });
  });

  testWidgets("a composer tap before the computer answers says what it waits for", (tester) async {
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: false));
    await pumpPage(tester, settle: false);
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byKey(SesoriChatPlaceholder.composerKey));
    await tester.pump();
    expect(find.text("Waiting for your computer…"), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets("while Sesori loads, a lost computer says so in the chat, keeping its shape", (tester) async {
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: false));
    whenListen(
      projectList,
      const Stream<ProjectListState>.empty(),
      initialState: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
    );
    await pumpPage(tester, extraProviders: recoveryProviders());

    expect(placeholder, findsOneWidget);
    expect(find.byType(DesktopDisconnectedStatus), findsOneWidget);
    expect(find.text("Start the bridge"), findsOneWidget);
    expect(find.byKey(SesoriChatPlaceholder.composerKey), findsOneWidget);
    expect(chat, findsNothing);

    await tester.tap(find.byKey(SesoriChatPlaceholder.composerKey));
    await tester.pump();
    expect(find.text("Your computer is offline. This works again once it's back."), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  for (final (name, offline, note) in [
    ("while Sesori loads", false, "Waiting for your computer…"),
    ("with the computer offline", true, "Your computer is offline. This works again once it's back."),
  ]) {
    testWidgets("$name, the profile menu, the panel and its toggle keep their places, and what waits says why", (
      tester,
    ) async {
      // A cold start: the profiles are not known yet.
      whenListen(
        switcher,
        const Stream<ProfileSwitcherState>.empty(),
        initialState: const ProfileSwitcherState.unavailable(),
      );
      whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: false));
      if (offline) {
        whenListen(
          projectList,
          const Stream<ProjectListState>.empty(),
          initialState: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
        );
      }
      await pumpPage(tester, extraProviders: recoveryProviders(), settle: false);
      await tester.pump(const Duration(seconds: 1));

      expect(placeholder, findsOneWidget);
      expect(panel, findsOneWidget);
      expect(toggle, findsOneWidget);

      // The profile menu opens with New profile, which says why it waits
      // rather than opening a page that would wait too.
      await tester.tap(find.byKey(const Key("desktop-sesori-profile-switcher")));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const ValueKey("desktop-sesori-profile-new")));
      await tester.pump();
      expect(find.text(note), findsOneWidget);
      expect(newProfileOpens, 0);
      await tester.pump(const Duration(seconds: 10));

      await tester.tap(find.byKey(const Key("desktop-sesori-tab-agents")));
      await tester.pump();
      expect(find.text(note), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));

      // The toggle works as ever.
      await tester.tap(toggle);
      await tester.pump(const Duration(seconds: 1));
      verify(
        () => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 400, hidden: true)),
      ).called(1);
    });
  }

  testWidgets("a profile menu opened offline lets New profile through once the computer is back", (tester) async {
    whenListen(
      switcher,
      const Stream<ProfileSwitcherState>.empty(),
      initialState: const ProfileSwitcherState.unavailable(),
    );
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: false));
    final projectStates = StreamController<ProjectListState>.broadcast();
    addTearDown(projectStates.close);
    whenListen(
      projectList,
      projectStates.stream,
      initialState: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
    );
    await pumpPage(tester, extraProviders: recoveryProviders(), settle: false, asOnDesktop: true);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key("desktop-sesori-profile-switcher")));
    await tester.pump(const Duration(seconds: 1));

    // The computer comes back and Sesori's chat loads under the open menu.
    projectStates.add(const ProjectListState.loaded(projects: []));
    homeStates.add(const SesoriHomeState.chat(profile: profile, counts: null));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byKey(const ValueKey("desktop-sesori-profile-new")));
    await tester.pump();
    expect(find.text("Your computer is offline. This works again once it's back."), findsNothing);
    expect(newProfileOpens, 1);
    await tester.pumpAndSettle();
  });

  /// The chat's opening reports where Sesori's ring sits.
  Future<void> reportRing(WidgetTester tester, {required SesoriRingPlace place}) async {
    if (SesoriRingHost.reporterOf(tester.element(find.byKey(const Key("orchestrator-chat")).last))
        case final reportOpening?) {
      reportOpening(
        report: SesoriOpeningReport(sessionId: "orchestrator", place: place, speaking: false),
      );
    }
    await tester.pump();
    await tester.pump();
  }

  double switcherLeft(WidgetTester tester) =>
      tester.getTopLeft(find.byKey(const Key("desktop-sesori-profile-switcher")).last).dx;
  const dockWidth = SesoriRingHost.dockedDiameter + PregoSpacing.md;

  testWidgets("on a first run, the profile switcher starts the toolbar until the ring docks, then makes room", (
    tester,
  ) async {
    openingDone = false;
    await pumpPage(tester);
    final start = switcherLeft(tester);
    await reportRing(tester, place: SesoriRingPlace.centred);
    await tester.pump(const Duration(seconds: 1));
    expect(switcherLeft(tester), start);
    expect(tester.getRect(find.byType(PregoPresence)).size, const Size.square(SesoriRingHost.centredDiameter));

    // The user's first send marks the opening done, then the ring flies.
    doneSessions.add("orchestrator");
    await tester.pump();
    expect(switcherLeft(tester), start);
    await reportRing(tester, place: SesoriRingPlace.docked);
    await tester.pump(PregoMotion.slow ~/ 2);
    expect(switcherLeft(tester), inExclusiveRange(start, start + dockWidth));

    await tester.pump(PregoMotion.slow);
    expect(switcherLeft(tester), start + dockWidth);
    final ring = tester.getRect(find.byType(PregoPresence));
    expect(ring.size, const Size.square(SesoriRingHost.dockedDiameter));
    expect(ring.left, start);
  });

  /// How opaque the profile switcher shows, through every fade above it.
  double switcherOpacity(WidgetTester tester) => tester
      .widgetList(
        find.ancestor(
          of: find.byKey(const Key("desktop-sesori-profile-switcher")).last,
          matching: find.byWidgetPredicate((_) => true),
        ),
      )
      .fold(
        1,
        (product, widget) => switch (widget) {
          Opacity(:final opacity) => product * opacity,
          FadeTransition(:final opacity) => product * opacity.value,
          _ => product,
        },
      );

  testWidgets("on a first run whose flag is read late, the title never shows anywhere but its final place", (
    tester,
  ) async {
    openingDone = false;
    openingRead = const Duration(milliseconds: 150);
    await pumpPage(tester, settle: false);
    final seen = <double>[];
    for (var i = 0; i < 20; i++) {
      if (switcherOpacity(tester) > 0) seen.add(switcherLeft(tester));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpAndSettle();

    final end = switcherLeft(tester);
    expect(switcherOpacity(tester), 1);
    expect(seen, isNotEmpty);
    expect(seen, everyElement(end));
  });

  testWidgets("switching between two first-run chats never shows the title anywhere but its final place", (
    tester,
  ) async {
    const side = SesoriProfileSummary(
      id: "side",
      name: "Side",
      pluginId: "codex",
      openCount: 0,
      agentCount: 0,
      skillCount: 0,
      orchestrator: SesoriOrchestratorSummary(
        agentId: "sesori",
        projectId: "project-1",
        sessionNumber: 2,
        sessionId: "side-orchestrator",
      ),
    );
    openingDone = false;
    openingRead = const Duration(milliseconds: 150);
    await pumpPage(tester, settle: false);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final main = switcherLeft(tester);

    homeStates.add(const SesoriHomeState.chat(profile: side, counts: null));
    final seen = <double>[];
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (switcherOpacity(tester) > 0) seen.add(switcherLeft(tester));
    }
    await tester.pumpAndSettle();

    expect(find.text("Side"), findsOneWidget);
    expect(switcherLeft(tester), main);
    expect(seen, everyElement(main));
  });

  testWidgets("a first-run chat the user finishes as it fades out comes back with its dock open, unmoving", (
    tester,
  ) async {
    const side = SesoriProfileSummary(
      id: "side",
      name: "Side",
      pluginId: "codex",
      openCount: 0,
      agentCount: 0,
      skillCount: 0,
      orchestrator: SesoriOrchestratorSummary(
        agentId: "sesori",
        projectId: "project-1",
        sessionNumber: 2,
        sessionId: "side-orchestrator",
      ),
    );
    openingDone = false;
    await pumpPage(tester, settle: false);
    await tester.pumpAndSettle();
    final collapsed = switcherLeft(tester);

    homeStates.add(const SesoriHomeState.chat(profile: side, counts: null));
    await tester.pump(const Duration(milliseconds: 50));
    // Main's first turn ends its opening while it fades out.
    doneSessions.add("orchestrator");
    await tester.pumpAndSettle();

    homeStates.add(const SesoriHomeState.chat(profile: profile, counts: null));
    await tester.pump();
    final seen = <double>[];
    for (var i = 0; i < 20; i++) {
      // Main's transcript shows with its ring docked.
      if (i == 2) await reportRing(tester, place: SesoriRingPlace.docked);
      await tester.pump(const Duration(milliseconds: 16));
      if (switcherOpacity(tester) > 0) seen.add(switcherLeft(tester));
    }

    expect(seen, isNotEmpty);
    expect(seen, everyElement(collapsed + dockWidth));
  });

  testWidgets("a chat whose opening is done keeps the dock open from the first frame, so nothing moves", (
    tester,
  ) async {
    await pumpPage(tester, settle: false);
    final first = switcherLeft(tester);

    // The opening's flag is read, then the transcript loads with the ring docked.
    await tester.pump();
    expect(switcherLeft(tester), first);
    await reportRing(tester, place: SesoriRingPlace.docked);
    await tester.pump(const Duration(milliseconds: 100));

    expect(switcherLeft(tester), first);
    expect(tester.getRect(find.byType(PregoPresence)).left + dockWidth, first);
  });

  testWidgets("at the window's minimum width, the docked ring leads the profile switcher in the toolbar", (
    tester,
  ) async {
    await pumpPage(tester, width: WindowBoundsService.minimumSize.width);
    // The chat's opening reports the ring docked, as a chat the user acted in does.
    await reportRing(tester, place: SesoriRingPlace.docked);

    expect(tester.takeException(), isNull);
    final ring = tester.getRect(find.byType(PregoPresence));
    expect(ring.size, const Size.square(SesoriRingHost.dockedDiameter));
    final switcher = tester.getRect(find.byKey(const Key("desktop-sesori-profile-switcher")));
    expect(ring.right, lessThanOrEqualTo(switcher.left));
    expect(ring.center.dy, closeTo(switcher.center.dy, 1));
  });

  testWidgets("once Sesori's chat is live, the profile menu's New profile opens it", (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("desktop-sesori-profile-switcher")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("desktop-sesori-profile-new")));
    await tester.pumpAndSettle();
    expect(newProfileOpens, 1);
  });

  testWidgets("once Sesori's chat has loaded, a lost computer keeps the chat, with recovery docked under it", (
    tester,
  ) async {
    whenListen(
      projectList,
      const Stream<ProjectListState>.empty(),
      initialState: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
    );
    await pumpPage(tester, extraProviders: recoveryProviders());

    expect(chat, findsOneWidget);
    expect(find.byType(DesktopDisconnectedStatus), findsNothing);
    expect(find.byType(DesktopBridgeRecoveryCard), findsOneWidget);
  });

  testWidgets("recovery docks under a kept chat by growing in, so the chat eases rather than jumps", (tester) async {
    whenListen(
      projectList,
      const Stream<ProjectListState>.empty(),
      initialState: const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true),
    );
    final bridgeStates = StreamController<BridgeControlState>();
    addTearDown(bridgeStates.close);
    whenListen(bridgeControl, bridgeStates.stream, initialState: _bridgeControlState);
    await pumpPage(tester, extraProviders: recoveryProviders());
    final before = tester.getSize(chat).height;

    // The crash retries give up: the card has something to say.
    bridgeStates.add(
      const BridgeControlState(
        stoppingCommandCount: 0,
        trayAvailability: SystemTrayAvailability.available,
        activity: BridgeControlActivity.idle,
        statusLabel: "Bridge: Stopped after repeated crashes",
        statusDetail: null,
        processState: BridgeProcessCrashGiveUp(exitCode: 1, crashCount: 6),
        desiredState: BridgeProcessDesiredState.on,
        toggleTarget: BridgeProcessDesiredState.off,
        launchAtLoginEnabled: false,
        controlStatus: BridgeControlStatus.offline,
        updateState: DesktopUpdateManagedBySystem(),
        otherBridgeSurvived: false,
      ),
    );
    final dock = find.descendant(of: find.byType(DesktopBridgeRecoveryCard), matching: find.byType(AnimatedSize)).first;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    final firstFrame = tester.getSize(chat).height;
    await tester.pump(const Duration(milliseconds: 60));
    final midway = tester.getSize(chat).height;
    final dockMidway = tester.getSize(dock).height;
    await tester.pumpAndSettle();
    final after = tester.getSize(chat).height;
    final dockFull = tester.getSize(dock).height;

    expect(find.byKey(const Key("desktop-bridge-recovery")), findsOneWidget);
    expect(after, lessThan(before - 40));
    // Neither a jump on the first frame nor a stall: the dock grows and the
    // chat shrinks a bit at a time.
    expect(before - firstFrame, lessThan((before - after) / 2));
    expect(dockMidway, allOf(greaterThan(0), lessThan(dockFull)));
    expect(midway, allOf(lessThan(before), greaterThan(after)));
  });

  testWidgets("asks for Full Disk Access under the connected chat, below the page rather than over it", (
    tester,
  ) async {
    whenListen(
      fileAccess,
      const Stream<FileAccessState>.empty(),
      initialState: FileAccessState.denied,
    );
    await pumpPage(tester);

    final card = find.byKey(const Key("desktop-file-access-card"));
    expect(card, findsOneWidget);
    expect(find.text("Open System Settings"), findsOneWidget);
    expect(find.textContaining("Choose Full Disk Access, press + under the list and choose Sesori"), findsOneWidget);
    // Docked: the chat ends where the card's band starts, so the composer stays clear.
    expect(tester.getRect(chat).bottom, lessThanOrEqualTo(tester.getRect(card).top));
  });

  testWidgets("asks nothing about Full Disk Access while the page still loads", (tester) async {
    whenListen(
      fileAccess,
      const Stream<FileAccessState>.empty(),
      initialState: FileAccessState.denied,
    );
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: false));
    await pumpPage(tester, settle: false);
    final card = find.byKey(const Key("desktop-file-access-card"));
    expect(placeholder, findsOneWidget);
    expect(card, findsNothing);

    homeStates.add(const SesoriHomeState.chat(profile: profile, counts: null));
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
  });

  for (final (name, state) in [
    (
      "access is granted",
      FileAccessState.granted,
    ),
    (
      "the user said not now",
      FileAccessState.dismissed,
    ),
  ]) {
    testWidgets("leaves the connected chat the whole page once $name", (tester) async {
      whenListen(fileAccess, const Stream<FileAccessState>.empty(), initialState: state);
      await pumpPage(tester);

      expect(find.byKey(const Key("desktop-file-access-card")), findsNothing);
      expect(tester.getRect(chat).bottom, 800);
    });
  }

  testWidgets("restores the panel's width, hidden state and tab beside the chat", (tester) async {
    when(repository.readSidePanelLayout).thenAnswer(
      (_) async => const DesktopSidePanelLayout(width: 420, tab: DesktopSidePanelTab.calendar),
    );
    await pumpPage(tester);
    expect(tester.getSize(panel).width, 420);
    expect(chatWidth(tester), 1200 - 420);
    expect(find.byType(SesoriCalendarView).hitTestable(), findsOneWidget);
    expect(find.byType(SesoriInboxView).hitTestable(), findsNothing);
    // The connection pill keeps clear of the panel.
    expect(cover.coverage.value, (width: 420.0, shown: 1.0));

    when(repository.readSidePanelLayout).thenAnswer((_) async => const DesktopSidePanelLayout(hidden: true));
    await tester.pumpWidget(const SizedBox());
    await pumpPage(tester);
    expect(panel.hitTestable(), findsNothing);
    expect(chatWidth(tester), 1200);
  });

  testWidgets("dragging the edge resizes as the pointer moves and saves once on release", (tester) async {
    await pumpPage(tester);
    final gesture = await tester.startGesture(tester.getCenter(resize), kind: PointerDeviceKind.mouse);
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    expect(tester.getSize(panel).width, 460);
    expect(chatWidth(tester), 1200 - 460);
    verifyNever(() => repository.writeSidePanelLayout(layout: any(named: "layout")));
    await gesture.up();
    await tester.pumpAndSettle();
    verify(() => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 460))).called(1);
  });

  testWidgets("the Inbox tab says waiting from an older bridge and unread from one that keeps read state", (
    tester,
  ) async {
    await pumpPage(tester);
    expect(find.bySemanticsLabel("Inbox, 3 waiting"), findsOneWidget);

    homeStates.add(
      const SesoriHomeState.chat(
        profile: profile,
        counts: InboxCounts(profileId: "main", questions: 2, todos: 1, unread: 1),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel("Inbox, 1 unread"), findsOneWidget);
    expect(find.bySemanticsLabel("Inbox, 3 waiting"), findsNothing);
  });

  testWidgets("a drag far past the minimum hides the panel; the toggle restores the width it began from", (
    tester,
  ) async {
    await pumpPage(tester);
    final gesture = await tester.startGesture(tester.getCenter(resize), kind: PointerDeviceKind.mouse);
    await gesture.moveBy(const Offset(200, 0));
    await tester.pump();
    // Squeezed to the minimum on the way, it slides out from there.
    expect(tester.getSize(panel).width, DesktopSidePanelCubit.minWidth);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(panel.hitTestable(), findsNothing);
    expect(chatWidth(tester), 1200);
    verify(
      () => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 400, hidden: true)),
    ).called(1);
    expect(find.byKey(const Key("desktop-sesori-panel-waiting")), findsOneWidget);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, 400);
    expect(chatWidth(tester), 800);
  });

  testWidgets("the toggle slides the panel away while the chat widens with it, and saves", (tester) async {
    await pumpPage(tester);
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    // Mid-slide, the chat has taken part of the panel's room.
    expect(chatWidth(tester), inExclusiveRange(800, 1200));
    expect(tester.getTopLeft(panel).dx, inExclusiveRange(800, 1200));
    await tester.pumpAndSettle();
    expect(chatWidth(tester), 1200);
    verify(
      () => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 400, hidden: true)),
    ).called(1);
  });

  testWidgets("picking a tab shows it and saves it", (tester) async {
    await pumpPage(tester);
    expect(find.byType(SesoriInboxView), findsOneWidget);
    await tester.tap(find.byKey(const Key("desktop-sesori-tab-calendar")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriCalendarView).hitTestable(), findsOneWidget);
    verify(
      () => repository.writeSidePanelLayout(
        layout: const DesktopSidePanelLayout(width: 400, tab: DesktopSidePanelTab.calendar),
      ),
    ).called(1);
  });

  group("the command palette's page commands", () {
    const side = SesoriProfileSummary(
      id: "side",
      name: "Side",
      pluginId: "codex",
      openCount: 3,
      agentCount: 0,
      skillCount: 0,
      orchestrator: SesoriOrchestratorSummary(
        agentId: "sesori",
        projectId: "project-2",
        sessionNumber: 1,
        sessionId: "side-orchestrator",
      ),
    );
    List<(DesktopCommandSection, String)> listed() => [
      for (final command in pageCommands.current) (command.section, command.label),
    ];
    void run(String label) => pageCommands.current.singleWhere((command) => command.label == label).run();

    setUp(
      () => whenListen(
        switcher,
        const Stream<ProfileSwitcherState>.empty(),
        initialState: const ProfileSwitcherState.ready(profiles: [profile, side], openProfileId: "main"),
      ),
    );

    testWidgets("list the panel's tabs, the roster's agents and the other profiles", (tester) async {
      await pumpPage(tester);
      expect(listed(), [
        (DesktopCommandSection.panel, "Inbox"),
        (DesktopCommandSection.panel, "Calendar"),
        (DesktopCommandSection.panel, "Agents"),
        (DesktopCommandSection.agents, "SEO"),
        (DesktopCommandSection.profiles, "Side"),
      ]);
    });

    testWidgets("list the PRs tab only while the profile has pull requests", (tester) async {
      whenListen(
        pullRequests,
        const Stream<SesoriPullRequestsState>.empty(),
        initialState: const SesoriPullRequestsState.loaded(pullRequests: [_pullRequest]),
      );
      await pumpPage(tester);
      expect(listed(), contains((DesktopCommandSection.panel, "PRs")));
    });

    testWidgets("open a tab, an agent's page in the panel and another profile", (tester) async {
      when(() => switcher.select(profileId: "side")).thenAnswer((_) async {});
      await pumpPage(tester);

      run("Calendar");
      await tester.pumpAndSettle();
      expect(find.byType(SesoriCalendarView).hitTestable(), findsOneWidget);

      run("SEO");
      await tester.pumpAndSettle();
      expect(find.descendant(of: panel, matching: find.byType(SesoriAgentView)), findsOneWidget);

      run("Side");
      verify(() => switcher.select(profileId: "side")).called(1);
    });

    testWidgets("reveal a hidden panel at the picked tab", (tester) async {
      await pumpPage(tester);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(panel.hitTestable(), findsNothing);

      run("Calendar");
      await tester.pumpAndSettle();
      expect(find.byType(SesoriCalendarView).hitTestable(), findsOneWidget);
    });

    testWidgets("keep only the tabs that show over the chat on a page too narrow for the panel", (tester) async {
      await pumpPage(tester, width: 600);
      expect(listed().where((entry) => entry.$1 == DesktopCommandSection.panel), [
        (DesktopCommandSection.panel, "Inbox"),
      ]);
    });

    testWidgets("go once the chat leaves", (tester) async {
      await pumpPage(tester);
      expect(pageCommands.current, isNotEmpty);
      homeStates.add(const SesoriHomeState.loadFailed());
      await tester.pumpAndSettle();
      expect(pageCommands.current, isEmpty);
    });
  });

  testWidgets("a page too narrow for the chat and the panel hides it without changing the saved choice", (
    tester,
  ) async {
    await pumpPage(tester, width: 600);
    expect(panel.hitTestable(), findsNothing);
    expect(chatWidth(tester), 600);
    expect(tester.widget<IconButton>(toggle).onPressed, isNull);
    verifyNever(() => repository.writeSidePanelLayout(layout: any(named: "layout")));

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).width, 400);
  });

  testWidgets("a profile switch stops counting the chat fading out as seen", (tester) async {
    await pumpPage(tester);
    expect(chatVisible, {"orchestrator": true});

    homeStates.add(
      const SesoriHomeState.chat(
        profile: SesoriProfileSummary(
          id: "side",
          name: "Side",
          pluginId: "codex",
          openCount: 0,
          agentCount: 0,
          skillCount: 0,
          orchestrator: SesoriOrchestratorSummary(
            agentId: "sesori",
            projectId: "project-2",
            sessionNumber: 1,
            sessionId: "side-orchestrator",
          ),
        ),
        counts: null,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(chatVisible, {"orchestrator": false, "side-orchestrator": true});
    await tester.pumpAndSettle();
  });

  testWidgets("an agent's page opens in the panel, beside the chat", (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("desktop-sesori-tab-agents")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-agent-seo")));
    await tester.pumpAndSettle();

    expect(find.descendant(of: panel, matching: find.byType(SesoriAgentView)), findsOneWidget);
    // The chat stays beside the panel, at its width.
    expect(chatWidth(tester), 800);
  });

  testWidgets("Sesori's work list opens read-only in the Agents tab, beside the chat", (tester) async {
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("desktop-sesori-tab-agents")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-agents-sesori-work")));
    await tester.pumpAndSettle();

    expect(find.descendant(of: panel, matching: find.byType(SesoriWorkView)), findsOneWidget);
    expect(find.descendant(of: panel, matching: find.text("Plan the launch")), findsOneWidget);
    expect(chatWidth(tester), 800);
  });

  testWidgets("the Pull requests tab shows once the profile has pull requests, and opens them", (tester) async {
    final states = StreamController<SesoriPullRequestsState>();
    addTearDown(states.close);
    whenListen(
      pullRequests,
      states.stream,
      initialState: const SesoriPullRequestsState.loaded(pullRequests: []),
    );
    await pumpPage(tester);
    final tab = find.byKey(const Key("desktop-sesori-tab-pullRequests"));
    expect(tab, findsNothing);

    states.add(
      const SesoriPullRequestsState.loaded(
        pullRequests: [_pullRequest],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(tab);
    await tester.pumpAndSettle();
    expect(find.byType(SesoriPullRequestsView).hitTestable(), findsOneWidget);
    expect(find.text("Fix the footer"), findsOneWidget);

    // The last one ending leaves the selected tab in place.
    states.add(const SesoriPullRequestsState.loaded(pullRequests: []));
    await tester.pumpAndSettle();
    expect(tab, findsOneWidget);
    await tester.tap(find.byKey(const Key("desktop-sesori-tab-agents")));
    await tester.pumpAndSettle();
    expect(tab, findsNothing);
  });

  testWidgets("the Pull requests tab gives way to the Inbox when another profile without any opens", (tester) async {
    final states = StreamController<SesoriPullRequestsState>();
    addTearDown(states.close);
    whenListen(
      pullRequests,
      states.stream,
      initialState: const SesoriPullRequestsState.loaded(pullRequests: [_pullRequest]),
    );
    await pumpPage(tester);
    final tab = find.byKey(const Key("desktop-sesori-tab-pullRequests"));
    await tester.tap(tab);
    await tester.pumpAndSettle();
    expect(find.byType(SesoriPullRequestsView).hitTestable(), findsOneWidget);

    states.add(const SesoriPullRequestsState.loading(showedTab: true));
    await tester.pumpAndSettle();
    states.add(const SesoriPullRequestsState.loaded(pullRequests: []));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriInboxView).hitTestable(), findsOneWidget);
    expect(tab, findsNothing);
  });

  testWidgets("a restored Pull requests tab opens the Inbox for a profile without any", (tester) async {
    when(
      repository.readSidePanelLayout,
    ).thenAnswer((_) async => const DesktopSidePanelLayout(width: 400, tab: DesktopSidePanelTab.pullRequests));
    await pumpPage(tester);
    expect(find.byType(SesoriInboxView).hitTestable(), findsOneWidget);
    expect(find.byKey(const Key("desktop-sesori-tab-pullRequests")), findsNothing);

    // A hidden panel stays hidden, its tab set to Questions.
    when(repository.readSidePanelLayout).thenAnswer(
      (_) async => const DesktopSidePanelLayout(width: 400, hidden: true, tab: DesktopSidePanelTab.pullRequests),
    );
    await tester.pumpWidget(const SizedBox());
    await pumpPage(tester);
    expect(panel.hitTestable(), findsNothing);
    expect(chatWidth(tester), 1200);
    verify(
      () => repository.writeSidePanelLayout(layout: const DesktopSidePanelLayout(width: 400, hidden: true)),
    ).called(1);
  });

  testWidgets("a talk in the chat opens the agent's page in the panel, revealing it", (tester) async {
    when(repository.readSidePanelLayout).thenAnswer((_) async => const DesktopSidePanelLayout(hidden: true));
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("talk-with-seo")));
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.byType(SesoriAgentView)).hitTestable(), findsOneWidget);
    expect(chatWidth(tester), 1200 - 360);

    // Again, with the page already open, it stays the one page over the list.
    await tester.tap(find.byKey(const Key("talk-with-seo")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriAgentView, skipOffstage: false), findsOneWidget);
    expect(find.byType(SesoriAgentsPage, skipOffstage: false), findsOneWidget);
  });

  /// Drags a mouse from the start of [text] to its middle, returning what the
  /// page selection then holds.
  Future<String?> dragAcross(WidgetTester tester, Finder text) async {
    final rect = tester.getRect(text);
    final gesture = await tester.startGesture(rect.centerLeft + const Offset(2, 0), kind: PointerDeviceKind.mouse);
    await tester.pump();
    // To the middle, so the selection ends within a word.
    for (var i = 1; i <= 10; i++) {
      await gesture.moveTo(rect.centerLeft + Offset(rect.width * i / 20, 0));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    // Nested areas join the outermost one, which holds the selection.
    final areas = find.ancestor(of: text, matching: find.byType(PregoReadableSelectionArea));
    return tester
        .stateList<PregoReadableSelectionAreaState>(areas)
        .map((area) => area.selectedText)
        .firstWhere((selected) => selected != null, orElse: () => null);
  }

  testWidgets(
    "the placeholder's composer hint joins no selection, as the live composer's does not, and its status still does",
    (tester) async {
      whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loadFailed());
      await pumpPage(tester, asOnDesktop: true);

      final hint = find.descendant(of: find.byKey(SesoriChatPlaceholder.composerKey), matching: find.byType(Text));
      expect(await dragAcross(tester, hint), isNull);
      expect(await dragAcross(tester, find.text("Couldn't load Sesori from your computer.")), isNotNull);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    "a drag selects part of a To-do's row, its details and another tab's text, and a click still opens the row",
    (tester) async {
      whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
      await pumpPage(tester, asOnDesktop: true);
      await tester.tap(find.byKey(const Key("desktop-sesori-tab-inbox")));
      await tester.pumpAndSettle();

      final row = find.byKey(const Key("sesori-todo-dns"));
      expect(
        await dragAcross(tester, find.descendant(of: row, matching: find.text("Add a DNS record"))),
        "Add a ",
      );

      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.descendant(of: panel, matching: find.byType(SesoriTodoPage)).hitTestable(), findsOneWidget);
      // The list under the To-do joins no selection.
      expect(await dragAcross(tester, find.textContaining("Open Cloudflare", findRichText: true)), "Open Cl");

      // Another tab's text, as the calendar's.
      await tester.tap(find.byKey(const Key("desktop-sesori-tab-calendar")));
      await tester.pumpAndSettle();
      expect(await dragAcross(tester, find.text("Couldn't load the calendar.")), "Couldn't load the calen");
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets("a To-do left open behind another tab knows it is out of sight", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester, asOnDesktop: true);
    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    await tester.pumpAndSettle();
    bool isShown() => TickerMode.valuesOf(tester.element(find.byType(SesoriTodoDetail, skipOffstage: false))).enabled;
    expect(isShown(), isTrue);

    await tester.tap(find.byKey(const Key("desktop-sesori-tab-calendar")));
    await tester.pumpAndSettle();
    expect(isShown(), isFalse, reason: "a change there stays unread");

    await tester.tap(find.byKey(const Key("desktop-sesori-tab-inbox")));
    await tester.pumpAndSettle();
    expect(isShown(), isTrue);
  });

  testWidgets(
    "a To-do's list still selects, and offers Copy, after the To-do opened over it and closed",
    (tester) async {
      whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
      await pumpPage(tester, asOnDesktop: true);
      await tester.tap(find.byKey(const Key("desktop-sesori-tab-inbox")));
      await tester.pumpAndSettle();
      final row = find.byKey(const Key("sesori-todo-dns"));
      final title = find.descendant(of: row, matching: find.text("Add a DNS record"));
      expect(await dragAcross(tester, title), "Add a ");

      await tester.tap(row);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(SesoriTodoPage))).pop();
      await tester.pumpAndSettle();

      // Covering the list and showing it again used to leave its selection
      // throwing on every press and drag, with no Copy in the menu.
      expect(await dragAcross(tester, title), "Add a ");
      // The panel's area, which holds the selection.
      final area = tester.state<SelectionAreaState>(
        find.ancestor(of: title, matching: find.byType(SelectionArea)).first,
      );
      expect(
        area.selectableRegion.contextMenuButtonItems.map((item) => item.type),
        contains(ContextMenuButtonType.copy),
      );
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    "a drag selects part of an agent's row and a pull request's row, and a click still opens them",
    (tester) async {
      whenListen(
        pullRequests,
        const Stream<SesoriPullRequestsState>.empty(),
        initialState: const SesoriPullRequestsState.loaded(pullRequests: [_pullRequest]),
      );
      await pumpPage(tester, asOnDesktop: true);
      await tester.tap(find.byKey(const Key("desktop-sesori-tab-agents")));
      await tester.pumpAndSettle();
      final agentRow = find.byKey(const Key("sesori-agent-seo"));
      expect(await dragAcross(tester, find.descendant(of: agentRow, matching: find.text("idle · Codex"))), "idle ·");
      await tester.tap(agentRow);
      await tester.pumpAndSettle();
      expect(find.descendant(of: panel, matching: find.byType(SesoriAgentView)), findsOneWidget);

      // The pull request's details open over the page.
      await tester.tap(find.byKey(const Key("desktop-sesori-tab-pullRequests")));
      await tester.pumpAndSettle();
      final pullRequestRow = find.byKey(Key("sesori-pull-request-${sesoriPullRequestKey(pullRequest: _pullRequest)}"));
      expect(
        await dragAcross(tester, find.descendant(of: pullRequestRow, matching: find.text("Fix the footer"))),
        "Fix the",
      );
      await tester.tap(pullRequestRow);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("sesori-pull-request-open-on-github")).hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets(
    "leaving the Inbox tab while it lists questions throws nothing, and its rows still take clicks after",
    (tester) async {
      whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withQuestions);
      await pumpPage(tester, asOnDesktop: true);
      final card = find.byKey(const Key("sesori-question-q0"));
      // Its text joins the panel's selection.
      expect(await dragAcross(tester, find.descendant(of: card, matching: find.text("Title of q0"))), "Title ");

      // Hiding the tab used to take its rows' selection container away, which
      // Flutter's keep-alive in the list's rows threw on.
      await tester.tap(find.byKey(const Key("desktop-sesori-tab-calendar")));
      await tester.pumpAndSettle();
      expect(card.hitTestable(), findsNothing);
      await tester.tap(find.byKey(const Key("desktop-sesori-tab-inbox")));
      await tester.pumpAndSettle();

      expect(card.hitTestable(), findsOneWidget);
      expect(await dragAcross(tester, find.descendant(of: card, matching: find.text("Title of q0"))), "Title ");
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets("a To-do opens within the Inbox tab, from its row or from a card in the chat", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("desktop-sesori-tab-inbox")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.byType(SesoriTodoPage)).hitTestable(), findsOneWidget);
    expect(find.text("Refine · Which zone?"), findsOneWidget);
    expect(chatWidth(tester), 800, reason: "the chat stays beside it");

    // From the chat, with the To-do already open, it stays the one page over the list.
    await tester.tap(find.byKey(const Key("asked-about-dns")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoPage, skipOffstage: false), findsOneWidget);
    expect(find.byType(SesoriInboxView, skipOffstage: false), findsOneWidget);
  });

  testWidgets("a card in the chat opens its To-do in the Inbox tab while another tab shows", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    when(repository.readSidePanelLayout).thenAnswer(
      (_) async => const DesktopSidePanelLayout(width: 400, tab: DesktopSidePanelTab.calendar),
    );
    await pumpPage(tester);
    expect(find.byType(SesoriCalendarView).hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(const Key("asked-about-dns")));
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.byType(SesoriTodoPage)).hitTestable(), findsOneWidget);
    expect(find.byType(SesoriInboxView, skipOffstage: false), findsOneWidget, reason: "the list waits behind it");
  });

  testWidgets("an answers card naming one settled To-do opens it read-only in the Inbox tab", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("settled-mx")));
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.byType(SesoriTodoPage)).hitTestable(), findsOneWidget);
    expect(find.text("Add an MX record").hitTestable(), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-refine-mx")), findsNothing, reason: "a closed To-do takes no action");
  });

  testWidgets("an answers card naming a To-do the lists no longer hold says so", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("settled-gone")));
    await tester.pump();
    expect(find.text("This To-do is no longer in your lists"), findsOneWidget);
    expect(find.byType(SesoriTodoPage, skipOffstage: false), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets("a refine card whose To-do the lists no longer hold says so", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("asked-about-gone")));
    await tester.pump();
    expect(find.text("This To-do is no longer in your lists"), findsOneWidget);
    expect(find.byType(SesoriTodoPage, skipOffstage: false), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets("an answers card naming several To-dos shows the Inbox", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("settled-dns-mx")));
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.byType(SesoriInboxView)).hitTestable(), findsOneWidget);
  });

  testWidgets("a page too narrow for the panel shows a card's Inbox over the chat, and a row opens one", (
    tester,
  ) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester, width: 600);
    await tester.tap(find.byKey(const Key("settled-dns-mx")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriInboxView).hitTestable(), findsOneWidget);
    expect(find.descendant(of: panel, matching: find.byType(SesoriInboxView)), findsNothing);

    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
  });

  testWidgets("an answers card naming several To-dos closes a To-do open in the panel to show the list", (
    tester,
  ) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("asked-about-dns")));
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.byType(SesoriTodoPage)).hitTestable(), findsOneWidget);

    await tester.tap(find.byKey(const Key("settled-dns-mx")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoPage, skipOffstage: false), findsNothing);
    expect(find.descendant(of: panel, matching: find.byType(SesoriInboxView)).hitTestable(), findsOneWidget);
  });

  testWidgets("a row in the Inbox over the chat opens over it, even once the page is wide again", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester, width: 600);
    await tester.tap(find.byKey(const Key("settled-dns-mx")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriInboxView).hitTestable(), findsOneWidget);

    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-todo-dns")).hitTestable().first);
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
    expect(find.byType(SesoriTodoPage, skipOffstage: false), findsNothing, reason: "not behind the list, in the panel");
  });

  testWidgets("a card's To-do while the lists still load shows the Inbox rather than calling it gone", (
    tester,
  ) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: const InboxState.loading());
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("asked-about-gone")));
    await tester.pump();
    expect(find.text("This To-do is no longer in your lists"), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_loadingTodos(panel: panel).hitTestable(), findsOneWidget);
  });

  testWidgets("an answers card's To-do the lists still hold open opens read-only", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("settled-dns")));
    await tester.pumpAndSettle();
    expect(find.descendant(of: panel, matching: find.byType(SesoriTodoPage)).hitTestable(), findsOneWidget);
    expect(find.text("This To-do is closed."), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-done-dns")), findsNothing);
  });

  testWidgets("a page too narrow for the panel shows an answers card's Inbox over the chat", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester, width: 600);
    await tester.tap(find.byKey(const Key("answered-gone")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriInboxView).hitTestable(), findsOneWidget);
    expect(find.descendant(of: panel, matching: find.byType(SesoriInboxView)), findsNothing);
  });

  testWidgets("a profile switch takes the Agents tab back to its list", (tester) async {
    final inboxStates = StreamController<InboxState>();
    addTearDown(inboxStates.close);
    whenListen(inbox, inboxStates.stream, initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("desktop-sesori-tab-agents")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-agents-sesori-work")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriWorkView), findsOneWidget);

    inboxStates.add(const InboxState.loading());
    await tester.pumpAndSettle();
    expect(find.byType(SesoriWorkView, skipOffstage: false), findsNothing);
    expect(find.byType(SesoriAgentsPage).hitTestable(), findsOneWidget);
  });

  testWidgets("a profile switch takes the Inbox tab back to its list", (tester) async {
    final inboxStates = StreamController<InboxState>();
    addTearDown(inboxStates.close);
    whenListen(inbox, inboxStates.stream, initialState: _withDns);
    await pumpPage(tester);
    await tester.tap(find.byKey(const Key("asked-about-dns")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoPage), findsOneWidget);

    inboxStates.add(const InboxState.loading());
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoPage, skipOffstage: false), findsNothing);
    expect(_loadingTodos(panel: panel).hitTestable(), findsOneWidget);
  });

  testWidgets("a page too narrow for the panel opens a card's To-do over the chat", (tester) async {
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withDns);
    await pumpPage(tester, width: 600);
    await tester.tap(find.byKey(const Key("asked-about-dns")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
    expect(find.text("Add a DNS record").hitTestable(), findsOneWidget);
    expect(find.byType(SesoriTodoPage), findsNothing, reason: "not in the hidden panel");
  });

  testWidgets("a page too narrow for the panel opens the agent's page over the chat", (tester) async {
    whenListen(
      agent,
      const Stream<AgentDetailState>.empty(),
      initialState: const AgentDetailState.loaded(
        agent: seo,
        projectId: "project-1",
        ai: null,
        account: null,
        canSetModel: false,
        accounts: {},
        harnesses: [],
        activity: SesoriAgentActivity.idle(),
        openItems: [],
        blockedItems: [],
        doneItems: [],
        wakeUps: [],
        pullRequests: [_pullRequest],
        recurring: [],
        skills: SesoriAgentSkills(instructions: null, own: [], shared: []),
        worktrees: [],
      ),
    );
    whenListen(
      pullRequests,
      const Stream<SesoriPullRequestsState>.empty(),
      initialState: const SesoriPullRequestsState.loaded(pullRequests: [_pullRequest]),
    );
    await pumpPage(tester, width: 600);
    await tester.tap(find.byKey(const Key("talk-with-seo")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriAgentView).hitTestable(), findsOneWidget);
    expect(chat.hitTestable(), findsNothing);

    // Its bar starts past the title line's controls, which stay over the page.
    final back = find.bySemanticsLabel("Back");
    expect(tester.getRect(back).left, greaterThanOrEqualTo(DesktopTitleLineInset.clearanceOf(tester.element(back))));
    expect(tester.getRect(find.text("SEO")).left, greaterThan(tester.getRect(back).right));

    // Its Work tab's pull requests open their card there too.
    await tester.tap(find.text("Work"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Fix the footer"));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("sesori-pull-request-stop")), findsOneWidget);
  });

  testWidgets(
    "Cmd/Ctrl+B, which the sidebar answered to, and Option-Cmd/Ctrl+Alt+B both toggle the panel",
    (tester) async {
      await pumpPage(tester);
      final command = defaultTargetPlatform == TargetPlatform.macOS
          ? LogicalKeyboardKey.metaLeft
          : LogicalKeyboardKey.controlLeft;
      Future<void> press({required bool alt}) async {
        await tester.sendKeyDownEvent(command);
        if (alt) await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
        if (alt) await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
        await tester.sendKeyUpEvent(command);
        await tester.pumpAndSettle();
      }

      // Somewhere in the chat holds the focus.
      Focus.of(tester.element(find.text("Talk with SEO"))).requestFocus();
      await tester.pump();
      expect(
        tester.widget<IconButton>(toggle).tooltip,
        contains(command == LogicalKeyboardKey.metaLeft ? "⌘B" : "Ctrl+B"),
      );

      await press(alt: false);
      expect(panel.hitTestable(), findsNothing);
      await press(alt: true);
      expect(panel.hitTestable(), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.linux}),
  );
}

const _dns = SesoriInboxTodo(
  id: "dns",
  title: "Add a DNS record",
  details: "Open Cloudflare",
  summary: null,
  priority: SesoriInboxPriority.high,
  forAgent: null,
  createdAt: 1,
  updatedAt: null,
  question: SesoriInboxTodoQuestion.asked(question: "Which zone?", askedAt: 2),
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

const _doneMx = SesoriInboxTodo(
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
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
);

const _withDns = InboxState.loaded(
  olderPages: InboxOlder.none(),
  olderTodos: InboxOlder.none(),
  filter: InboxFilter.open,
  itemFilter: InboxItemFilter.none,
  waitingPages: [],
  answeredPages: [],
  openTodos: [_dns],
  settledTodos: [_doneMx],
  todoOutcomes: {},
  tracksRead: false,
  handsOver: false,
  handedOverPages: [],
  handedOverTodos: [],
);

SesoriInboxPage _waitingPage({required String id}) => SesoriInboxPage(
  page: PendingPage(
    id: id,
    sessionId: "orchestrator",
    displaySessionId: null,
    title: "Title of $id",
    intro: "Some intro",
    sections: const [],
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
  opening: null,
);

final _withQuestions = InboxState.loaded(
  olderPages: const InboxOlder.none(),
  olderTodos: const InboxOlder.none(),
  filter: InboxFilter.open,
  itemFilter: InboxItemFilter.none,
  waitingPages: [for (var i = 0; i < 8; i++) _waitingPage(id: "q$i")],
  answeredPages: const [],
  openTodos: const [_dns],
  settledTodos: const [],
  todoOutcomes: const {},
  tracksRead: false,
  handsOver: false,
  handedOverPages: const [],
  handedOverTodos: const [],
);

const _pullRequest = SesoriPullRequest(
  watch: SessionPullRequestWatch(
    repository: "octo/site",
    number: 7,
    title: "Fix the footer",
    url: "https://github.com/octo/site/pull/7",
    autoMerge: false,
    status: PullRequestWatchStatus.ready(),
  ),
  owner: SesoriPullRequestOwner.agent(agentId: "seo", name: "SEO"),
  sessionId: "seo-session",
  otherSessionIds: [],
);

class _Repository() extends Mock implements DesktopInstanceRepository;

class _MockSesoriOpeningRepository() extends Mock implements SesoriOpeningRepository;

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit {
  @override
  VoiceSurface todoVoiceSurface({required String todoId}) =>
      VoiceSurface(item: todoId, take: ({required field, required words}) => false, round: () => null);
}

class _MockSesoriFirstSetupCubit() extends MockCubit<SesoriFirstSetupState> implements SesoriFirstSetupCubit;

class _MockPluginManagementCubit() extends MockCubit<PluginManagementState> implements PluginManagementCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockAgentsCubit() extends MockCubit<AgentsState> implements AgentsCubit;

class _MockAgentDetailCubit() extends MockCubit<AgentDetailState> implements AgentDetailCubit;

class _MockCalendarCubit() extends MockCubit<CalendarState> implements CalendarCubit;

class _MockSesoriWorkCubit() extends MockCubit<SesoriWorkState> implements SesoriWorkCubit;

const _sesoriItem = SesoriWorkItem(
  id: "launch",
  name: "Plan the launch",
  summary: null,
  details: null,
  subtasks: [],
  createdAt: 0,
  updatedAt: 0,
  state: SesoriWorkItemState.open(),
);

class _MockSesoriPullRequestsCubit() extends MockCubit<SesoriPullRequestsState> implements SesoriPullRequestsCubit;

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;

class _MockFileAccessCubit() extends MockCubit<FileAccessState> implements FileAccessCubit;

class _MockLocalBridgeStartupCubit() extends MockCubit<LocalBridgeStartupState> implements LocalBridgeStartupCubit;

class _MockBridgeIdentityCubit() extends MockCubit<BridgeIdentityState> implements BridgeIdentityCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit {
  @override
  Future<void> refreshWaitingCounts() async {}
}

const BridgeControlState _bridgeControlState = BridgeControlState(
  stoppingCommandCount: 0,
  trayAvailability: SystemTrayAvailability.available,
  activity: BridgeControlActivity.idle,
  statusLabel: "Bridge: Off",
  statusDetail: null,
  processState: BridgeProcessStopped(),
  desiredState: BridgeProcessDesiredState.off,
  toggleTarget: BridgeProcessDesiredState.on,
  launchAtLoginEnabled: false,
  controlStatus: BridgeControlStatus.offline,
  updateState: DesktopUpdateManagedBySystem(),
  otherBridgeSurvived: false,
);

/// The Inbox in [panel] while it loads: its indicator, centred below
/// the tab strip.
Finder _loadingTodos({required Finder panel}) => find.descendant(
  of: find.descendant(of: panel, matching: find.byType(SesoriInboxView)),
  matching: find.byType(PregoActivityIndicator),
);

class _MockWeeklyAllowanceCubit() extends MockCubit<List<HarnessWeeklyAllowance>> implements WeeklyAllowanceCubit;

WeeklyAllowanceCubit _noWeeklyAllowance() {
  final cubit = _MockWeeklyAllowanceCubit();
  whenListen(cubit, const Stream<List<HarnessWeeklyAllowance>>.empty(), initialState: const <HarnessWeeklyAllowance>[]);
  return cubit;
}
