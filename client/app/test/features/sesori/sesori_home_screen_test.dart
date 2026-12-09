import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart"
    show AppLocalizations, ConnectionBanner, HomeComputerButton, SesoriTodoDetail;
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/features/sesori/onboarding/bridge_onboarding.dart" show ConnectBridgeChecklist;
import "package:sesori_mobile/features/sesori/sesori_home_screen.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart" show PregoDesignSystem;

import "../../helpers/test_helpers.dart" show StubConnectionOverlayCubit, testDesktopRestartOfferCubit;

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit;

class _MockBridgeIdentityCubit() extends MockCubit<BridgeIdentityState> implements BridgeIdentityCubit;

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit;

class _MockSesoriPullRequestsCubit() extends MockCubit<SesoriPullRequestsState> implements SesoriPullRequestsCubit;

class _MutableConnectionOverlayCubit() extends StubConnectionOverlayCubit {
  void show(ConnectionOverlayState next) => emit(next);
}

class _MockPullRequestWatchListCubit()
    extends MockCubit<PullRequestWatchListState>
    implements PullRequestWatchListCubit;

const _watched = PullRequestWatchListItem(
  sessionId: "session-1",
  sessionTitle: "Fix the site",
  projectId: "project-1",
  watch: SessionPullRequestWatch(
    repository: "octo/site",
    number: 7,
    title: "Watched PR",
    url: "https://github.com/octo/site/pull/7",
    autoMerge: false,
    status: PullRequestWatchStatus.waiting(),
  ),
);

const _profile = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "codex",
  openCount: 0,
  agentCount: 0,
  skillCount: 0,
  orchestrator: SesoriOrchestratorSummary(projectId: "project-1", sessionId: "orchestrator"),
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
      initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null),
    );
    final watches = _MockPullRequestWatchListCubit();
    whenListen(
      watches,
      const Stream<PullRequestWatchListState>.empty(),
      initialState: const PullRequestWatchListLoaded(watches: [_watched], stopping: {}),
    );
    when(watches.refresh).thenAnswer((_) async {});
    final router = GoRouter(
      routes: [
        GoRoute(
          path: "/",
          builder: (_, _) => Scaffold(
            body: SesoriHomeView(
              chatBuilder: ({required projectId, required sessionId}) => const Text("the chat"),
              onSwitchComputer: ({required bridgeId, required source}) {},
              onManageComputers: ({required context}) {},
            ),
          ),
        ),
        GoRoute(path: AppRouteDef.settings.path, builder: (_, _) => const Text("settings-route")),
        GoRoute(
          path: AppRouteDef.sessionDetail.path,
          builder: (_, state) => Text("session-route ${state.uri.path}"),
        ),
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
        BlocProvider<SesoriPullRequestsCubit>.value(value: pullRequests),
        BlocProvider<PullRequestWatchListCubit>.value(value: watches),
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

  for (final (name, homeState) in [
    ("the chat", null),
    ("a failed load", const SesoriHomeState.loadFailed()),
  ]) {
    testWidgets("from $name, the computer's pull requests open, and Go to session opens its page", (tester) async {
      await tester.pumpWidget(app);
      if (homeState != null) homeStates.add(homeState);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.byKey(const Key("home-pull-requests")));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Watched PR"));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Go to session"));
      await tester.pumpAndSettle();

      expect(find.text("session-route /sessions/project-1/session-1"), findsOneWidget);
    });
  }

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
          ),
        ],
        settledTodos: [],
        quickAnswers: {},
        todoOutcomes: {},
      ),
    );
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-tab-todos")).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-todo-dns")));
    await tester.pumpAndSettle();
    expect(find.byType(SesoriTodoDetail), findsOneWidget);
    expect(find.byKey(const Key("sesori-todo-refine-dns")), findsOneWidget);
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
}
