// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Captures the ring-halo-voice review clips on desktop: the real
// `DesktopSesoriView` at 1280×800 with the real `SesoriOpening` as its chat,
// fixture data only. Sesori's first words stream in with a short pause (under
// the 500 ms hold) and a long one (over it); the ring speaks through its halo
// and colours.
//
// Writes one PNG per frame to $RING_HALO_VOICE_FRAMES/<variant>/, for ffmpeg.
// Skipped unless that variable is set.
import "dart:async";
import "dart:io";
import "dart:ui" as ui;

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/widgets/desktop_command_palette.dart";
import "package:sesori_desktop/core/widgets/desktop_connection_pill_slot.dart";
import "package:sesori_desktop/core/widgets/desktop_title_line.dart";
import "package:sesori_desktop/features/sesori/desktop_sesori_screen.dart";
import "package:sesori_desktop/features/sesori/desktop_sesori_side_panel.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

final _framesDir = Platform.environment["RING_HALO_VOICE_FRAMES"];

const _fps = 25;
const _loop = Duration(seconds: 9);
const _wordGap = Duration(milliseconds: 95);
const _a = "Hi, I'm Sesori. I work from your computer, with the tools you already use.";
const _b = " Claude Code and Codex are ready on Studio Mac.";
const _c = "\n\nWant a quick recap of where you left off?";

enum _Variant(final String name, final Brightness brightness, final bool reduced) {
  light("light", Brightness.light, false),
  dark("dark", Brightness.dark, false),
  reducedLight("reduced-light", Brightness.light, true),
}

class const _Beat({
  required final Duration at,
  required final String text,
  required final bool done,
  required final String caption,
});

List<_Beat> _scriptBeats() {
  final beats = <_Beat>[const _Beat(at: Duration.zero, text: "", done: false, caption: "Resting")];
  final text = StringBuffer();
  void stream({required Duration from, required String words}) {
    final parts = RegExp(r"\s*\S+").allMatches(words).map((match) => match.group(0) ?? "").toList();
    for (final (index, part) in parts.indexed) {
      text.write(part);
      beats.add(_Beat(at: from + _wordGap * index, text: text.toString(), done: false, caption: "Streaming"));
    }
  }

  stream(from: const Duration(milliseconds: 600), words: _a);
  beats.add(_Beat(at: const Duration(milliseconds: 2030), text: text.toString(), done: false, caption: "Pause 350 ms"));
  stream(from: const Duration(milliseconds: 2280), words: _b);
  beats.add(_Beat(at: const Duration(milliseconds: 3140), text: text.toString(), done: false, caption: "Pause 1.6 s"));
  stream(from: const Duration(milliseconds: 4640), words: _c);
  beats.add(_Beat(at: const Duration(milliseconds: 5500), text: text.toString(), done: true, caption: "Done"));
  return beats;
}

/// The beat showing [elapsed] into a loop.
_Beat _beatAt({required List<_Beat> beats, required Duration elapsed}) =>
    beats.lastWhere((beat) => beat.at <= elapsed, orElse: () => beats.first);

