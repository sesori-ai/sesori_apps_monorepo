import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart" show defaultTargetPlatform;
import "package:flutter/rendering.dart" show RenderParagraph;
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart"
    show
        AppLocalizations,
        BridgeInstall,
        ConnectionBanner,
        HomeComputerButton,
        InboxItemRouteSettings,
        SesoriChatActions,
        SesoriChatPlaceholder,
        SesoriChatSearchHost,
        SesoriFirstRunView,
        SesoriHomeHeader,
        SesoriInboxView,
        SesoriOpeningReport,
        SesoriRingDock,
        SesoriRingHost,
        SesoriRingPlace,
        SesoriTab,
        SesoriTabBar,
        SesoriTodoDetail,
        SettingsGearButton;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart" show testProjectSummary;
import "package:sesori_mobile/features/sesori/onboarding/bridge_onboarding.dart"
    show ConnectArrivalHold, ConnectBridgeChecklist, ConnectSetupSlivers;
import "package:sesori_mobile/features/sesori/sesori_home_screen.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart" show PregoButtonsSolid;
import "package:theme_prego/module_prego.dart"
    show
        PregoActivityIndicator,
        PregoDesignSystem,
        PregoHaloField,
        PregoPresence,
        PregoPresencePhase,
        PregoSkeletonBar,
        TablerRegular;

import "../../helpers/test_helpers.dart"
    show
        StubConnectionOverlayCubit,
        registerDesktopLinkEmailService,
        testDesktopRestartOfferCubit,
        testHostUpdateCubit,
        testSettingsCubit;

class _MockSesoriFirstSetupCubit() extends MockCubit<SesoriFirstSetupState> implements SesoriFirstSetupCubit;

class _MockPluginManagementCubit() extends MockCubit<PluginManagementState> implements PluginManagementCubit {
  this {
    when(() => computer).thenReturn(const OnlyComputer(bridgeId: "bridge"));
  }
}

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit {
  @override
  VoiceSurface todoVoiceSurface({required String todoId}) =>
      VoiceSurface(item: todoId, take: ({required field, required words}) => false, round: () => null);
}

class _MockBridgeIdentityCubit() extends MockCubit<BridgeIdentityState> implements BridgeIdentityCubit;

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit {
  @override
  Future<void> refreshWaitingCounts() async {}
}

class _MockFeedbackPromptCubit() extends MockCubit<FeedbackPromptPresentation> implements FeedbackPromptCubit;

class _MockNotificationRegistrationService() extends Mock implements NotificationRegistrationService;

class _MockSessionRepository() extends Mock implements SessionRepository;

class _MockComposerDraftRepository() extends Mock implements ComposerDraftRepository;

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
  orchestrator: SesoriOrchestratorSummary(
    agentId: "sesori",
    projectId: "project-1",
    sessionNumber: 1,
    sessionId: "orchestrator",
  ),
);

