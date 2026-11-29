import "dart:async";
import "dart:math" as math;

import "package:bloc_test/bloc_test.dart";
import "package:desktop_drop/desktop_drop.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/di/injection.dart";
import "package:sesori_desktop/core/routing/desktop_router.dart";
import "package:sesori_desktop/core/widgets/desktop_page_toolbar.dart";
import "package:sesori_desktop/core/widgets/desktop_transcript_width.dart";
import "package:sesori_desktop/features/new_session/desktop_new_session_screen.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockNewSessionCubit() extends MockCubit<NewSessionState> implements NewSessionCubit;
class _MockAuthGateCubit() extends MockCubit<AuthGateState> implements AuthGateCubit;
class _MockProjectListCubit() extends MockCubit<ProjectListState> implements ProjectListCubit;

/// The live project list the page names its project from.
BlocProvider<ProjectListCubit> _projectList({required List<ProjectSummary> projects}) {
  final cubit = _MockProjectListCubit();
  final state = ProjectListState.loaded(projects: projects, folderProjects: projects, scratchProject: null);
  whenListen(cubit, const Stream<ProjectListState>.empty(), initialState: state);
  return BlocProvider<ProjectListCubit>.value(value: cubit);
}

class _MockChatInputModeCubit() extends MockCubit<ChatInputMode> implements ChatInputModeCubit;
class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;
class _MockFileAccessCubit() extends MockCubit<FileAccessState> implements FileAccessCubit;

class _MockPluginManagementService() extends Mock implements PluginManagementService;
class _MockCatalogRescanService() extends Mock implements CatalogRescanService;
class _MockUrlLauncher() extends Mock implements UrlLauncher;
class _MockComposerAttachmentDispatcher() extends Mock implements ComposerAttachmentDispatcher;

const _config = NewSessionComposeConfig(
  availablePlugins: [],
  selectedPlugin: null,
  supportsFileUploads: false,
  options: NewSessionOptionsLoadState.unsupported(),
  backendScope: NewSessionBackendScope.verified(bridgeId: null),
  isPluginDiscoveryInFlight: false,
  projectWorktreeCapability: NewSessionProjectWorktreeCapability.supported,
);

// The route can lack the name; the loaded list supplies it.
const _project = NewSessionProject(id: "project-1", name: null, kind: ProjectKind.folder);

const _state = NewSessionState.composing(project: _project, config: _config, phase: NewSessionPhase.idle());