void main() {
  setUpAll(() async {
    final satoshi = FontLoader("packages/theme_prego/Satoshi Prego");
    for (final weight in ["Light", "Regular", "Medium", "Bold"]) {
      satoshi.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await satoshi.load();
    for (final (family, file) in [
      ("TablerThin", "TablerIcons/TablerIcons-Thin.ttf"),
      ("TablerLight", "TablerIcons/TablerIcons-Light.ttf"),
      ("TablerRegular", "TablerIcons/TablerIcons-Regular.ttf"),
      ("TablerSolid", "TablerIcons/TablerIcons-Solid.ttf"),
      ("VESPRLight", "VESPRIcons/VESPRIcons-Light.ttf"),
      ("VESPRRegular", "VESPRIcons/VESPRIcons-Regular.ttf"),
      ("VESPRSolid", "VESPRIcons/VESPRIcons-Solid.ttf"),
    ]) {
      for (final name in [family, "packages/theme_prego/$family"]) {
        await (FontLoader(name)..addFont(rootBundle.load("packages/theme_prego/assets/fonts/$file"))).load();
      }
    }
    registerFallbackValue(const DesktopSidePanelLayout());
  });

  for (final variant in _Variant.values) {
    testWidgets("ring halo voice, desktop ${variant.name}", skip: _framesDir == null, (tester) async {
      final dir = Directory("$_framesDir/${variant.name}")..createSync(recursive: true);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final beats = _scriptBeats();
      final beat = ValueNotifier<_Beat>(beats.first);
      final cycle = ValueNotifier<int>(0);
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: _DesktopPage(variant: variant, beat: beat, cycle: cycle),
        ),
      );
      // The shader compiles off the frame loop, so it needs real time.
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 20));
      }

      const frame = Duration(microseconds: 1000000 ~/ _fps);
      final frames = _loop.inMicroseconds ~/ frame.inMicroseconds;
      // One whole loop to warm up (the ring's first ignite), then one captured.
      for (var pass = 0; pass < 2; pass++) {
        cycle.value = pass;
        for (var index = 0; index < frames; index++) {
          beat.value = _beatAt(beats: beats, elapsed: frame * index);
          await tester.pump(frame);
          if (pass == 0) continue;
          await tester.runAsync(() async {
            final render = boundary.currentContext?.findRenderObject();
            if (render is! RenderRepaintBoundary) throw StateError("no boundary");
            final image = await render.toImage();
            final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            image.dispose();
            if (bytes == null) throw StateError("no bytes");
            File("${dir.path}/${index.toString().padLeft(4, "0")}.png").writeAsBytesSync(bytes.buffer.asUint8List());
          });
        }
      }
      // Leave the page so its timers end.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 8));
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}

class _Repository() extends Mock implements DesktopInstanceRepository;

class _MockOpeningRepository() extends Mock implements SesoriOpeningRepository;

class _MockSesoriHomeCubit() extends MockCubit<SesoriHomeState> implements SesoriHomeCubit;

class _MockProfileSwitcherCubit() extends MockCubit<ProfileSwitcherState> implements ProfileSwitcherCubit;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit;

class _MockAgentsCubit() extends MockCubit<AgentsState> implements AgentsCubit;

class _MockCalendarCubit() extends MockCubit<CalendarState> implements CalendarCubit;

class _MockSesoriWorkCubit() extends MockCubit<SesoriWorkState> implements SesoriWorkCubit;

class _MockSesoriPullRequestsCubit() extends MockCubit<SesoriPullRequestsState> implements SesoriPullRequestsCubit;

class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;

class _MockFileAccessCubit() extends MockCubit<FileAccessState> implements FileAccessCubit;

class _MockWeeklyAllowanceCubit() extends MockCubit<List<HarnessWeeklyAllowance>> implements WeeklyAllowanceCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit {
  @override
  Future<void> refreshWaitingCounts() async {}
}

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

const _bridgeControlState = BridgeControlState(
  trayAvailability: SystemTrayAvailability.available,
  activity: BridgeControlActivity.idle,
  statusLabel: "Bridge: On",
  statusDetail: null,
  processState: BridgeProcessStopped(),
  desiredState: BridgeProcessDesiredState.on,
  toggleTarget: BridgeProcessDesiredState.off,
  launchAtLoginEnabled: false,
  controlStatus: BridgeControlStatus.offline,
  updateState: DesktopUpdateManagedBySystem(),
);

/// The desktop Sesori page with [beat] streaming into its opening.
class const _DesktopPage({
  required final _Variant variant,
  required final ValueListenable<_Beat> beat,
  required final ValueListenable<int> cycle,
}) extends StatefulWidget {
  @override
  State<_DesktopPage> createState() => _DesktopPageState();
}

class _DesktopPageState() extends State<_DesktopPage> {
  late final _repository = _Repository();
  late final _openingRepository = _MockOpeningRepository();
  final _cover = DesktopTrailingPanelCover();
  final _pageCommands = DesktopPageCommands();

  late final _home = _MockSesoriHomeCubit();
  late final _switcher = _MockProfileSwitcherCubit();
  late final _inbox = _MockInboxCubit();
  late final _agents = _MockAgentsCubit();
  late final _pullRequests = _MockSesoriPullRequestsCubit();
  late final _projectList = _MockProjectListCubit();
  late final _fileAccess = _MockFileAccessCubit();
  late final _bridgeControl = _MockBridgeControlCubit();
  late final _computers = _MockComputerSwitcherCubit();
  late final _allowance = _MockWeeklyAllowanceCubit();
  late final _calendar = _MockCalendarCubit();
  late final _work = _MockSesoriWorkCubit();