const _settledMx = SesoriInboxTodo(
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

const _withSettledMx = InboxLoaded(
  olderPages: InboxOlder.none(),
  olderTodos: InboxOlder.none(),
  filter: InboxFilter.open,
  itemFilter: InboxItemFilter.none,
  waitingPages: [],
  answeredPages: [],
  openTodos: [],
  settledTodos: [
    _settledMx,
  ],
  todoOutcomes: {},
  tracksRead: false,
  handsOver: false,
  handedOverPages: [],
  handedOverTodos: [],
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

/// Opens the header's three-dot menu, then picks [page] in it.
Future<void> openFromHeaderMenu(WidgetTester tester, {required String page}) async {
  await tester.tap(find.byKey(const Key("sesori-header-more")));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(find.byKey(Key("sesori-header-$page")));
}

void main() {
  late StreamController<SesoriPullRequestsState> pullRequestStates;
  late StreamController<ProjectListState> projectStates;
  late _MockComputerSwitcherCubit computers;
  late _MockBridgeIdentityCubit identity;
  late _MockSesoriFirstSetupCubit firstSetup;
  late _MockPluginManagementCubit management;
  late _MockProfileSwitcherCubit switcher;

  /// The computers the home switched to, by id.
  late List<String> switchedTo;

  /// Whether the chat stub has a message box.
  late bool chatTakesText;
  late StreamController<SesoriHomeState> homeStates;
  late Widget app;
  late _MockSesoriPullRequestsCubit pullRequests;
  late _MockFeedbackPromptCubit feedbackPrompt;
  late _MockNotificationRegistrationService notifications;
  late _MockComposerDraftRepository drafts;

  /// The messages the computer accepted from this phone.
  late StreamController<AcceptedMessage> acceptedMessages;
  late _MockProjectListCubit projects;
  late _MutableConnectionOverlayCubit overlay;
  late _MockInboxCubit inbox;
  late _MockSesoriHomeCubit home;
  late StreamController<void> chatRequests;
  late BehaviorSubject<InboxItemOpenRequest?> inboxItemRequests;
  late SettingsCubit settings;
  late _MockOmnioVoiceSwitchCubit voiceSwitch;

  setUpAll(() => registerFallbackValue(SesoriChatHome()));

  setUp(() {
    registerDesktopLinkEmailService();
    settings = testSettingsCubit(
      account: const AuthUser(
        id: "user-1",
        provider: AuthProvider.google,
        providerUserId: "google-1",
        providerUsername: null,
        email: "ada@example.com",
      ),
    );
    home = _MockSesoriHomeCubit();
    chatRequests = StreamController<void>.broadcast();
    addTearDown(chatRequests.close);
    inboxItemRequests = BehaviorSubject.seeded(null);
    addTearDown(inboxItemRequests.close);
    when(() => home.inboxItemRequests).thenAnswer((_) => inboxItemRequests.stream);
    when(() => home.chatRequests).thenAnswer((_) => chatRequests.stream);
    // Broadcast, so a test can start the home from another state.
    homeStates = StreamController<SesoriHomeState>.broadcast();
    addTearDown(homeStates.close);
    whenListen(
      home,
      homeStates.stream,
      initialState: const SesoriHomeState.chat(profile: _profile, counts: null),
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
      initialState: const ProfileSwitcherState.ready(profiles: [_profile], openProfileId: "main"),
    );
    inbox = _MockInboxCubit();
    when(() => inbox.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
    when(() => inbox.markTodoRead(todoId: any(named: "todoId"))).thenAnswer((_) async {});
    whenListen(inbox, const Stream<InboxState>.empty(), initialState: const InboxState.loadFailed());
    // Broadcast, so closing it never waits on a chat that never opened.
    pullRequestStates = StreamController<SesoriPullRequestsState>.broadcast();
    addTearDown(pullRequestStates.close);
    pullRequests = _MockSesoriPullRequestsCubit();
    feedbackPrompt = _MockFeedbackPromptCubit();
    // Nothing to ask, unless a test says otherwise.
    notifications = _MockNotificationRegistrationService();
    when(() => notifications.shouldAskPermission()).thenAnswer((_) async => false);
    when(() => notifications.askPermission()).thenAnswer((_) async {});
    drafts = _MockComposerDraftRepository();
    when(
      () => drafts.readForSession(sessionId: any(named: "sessionId")),
    ).thenReturn(ComposerDraft.typed(text: ""));
    acceptedMessages = StreamController.broadcast();
    addTearDown(acceptedMessages.close);
    final sessions = _MockSessionRepository();
    when(() => sessions.acceptedMessages).thenAnswer((_) => acceptedMessages.stream);
    whenListen(
      pullRequests,
      pullRequestStates.stream,
      initialState: const SesoriPullRequestsState.loaded(pullRequests: [_pullRequest]),
    );
    identity = _MockBridgeIdentityCubit();
    whenListen(identity, const Stream<BridgeIdentityState>.empty(), initialState: const BridgeIdentityState.unnamed());
    projects = _MockProjectListCubit();
    projectStates = StreamController<ProjectListState>();
    addTearDown(projectStates.close);
    whenListen(projects, projectStates.stream, initialState: const ProjectListState.loading());
    computers = _MockComputerSwitcherCubit();
    switchedTo = [];
    chatTakesText = false;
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
                      if (chatTakesText) const Material(child: TextField()),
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
              onSwitchComputer: ({required bridgeId, required source}) => switchedTo.add(bridgeId),
              onManageComputers: ({required context}) {},
            ),
          ),
        ),
        GoRoute(path: AppRouteDef.settings.path, builder: (_, _) => const Text("settings-route")),
        GoRoute(path: AppRouteDef.sesoriNewProfile.path, builder: (_, _) => const Text("new-profile-route")),
        GoRoute(
          path: AppRouteDef.settingsHarnesses.path,
          builder: (_, _) => const _ClosablePage(name: "harnesses"),
        ),
        GoRoute(
          path: AppRouteDef.settingsHarnessDetail.path,
          builder: (_, state) {
            final route = AppRouteSettingsHarnessDetail.fromParams(
              pathParams: state.pathParameters,
              queryParams: state.uri.queryParameters,
            );
            return _ClosablePage(name: "${route.pluginId} ${route.presentation.name} ${route.back.name}");
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    overlay = _MutableConnectionOverlayCubit();
    addTearDown(overlay.close);
    voiceSwitch = _MockOmnioVoiceSwitchCubit();
    whenListen(voiceSwitch, const Stream<OmnioVoiceSwitchState>.empty(), initialState: const OmnioVoiceSwitchHidden());
    app = MultiBlocProvider(
      providers: [
        BlocProvider<ConnectionOverlayCubit>.value(value: overlay),
        BlocProvider<BridgeIdentityCubit>.value(value: identity),
        BlocProvider<ProjectListCubit>.value(value: projects),
        BlocProvider<ComputerSwitcherCubit>.value(value: computers),
        BlocProvider<DesktopRestartOfferCubit>(
          create: (_) => testDesktopRestartOfferCubit(state: const DesktopRestartOfferState.hidden()),
        ),
        BlocProvider<HostUpdateCubit>(
          create: (_) => testHostUpdateCubit(state: const HostUpdateState.hidden()),
        ),
        BlocProvider<SesoriHomeCubit>.value(value: home),
        BlocProvider<SesoriFirstSetupCubit>.value(value: firstSetup),
        BlocProvider<PluginManagementCubit>.value(value: management),
        BlocProvider<ProfileSwitcherCubit>.value(value: switcher),
        BlocProvider<InboxCubit>.value(value: inbox),
        BlocProvider<WeeklyAllowanceCubit>.value(value: _noWeeklyAllowance()),
        BlocProvider<SesoriPullRequestsCubit>.value(value: pullRequests),
        BlocProvider<FeedbackPromptCubit>.value(value: feedbackPrompt),
        BlocProvider(
          create: (_) => NotificationAskCubit(
            service: notifications,
            drafts: drafts,
            sessionRepository: sessions,
          ),
        ),
        BlocProvider<SettingsCubit>.value(value: settings),
        BlocProvider<OmnioVoiceSwitchCubit>.value(value: voiceSwitch),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
  });

  /// Pumps the home on its first frame, still waiting on the computer.
  Future<void> launch(WidgetTester tester) async {
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: false));
    await tester.pumpWidget(app);
  }

  /// Shows the connect screen: no computer ever paired, nothing connected.
  Future<void> showConnectScreen(WidgetTester tester) async {
    overlay.show(const ConnectionOverlayState.hidden(connected: false));
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  /// The computer connects: the handshake is accepted and its list loads.
  Future<void> connectComputer(WidgetTester tester) async {
    overlay.show(const ConnectionOverlayState.hidden(connected: true));
    projectStates.add(const ProjectListState.loading());
    await tester.pump();
  }

  testWidgets("while the first setup may still be ahead, only a spinner waits, then the connect screen", (
    tester,
  ) async {
    final spinner = find.byType(PregoActivityIndicator);
    whenListen(home, homeStates.stream, initialState: const SesoriHomeState.loading(setupUnconfirmed: true));
    await tester.pumpWidget(app);
    await tester.pump(const Duration(seconds: 1));
    expect(spinner, findsOneWidget);
    expect(find.byType(SesoriChatPlaceholder), findsNothing);
    expect(find.byType(HomeComputerButton), findsOneWidget);
    expect(find.byType(SettingsGearButton), findsOneWidget);

    await showConnectScreen(tester);
    expect(spinner, findsNothing);
    expect(find.byType(ConnectSetupSlivers), findsOneWidget);
  });

  for (final (name, homeState, hasMenu) in [
    (
      "an outdated bridge",
      const SesoriHomeState.bridgeUpdateRequired(bridgeVersion: "1.0.0", bridgeKind: BridgeKind.cli),
      false,
    ),
    // In the chat's shape, so under the chat's header.
    ("a failed load", const SesoriHomeState.loadFailed(), true),
  ]) {
    testWidgets("while Sesori waits on $name, the computer switcher and Settings stay in reach", (tester) async {
      await tester.pumpWidget(app);
      homeStates.add(homeState);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HomeComputerButton), findsOneWidget);
      if (hasMenu) {
        await openFromHeaderMenu(tester, page: "settings");
      } else {
        await tester.tap(find.byType(SettingsGearButton));
      }
      await tester.pumpAndSettle();
      expect(find.text("settings-route"), findsOneWidget);
    });
  }

  for (final (name, offline, homeState) in [
    ("loads", false, const SesoriHomeState.loading(setupUnconfirmed: false)),
    ("is offline", true, const SesoriHomeState.loading(setupUnconfirmed: false)),
    ("failed to load", false, const SesoriHomeState.loadFailed()),
  ]) {
    testWidgets("while Sesori's chat $name, another computer and Settings are a tap away", (tester) async {
      BridgeSummary computer({required String id, required String name}) => BridgeSummary(
        id: id,
        name: name,
        hostname: name,
        platform: BridgePlatform.macos,
        status: BridgeRegistrationStatus.active,
        addedAt: DateTime.utc(2026),
        lastSeenAt: null,
        kind: null,
        identityKey: null,
      );
      final studio = computer(id: "studio", name: "Studio Mac");
      whenListen(
        identity,
        const Stream<BridgeIdentityState>.empty(),
        initialState: BridgeIdentityState.named(bridge: studio),
      );
      whenListen(
        computers,
        const Stream<ComputerSwitcherState>.empty(),
        initialState: ComputerSwitcherState(
          computers: [
            studio,
            computer(id: "laptop", name: "Laptop"),
          ],
          targetId: "studio",
          localId: null,
          waitingCounts: const {},
        ),
      );
      whenListen(home, homeStates.stream, initialState: homeState);
      await tester.pumpWidget(app);
      if (offline) projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SesoriChatPlaceholder), findsOneWidget);

      await tester.tap(find.byType(HomeComputerButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text("Laptop"));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(switchedTo, ["laptop"]);

      await openFromHeaderMenu(tester, page: "settings");
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("settings-route"), findsOneWidget);
    });
  }

  testWidgets("a phone in landscape fits the placeholder, clipping rows rather than overflowing", (tester) async {
    tester.view.physicalSize = const Size(740, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await launch(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    final composer = tester.getRect(find.byKey(SesoriChatPlaceholder.composerKey));
    expect(composer.bottom, lessThanOrEqualTo(360));
    // The rows keep to the transcript: what does not fit is clipped, not drawn
    // over the header.
    final transcript = find.ancestor(of: find.byType(PregoSkeletonBar).first, matching: find.byType(ClipRect));
    expect(transcript, findsWidgets);
    expect(tester.getRect(transcript.first).top, greaterThanOrEqualTo(0));
    expect(tester.getRect(find.byType(PregoSkeletonBar).last).bottom, lessThanOrEqualTo(composer.top));
  });

  testWidgets("a launch opens the chat's shape on its first frame, with no waiting page", (tester) async {
    await launch(tester);

    expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
    expect(find.byType(SesoriHomeHeader), findsOneWidget);
    expect(find.byKey(SesoriChatPlaceholder.composerKey), findsOneWidget);
    expect(find.byType(SesoriTabBar), findsOneWidget);
    expect(find.text("Waiting for your computer…"), findsNothing);
    // The rows shimmer in once a moment has passed.
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PregoSkeletonBar), findsWidgets);
  });

  testWidgets("the live chat cross-fades in over the placeholder, keeping the header and tab bar in place", (
    tester,
  ) async {
    await launch(tester);
    await tester.pump(const Duration(seconds: 1));
    final headerTop = tester.getTopLeft(find.byType(SesoriHomeHeader)).dy;
    final tabBarTop = tester.getTopLeft(find.byType(SesoriTabBar)).dy;

    homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // Mid-fade: both are there, neither slides.
    expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
    expect(find.text("the chat"), findsOneWidget);
    final chatMidFade = tester.getTopLeft(find.text("the chat"));
    for (final header in tester.widgetList(find.byType(SesoriHomeHeader))) {
      expect(tester.getTopLeft(find.byWidget(header)).dy, headerTop);
    }
    for (final bar in tester.widgetList(find.byType(SesoriTabBar))) {
      expect(tester.getTopLeft(find.byWidget(bar)).dy, tabBarTop);
    }

    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey("pendingChat")), findsNothing);
    expect(tester.getTopLeft(find.text("the chat")), chatMidFade);
  });

  testWidgets("a composer tap before the computer answers says what it waits for", (tester) async {
    await launch(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(SesoriChatPlaceholder.composerKey));
    await tester.pump();
    expect(find.text("Waiting for your computer…"), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets("an offline computer says so in the chat, and Try again reconnects it", (tester) async {
    final reconnect = Completer<void>();
    when(projects.reconnectBridge).thenAnswer((_) => reconnect.future);
    await launch(tester);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // In place: the chat's shape stays, the status says what is going on.
    expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
    expect(find.byKey(SesoriChatPlaceholder.composerKey), findsOneWidget);
    expect(find.text("Bridge offline"), findsOneWidget);
    expect(find.text("Sesori's chat picks up here once it's back."), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-offline-retry")));
    await tester.pump();
    verify(projects.reconnectBridge).called(1);
    // A second tap while it reconnects starts nothing more.
    await tester.tap(find.byKey(const Key("sesori-offline-retry")), warnIfMissed: false);
    await tester.pump();
    verifyNever(projects.reconnectBridge);

    reconnect.complete();
    projectStates.add(const ProjectListState.loading());
    homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
    await tester.pumpAndSettle();
    expect(find.text("the chat"), findsOneWidget);
    expect(find.text("Bridge offline"), findsNothing);
  });

  testWidgets("an app reopened during a restart follows it on the waiting page", (tester) async {
    void restart(BridgeRestartStep step) => overlay.show(
      ConnectionOverlayState.bridgeRestarting(
        computerName: "Studio Mac",
        app: RestartingApp.sesoriDesktop,
        step: step,
      ),
    );
    final retry = find.byKey(const Key("sesori-offline-retry"));
    final howToStart = find.byKey(const Key("sesori-offline-how-to-start"));

    await launch(tester);
    restart(BridgeRestartStep.restarting);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Studio Mac is restarting to update"), findsOneWidget);
    expect(find.text("Sesori's chat picks up here once it's back."), findsOneWidget);
    expect(find.text("Bridge offline"), findsNothing);
    expect(retry, findsNothing);
    expect(howToStart, findsNothing);

    restart(BridgeRestartStep.slow);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("This is taking longer than usual"), findsOneWidget);
    expect(find.text("If Sesori Desktop doesn't come back, open it on Studio Mac."), findsOneWidget);
    expect(retry, findsOneWidget);
    expect(howToStart, findsOneWidget);

    restart(BridgeRestartStep.notBack);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Studio Mac hasn't come back since the restart"), findsOneWidget);
    expect(
      find.text("The app can't see why from here. Open Sesori Desktop on Studio Mac to check."),
      findsOneWidget,
    );
    expect(retry, findsOneWidget);

    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Bridge offline"), findsOneWidget);
  });

  testWidgets("while the computer is offline, taps that need it say so", (tester) async {
    // A cold start: the profiles are not known yet.
    whenListen(
      switcher,
      const Stream<ProfileSwitcherState>.empty(),
      initialState: const ProfileSwitcherState.unavailable(),
    );
    await launch(tester);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    const note = "Your computer is offline. This works again once it's back.";

    await tester.tap(find.byKey(SesoriChatPlaceholder.composerKey));
    await tester.pump();
    expect(find.text(note), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text(note), findsNothing);

    await tester.tap(find.byKey(const Key("sesori-tab-inbox")).first);
    await tester.pump();
    expect(find.text(note), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    await openFromHeaderMenu(tester, page: "agents");
    await tester.pump();
    expect(find.text(note), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    // The profiles open as ever; New profile says why it waits rather than
    // opening a page that would wait too.
    await tester.tap(find.byKey(const Key("sesori-header-profiles")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey("sesori-profile-new")));
    await tester.pump();
    expect(find.text(note), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text("new-profile-route"), findsNothing);
    expect(find.byKey(const ValueKey("sesori-profile-new")), findsOneWidget);
  });

  testWidgets("a profile sheet opened offline lets New profile through once the computer is back", (tester) async {
    whenListen(
      switcher,
      const Stream<ProfileSwitcherState>.empty(),
      initialState: const ProfileSwitcherState.unavailable(),
    );
    await launch(tester);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key("sesori-header-profiles")));
    await tester.pumpAndSettle();

    // The computer comes back and Sesori's chat loads under the open sheet.
    projectStates.add(const ProjectListState.loaded(projects: []));
    homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tester.tap(find.byKey(const ValueKey("sesori-profile-new")));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text("Your computer is offline. This works again once it's back."), findsNothing);
    expect(find.text("new-profile-route"), findsOneWidget);
  });

  testWidgets("the voice row shows in the live chat's menu only while the Omnio switch is on", (tester) async {
    await tester.pumpWidget(app);
    await tester.pump();
    final more = find.byKey(const Key("sesori-header-more"));
    await tester.tap(more);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key("sesori-header-agents")), findsOneWidget);
    expect(find.byKey(const Key("sesori-header-voice")), findsNothing);

    when(() => voiceSwitch.state).thenReturn(const OmnioVoiceSwitchShown(enabled: true));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app);
    await tester.pump();
    await tester.tap(more);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key("sesori-header-voice")), findsOneWidget);
  });

  testWidgets("the menu starts with the chat's search while the chat offers it, and shows the chat first", (
    tester,
  ) async {
    await tester.pumpWidget(app);
    await tester.pump();
    final opened = <Offset>[];
    SesoriChatSearchHost.maybeOf(tester.element(find.text("the chat")))?.value = ({required origin}) =>
        opened.add(origin);
    final tabBar = find.byType(SesoriTabBar);
    await tester.tap(find.descendant(of: tabBar, matching: find.text("Inbox")).last);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<SesoriTabBar>(tabBar).selected, SesoriTab.inbox);

    final more = find.byKey(const Key("sesori-header-more"));
    await tester.tap(more);
    await tester.pump(const Duration(seconds: 1));
    final search = find.byKey(const Key("sesori-header-search"));
    expect(
      tester.getTopLeft(search).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key("sesori-header-agents"))).dy),
    );
    await tester.tap(search);
    await tester.pump(const Duration(seconds: 1));
    expect(opened, [tester.getCenter(more)]);
    expect(tester.widget<SesoriTabBar>(tabBar).selected, SesoriTab.chat);

    SesoriChatSearchHost.maybeOf(tester.element(find.text("the chat")))?.value = null;
    await tester.tap(more);
    await tester.pump(const Duration(seconds: 1));
    expect(search, findsNothing);
  });

  testWidgets("once Sesori's chat is live, New profile opens its page", (tester) async {
    await tester.pumpWidget(app);
    await tester.tap(find.byKey(const Key("sesori-header-profiles")));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey("sesori-profile-new")));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text("new-profile-route"), findsOneWidget);
  });

  testWidgets("an offline computer's status stays centred beside a one-sided safe area", (tester) async {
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

    expect(tester.getCenter(find.byKey(const Key("sesori-offline-retry"))).dx, 233);
    // The composer below it keeps clear of the inset instead.
    expect(tester.getRect(find.byKey(SesoriChatPlaceholder.composerKey)).right, lessThanOrEqualTo(466 - 84));
  });

  testWidgets("the Inbox stays clear of a one-sided safe area", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await tester.pump();

    expect(tester.getRect(find.byType(SesoriInboxView, skipOffstage: false)).right, 466 - 84);
  });

  testWidgets("the tab bar stands in the strip a foldable reserves, and folding keeps the open tab", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
    await tester.pumpAndSettle();

    final inbox = find.byKey(const Key("sesori-tab-inbox")).hitTestable();
    final chatIcon = tester.getCenter(find.byKey(const Key("sesori-tab-chat")).hitTestable().first);
    final inboxIcon = tester.getCenter(inbox.first);
    expect(inboxIcon.dx, chatIcon.dx);
    expect(inboxIcon.dx, greaterThan(466 - 84));
    expect(chatIcon.dy, greaterThan(170), reason: "clear of the clock");
    // The page takes the height the bottom bar had.
    final chat = find.ancestor(of: find.text("the chat"), matching: find.byType(SafeArea)).first;
    expect(MediaQuery.paddingOf(tester.element(chat)).bottom, 34);

    expect(find.bySemanticsLabel("Chat"), findsOneWidget);
    expect(find.bySemanticsLabel("Inbox"), findsOneWidget);

    await tester.tap(inbox.first);
    await tester.pumpAndSettle();
    final page = tester.element(find.byType(SesoriInboxView));

    // Unfolded upright, the system keeps no strip.
    tester.view.physicalSize = const Size(669, 951);
    tester.view.padding = const FakeViewPadding(top: 82, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 82, bottom: 34);
    await tester.pumpAndSettle();

    expect(tester.element(find.byType(SesoriInboxView)), same(page));
    expect(tester.widget<SesoriTabBar>(find.byType(SesoriTabBar)).selected, SesoriTab.inbox);
    expect(tester.getCenter(inbox.first).dy, greaterThan(951 - 102));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets("reports the chat in front, and a tapped notification of the chat brings its tab back", (tester) async {
    await tester.pumpWidget(app);
    homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
    await tester.pumpAndSettle();
    final chatSession = _profile.orchestrator?.sessionId;
    expect(
      verify(
        () => home.setChatInFront(
          home: any(named: "home"),
          sessionId: captureAny(named: "sessionId"),
        ),
      ).captured.last,
      chatSession,
    );

    await tester.tap(find.byKey(const Key("sesori-tab-inbox")).hitTestable().first);
    await tester.pumpAndSettle();
    expect(
      verify(
        () => home.setChatInFront(
          home: any(named: "home"),
          sessionId: captureAny(named: "sessionId"),
        ),
      ).captured.last,
      isNull,
    );

    chatRequests.add(null);
    await tester.pumpAndSettle();
    expect(tester.widget<SesoriTabBar>(find.byType(SesoriTabBar)).selected, SesoriTab.chat);
    expect(
      verify(
        () => home.setChatInFront(
          home: any(named: "home"),
          sessionId: captureAny(named: "sessionId"),
        ),
      ).captured.last,
      chatSession,
    );
  });

  testWidgets("a phone in landscape and an Android cutout keep the bottom bar", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(874, 402);
    final sides = defaultTargetPlatform == TargetPlatform.iOS
        ? const FakeViewPadding(left: 62, right: 62, bottom: 20)
        : const FakeViewPadding(right: 48);
    tester.view.padding = sides;
    tester.view.viewPadding = sides;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app);
    await tester.pump();

    expect(tester.widget<SesoriTabBar>(find.byType(SesoriTabBar)).strip, isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}));

  testWidgets("a failed load's Try again reloads Sesori and a failed project list", (tester) async {
    when(home.refresh).thenAnswer((_) async {});
    when(projects.refreshIfFailed).thenAnswer((_) async {});
    await tester.pumpWidget(app);
    homeStates.add(const SesoriHomeState.loadFailed());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
    await tester.tap(find.text("Try again"));
    await tester.pump();

    verify(home.refresh).called(1);
    verify(projects.refreshIfFailed).called(1);
  });

  testWidgets("with no computer ever paired, the setup checklist shows under the computer and Settings", (
    tester,
  ) async {
    await launch(tester);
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

    await tester.tap(find.byKey(const Key("home-computer")));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("No computer connected yet. Follow the steps below."), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets("the computer button says so when the computers did not load", (tester) async {
    await launch(tester);
    projectStates.add(const ProjectListState.loaded(projects: []));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byKey(const Key("home-computer")));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Couldn't load your computers."), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets("the connect screen names the account by its email and provider", (tester) async {
    await launch(tester);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text("Signed in as ada@example.com with Google"), findsOneWidget);
    expect(find.byType(PregoHaloField), findsOneWidget);
  });

  /// Records every haptic the home plays.
  List<Object?> recordHaptics(WidgetTester tester) {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "HapticFeedback.vibrate") haptics.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    return haptics;
  }

  testWidgets("a computer connecting shows its arrival on the connect screen with one haptic, then moves on", (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    await launch(tester);
    await showConnectScreen(tester);
    expect(tester.widget<PregoPresence>(find.byType(PregoPresence)).phase, PregoPresencePhase.waiting);

    await connectComputer(tester);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(const ValueKey("pendingChat")), findsNothing);
    expect(tester.widget<PregoPresence>(find.byType(PregoPresence)).phase, PregoPresencePhase.arrived);
    expect(tester.widget<PregoHaloField>(find.byType(PregoHaloField)).arrived, isTrue);
    expect(find.text("CONNECTED"), findsOneWidget);
    expect(find.text("Your computer is connected.", findRichText: true), findsOneWidget);
    expect(haptics, ["HapticFeedbackType.lightImpact"]);

    await tester.pump(ConnectArrivalHold.holdDuration);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
    expect(find.byType(ConnectBridgeChecklist), findsNothing);
    expect(find.byType(PregoHaloField), findsNothing);
    expect(haptics, hasLength(1));
  });

  testWidgets("the connect screen hands over to the first run on one field that never fades", (tester) async {
    await launch(tester);
    homeStates.add(
      const SesoriHomeState.firstRun(
        eligibleHarnesses: [
          SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
        ],
        setup: SesoriFirstRunSetup.idle(),
      ),
    );
    await showConnectScreen(tester);
    expect(find.byType(ConnectBridgeChecklist), findsOneWidget);

    /// How opaque the field is, through every fade above it.
    double fieldOpacity() => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: find.byType(PregoHaloField), matching: find.byType(FadeTransition)),
        )
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    await connectComputer(tester);
    for (
      var elapsed = Duration.zero;
      elapsed < const Duration(seconds: 3);
      elapsed += const Duration(milliseconds: 50)
    ) {
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(PregoHaloField), findsOneWidget);
      expect(fieldOpacity(), 1);
    }
    expect(find.byType(ConnectBridgeChecklist), findsNothing);
    // The same field now carries the first run's ring light.
    expect(tester.widget<PregoHaloField>(find.byType(PregoHaloField)).presenceAt, isNotNull);
  });

  testWidgets("a first computer registered while still offline is no arrival", (tester) async {
    final haptics = recordHaptics(tester);
    await launch(tester);
    await showConnectScreen(tester);

    // The account now has a computer, but it is not online.
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("CONNECTED"), findsNothing);
    expect(haptics, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
  });

  testWidgets("a refused handshake after a pull to refresh is no arrival", (tester) async {
    final haptics = recordHaptics(tester);
    await launch(tester);
    await showConnectScreen(tester);

    // The reconnect settles on a refused connection and the list fetch fails.
    overlay.show(const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.secureConnectionRefused));
    projectStates.add(const ProjectListState.failed(reason: RemoteFailureReason.networkDown));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("CONNECTED"), findsNothing);
    expect(find.text("Your computer is connected.", findRichText: true), findsNothing);
    expect(haptics, isEmpty);
  });

  testWidgets("a connection lost during the arrival goes back to waiting", (tester) async {
    await launch(tester);
    await showConnectScreen(tester);
    await connectComputer(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("CONNECTED"), findsOneWidget);

    overlay.show(const ConnectionOverlayState.hidden(connected: false));
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("CONNECTED"), findsNothing);
    expect(find.text("CONNECT YOUR COMPUTER"), findsOneWidget);
    expect(tester.widget<PregoPresence>(find.byType(PregoPresence)).phase, PregoPresencePhase.waiting);
    // The cancelled hold never moves the home on.
    await tester.pump(ConnectArrivalHold.holdDuration);
    expect(find.byType(ConnectBridgeChecklist), findsOneWidget);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets("the terminal steps open in view and nothing moves them (reduced motion: $reducedMotion)", (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(393, 852)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: reducedMotion,
      );
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await launch(tester);
      await showConnectScreen(tester);

      Future<void> settle() async {
        for (var frame = 0; frame < 20; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      final disclosure = find.widgetWithText(PregoButtonsSolid, "Prefer the terminal?");
      await tester.ensureVisible(disclosure);
      await tester.pump();
      await tester.tap(disclosure);
      await settle();

      final startCommand = find.text(BridgeInstall.runCommand);
      final shown = tester.getRect(startCommand);
      expect(shown.bottom, lessThan(852));
      expect(tester.getRect(find.text(BridgeInstall.macLinuxCommand)).top, greaterThan(0));
      expect(find.text("Open a new terminal window, then run:").hitTestable(), findsOneWidget);
      // Long enough to need a second line, which shows all of it.
      expect(
        tester.renderObject<RenderParagraph>(find.text(BridgeInstall.macLinuxCommand)).didExceedMaxLines,
        isFalse,
      );
      expect(tester.getSize(find.text(BridgeInstall.macLinuxCommand)).height, greaterThan(shown.height));

      expect(find.text("Still waiting?"), findsNothing);
      await tester.pump(ConnectBridgeChecklist.stillWaitingAfter);
      await settle();
      expect(find.text("Still waiting?"), findsOneWidget);
      expect(tester.getRect(startCommand), shown);
    });
  }

  testWidgets("a connected computer takes the Still waiting? checklist away", (tester) async {
    await launch(tester);
    await showConnectScreen(tester);
    await tester.pump(ConnectBridgeChecklist.stillWaitingAfter);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Still waiting?"), findsOneWidget);

    await connectComputer(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("CONNECTED"), findsOneWidget);
    expect(find.text("Still waiting?"), findsNothing);
  });

  testWidgets("a computer lost after Sesori's chat loaded mid-arrival ends the arrival on the chat", (tester) async {
    await launch(tester);
    await showConnectScreen(tester);
    await connectComputer(tester);
    homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("CONNECTED"), findsOneWidget);

    // The chat stays the home's surface while its computer is offline.
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("CONNECTED"), findsNothing);
    expect(find.text("the chat"), findsOneWidget);
  });

  testWidgets("a computer going offline mid-arrival with its projects still listed ends the arrival", (tester) async {
    await launch(tester);
    await showConnectScreen(tester);
    await connectComputer(tester);
    projectStates.add(ProjectListState.loaded(projects: [testProjectSummary()]));
    homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("CONNECTED"), findsOneWidget);

    // A loaded list stays browsable while the computer is offline; only the
    // connection says it went.
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text("CONNECTED"), findsNothing);
    expect(find.text("the chat"), findsOneWidget);
  });

  testWidgets("words typed to one computer's Sesori are not in the message box of the next one", (tester) async {
    chatTakesText = true;
    await tester.pumpWidget(app);
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), "for the old computer");
    expect(find.text("for the old computer"), findsOneWidget);

    homeStates.add(
      SesoriHomeState.chat(
        profile: _profile.copyWith(
          orchestrator: const SesoriOrchestratorSummary(
            agentId: "sesori",
            projectId: "project-1",
            sessionNumber: 1,
            sessionId: "other-computer",
          ),
        ),
        counts: null,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text("for the old computer"), findsNothing);
  });

  testWidgets("pulling the setup checklist down reconnects the computer", (tester) async {
    when(projects.reconnectBridge).thenAnswer((_) async {});
    await launch(tester);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    await tester.fling(find.byType(CustomScrollView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    verify(projects.reconnectBridge).called(1);
  });

  testWidgets("the offline status says the computer is offline once, without the connection banner", (
    tester,
  ) async {
    await launch(tester);
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // Waiting on Sesori, the banner is what says the computer is offline.
    expect(find.byType(ConnectionBanner), findsOneWidget);

    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("Bridge offline"), findsOneWidget);
    expect(find.byType(ConnectionBanner), findsNothing);
  });

  testWidgets("a refusal over the offline status shows its sentence and a working Reconnect", (tester) async {
    await launch(tester);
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
    expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
    expect(find.text("Sesori couldn't connect securely to your computer."), findsOneWidget);
    await tester.tap(find.text("Reconnect"));
    expect(overlay.reconnectCalls, 1);
  });

  testWidgets("a refusal's banner grows in and out over the setup checklist", (tester) async {
    await launch(tester);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: false));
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

  testWidgets("a computer lost once the chat has loaded keeps the chat, with the banner saying so", (tester) async {
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(find.text("the chat"), findsOneWidget);
    projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
    overlay.show(const ConnectionOverlayState.bridgeOffline());
    await tester.pumpAndSettle();
    expect(find.text("the chat"), findsOneWidget);
    expect(find.byType(ConnectionBanner), findsOneWidget);
    expect(find.byKey(const ValueKey("pendingChat")), findsNothing);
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

  group("a tapped Inbox notification", () {
    final waiting = _settledMx.copyWith(state: const SesoriInboxTodoState.open());
    late InboxItemOpenRequest request;
    late Completer<InboxItemLookup?> lookup;

    setUp(() {
      request = InboxItemOpenRequest(
        item: const NotificationOpenInboxItem(kind: SesoriInboxItemKind.todo, itemId: "mx", profileId: "main"),
      );
      registerFallbackValue(request);
      when(() => home.takeInboxItem(request: request)).thenReturn(true);
      when(() => inbox.findItem(kind: SesoriInboxItemKind.todo, id: "mx")).thenAnswer((_) {
        // Made in the test, whose clock then runs what follows it.
        lookup = Completer();
        return lookup.future;
      });
      whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withSettledMx);
    });

    SesoriTab tabOf(WidgetTester tester) => tester.widget<SesoriTabBar>(find.byType(SesoriTabBar)).selected;

    testWidgets("after a cold start the home opens on the Inbox, then the item over it", (tester) async {
      inboxItemRequests.add(request);
      await tester.pumpWidget(app);
      await tester.pump();
      expect(tabOf(tester), SesoriTab.inbox);
      expect(find.byType(SesoriTodoDetail), findsNothing);

      lookup.complete(InboxItemFound(item: InboxOpenTodo(todo: waiting)));
      await tester.pumpAndSettle();
      expect(find.byType(SesoriTodoDetail), findsOneWidget);
      expect(find.text("This To-do is already closed."), findsNothing);
      expect(
        ModalRoute.settingsOf(tester.element(find.byType(SesoriTodoDetail))),
        isA<InboxItemRouteSettings>().having((route) => route.itemId, "itemId", "mx"),
      );
    });

    testWidgets("that names no item opens the Inbox alone", (tester) async {
      final inboxOnly = InboxItemOpenRequest(item: null);
      when(() => home.takeInboxItem(request: inboxOnly)).thenReturn(true);
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      expect(tabOf(tester), SesoriTab.chat);

      inboxItemRequests.add(inboxOnly);
      await tester.pumpAndSettle();
      expect(tabOf(tester), SesoriTab.inbox);
      expect(find.byType(SesoriTodoDetail), findsNothing);
      verify(() => home.takeInboxItem(request: inboxOnly)).called(1);
    });

    for (final (name, found, note, opens) in [
      (
        "a settled To-do",
        const InboxItemFound(item: InboxOpenTodo(todo: _settledMx)),
        "This To-do is already closed.",
        true,
      ),
      (
        "a To-do Sesori has",
        InboxItemFound(item: InboxOpenTodo(todo: _settledMx.copyWith(handedOverAt: 4))),
        "Sesori is already working on this.",
        true,
      ),
      ("an item that is gone", const InboxItemGone(), "This is no longer waiting in your Inbox.", false),
    ]) {
      testWidgets("on $name says so", (tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        inboxItemRequests.add(request);
        await tester.pump();
        lookup.complete(found);
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(tabOf(tester), SesoriTab.inbox);
        expect(find.byType(SesoriTodoDetail), opens ? findsOneWidget : findsNothing);
        expect(find.text(note), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 1));
      });
    }

    testWidgets("opening another item while it loads drops the item", (tester) async {
      whenListen(
        inbox,
        const Stream<InboxState>.empty(),
        initialState: _withSettledMx.copyWith(filter: InboxFilter.done),
      );
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      inboxItemRequests.add(request);
      await tester.pumpAndSettle();
      verifyNever(() => home.dropInboxItem());
      await tester.tap(find.byKey(const Key("sesori-todo-mx")).hitTestable().first);
      await tester.pumpAndSettle();
      verify(() => home.dropInboxItem()).called(1);
    });

    testWidgets("leaving the Inbox while it loads drops the item", (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      inboxItemRequests.add(request);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("sesori-tab-chat")).hitTestable().first);
      await tester.pumpAndSettle();
      verify(() => home.dropInboxItem()).called(1);

      when(() => home.takeInboxItem(request: request)).thenReturn(false);
      lookup.complete(InboxItemFound(item: InboxOpenTodo(todo: waiting)));
      await tester.pumpAndSettle();
      expect(find.byType(SesoriTodoDetail), findsNothing);
    });
  });

  testWidgets("a To-do's row opens it in a sheet", (tester) async {
    whenListen(
      inbox,
      const Stream<InboxState>.empty(),
      initialState: const InboxState.loaded(
        olderPages: InboxOlder.none(),
        olderTodos: InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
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
            lastReadAt: null,
            readAt: null,
            snoozedUntil: null,
            returnedAt: null,
            notificationId: null,
            handedOverAt: null,
            result: null,
          ),
        ],
        settledTodos: [],
        todoOutcomes: {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: [],
        handedOverTodos: [],
      ),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    verifyNever(() => feedbackPrompt.setInboxInFront(home: any(named: "home"), isInFront: true));
    await tester.tap(find.byKey(const Key("sesori-tab-inbox")).first);
    await tester.pumpAndSettle();
    verify(() => feedbackPrompt.setInboxInFront(home: any(named: "home"), isInFront: true));
    clearInteractions(feedbackPrompt);
    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    await tester.pumpAndSettle();
    // The sheet covers the Inbox, so the rating question must wait.
    verify(() => feedbackPrompt.setInboxInFront(home: any(named: "home"), isInFront: false));
    verifyNever(() => feedbackPrompt.setInboxInFront(home: any(named: "home"), isInFront: true));
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-refine-dns")), findsOneWidget);
  });

  group("the notifications question", () {
    const pause = Duration(seconds: 1);
    final sheet = find.text("Turn on notifications?");

    setUp(() {
      // As the service does: once asked, never again.
      var asked = false;
      when(() => notifications.shouldAskPermission()).thenAnswer((_) async => !asked);
      when(() => notifications.askPermission()).thenAnswer((_) async => asked = true);
    });

    /// The computer accepts a message the user sent in Sesori's chat.
    Future<void> sendMessage(WidgetTester tester) async {
      acceptedMessages.add((sessionId: "orchestrator", promptId: "prompt-1"));
      await tester.pump();
    }

    Future<void> endPause(WidgetTester tester) async {
      await tester.pump(pause);
      await tester.pumpAndSettle();
    }

    for (final (name, close) in [
      (
        "Continue",
        (WidgetTester tester) => tester.tap(find.byKey(const Key("sesori-notification-ask-continue"))),
      ),
      ("the scrim", (WidgetTester tester) => tester.tapAt(const Offset(20, 20))),
      ("a drag down", (WidgetTester tester) => tester.fling(sheet, const Offset(0, 400), 2000)),
      ("system back", (WidgetTester tester) => tester.binding.handlePopRoute()),
    ]) {
      testWidgets("shows once after a sent message, and $name leads to the system prompt", (tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(minutes: 1));
        expect(sheet, findsNothing);

        await sendMessage(tester);
        await endPause(tester);
        expect(sheet, findsOneWidget);
        // Continue is its only button.
        expect(find.byIcon(TablerRegular.x), findsNothing);
        verifyNever(() => notifications.askPermission());

        await close(tester);
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        verify(() => notifications.askPermission()).called(1);

        await sendMessage(tester);
        await endPause(tester);
        expect(sheet, findsNothing);
      });
    }

    testWidgets("a page over home skips it, and the next message shows it", (tester) async {
      await tester.pumpWidget(app);
      await tester.pumpAndSettle();
      final context = tester.element(find.text("the chat"));
      unawaited(GoRouter.of(context).push(AppRouteDef.settingsHarnesses.path));
      await tester.pumpAndSettle();
      await sendMessage(tester);
      await endPause(tester);
      expect(sheet, findsNothing);

      await tester.tap(find.byKey(const Key("close-page")));
      await tester.pumpAndSettle();
      await endPause(tester);
      expect(sheet, findsNothing);

      await sendMessage(tester);
      await endPause(tester);
      expect(sheet, findsOneWidget);
    });

    for (final tab in ["inbox", "pullRequests"]) {
      testWidgets("moving to the $tab tab within the pause skips it, and the next message shows it", (tester) async {
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        await sendMessage(tester);
        await tester.tap(find.byKey(Key("sesori-tab-$tab")).first);
        await endPause(tester);
        expect(sheet, findsNothing);

        await tester.tap(find.byKey(const Key("sesori-tab-chat")).first);
        await tester.pumpAndSettle();
        await endPause(tester);
        expect(sheet, findsNothing);

        await sendMessage(tester);
        await endPause(tester);
        expect(sheet, findsOneWidget);
      });
    }

    testWidgets("never shows in the first run", (tester) async {
      await launch(tester);
      homeStates.add(
        const SesoriHomeState.firstRun(
          eligibleHarnesses: [
            SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
          ],
          setup: SesoriFirstRunSetup.idle(),
        ),
      );
      await tester.pump();
      await sendMessage(tester);
      await tester.pump(pause);
      await pumpFrames(tester);
      expect(find.byType(SesoriFirstRunView), findsOneWidget);
      expect(sheet, findsNothing);
      verifyNever(() => notifications.shouldAskPermission());
    });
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
        olderPages: InboxOlder.none(),
        olderTodos: InboxOlder.none(),
        filter: InboxFilter.open,
        itemFilter: InboxItemFilter.none,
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
            lastReadAt: null,
            readAt: null,
            snoozedUntil: null,
            returnedAt: null,
            notificationId: null,
            handedOverAt: null,
            result: null,
          ),
        ],
        settledTodos: [],
        todoOutcomes: {},
        tracksRead: false,
        handsOver: false,
        handedOverPages: [],
        handedOverTodos: [],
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

  /// Pumps [duration] in short frames, since the ring and field never settle.
  Future<void> pumpFor(WidgetTester tester, Duration duration) async {
    for (var elapsed = Duration.zero; elapsed < duration; elapsed += const Duration(milliseconds: 50)) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  group("Sesori's docked ring", () {
    /// The chat in view reports the ring docked, as a chat the user acted in does.
    Future<void> dock(WidgetTester tester, {required String sessionId}) async {
      if (SesoriRingHost.reporterOf(tester.element(find.text("the chat").last)) case final reportOpening?) {
        reportOpening(
          report: SesoriOpeningReport(sessionId: sessionId, place: SesoriRingPlace.docked, speaking: false),
        );
      }
      await tester.pump();
      await tester.pump();
    }

    /// How opaque the ring shows, through every fade above it.
    double ringOpacity(WidgetTester tester) => tester
        .widgetList(find.ancestor(of: find.byType(PregoPresence), matching: find.byWidgetPredicate((_) => true)))
        .fold(
          1,
          (product, widget) => switch (widget) {
            AnimatedOpacity(:final opacity) || Opacity(:final opacity) => product * opacity,
            FadeTransition(:final opacity) => product * opacity.value,
            _ => product,
          },
        );

    testWidgets("leads the title on the Chat, Inbox and PRs tabs, as one ring", (tester) async {
      await tester.pumpWidget(app);
      await pumpFor(tester, const Duration(seconds: 1));
      await dock(tester, sessionId: "orchestrator");

      for (final tab in ["chat", "inbox", "pullRequests"]) {
        await tester.tap(find.byKey(Key("sesori-tab-$tab")).first);
        await pumpFor(tester, const Duration(milliseconds: 500));

        expect(find.byType(PregoPresence), findsOneWidget, reason: tab);
        expect(
          find.descendant(of: find.byType(SesoriRingDock), matching: find.byType(PregoPresence)),
          findsOneWidget,
          reason: tab,
        );
        expect(ringOpacity(tester), 1, reason: tab);
        final ring = tester.getRect(find.byType(PregoPresence));
        final title = tester.getRect(find.byKey(const Key("sesori-header-profiles")));
        expect(ring.size, const Size.square(SesoriRingHost.dockedDiameter), reason: tab);
        expect(ring.right, lessThanOrEqualTo(title.left), reason: tab);
      }
    });

    testWidgets("a profile switch on the Inbox tab never shows two rings", (tester) async {
      const other = SesoriProfileSummary(
        id: "other",
        name: "Other",
        pluginId: "codex",
        openCount: 0,
        agentCount: 0,
        skillCount: 0,
        orchestrator: SesoriOrchestratorSummary(
          agentId: "sesori",
          projectId: "project-1",
          sessionNumber: 2,
          sessionId: "orchestrator-other",
        ),
      );
      await tester.pumpWidget(app);
      await pumpFor(tester, const Duration(seconds: 1));
      await dock(tester, sessionId: "orchestrator");
      await tester.tap(find.byKey(const Key("sesori-tab-inbox")).first);
      await pumpFor(tester, const Duration(milliseconds: 500));

      homeStates.add(const SesoriHomeState.chat(profile: other, counts: null));
      await tester.pump();
      // Both chats are built while they cross-fade; only the new one's ring shows.
      await dock(tester, sessionId: "orchestrator-other");
      expect(find.text("the chat"), findsNWidgets(2));
      expect(find.byType(PregoPresence), findsOneWidget);
      expect(ringOpacity(tester), 1);

      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(find.byType(PregoPresence), findsOneWidget);
      expect(ringOpacity(tester), 1);
    });
  });

  group("the first run's tool actions", () {
    SesoriEligibleHarness harness({
      required String pluginId,
      required String name,
      required SesoriHarnessUnavailableReason? reason,
    }) => SesoriEligibleHarness(pluginId: pluginId, name: name, available: reason == null, unavailableReason: reason);

    /// Shows the first run with [harnesses], waiting out its entrance.
    Future<void> showFirstRun(WidgetTester tester, {required List<SesoriEligibleHarness> harnesses}) async {
      when(home.refresh).thenAnswer((_) async {});
      when(() => home.isClosed).thenReturn(false);
      await tester.pumpWidget(app);
      homeStates.add(SesoriHomeState.firstRun(eligibleHarnesses: harnesses, setup: const SesoriFirstRunSetup.idle()));
      await pumpFrames(tester);
    }

    /// Opens Other options and taps [pluginId]'s action in its sheet.
    Future<void> tapOther(WidgetTester tester, {required String pluginId}) async {
      await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
      await pumpFrames(tester);
      await tester.tap(find.byKey(Key("sesori-first-run-other-$pluginId")));
      await pumpFrames(tester);
    }

    /// Leaves the settings page on top, back onto the first run, which then
    /// reads its tools again.
    Future<void> leaveSettings(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key("close-page")));
      await pumpFrames(tester);
      expect(find.byType(SesoriFirstRunView), findsOneWidget);
      verify(home.refresh).called(1);
    }

    testWidgets("Sign in opens that tool's own page, and returning reads the tools again", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "codex", name: "Codex", reason: SesoriHarnessUnavailableReason.signInRequired),
        ],
      );
      expect(find.text("Codex is on your computer, but it isn't signed in."), findsOneWidget);

      await tester.tap(find.byKey(const Key("sesori-first-run-sign-in-codex")));
      await pumpFrames(tester);

      expect(find.text("codex modal opener"), findsOneWidget);
      await leaveSettings(tester);
    });

    testWidgets("a tool the bridge still checks says so", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "claude", name: "Claude Code", reason: null),
          harness(pluginId: "codex", name: "Codex", reason: SesoriHarnessUnavailableReason.checking),
        ],
      );
      await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
      await pumpFrames(tester);

      expect(find.text("Checking…"), findsOneWidget);
    });

    testWidgets("OpenCode's Set up opens OpenCode's own page", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "opencode", name: "OpenCode", reason: SesoriHarnessUnavailableReason.notInstalled),
        ],
      );

      await tester.tap(find.byKey(const Key("sesori-first-run-set-up-opencode")));
      await pumpFrames(tester);

      expect(find.text("opencode modal opener"), findsOneWidget);
      await leaveSettings(tester);
    });

    testWidgets("Install and Set up behind Other options open that tool's own page", (tester) async {
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "claude", name: "Claude Code", reason: null),
          harness(pluginId: "cursor", name: "Cursor", reason: SesoriHarnessUnavailableReason.notInstalled),
          harness(pluginId: "kiro", name: "Kiro", reason: SesoriHarnessUnavailableReason.outdated),
        ],
      );

      await tapOther(tester, pluginId: "cursor");
      expect(find.text("cursor modal opener"), findsOneWidget);
      await leaveSettings(tester);

      await tapOther(tester, pluginId: "kiro");
      expect(find.text("kiro modal opener"), findsOneWidget);
      await leaveSettings(tester);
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
      await pumpFrames(tester);

      verify(firstSetup.choose).called(1);
      expect(find.text("harnesses"), findsNothing);
    });

    const failed = SesoriFirstSetupState.tool(
      pluginId: "claude",
      step: SesoriFirstSetupStep.installFailed(problem: SesoriInstallProblem.stopped),
    );

    testWidgets("a computer that is gone shows as offline, not as a failed install", (tester) async {
      whenListen(firstSetup, const Stream<SesoriFirstSetupState>.empty(), initialState: failed);
      await showFirstRun(
        tester,
        harnesses: [
          harness(pluginId: "claude", name: "Claude Code", reason: SesoriHarnessUnavailableReason.notInstalled),
        ],
      );
      expect(find.byKey(const Key("sesori-first-setup-retry")), findsOneWidget);

      projectStates.add(const ProjectListState.bridgeDisconnected(hasRegisteredBridges: true));
      await pumpFrames(tester);

      expect(find.byKey(const Key("sesori-first-setup-retry")), findsNothing);
      expect(find.byKey(const ValueKey("pendingChat")), findsOneWidget);
    });
  });

  group("hand-off into the chat", () {
    const firstRun = SesoriHomeState.firstRun(
      eligibleHarnesses: [
        SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
      ],
      setup: SesoriFirstRunSetup.settingUp(pluginId: "codex"),
    );

    PregoHaloField field(WidgetTester tester) => tester.widget(find.byType(PregoHaloField));

    /// How opaque the chat is, through every fade above it.
    double chatOpacity(WidgetTester tester) => tester
        .widgetList<FadeTransition>(find.ancestor(of: find.text("the chat"), matching: find.byType(FadeTransition)))
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    Future<void> openFirstRun(WidgetTester tester) async {
      await tester.pumpWidget(app);
      homeStates.add(firstRun);
      await pumpFor(tester, const Duration(milliseconds: 500));
    }

    testWidgets("the first run lies on Halo's field, with the ring's light where the ring sits", (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      await openFirstRun(tester);
      // The ring lifts into place as the first run enters.
      await pumpFor(tester, const Duration(seconds: 1));

      expect(field(tester).settled, isFalse);
      final presenceAt = field(tester).presenceAt;
      final fieldBox = tester.getRect(find.byType(PregoHaloField));
      final ring = tester.getCenter(find.byType(PregoPresence));
      expect(presenceAt, isNotNull);
      expect(presenceAt?.alongSize(fieldBox.size).dy, moreOrLessEquals(ring.dy - fieldBox.top));
      expect(fieldBox.top, 0);
    });

    testWidgets("the first chat fades in only as the field settles into its surface colour", (tester) async {
      await openFirstRun(tester);

      homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
      await tester.pump();
      expect(field(tester).settled, isTrue);
      // The getting-ready ring fades with the first run, leaving the settling field.
      await pumpFor(tester, const Duration(milliseconds: 400));
      expect(find.byType(PregoPresence), findsNothing);
      expect(chatOpacity(tester), 0);

      await pumpFor(tester, const Duration(milliseconds: 1100));
      expect(chatOpacity(tester), 1);
      // The settled field stays under the chat, matching it.
      expect(field(tester).settled, isTrue);

      // The chat leaves as quickly as any other, taking the field away.
      homeStates.add(const SesoriHomeState.loadFailed());
      // 300 ms of fade, plus the frames that take the state in and start it.
      await pumpFor(tester, const Duration(milliseconds: 450));
      expect(find.text("the chat"), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(PregoHaloField), findsNothing);
    });

    testWidgets("the leaving first run's ring keeps its place under its light", (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      await openFirstRun(tester);
      final ringBefore = tester.getCenter(find.byType(PregoPresence)).dy;

      homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
      await tester.pump();
      // From there it only takes the first run's small slide down as it fades.
      expect(tester.getCenter(find.byType(PregoPresence)).dy, ringBefore);
    });

    testWidgets("a tap while the first chat is still invisible does nothing; once it shows, it works", (
      tester,
    ) async {
      await openFirstRun(tester);
      homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
      await tester.pump();
      await pumpFor(tester, const Duration(milliseconds: 400));
      expect(chatOpacity(tester), 0);

      await tester.tap(find.byKey(const Key("sesori-tab-pullRequests")), warnIfMissed: false);
      await pumpFor(tester, const Duration(milliseconds: 1200));
      expect(find.text("the chat").hitTestable(), findsOneWidget);

      await tester.tap(find.byKey(const Key("sesori-tab-pullRequests")));
      await pumpFor(tester, const Duration(milliseconds: 500));
      expect(find.text("the chat").hitTestable(), findsNothing);
    });

    testWidgets("with reduced motion, the first chat still dissolves in over the settling field", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openFirstRun(tester);

      homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
      await tester.pump();
      await tester.pump();
      expect(find.byType(PregoPresence), findsNothing);
      expect(chatOpacity(tester), 0);

      await tester.pumpAndSettle();
      expect(chatOpacity(tester), 1);
      expect(field(tester).settled, isTrue);
    });

    testWidgets("a chat that opens without a first run has no field", (tester) async {
      await launch(tester);
      homeStates.add(const SesoriHomeState.chat(profile: _profile, counts: null));
      await tester.pumpAndSettle();

      expect(find.byType(PregoHaloField), findsNothing);
    });
  });
}

class _MockOmnioVoiceSwitchCubit() extends MockCubit<OmnioVoiceSwitchState> implements OmnioVoiceSwitchCubit;

class _MockWeeklyAllowanceCubit() extends MockCubit<List<HarnessWeeklyAllowance>> implements WeeklyAllowanceCubit;

WeeklyAllowanceCubit _noWeeklyAllowance() {
  final cubit = _MockWeeklyAllowanceCubit();
  whenListen(cubit, const Stream<List<HarnessWeeklyAllowance>>.empty(), initialState: const <HarnessWeeklyAllowance>[]);
  return cubit;
}

/// Lets a page arrive. The first run's ring never settles, so no pumpAndSettle.
Future<void> pumpFrames(WidgetTester tester) async {
  for (var frame = 0; frame < 20; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// A settings page stand-in that says which page it is and closes back.
class const _ClosablePage({required final String name}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Text(name),
        TextButton(key: const Key("close-page"), onPressed: () => context.pop(), child: const Text("Close")),
      ],
    ),
  );
}
