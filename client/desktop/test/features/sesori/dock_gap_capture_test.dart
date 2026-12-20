import "dart:async";
import "dart:io";
import "dart:ui" as ui;

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart" show RenderRepaintBoundary;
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

  /// How many times the page opened the harness list.
  late int harnessLists;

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

  setUpAll(() => registerFallbackValue(const DesktopSidePanelLayout()));

  setUp(() {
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
    harnessLists = 0;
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
    switcher = _MockProfileSwitcherCubit();
    whenListen(
      switcher,
      const Stream<ProfileSwitcherState>.empty(),
      initialState: const ProfileSwitcherState.ready(profiles: [profile], openProfileId: "main"),
    );
    inbox = _MockInboxCubit();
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
    whenListen(
      fileAccess,
      const Stream<FileAccessState>.empty(),
      initialState: const FileAccessState(status: FileAccessStatus.unsupported, dismissed: false),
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

  Future<void> pumpPage(
    WidgetTester tester, {
    double width = 1200,
    Brightness brightness = Brightness.light,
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
      RepaintBoundary(
        key: _captureKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          // As the desktop app's pages, the panel's included, its routes are
          // selection areas.
          theme: buildPregoThemeData(brightness: brightness).copyWith(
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
                BlocProvider(create: (_) => DesktopSidePanelCubit(repository: repository)),
                BlocProvider<SesoriHomeCubit>.value(value: home),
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
                          final prego = context.prego;
                          final style = prego.textTheme.textMd.regular.copyWith(color: prego.colors.textPrimary);
                          // CAPTURE: stands in for Sesori's opening, with the real ring slot.
                          return SizedBox.expand(
                            key: const Key("orchestrator-chat"),
                            child: SafeArea(
                              child: Align(
                                alignment: const Alignment(0, -0.5),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 560),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Padding(
                                          padding: EdgeInsets.symmetric(vertical: 40),
                                          child: Center(child: SesoriRingSlot(sessionId: "orchestrator")),
                                        ),
                                        Text(
                                          "Claude Code and Codex are ready on Studio Mac. I see three projects: api-server, web and mobile-app.",
                                          style: style,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          "web has unfinished changes from yesterday. Want a quick recap of where you left off?",
                                          style: style,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      onOpenSettings: () {},
                      onOpenAccountSettings: () {},
                      onOpenHarnessSettings: () {
                        harnessLists++;
                        return harnessSettingsClosed.future;
                      },
                      onOpenHarness: ({required pluginId}) {
                        harnessPages.add(pluginId);
                        return harnessSettingsClosed.future;
                      },
                      onNewProfile: () => newProfileOpens++,
                      createPendingPageCubit: ({required profileId, required pageId}) => throw UnimplementedError(),
                      panelContent: DesktopSesoriPanelContent(
                        createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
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

  /// CAPTURE: writes the page's current frame as a PNG.
  Future<void> shoot(WidgetTester tester, {required String path}) async {
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_captureKey));
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes != null) await File(path).writeAsBytes(bytes.buffer.asUint8List());
    });
  }

  Future<void> loadFonts() async {
    final font = FontLoader("packages/theme_prego/Satoshi Prego");
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
    for (final family in ["TablerThin", "TablerLight", "TablerRegular", "TablerSolid"]) {
      final icons = FontLoader("packages/theme_prego/$family");
      icons.addFont(
        rootBundle.load("packages/theme_prego/assets/fonts/TablerIcons/TablerIcons-${family.substring(6)}.ttf"),
      );
      await icons.load();
    }
  }

  const out = String.fromEnvironment("CAPTURE_OUT", defaultValue: "/tmp/dock-gap-desktop");
  const variant = String.fromEnvironment("CAPTURE_VARIANT", defaultValue: "a");

  for (final brightness in Brightness.values) {
    for (final width in [1280.0, 560.0]) {
      testWidgets("capture first-run toolbar ${brightness.name} $width", (tester) async {
        await loadFonts();
        whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withQuestions);
        whenListen(
          home,
          homeStates.stream,
          initialState: const SesoriHomeState.firstRun(
            eligibleHarnesses: [
              SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
            ],
            setup: SesoriFirstRunSetup.idle(),
          ),
        );
        await pumpPage(
          tester,
          width: width,
          brightness: brightness,
          extraProviders: recoveryProviders(),
          settle: false,
        );
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        Directory(out).createSync(recursive: true);
        await shoot(tester, path: "$out/$variant-firstrun-${brightness.name}-${width.toInt()}.png");
      });

      testWidgets("capture dock flight ${brightness.name} $width", (tester) async {
        await loadFonts();
        whenListen(inbox, const Stream<InboxState>.empty(), initialState: _withQuestions);
        await pumpPage(tester, width: width, brightness: brightness, settle: false);
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        final reporter = SesoriRingHost.reporterOf(tester.element(find.byKey(const Key("orchestrator-chat"))));
        if (reporter == null) throw StateError("no ring host");
        reporter(
          report: const SesoriOpeningReport(sessionId: "orchestrator", place: SesoriRingPlace.centred),
        );
        await tester.pump();
        final dir = "$out/$variant-flight-${brightness.name}-${width.toInt()}";
        Directory(dir).createSync(recursive: true);
        var index = 0;
        Future<void> frames(int count) async {
          for (var frame = 0; frame < count; frame++) {
            await tester.pump(const Duration(milliseconds: 40));
            await shoot(tester, path: "$dir/${(index++).toString().padLeft(4, "0")}.png");
          }
        }

        await frames(20);
        reporter(
          report: const SesoriOpeningReport(sessionId: "orchestrator", place: SesoriRingPlace.docked),
        );
        await frames(45);
      });
    }
  }
}

const _captureKey = Key("capture");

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
  readAt: null,
  snoozedUntil: null,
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
  readAt: null,
  snoozedUntil: null,
);

const _withDns = InboxState.loaded(
  settledPageCount: 0,
  olderPages: InboxOlder.none(),
  settledTodoCount: 0,
  olderTodos: InboxOlder.none(),
  expandedSections: {InboxSettledSection.answeredPages, InboxSettledSection.closedTodos},
  waitingPages: [],
  answeredPages: [],
  openTodos: [_dns],
  settledTodos: [_doneMx],
  todoOutcomes: {},
  tracksRead: false,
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
  readAt: null,
  snoozedUntil: null,
);

final _withQuestions = InboxState.loaded(
  settledPageCount: 0,
  olderPages: const InboxOlder.none(),
  settledTodoCount: 0,
  olderTodos: const InboxOlder.none(),
  expandedSections: const {},
  waitingPages: [for (var i = 0; i < 8; i++) _waitingPage(id: "q$i")],
  answeredPages: const [],
  openTodos: const [_dns],
  settledTodos: const [],
  todoOutcomes: const {},
  tracksRead: false,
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

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit;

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
