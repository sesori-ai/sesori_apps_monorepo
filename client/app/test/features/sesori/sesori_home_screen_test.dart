import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart" show AppLocalizations, SesoriTodoDetail;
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
  late Widget app;
  late _MockSesoriPullRequestsCubit pullRequests;
  late _MockInboxCubit inbox;

  setUp(() {
    final home = _MockSesoriHomeCubit();
    whenListen(
      home,
      const Stream<SesoriHomeState>.empty(),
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
    final projects = _MockProjectListCubit();
    whenListen(projects, const Stream<ProjectListState>.empty(), initialState: const ProjectListState.loading());
    final computers = _MockComputerSwitcherCubit();
    whenListen(
      computers,
      const Stream<ComputerSwitcherState>.empty(),
      initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null),
    );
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
      child: MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SesoriHomeView(
            chatBuilder: ({required projectId, required sessionId}) => const Text("the chat"),
            onSwitchComputer: ({required bridgeId, required source}) {},
            onManageComputers: ({required context}) {},
          ),
        ),
      ),
    );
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
