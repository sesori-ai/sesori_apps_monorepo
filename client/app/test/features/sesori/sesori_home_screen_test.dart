import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart" show AppLocalizations, HomeComputerButton;
import "package:sesori_dart_core/sesori_dart_core.dart";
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

  setUp(() {
    final home = _MockSesoriHomeCubit();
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
    final inbox = _MockInboxCubit();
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
    final projects = _MockProjectListCubit();
    projectStates = StreamController<ProjectListState>();
    addTearDown(projectStates.close);
    whenListen(projects, projectStates.stream, initialState: const ProjectListState.loading());
    final computers = _MockComputerSwitcherCubit();
    whenListen(
      computers,
      const Stream<ComputerSwitcherState>.empty(),
      initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null),
    );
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
      ],
    );
    addTearDown(router.dispose);
    final overlay = StubConnectionOverlayCubit();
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
