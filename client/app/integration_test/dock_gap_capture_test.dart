// THROWAWAY, NOT COMMITTED TO #3450: renders the phone's Inbox and PRs tabs
// with the docked ring, from the real home view and fixture data only. A
// wrapper script screenshots the simulator on each SESORI_SHOTX marker.
import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/features/sesori/sesori_home_screen.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../test/helpers/test_helpers.dart"
    show StubConnectionOverlayCubit, registerDesktopLinkEmailService, testDesktopRestartOfferCubit, testSettingsCubit;

const _variant = String.fromEnvironment("CAPTURE_VARIANT", defaultValue: "a");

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

class _MockWeeklyAllowanceCubit() extends MockCubit<List<HarnessWeeklyAllowance>> implements WeeklyAllowanceCubit;

const _profile = SesoriProfileSummary(
  id: "main",
  name: "Main",
  pluginId: "claude",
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

SesoriInboxPage _page({required String id, required String title, required String intro}) => SesoriInboxPage(
  page: PendingPage(
    id: id,
    sessionId: "orchestrator",
    displaySessionId: null,
    title: title,
    intro: intro,
    sections: const [],
  ),
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: null,
  updatedAt: null,
  revision: 0,
  state: const SesoriInboxPageState.pending(),
  readAt: null,
  snoozedUntil: null,
);

const _dns = SesoriInboxTodo(
  id: "dns",
  title: "Add a DNS record for the new docs site",
  details: "Open Cloudflare",
  summary: null,
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  updatedAt: null,
  question: null,
  state: SesoriInboxTodoState.open(),
  kind: SesoriInboxTodoOrdinary(),
  readAt: null,
  snoozedUntil: null,
);

final _inbox = InboxState.loaded(
  settledPageCount: 0,
  olderPages: const InboxOlder.none(),
  settledTodoCount: 0,
  olderTodos: const InboxOlder.none(),
  expandedSections: const {},
  waitingPages: [
    _page(
      id: "p1",
      title: "Learn from your past sessions?",
      intro: "I can read your recent sessions to learn how you work.",
    ),
    _page(id: "p2", title: "Recap web's unfinished changes?", intro: "web has changes from yesterday."),
  ],
  answeredPages: const [],
  openTodos: const [_dns],
  settledTodos: const [],
  todoOutcomes: const {},
  tracksRead: false,
);

SesoriPullRequest _pr({required int number, required String title, required PullRequestWatchStatus status}) =>
    SesoriPullRequest(
      watch: SessionPullRequestWatch(
        repository: "acme/web",
        number: number,
        title: title,
        url: "https://github.com/acme/web/pull/$number",
        autoMerge: false,
        status: status,
      ),
      owner: const SesoriPullRequestOwner.sesori(),
      sessionId: "session-$number",
      otherSessionIds: const [],
    );

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets("capture the docked ring on the Inbox and PRs tabs", (tester) async {
    registerDesktopLinkEmailService();
    for (final brightness in Brightness.values) {
      final home = _MockSesoriHomeCubit();
      whenListen(
        home,
        const Stream<SesoriHomeState>.empty(),
        initialState: const SesoriHomeState.chat(
          profile: _profile,
          counts: InboxCounts(profileId: "main", questions: 2, todos: 1, unread: null),
        ),
      );
      final switcher = _MockProfileSwitcherCubit();
      whenListen(
        switcher,
        const Stream<ProfileSwitcherState>.empty(),
        initialState: const ProfileSwitcherState.ready(profiles: [_profile], openProfileId: "main"),
      );
      final inbox = _MockInboxCubit();
      when(() => inbox.markTodoRead(todoId: any(named: "todoId"))).thenAnswer((_) async {});
      whenListen(inbox, const Stream<InboxState>.empty(), initialState: _inbox);
      final pullRequests = _MockSesoriPullRequestsCubit();
      whenListen(
        pullRequests,
        const Stream<SesoriPullRequestsState>.empty(),
        initialState: SesoriPullRequestsState.loaded(
          pullRequests: [
            _pr(
              number: 42,
              title: "Recap and finish yesterday's checkout fix",
              status: const PullRequestWatchStatus.waiting(),
            ),
            _pr(number: 41, title: "Update the docs site footer", status: const PullRequestWatchStatus.ready()),
          ],
        ),
      );
      final identity = _MockBridgeIdentityCubit();
      whenListen(
        identity,
        const Stream<BridgeIdentityState>.empty(),
        initialState: const BridgeIdentityState.unnamed(),
      );
      final projects = _MockProjectListCubit();
      whenListen(projects, const Stream<ProjectListState>.empty(), initialState: const ProjectListState.loading());
      final computers = _MockComputerSwitcherCubit();
      whenListen(
        computers,
        const Stream<ComputerSwitcherState>.empty(),
        initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null, waitingCounts: {}),
      );
      final allowance = _MockWeeklyAllowanceCubit();
      whenListen(
        allowance,
        const Stream<List<HarnessWeeklyAllowance>>.empty(),
        initialState: const <HarnessWeeklyAllowance>[],
      );
      final router = GoRouter(
        routes: [
          GoRoute(
            path: "/",
            builder: (_, _) => Scaffold(
              body: SesoriHomeView(
                chatBuilder: ({required projectId, required sessionId}) => Builder(
                  builder: (context) {
                    // Stands in for a chat past its opening: the ring docks.
                    final reporter = SesoriRingHost.reporterOf(context);
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => reporter?.call(
                        report: SesoriOpeningReport(sessionId: sessionId, place: SesoriRingPlace.docked),
                      ),
                    );
                    return const SizedBox.expand();
                  },
                ),
                onSwitchComputer: ({required bridgeId, required source}) {},
                onManageComputers: ({required context}) {},
              ),
            ),
          ),
        ],
      );
      _mark(line: "SESORI_APPEARANCE: ${brightness.name}");
      await tester.pumpWidget(
        MultiBlocProvider(
          key: UniqueKey(),
          providers: [
            BlocProvider<ConnectionOverlayCubit>(create: (_) => StubConnectionOverlayCubit()),
            BlocProvider<BridgeIdentityCubit>.value(value: identity),
            BlocProvider<ProjectListCubit>.value(value: projects),
            BlocProvider<ComputerSwitcherCubit>.value(value: computers),
            BlocProvider<DesktopRestartOfferCubit>(
              create: (_) => testDesktopRestartOfferCubit(state: const DesktopRestartOfferState.hidden()),
            ),
            BlocProvider<SesoriHomeCubit>.value(value: home),
            BlocProvider<ProfileSwitcherCubit>.value(value: switcher),
            BlocProvider<InboxCubit>.value(value: inbox),
            BlocProvider<WeeklyAllowanceCubit>.value(value: allowance),
            BlocProvider<SesoriPullRequestsCubit>.value(value: pullRequests),
            BlocProvider<SettingsCubit>.value(value: testSettingsCubit(account: null)),
          ],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            theme: buildPregoThemeData(brightness: brightness),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await Future<void>.delayed(const Duration(seconds: 2));
      for (final tab in ["inbox", "pullRequests"]) {
        await tester.tap(find.byKey(Key("sesori-tab-$tab")).first);
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        _mark(line: "SESORI_SHOTX: $_variant-phone-$tab-${brightness.name}");
        await Future<void>.delayed(const Duration(milliseconds: 1500));
      }
      router.dispose();
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}

void _mark({required String line}) {
  // ignore: avoid_print, the wrapper reads these markers
  print(line);
}