  @override
  void initState() {
    super.initState();
    when(_repository.readSidePanelLayout).thenAnswer((_) async => const DesktopSidePanelLayout(width: 360));
    when(() => _repository.writeSidePanelLayout(layout: any(named: "layout"))).thenAnswer((_) async {});
    when(() => _openingRepository.isDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async => false);
    when(() => _openingRepository.markDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async {});
    whenListen(
      _home,
      const Stream<SesoriHomeState>.empty(),
      initialState: const SesoriHomeState.chat(
        profile: _profile,
        counts: InboxCounts(profileId: "main", questions: 0, todos: 0, unread: null),
      ),
    );
    whenListen(
      _switcher,
      const Stream<ProfileSwitcherState>.empty(),
      initialState: const ProfileSwitcherState.ready(profiles: [_profile], openProfileId: "main"),
    );
    whenListen(
      _inbox,
      const Stream<InboxState>.empty(),
      initialState: const InboxState.loaded(
        settledPageCount: 0,
        olderPages: InboxOlder.none(),
        settledTodoCount: 0,
        olderTodos: InboxOlder.none(),
        expandedSections: {},
        waitingPages: [],
        answeredPages: [],
        openTodos: [],
        settledTodos: [],
        todoOutcomes: {},
        tracksRead: false,
      ),
    );
    whenListen(
      _agents,
      const Stream<AgentsState>.empty(),
      initialState: const AgentsState.loaded(sesori: SesoriAgentActivity.idle(), agents: [], retired: []),
    );
    whenListen(
      _pullRequests,
      const Stream<SesoriPullRequestsState>.empty(),
      initialState: const SesoriPullRequestsState.loaded(pullRequests: []),
    );
    whenListen(
      _projectList,
      const Stream<ProjectListState>.empty(),
      initialState: const ProjectListState.loaded(projects: []),
    );
    whenListen(
      _fileAccess,
      const Stream<FileAccessState>.empty(),
      initialState: const FileAccessState(status: FileAccessStatus.unsupported, dismissed: false),
    );
    whenListen(_bridgeControl, const Stream<BridgeControlState>.empty(), initialState: _bridgeControlState);
    whenListen(
      _computers,
      const Stream<ComputerSwitcherState>.empty(),
      initialState: const ComputerSwitcherState(computers: [], targetId: null, localId: null, waitingCounts: {}),
    );
    whenListen(
      _allowance,
      const Stream<List<HarnessWeeklyAllowance>>.empty(),
      initialState: const <HarnessWeeklyAllowance>[],
    );
    whenListen(_calendar, const Stream<CalendarState>.empty(), initialState: const CalendarState.loadFailed());
    whenListen(
      _work,
      const Stream<SesoriWorkState>.empty(),
      initialState: const SesoriWorkState.loaded(openItems: [], blockedItems: [], doneItems: []),
    );
  }