void main() {
  setUp(() {
    final voice = MockVoiceTranscriptionService();
    stubVoiceTranscriptionService(service: voice);
    getIt.registerSingleton<VoiceTranscriptionService>(voice);
  });

  tearDown(getIt.reset);

  testWidgets("desktop new session stays text-first with a persisted voice-first preference", (tester) async {
    final newSessionCubit = _MockNewSessionCubit();
    final inputModeCubit = _MockChatInputModeCubit();
    when(() => newSessionCubit.state).thenReturn(_state);
    whenListen(newSessionCubit, const Stream<NewSessionState>.empty(), initialState: _state);
    when(() => newSessionCubit.needsHarnessDiscovery).thenReturn(false);
    when(() => newSessionCubit.hasNoHarnesses).thenReturn(false);
    when(newSessionCubit.readDedicatedWorktreePreference).thenAnswer((_) async => true);
    when(() => newSessionCubit.canSubmit).thenReturn(true);
    when(() => newSessionCubit.composerPresentation).thenReturn(const NewSessionComposerReady());
    when(() => newSessionCubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
    when(() => newSessionCubit.offersAttachments).thenReturn(true);
    when(() => newSessionCubit.initialAttachments).thenReturn(const []);
    when(() => newSessionCubit.composerDraftIdentity).thenReturn(ComposerDraftRepository.newSessionIdentity);
    when(() => inputModeCubit.state).thenReturn(ChatInputMode.voiceFirst);
    whenListen(inputModeCubit, const Stream<ChatInputMode>.empty(), initialState: ChatInputMode.voiceFirst);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<NewSessionCubit>.value(value: newSessionCubit),
          BlocProvider<ChatInputModeCubit>.value(value: inputModeCubit),
          _projectList(projects: const []),
        ],
        child: MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DesktopNewSessionView(
            onBack: () {},
            onOpenHarnessSettings: () {},
            onSessionCreated: ({required session, required project}) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text("New session"), findsOneWidget);
    expect(find.text("New worktree"), findsOneWidget);
    expect(find.text("Ask anything..."), findsOneWidget);
    expect(find.bySemanticsLabel("Start recording"), findsNothing);
    expect(
      tester.widget<PromptInput>(find.byType(PromptInput)).surfaceStyleController.value,
      PregoComposerSurfaceStyle.emphasized,
    );

    await tester.tap(find.text("Ask anything..."));
    await tester.pump();
    expect(find.byType(EditableText), findsOneWidget);
  });
  testWidgets("files dropped on the page reach its composer", (tester) async {
    final newSessionCubit = _MockNewSessionCubit();
    final inputModeCubit = _MockChatInputModeCubit();
    final dispatcher = _MockComposerAttachmentDispatcher();
    getIt.registerSingleton<ComposerAttachmentDispatcher>(dispatcher);
    when(
      () => dispatcher.routeHostPaths(
        source: ComposerAttachmentSource.drop,
        paths: any(named: "paths"),
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenAnswer(
      (_) async => const ComposerAttachOutcome(attachments: [], insertedText: "/work/notes.dart", rejections: {}),
    );
    when(() => newSessionCubit.state).thenReturn(_state);
    whenListen(newSessionCubit, const Stream<NewSessionState>.empty(), initialState: _state);
    when(() => newSessionCubit.needsHarnessDiscovery).thenReturn(false);
    when(() => newSessionCubit.hasNoHarnesses).thenReturn(false);
    when(newSessionCubit.readDedicatedWorktreePreference).thenAnswer((_) async => true);
    when(() => newSessionCubit.canSubmit).thenReturn(true);
    when(() => newSessionCubit.composerPresentation).thenReturn(const NewSessionComposerReady());
    when(() => newSessionCubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
    when(() => newSessionCubit.offersAttachments).thenReturn(true);
    when(() => newSessionCubit.initialAttachments).thenReturn(const []);
    when(() => newSessionCubit.composerDraftIdentity).thenReturn(ComposerDraftRepository.newSessionIdentity);
    when(() => inputModeCubit.state).thenReturn(ChatInputMode.textFirst);
    whenListen(inputModeCubit, const Stream<ChatInputMode>.empty(), initialState: ChatInputMode.textFirst);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<NewSessionCubit>.value(value: newSessionCubit),
          BlocProvider<ChatInputModeCubit>.value(value: inputModeCubit),
          _projectList(projects: const []),
        ],
        child: MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DesktopNewSessionView(
            onBack: () {},
            onOpenHarnessSettings: () {},
            onSessionCreated: ({required session, required project}) {},
          ),
        ),
      ),
    );
    await tester.pump();

    tester
        .widget<DropTarget>(find.byType(DropTarget))
        .onDragDone
        ?.call(
          DropDoneDetails(
            files: [DropItemFile("/work/notes.dart")],
            localPosition: Offset.zero,
            globalPosition: Offset.zero,
          ),
        );
    await tester.pumpAndSettle();

    verify(
      () => dispatcher.routeHostPaths(
        source: ComposerAttachmentSource.drop,
        paths: ["/work/notes.dart"],
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: 0,
      ),
    ).called(1);
  });

  testWidgets("the page is one centred column under the toolbar, and choosing another project moves its composer", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final newSessionCubit = _MockNewSessionCubit();
    final inputModeCubit = _MockChatInputModeCubit();
    when(() => newSessionCubit.state).thenReturn(_state);
    whenListen(newSessionCubit, const Stream<NewSessionState>.empty(), initialState: _state);
    when(() => newSessionCubit.needsHarnessDiscovery).thenReturn(false);
    when(() => newSessionCubit.hasNoHarnesses).thenReturn(false);
    when(newSessionCubit.readDedicatedWorktreePreference).thenAnswer((_) async => true);
    when(() => newSessionCubit.canSubmit).thenReturn(true);
    when(() => newSessionCubit.composerPresentation).thenReturn(const NewSessionComposerReady());
    when(() => newSessionCubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
    when(() => newSessionCubit.offersAttachments).thenReturn(true);
    when(() => newSessionCubit.initialAttachments).thenReturn(const []);
    when(() => newSessionCubit.composerDraftIdentity).thenReturn(ComposerDraftRepository.newSessionIdentity);
    when(() => inputModeCubit.state).thenReturn(ChatInputMode.textFirst);
    whenListen(inputModeCubit, const Stream<ChatInputMode>.empty(), initialState: ChatInputMode.textFirst);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<NewSessionCubit>.value(value: newSessionCubit),
          BlocProvider<ChatInputModeCubit>.value(value: inputModeCubit),
          _projectList(
            projects: [
              testProjectSummary(id: "project-1", name: "Sesori"),
              testProjectSummary(id: "project-2", name: "Landing"),
            ],
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DesktopNewSessionView(
            onBack: () {},
            onOpenHarnessSettings: () {},
            onSessionCreated: ({required session, required project}) {},
          ),
        ),
      ),
    );
    await tester.pump();

    final toolbar = tester.getRect(find.byType(DesktopPageToolbar));
    final heading = tester.getRect(find.text("What should we work on?"));
    final input = tester.getRect(find.byType(PromptInput));
    final workspace = tester.getRect(find.text("New worktree"));
    expect(toolbar.top, 0);
    expect(heading.top, greaterThan(toolbar.bottom));
    expect(input.width, desktopComposerWidth);
    expect(input.center.dx, 700);
    expect(workspace.top, greaterThan(heading.bottom));
    expect(input.top, greaterThan(workspace.bottom));
    // Centred, not anchored: the pane keeps room below the column.
    expect(input.bottom, lessThan(800));

    expect(
      find.descendant(of: find.byKey(const Key("new_session_project")), matching: find.text("Sesori")),
      findsOneWidget,
    );
    // The picker names the project; the toolbar carries no crumb.
    expect(find.byKey(const Key("desktop-page-breadcrumb")), findsNothing);

    await tester.tap(find.byKey(const Key("new_session_project")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Landing"));
    await tester.pumpAndSettle();
    // The same page's composer moves there.
    verify(
      () => newSessionCubit.selectProject(
        project: const NewSessionProject(id: "project-2", name: "Landing", kind: ProjectKind.folder),
      ),
    ).called(1);
  });

  testWidgets("at Send the page becomes the session, moving the same composer to the bottom edge", (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sending = NewSessionState.composing(
      project: _project,
      config: _config,
      phase: NewSessionPhase.sending(
        submission: NewSessionSubmissionSnapshot.text(
          draft: ComposerDraft.typed(text: "Go"),
          attachments: const [],
        ),
        launchId: "launch-1",
        startedAt: DateTime.utc(2026, 9, 27),
        followUps: const [],
        promptTurnShapes: const PromptTurnShapes(),
      ),
    );
    final newSessionCubit = _MockNewSessionCubit();
    final inputModeCubit = _MockChatInputModeCubit();
    final states = StreamController<NewSessionState>();
    addTearDown(states.close);
    whenListen(newSessionCubit, states.stream, initialState: _state);
    when(() => newSessionCubit.needsHarnessDiscovery).thenReturn(false);
    when(() => newSessionCubit.hasNoHarnesses).thenReturn(false);
    when(newSessionCubit.readDedicatedWorktreePreference).thenAnswer((_) async => true);
    when(() => newSessionCubit.canSubmit).thenReturn(true);
    when(() => newSessionCubit.composerPresentation).thenReturn(const NewSessionComposerReady());
    when(() => newSessionCubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
    when(() => newSessionCubit.offersAttachments).thenReturn(true);
    when(() => newSessionCubit.initialAttachments).thenReturn(const []);
    when(() => newSessionCubit.composerDraftIdentity).thenReturn(ComposerDraftRepository.newSessionIdentity);
    when(() => inputModeCubit.state).thenReturn(ChatInputMode.textFirst);
    whenListen(inputModeCubit, const Stream<ChatInputMode>.empty(), initialState: ChatInputMode.textFirst);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<NewSessionCubit>.value(value: newSessionCubit),
          BlocProvider<ChatInputModeCubit>.value(value: inputModeCubit),
          _projectList(projects: const []),
        ],
        child: MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DesktopNewSessionView(
            onBack: () {},
            onOpenHarnessSettings: () {},
            onSessionCreated: ({required session, required project}) {},
          ),
        ),
      ),
    );
    await tester.pump();
    final prompt = find.byType(PromptInput);
    final promptState = tester.state(prompt);
    final centredRect = tester.getRect(prompt);

    states.add(sending);
    await tester.pump();
    // The move is animated: the toolbar is still fading out, and the composer
    // (where it paints, and so where it takes taps) is on its way down.
    expect(find.byType(DesktopPageToolbar), findsOneWidget);
    await tester.pump();
    expect(tester.getRect(prompt).top, closeTo(centredRect.top, 0.01));
    await tester.pump(const Duration(milliseconds: 120));
    final midwayRect = tester.getRect(prompt);
    await tester.pumpAndSettle();

    // The same composer, not a new one, now spans the session page's 760 px
    // composer column at the bottom edge; the toolbar is gone.
    expect(tester.state(prompt), same(promptState));
    expect(find.byType(DesktopPageToolbar), findsNothing);
    final bottomRect = tester.getRect(prompt);
    expect(bottomRect.bottom, greaterThan(centredRect.bottom));
    expect(midwayRect.top, inExclusiveRange(centredRect.top, bottomRect.top));
    expect(bottomRect.left, (1400 - 760) / 2 + 16);
    expect(bottomRect.right, 1400 - (1400 - 760) / 2 - 16);
    final bubble = find.byType(QueuedMessageBubble);
    expect(find.descendant(of: bubble, matching: find.text("Go")), findsOneWidget);
    // The session page's 960 px transcript column, centred in the 1400 px pane,
    // with its newest row 8 px above the composer.
    final rect = tester.getRect(bubble);
    expect(rect.left, 220);
    expect(rect.right, 1180);
    expect(rect.bottom, closeTo(bottomRect.top - 8, 0.01));
  });

  group("the error banner opens and folds while the centred page glides", () {
    const plugin = PluginMetadata(
      id: "plugin-1",
      displayName: "Plugin One",
      isDefault: true,
      state: PluginLifecycleState.ready,
      actionHint: null,
      failureBlock: null,
      mcpScopes: null,
      failureReason: null,
    );
    const discovering = NewSessionState.composing(
      project: _project,
      config: NewSessionComposeConfig(
        availablePlugins: [],
        selectedPlugin: null,
        supportsFileUploads: false,
        options: NewSessionOptionsLoadState.loading(source: null),
        backendScope: NewSessionBackendScope.unverified(lastIdentifiedBridgeId: null),
        isPluginDiscoveryInFlight: true,
        projectWorktreeCapability: NewSessionProjectWorktreeCapability.loading,
      ),
      phase: NewSessionPhase.idle(),
    );
    NewSessionState failed({required RemoteFailureReason reason}) => NewSessionState.composing(
      project: _project,
      config: const NewSessionComposeConfig(
        availablePlugins: [],
        selectedPlugin: null,
        supportsFileUploads: false,
        options: NewSessionOptionsLoadState.loading(source: null),
        backendScope: NewSessionBackendScope.unverified(lastIdentifiedBridgeId: null),
        isPluginDiscoveryInFlight: false,
        projectWorktreeCapability: NewSessionProjectWorktreeCapability.loading,
      ),
      phase: NewSessionPhase.discoveryError(reason: reason),
    );
    const foundConfig = NewSessionComposeConfig(
      availablePlugins: [plugin],
      selectedPlugin: plugin,
      supportsFileUploads: false,
      options: NewSessionOptionsLoadState.unsupported(),
      backendScope: NewSessionBackendScope.verified(bridgeId: null),
      isPluginDiscoveryInFlight: false,
      projectWorktreeCapability: NewSessionProjectWorktreeCapability.supported,
    );
    const found = NewSessionState.composing(project: _project, config: foundConfig, phase: NewSessionPhase.idle());
    const networkDown = "Connection failed — check your network and try again.";
    const serverRejected = "The server returned an error. Please try again.";
    final heading = find.text("What should we work on?");
    final project = find.byKey(const Key("new_session_project"));

    /// The desktop page over a cubit that emits what the test adds.
    Future<StreamController<NewSessionState>> pumpPage(
      WidgetTester tester, {
      required NewSessionState initial,
      Future<bool>? worktreePreference,
    }) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = _MockNewSessionCubit();
      final inputModeCubit = _MockChatInputModeCubit();
      final states = StreamController<NewSessionState>();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: initial);
      bool failedDiscovery() => cubit.state.phase is NewSessionPhaseDiscoveryError;
      when(() => cubit.needsHarnessDiscovery).thenAnswer((_) => failedDiscovery());
      when(() => cubit.hasNoHarnesses).thenReturn(false);
      when(() => cubit.composerPresentation).thenAnswer(
        (_) => failedDiscovery()
            ? const NewSessionComposerRetry()
            : identical(cubit.state, discovering)
            ? const NewSessionComposerPending()
            : const NewSessionComposerReady(),
      );
      when(cubit.readDedicatedWorktreePreference).thenAnswer((_) => worktreePreference ?? Future.value(true));
      when(() => cubit.canSubmit).thenReturn(false);
      when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
      when(() => cubit.offersAttachments).thenReturn(true);
      when(() => cubit.initialAttachments).thenReturn(const []);
      when(() => cubit.composerDraftIdentity).thenReturn(ComposerDraftRepository.newSessionIdentity);
      whenListen(inputModeCubit, const Stream<ChatInputMode>.empty(), initialState: ChatInputMode.textFirst);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<NewSessionCubit>.value(value: cubit),
            BlocProvider<ChatInputModeCubit>.value(value: inputModeCubit),
            _projectList(projects: const []),
          ],
          child: MaterialApp(
            theme: ThemeData(extensions: [PregoDesignSystem.light]),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DesktopNewSessionView(
              onBack: () {},
              onOpenHarnessSettings: () {},
              onSessionCreated: ({required session, required project}) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      return states;
    }

    /// The heading's and the project pill's rects at each 16 ms frame after
    /// [next] lands, from the frame before it until the page has settled.
    /// [checkFirstFrame] runs on the frame that applies [next].
    Future<List<(Rect, Rect)>> framesAfter(
      WidgetTester tester, {
      required StreamController<NewSessionState> states,
      required NewSessionState next,
      required VoidCallback? checkFirstFrame,
    }) async {
      (Rect, Rect) frame() => (tester.getRect(heading), tester.getRect(project));
      final frames = [frame()];
      states.add(next);
      // Zero time still delivers the state before the frame, even when no
      // other motion has one scheduled.
      await tester.pump(Duration.zero);
      checkFirstFrame?.call();
      frames.add(frame());
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        frames.add(frame());
      }
      await tester.pump(const Duration(milliseconds: 400));
      frames.add(frame());
      return frames;
    }

    /// How far the heading moves up or down in the frame that moves it most.
    double largestStep(List<(Rect, Rect)> frames) => [
      for (var i = 1; i < frames.length; i++) (frames[i].$1.top - frames[i - 1].$1.top).abs(),
    ].reduce(math.max);

    /// Fails when the project pill parts from the heading vertically: it must
    /// ride along with it every frame, however the page re-centres.
    void expectPillUnderHeading(List<(Rect, Rect)> frames) {
      final gap = frames.first.$2.top - frames.first.$1.bottom;
      for (final (heading, project) in frames) {
        expect(project.top - heading.bottom, moreOrLessEquals(gap, epsilon: 0.01));
      }
    }

    /// The opacity [finder] paints with, through every fade above it.
    double opacityOf(WidgetTester tester, Finder finder) => tester
        .widgetList<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)))
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    testWidgets("when discovery fails, and back when Retry finds a harness", (tester) async {
      final states = await pumpPage(tester, initial: discovering);

      final opening = await framesAfter(
        tester,
        states: states,
        next: failed(reason: RemoteFailureReason.networkDown),
        checkFirstFrame: null,
      );
      // The banner's room makes the column taller, so the centred heading
      // moves, but over the motion rather than in one frame.
      expect(opening.last.$1.top, isNot(moreOrLessEquals(opening.first.$1.top, epsilon: 1)));
      expect(largestStep(opening), lessThan(1.5));
      expectPillUnderHeading(opening);
      expect(find.text(networkDown), findsOneWidget);
      expect(opacityOf(tester, find.text(networkDown)), 1);

      // Another error while one shows takes its place at once, without
      // fading, and its room eases to the new text's height.
      final swapping = await framesAfter(
        tester,
        states: states,
        next: failed(reason: RemoteFailureReason.serverRejected),
        checkFirstFrame: () {
          expect(find.text(networkDown), findsNothing);
          expect(opacityOf(tester, find.text(serverRejected)), 1);
        },
      );
      expect(largestStep(swapping), lessThan(1.5));
      expectPillUnderHeading(swapping);

      final folding = await framesAfter(tester, states: states, next: found, checkFirstFrame: null);
      expect(largestStep(folding), lessThan(1.5));
      expectPillUnderHeading(folding);
      expect(find.text(serverRejected), findsNothing);
    });

    group("under reduced motion", () {
      setUp(() {
        TestWidgetsFlutterBinding.instance.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(reduceMotion: true);
        addTearDown(TestWidgetsFlutterBinding.instance.platformDispatcher.clearAccessibilityFeaturesTestValue);
      });

      testWidgets("the banner fades, and the page changes once, with the state", (tester) async {
        final states = await pumpPage(tester, initial: discovering);

        final opening = await framesAfter(
          tester,
          states: states,
          next: failed(reason: RemoteFailureReason.networkDown),
          checkFirstFrame: null,
        );
        expect(opening[1].$1, isNot(opening.first.$1));
        expect(opening.skip(1).map((frame) => frame.$1).toSet(), hasLength(1));
        expect(opacityOf(tester, find.text(networkDown)), 1);

        states.add(found);
        await tester.pump(Duration.zero);
        final resting = tester.getRect(heading);
        expect(resting, isNot(opening.last.$1));
        final fading = <double>[];
        for (var frame = 0; frame < 10; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          fading.add(opacityOf(tester, find.text(networkDown)));
          expect(tester.getRect(heading), resting);
        }
        expect(fading.where((opacity) => opacity > 0 && opacity < 1), hasLength(greaterThan(5)));
        expect(fading, orderedEquals(fading.toList()..sort((a, b) => b.compareTo(a))));

        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text(networkDown), findsNothing);
        expect(tester.getRect(heading), resting);
      });

      testWidgets("the worktree row fades from its shimmer", (tester) async {
        final preference = Completer<bool>();
        await pumpPage(tester, initial: found, worktreePreference: preference.future);
        final toggle = find.byType(PregoSwitch);
        expect(toggle, findsNothing);

        preference.complete(true);
        await tester.pump();
        final opacities = [opacityOf(tester, toggle)];
        for (var frame = 0; frame < 15; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          opacities.add(opacityOf(tester, toggle));
        }

        expect(opacities.where((opacity) => opacity > 0 && opacity < 1), hasLength(greaterThan(5)));
        expect(opacities.last, 1);
      });

      testWidgets("Send lands the composer at once as the pages fade", (tester) async {
        final states = await pumpPage(tester, initial: found);
        final composer = find.byType(PromptInput);
        final idleTop = tester.getTopLeft(composer).dy;

        states.add(
          NewSessionState.composing(
            project: _project,
            config: foundConfig,
            phase: NewSessionPhase.sending(
              submission: NewSessionSubmissionSnapshot.text(
                draft: ComposerDraft.typed(text: "Go"),
                attachments: const [],
              ),
              launchId: "launch-1",
              startedAt: DateTime.utc(2026, 9, 27),
              followUps: const [],
              promptTurnShapes: const PromptTurnShapes(),
            ),
          ),
        );
        await tester.pump(Duration.zero);
        final landedTop = tester.getTopLeft(composer).dy;
        expect(landedTop, greaterThan(idleTop));

        final bubble = find.byType(QueuedMessageBubble);
        final opacities = [opacityOf(tester, bubble)];
        for (var frame = 0; frame < 15; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.getTopLeft(composer).dy, landedTop);
          opacities.add(opacityOf(tester, bubble));
        }

        expect(opacities.where((opacity) => opacity > 0 && opacity < 1), hasLength(greaterThan(5)));
        expect(opacities.last, 1);
      });
    });
  });

  for (final closeFromDetail in [false, true]) {
    testWidgets("desktop harness modal X preserves the live composer draft (detail: $closeFromDetail)", (tester) async {
      registerFallbackValue(ComposerDraft.typed(text: ""));
      final newSessionCubit = _MockNewSessionCubit();
      final inputModeCubit = _MockChatInputModeCubit();
      final authGateCubit = _MockAuthGateCubit();
      whenListen(
        authGateCubit,
        const Stream<AuthGateState>.empty(),
        initialState: const AuthGateState.signedIn(
          user: AuthUser(
            id: "user",
            provider: AuthProvider.github,
            providerUserId: "user",
            providerUsername: "developer",
          ),
        ),
      );
      whenListen(newSessionCubit, const Stream<NewSessionState>.empty(), initialState: _state);
      when(() => newSessionCubit.needsHarnessDiscovery).thenReturn(false);
      when(() => newSessionCubit.hasNoHarnesses).thenReturn(false);
      when(newSessionCubit.readDedicatedWorktreePreference).thenAnswer((_) async => true);
      when(() => newSessionCubit.canSubmit).thenReturn(true);
      when(() => newSessionCubit.composerPresentation).thenReturn(const NewSessionComposerReady());
      var draft = ComposerDraft.typed(text: "");
      when(() => newSessionCubit.composerDraft).thenAnswer((_) => draft);
      when(() => newSessionCubit.offersAttachments).thenReturn(true);
      when(() => newSessionCubit.initialAttachments).thenReturn(const []);
      when(() => newSessionCubit.composerDraftIdentity).thenReturn(ComposerDraftRepository.newSessionIdentity);
      when(() => newSessionCubit.saveComposerDraft(draft: any(named: "draft"))).thenAnswer((invocation) {
        draft = invocation.namedArguments[#draft] as ComposerDraft;
      });
      whenListen(inputModeCubit, const Stream<ChatInputMode>.empty(), initialState: ChatInputMode.voiceFirst);
      final service = _MockPluginManagementService();
      final scans = _MockCatalogRescanService();
      final snapshots = BehaviorSubject<PluginManagementLoadResult>.seeded(
        const PluginManagementLoadResult.supported(
          response: PluginManagementResponse(
            snapshotToken: "navigation-test",
            bridgeId: "bridge",
            defaultPluginId: "test",
            defaultIdleTimeoutMins: 10,
            plugins: [],
          ),
          refreshError: null,
        ),
      );
      final installs = BehaviorSubject<Map<String, PluginInstallState>>.seeded(const {});
      addTearDown(snapshots.close);
      addTearDown(installs.close);
      when(() => service.snapshots).thenAnswer((_) => snapshots.stream);
      when(() => service.installStates).thenAnswer((_) => installs.stream);
      final challenges = BehaviorSubject<Map<String, PluginAuthenticationChallenge>>.seeded(const {});
      final browserStates = BehaviorSubject<Map<String, PluginAuthenticationBrowserState>>.seeded(const {});
      addTearDown(challenges.close);
      addTearDown(browserStates.close);
      when(() => service.authenticationChallenges).thenAnswer((_) => challenges.stream);
      when(() => service.authenticationBrowserStates).thenAnswer((_) => browserStates.stream);
      when(() => service.authenticationTerminal)
          .thenAnswer((_) => const Stream<PluginAuthenticationTerminalUpdate>.empty());
      when(service.onDispose).thenAnswer((_) async {});
      final scanStates = BehaviorSubject<CatalogRescanState>.seeded(const CatalogRescanState.idle());
      addTearDown(scanStates.close);
      when(() => scans.state).thenAnswer((_) => scanStates.stream);
      when(scans.onDispose).thenAnswer((_) async {});
      getIt.registerSingleton<PluginManagementService>(service);
      getIt.registerSingleton<CatalogRescanService>(scans);
      getIt.registerSingleton<UrlLauncher>(_MockUrlLauncher());
      // Harnesses opens inside the Bridge tab, whose own page stays built beneath it.
      final connection = MockConnectionService();
      final statuses = BehaviorSubject<ConnectionStatus>.seeded(const ConnectionStatus.disconnected());
      addTearDown(statuses.close);
      when(() => connection.currentStatus).thenAnswer((_) => statuses.value);
      when(() => connection.status).thenAnswer((_) => statuses.stream);
      getIt.registerSingleton<ConnectionService>(connection);
      getIt.registerSingleton<BridgeSettingsService>(MockBridgeSettingsService());
      getIt.registerSingleton<RegisteredBridgesService>(MockRegisteredBridgesService());
      getIt.registerSingleton<SelectedComputerService>(FakeSelectedComputerService());
      getIt.registerSingleton<ActiveBridgeLocality>(const FakeActiveBridgeLocality());
      final bridgeControl = _MockBridgeControlCubit();
      whenListen(
        bridgeControl,
        const Stream<BridgeControlState>.empty(),
        initialState: const BridgeControlState(
          trayAvailability: SystemTrayAvailability.available,
          activity: BridgeControlActivity.idle,
          statusLabel: "Off",
          statusDetail: null,
          processState: BridgeProcessStopped(),
          desiredState: BridgeProcessDesiredState.off,
          toggleTarget: BridgeProcessDesiredState.on,
          launchAtLoginEnabled: false,
          controlStatus: BridgeControlStatus.offline,
          updateState: DesktopUpdateManagedBySystem(),
        ),
      );
      final fileAccess = _MockFileAccessCubit();
      whenListen(
        fileAccess,
        const Stream<FileAccessState>.empty(),
        initialState: const FileAccessState(status: FileAccessStatus.unsupported, dismissed: false),
      );
      final router = GoRouter(
        initialLocation: "/sessions/new?project=p",
        routes: [
          GoRoute(
            path: AppRouteDef.newSession.path,
            builder: (context, state) {
              final shell = buildDesktopRoutes().single as ShellRoute;
              final route = shell.routes.whereType<GoRoute>().singleWhere(
                (route) => route.path == AppRouteDef.newSession.path,
              );
              final screen = (route.builder ?? fail("no builder"))(context, state) as DesktopNewSessionScreen;
              return DesktopNewSessionView(
                onBack: () {},
                onOpenHarnessSettings: screen.onOpenHarnessSettings,
                onSessionCreated: ({required session, required project}) {},
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<NewSessionCubit>.value(value: newSessionCubit),
            BlocProvider<ChatInputModeCubit>.value(value: inputModeCubit),
            BlocProvider<AuthGateCubit>.value(value: authGateCubit),
            BlocProvider<BridgeControlCubit>.value(value: bridgeControl),
            BlocProvider<DesktopRestartOfferCubit>(
              create: (_) => testDesktopRestartOfferCubit(state: const DesktopRestartOfferState.hidden()),
            ),
            BlocProvider<FileAccessCubit>.value(value: fileAccess),
            _projectList(projects: const []),
            RepositoryProvider<ConnectionService>.value(value: connection),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: buildPregoThemeData(brightness: Brightness.light),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("Ask anything..."));
      await tester.pump();
      await tester.enterText(find.byType(EditableText), "unfinished desktop idea");
      await tester.pump();
      final opener = tester.element(find.byType(DesktopNewSessionView));
      final composer = tester.element(find.byType(PromptInput));
      tester.widget<DesktopNewSessionView>(find.byType(DesktopNewSessionView)).onOpenHarnessSettings();
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), "/sessions/new?project=p");
      // The settings window, on its Bridge tab with the Harnesses page open.
      final bridgeTab = find.byKey(const ValueKey("desktop-settings-tab-bridge"));
      final bridgeTabSemantics = find.descendant(of: bridgeTab, matching: find.byType(Semantics)).first;
      expect(tester.widget<Semantics>(bridgeTabSemantics).properties.selected, isTrue);
      final overview = tester.element(find.byType(HarnessesSettingsView));
      final harnessCubit = overview.read<PluginManagementCubit>();
      if (closeFromDetail) {
        tester.widget<HarnessesSettingsView>(find.byType(HarnessesSettingsView)).onOpenHarness(pluginId: "removed");
        await tester.pumpAndSettle();
      }
      // Flutter 3.50 also exposes the modal barrier under this label; the button is last.
      await tester.tap(find.bySemanticsLabel("Close settings").last);
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(DesktopNewSessionView)), same(opener));
      expect(tester.element(find.byType(PromptInput)), same(composer));
      expect(composer.read<NewSessionCubit>(), same(newSessionCubit));
      expect(draft, ComposerDraft.typed(text: "unfinished desktop idea"));
      expect(find.text("unfinished desktop idea"), findsOneWidget);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      expect(harnessCubit.isClosed, isTrue);
      expect(snapshots.hasListener, isFalse);
    });
  }
}