  @override
  Widget build(BuildContext context) {
    final variant = widget.variant;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildPregoThemeData(brightness: variant.brightness),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: variant.reduced),
        child: child ?? const SizedBox.shrink(),
      ),
      home: PregoInteractionScope(
        mode: PregoInteractionMode.pointer,
        child: MultiBlocProvider(
          providers: [
            RepositoryProvider.value(value: _cover),
            BlocProvider(create: (_) => DesktopSidePanelCubit(repository: _repository)),
            BlocProvider<SesoriHomeCubit>.value(value: _home),
            BlocProvider<ProfileSwitcherCubit>.value(value: _switcher),
            BlocProvider<InboxCubit>.value(value: _inbox),
            BlocProvider<WeeklyAllowanceCubit>.value(value: _allowance),
            BlocProvider<SesoriPullRequestsCubit>.value(value: _pullRequests),
            BlocProvider<ProjectListCubit>.value(value: _projectList),
            BlocProvider<FileAccessCubit>.value(value: _fileAccess),
            BlocProvider<BridgeControlCubit>.value(value: _bridgeControl),
            BlocProvider<ComputerSwitcherCubit>.value(value: _computers),
            BlocProvider<AgentsCubit>.value(value: _agents),
            RepositoryProvider.value(value: _pageCommands),
          ],
          child: DesktopTitleLineScope(
            child: Stack(
              children: [
                Navigator(
                  onGenerateRoute: (_) => MaterialPageRoute<void>(
                    builder: (_) => DesktopSesoriView(
                      chatBuilder: ({required projectId, required sessionId}) => BlocProvider(
                        create: (_) => SesoriOpeningCubit(repository: _openingRepository, sessionId: sessionId),
                        child: SesoriOpening(
                          child: ListenableBuilder(
                            listenable: Listenable.merge([widget.beat, widget.cycle]),
                            builder: (context, _) {
                              final scope = SessionDetailOpeningScope.maybeOf(context);
                              if (scope == null) return const SizedBox.shrink();
                              return scope.transcriptBuilder(
                                state: _state(beat: widget.beat.value, cycle: widget.cycle.value),
                                transcript: const SizedBox.shrink(),
                              );
                            },
                          ),
                        ),
                      ),
                      onOpenSettings: () {},
                      onOpenAccountSettings: () {},
                      onOpenHarnessSettings: () async {},
                      onOpenHarness: ({required pluginId}) async {},
                      onNewProfile: () {},
                      createPendingPageCubit: ({required profileId, required pageId}) => throw UnimplementedError(),
                      panelContent: DesktopSesoriPanelContent(
                        createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
                        createAgentCubit: ({required agentId}) => throw UnimplementedError(),
                        aiWritesOf: ({required agentId}) => testAiWrites(),
                        loadAgentModels: ({required projectId, required pluginId}) async => const [],
                        createCalendarCubit: () => _calendar,
                        createSesoriWorkCubit: () => _work,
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
                Positioned(
                  left: 16,
                  bottom: 12,
                  child: ValueListenableBuilder<_Beat>(
                    valueListenable: widget.beat,
                    builder: (context, beat, _) => Material(
                      type: MaterialType.transparency,
                      child: Text(
                        "Proposal · ${beat.caption}${variant.reduced ? " · reduced motion" : ""}",
                        style: context.prego.textTheme.textXs.medium.copyWith(color: context.prego.colors.textTertiary),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static SessionDetailLoaded _state({required _Beat beat, required int cycle}) {
    final messageId = "a$cycle";
    final partId = "$messageId-text";
    final streaming = !beat.done && beat.text.isNotEmpty;
    return SessionDetailLoaded(
      launchHandoff: null,
      interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
      messages: [
        MessageWithParts(
          info: Message.assistant(
            id: messageId,
            sessionID: "orchestrator",
            agent: null,
            modelID: null,
            providerID: null,
            time: null,
            notice: null,
          ),
          parts: [
            MessagePart.text(
              id: partId,
              sessionID: "orchestrator",
              messageID: messageId,
              text: streaming ? "" : beat.text,
            ),
          ],
        ),
      ],
      olderMessagesCursor: null,
      userMessagesBeforeOldest: 0,
      promptIndex: null,
      streamingText: streaming ? {partId: beat.text} : const {},
      sessionStatus: streaming ? const SessionStatus.busy(since: null) : const SessionStatus.idle(),
      pendingQuestions: const [],
      pendingPermissions: const [],
      sessionTitle: null,
      session: testConstSession,
      pluginId: "claude",
      supportsPromptAttachments: false,
      supportsFileUploads: false,
      offersSessionMcp: true,
      sideQuestions: SideQuestionAvailability.unresolved,
      assistantAgentModel: null,
      children: const [],
      childStatuses: const {},
      isRootSession: true,
      isArchived: false,
      queuedMessages: const [],
      bridgePromptAttachments: const {},
      localSend: const LocalSendPhase.idle(),
      availableAgents: const [],
      availableProviders: const [],
      availableCommands: const [],
      selectedAgent: "build",
      selectedAgentModel: null,
      promptDefaults: null,
      fastMode: false,
      stagedCommand: null,
      isRefreshing: false,
      cannotContinueMessage: null,
      namesCommandInvocations: false,
    );
  }
}
