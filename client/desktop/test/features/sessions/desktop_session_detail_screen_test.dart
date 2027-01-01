import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_desktop/core/widgets/desktop_connection_pill_slot.dart";
import "package:sesori_desktop/core/widgets/desktop_page_toolbar.dart";
import "package:sesori_desktop/core/widgets/desktop_session_signals.dart";
import "package:sesori_desktop/core/widgets/desktop_transcript_width.dart";
import "package:sesori_desktop/features/sessions/desktop_session_detail_screen.dart";
import "package:sesori_desktop/features/sessions/desktop_side_chat_panel.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

class _MockConnectionOverlayCubit() extends MockCubit<ConnectionOverlayState> implements ConnectionOverlayCubit;

class _MockBridgeControlCubit() extends MockCubit<BridgeControlState> implements BridgeControlCubit;

class _MockLocalBridgeStartupCubit() extends MockCubit<LocalBridgeStartupState> implements LocalBridgeStartupCubit;

class _MockDesktopUpdatedNoticeCubit()
    extends MockCubit<DesktopUpdatedNoticeState>
    implements DesktopUpdatedNoticeCubit;

class _MockComputerSwitcherCubit() extends MockCubit<ComputerSwitcherState> implements ComputerSwitcherCubit;

/// What the page's bridge card reads of the shell, with a running bridge.
List<BlocProvider> _bridgeCardProviders({
  BridgeControlCubit? bridge,
  ConnectionOverlayCubit? overlay,
  String? targetId,
}) {
  final runningBridge = _MockBridgeControlCubit();
  whenListen(runningBridge, const Stream<BridgeControlState>.empty(), initialState: _runningBridge);
  final connected = _MockConnectionOverlayCubit();
  whenListen(
    connected,
    const Stream<ConnectionOverlayState>.empty(),
    initialState: const ConnectionOverlayState.hidden(connected: true),
  );
  final computers = _MockComputerSwitcherCubit();
  whenListen(
    computers,
    const Stream<ComputerSwitcherState>.empty(),
    initialState: ComputerSwitcherState(
      computers: const [],
      targetId: targetId,
      localId: "this-computer",
      waitingCounts: const {},
    ),
  );
  return [
    BlocProvider<BridgeControlCubit>.value(value: bridge ?? runningBridge),
    BlocProvider<ConnectionOverlayCubit>.value(value: overlay ?? connected),
    BlocProvider<ComputerSwitcherCubit>.value(value: computers),
  ];
}

/// The shell's record of what covers the page's trailing edge.
RepositoryProvider<DesktopTrailingPanelCover> _panelCover() =>
    RepositoryProvider(create: (_) => DesktopTrailingPanelCover(), dispose: (cover) => cover.dispose());

/// This computer's bridge, as the connection pill reads it.
BridgeControlState _bridgeState({required BridgeProcessState process}) => BridgeControlState(
  stoppingCommandCount: 0,
  trayAvailability: SystemTrayAvailability.available,
  activity: BridgeControlActivity.idle,
  statusLabel: "Bridge status",
  statusDetail: null,
  processState: process,
  desiredState: BridgeProcessDesiredState.on,
  toggleTarget: BridgeProcessDesiredState.off,
  launchAtLoginEnabled: false,
  controlStatus: const BridgeControlStatus(
    startup: ControlStartupState.ready,
    helperOnline: false,
    bridgeId: null,
    relay: ControlRelayConnectionState.disconnected,
    unhealthyPlugins: [],
    activeSessionCount: 0,
    updateOffer: DesktopUpdateOffer.none(),
  ),
  updateState: const DesktopUpdateManagedBySystem(),
  otherBridgeSurvived: false,
);

final _runningBridge = _bridgeState(process: const BridgeProcessRunning(pid: 42));

class _MockMessageImageRepository() extends Mock implements MessageImageRepository;

class _MockImageClipboard() extends Mock implements ImageClipboard;

class _MockComposerAttachmentDispatcher() extends Mock implements ComposerAttachmentDispatcher;

class _MockSessionRepository() extends Mock implements SessionRepository;

const _question = SesoriQuestionAsked(
  id: "question-1",
  sessionID: "session-1",
  displaySessionId: null,
  questions: [
    QuestionInfo(
      question: "Choose a release channel",
      header: "Release channel",
      options: [QuestionOption(label: "Stable", description: "Release to everyone")],
      multiple: false,
      custom: false,
    ),
  ],
);

const _child = Session(
  approvalOverride: null,
  autoContinuation: null,
  branchName: null,
  id: "child-1",
  pluginId: "opencode",
  projectID: "project-1",
  directory: "/project",
  parentID: "session-1",
  title: "Child session",
  time: SessionTime(created: 1700000000000, updated: 1700000000000, archived: null),
  promptDefaults: null,
  lastUserActivityAt: null,
  pinOrder: null,
  scheduledTask: null,
  interruption: null,
  forkedFrom: null,
  accountId: null,
);

/// A child session, which the page holds.
const _session = Session(
  approvalOverride: null,
  autoContinuation: null,
  branchName: null,
  id: "session-1",
  pluginId: "opencode",
  projectID: "project-1",
  directory: "/project",
  parentID: "parent-1",
  title: "Desktop session",
  time: SessionTime(created: 1700000000000, updated: 1700000000000, archived: null),
  promptDefaults: null,
  lastUserActivityAt: null,
  // Local state can still say unseen just after opening.
  unseen: true,
  pinOrder: null,
  scheduledTask: null,
  interruption: null,
  forkedFrom: null,
  accountId: null,
);

const _message = MessageWithParts(
  info: Message.assistant(
    id: "message-1",
    sessionID: "session-1",
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
  parts: [
    MessagePart.text(
      id: "part-1",
      sessionID: "session-1",
      messageID: "message-1",
      text: "Desktop transcript",
    ),
    MessagePart.subtask(
      id: "part-2",
      sessionID: "session-1",
      messageID: "message-1",
      prompt: "Inspect the child",
      description: "Child session",
      agent: "explore",
      taskState: null,
      childSessionID: "child-1",
    ),
  ],
);

SessionDetailLoaded _loadedState({required Session session}) {
  return SessionDetailLoaded(
    interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
    messages: const [_message],
    launchHandoff: null,
    olderMessagesCursor: null,
    userMessagesBeforeOldest: null,
    promptBeforeOldest: null,
    promptIndex: null,
    streamingText: const {},
    sessionStatus: const SessionStatus.idle(),
    pendingQuestions: const [_question],
    pendingPermissions: const [],
    sessionTitle: "Desktop session",
    session: session,
    pluginId: "opencode",
    supportsPromptAttachments: true,
    supportsFileUploads: false,
    offersSessionMcp: true,
    sideQuestions: SideQuestionAvailability.unresolved,
    assistantAgentModel: null,
    children: const [_child],
    childStatuses: const {"child-1": SessionStatus.idle()},
    isRootSession: true,
    isArchived: false,
    queuedMessages: const [],
    bridgePromptAttachments: const {},
    localSend: const LocalSendPhase.idle(),
    availableAgents: const [],
    availableProviders: const [],
    availableCommands: const [],
    selectedAgent: "coder",
    selectedAgentModel: null,
    promptDefaults: null,
    fastMode: false,
    stagedCommand: null,
    isRefreshing: false,
    cannotContinueMessage: null,
    namesCommandInvocations: false,
    account: null,
    computerAccountEmail: null,
  );
}

Widget _composerScope({required Widget child, required ComposerCapabilityProvider<ImageClipboard> imageClipboard}) {
  return ComposerPresentationScope(
    voiceSupport: ComposerVoiceSupport.unsupported,
    inputMode: ChatInputMode.textFirst,
    isKeyboardVisible: false,
    sendKeyPolicy: ComposerSendKeyPolicy.enterSends,
    presentation: ComposerPresentation.pointer,
    attachmentDispatcher: _MockComposerAttachmentDispatcher.new,
    imageClipboard: imageClipboard,
    fileClipboard: null,
    droppedPaths: null,
    attachKind: ComposerAttachKind.files,
    child: child,
  );
}

SideChatCubit _unusedSideChatCubit({
  required OnlyComputer computer,
  required String sessionId,
  required String pluginId,
  required SideQuestionAvailability availability,
  required bool isArchived,
  required String? initialQuestion,
}) => throw UnimplementedError("Side chats are not under test");

const _sideChat = SideChat(
  id: "chat-1",
  exchanges: [
    SideChatExchange(
      id: "exchange-1",
      question: "Which file holds the parser?",
      answer: "The lexer file.",
      answerNotice: null,
      askedAt: 1,
      answeredAt: 2,
    ),
  ],
);

/// The composer's labelled buttons keep their tooltip's words off the semantics
/// tree, which is what `find.byTooltip` reads.
Finder _tooltip(String message) => find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == message);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: "bridge-a")));

  testWidgets("desktop renders the transcript and text-first composer", (tester) async {
    final cubit = _MockSessionDetailCubit();
    when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
    when(() => cubit.questionDraftKey(question: _question)).thenReturn((
      accountId: null,
      bridgeId: null,
      question: _question,
    ));
    when(() => cubit.isRouteVisible).thenReturn(true);
    final state = _loadedState(session: _session);
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    when(() => cubit.questionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.permissionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.noticeStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());
    when(cubit.clearNotifications).thenReturn(null);
    when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
    when(
      () => cubit.sendMessage(
        text: "Desktop follow-up",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      ),
    ).thenAnswer((_) async {});
    var messageImageRepositoryResolutions = 0;
    var imageClipboardResolutions = 0;

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionDetailCubit>.value(value: cubit),
          ..._bridgeCardProviders(),
          _panelCover(),
        ],
        child: MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: _composerScope(
            imageClipboard: () {
              imageClipboardResolutions++;
              return _MockImageClipboard();
            },
            child: DesktopSessionDetailView(
              onReturnToSession: ({
                required projectId,
                required sessionId,
                required sessionTitle,
                required readOnly,
              }) {},
              onOpenHarnessSettings: () {},
              onOpenBridgeSettings: () {},
              projectId: "project-1",
              projectName: null,
              sessionId: "session-1",
              sessionTitle: "Desktop session",
              hasToolbar: true,
              readOnly: false,
              onOpenSesori: () {},
              onOpenParentSession: ({required parentSessionId}) {},
              onOpenSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
              messageImageRepository: () {
                messageImageRepositoryResolutions++;
                return _MockMessageImageRepository();
              },
              sessionRepository: _MockSessionRepository.new,
              createPendingPageCubit: ({required requestId, required sessionId}) =>
                  throw StateError("Unused fixture page"),
              createPendingFormCubit: ({required requestId, required sessionId}) =>
                  throw StateError("Unused fixture form"),
              createFilePreviewCubit: ({required reference, required computer}) =>
                  throw UnimplementedError("File previews are not under test"),
              createExternalActionCubit: ({required requestId, required sessionId}) =>
                  throw UnimplementedError("External actions are not under test"),
              createSideChatCubit: _unusedSideChatCubit,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Desktop transcript"), findsOneWidget);
    expect(find.byKey(const Key("desktop-session-page-back")), findsNothing);
    expect(find.byIcon(TablerRegular.arrow_left), findsNothing);
    // The transcript's, and its message's, which joins it.
    expect(find.byType(PregoReadableSelectionArea), findsNWidgets(2));
    final loadedView = tester.widget<SessionDetailLoadedView>(find.byType(SessionDetailLoadedView));
    expect(loadedView.readOnly, isFalse);
    expect(
      find.descendant(of: find.byType(SessionDetailLoadedView), matching: find.byType(SessionDetailComposerControls)),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel("Start recording"), findsNothing);
    expect(messageImageRepositoryResolutions, 0);
    expect(imageClipboardResolutions, 0);

    await tester.tap(find.text("Ask anything..."));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), "Desktop follow-up");
    await tester.pump();
    await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
    await tester.pump();
    verify(
      () => cubit.sendMessage(
        text: "Desktop follow-up",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      ),
    ).called(1);

    // `+` and `/` are always visible on desktop, and the box grows instead of
    // offering the editor sheet.
    expect(_tooltip("Attach files"), findsOneWidget);
    final composer = find.byType(SessionDetailComposerControls);
    expect(find.descendant(of: composer, matching: find.byIcon(TablerRegular.chevron_right)), findsNothing);
    expect(find.byIcon(TablerRegular.maximize), findsNothing);
    // The page toolbar's menu, not a composer one.
    expect(find.byTooltip("More actions"), findsOneWidget);

    await tester.tap(find.text("Answer"));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(QuestionModal), matching: find.text("Choose a release channel")),
      findsOneWidget,
    );
  });

  testWidgets("desktop delegates child-session navigation", (tester) async {
    final cubit = _MockSessionDetailCubit();
    when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
    when(() => cubit.isRouteVisible).thenReturn(true);
    final state = _loadedState(session: _session);
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    when(() => cubit.questionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.permissionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.noticeStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());
    when(cubit.clearNotifications).thenReturn(null);
    when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
    ({String projectId, String sessionId, String? sessionTitle, bool readOnly})? openedSession;

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionDetailCubit>.value(value: cubit),
          ..._bridgeCardProviders(),
          _panelCover(),
        ],
        // The desktop shell always runs under a pointer scope.
        child: PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: MaterialApp(
            theme: ThemeData(extensions: [PregoDesignSystem.light]),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: _composerScope(
              imageClipboard: _MockImageClipboard.new,
              child: DesktopSessionDetailView(
                onReturnToSession: ({
                  required projectId,
                  required sessionId,
                  required sessionTitle,
                  required readOnly,
                }) {},
                onOpenHarnessSettings: () {},
                onOpenBridgeSettings: () {},
                projectId: "project-1",
                projectName: null,
                sessionId: "session-1",
                sessionTitle: "Desktop session",
                hasToolbar: true,
                readOnly: false,
                onOpenSesori: () {},
                onOpenParentSession: ({required parentSessionId}) {},
                onOpenSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
                    openedSession = (
                      projectId: projectId,
                      sessionId: sessionId,
                      sessionTitle: sessionTitle,
                      readOnly: readOnly,
                    ),
                messageImageRepository: _MockMessageImageRepository.new,
                sessionRepository: _MockSessionRepository.new,
                createPendingPageCubit: ({required requestId, required sessionId}) =>
                    throw StateError("Unused fixture page"),
                createPendingFormCubit: ({required requestId, required sessionId}) =>
                    throw StateError("Unused fixture form"),
                createFilePreviewCubit: ({required reference, required computer}) =>
                    throw UnimplementedError("File previews are not under test"),
                createExternalActionCubit: ({required requestId, required sessionId}) =>
                    throw UnimplementedError("External actions are not under test"),
                createSideChatCubit: _unusedSideChatCubit,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The finished sub-agent folds into its group's summary.
    await tester.tap(find.text("1 step"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Explore Child session"));
    expect(
      openedSession,
      (
        projectId: "project-1",
        sessionId: "child-1",
        sessionTitle: "Child session",
        readOnly: true,
      ),
    );
  });

  group("page", () {
    late _MockSessionDetailCubit cubit;
    late List<String> openedParents;
    late int sesoriOpens;
    late MockSideChatRepository sideChats;
    late List<SideChatCubit> createdSideChats;
    late _MockConnectionOverlayCubit overlay;
    late _MockBridgeControlCubit bridge;

    /// Another session page, as a subtask pushed over the one under test.
    late Widget Function() pushablePage;

    Future<void> pumpPage(
      WidgetTester tester, {
      required Session session,
      bool readOnly = false,
      SessionPromptDefaults? promptDefaults,
      SessionDetailState? initialState,
      Stream<SessionDetailState> states = const Stream.empty(),
      Brightness brightness = Brightness.light,
      Key? pageKey,
      ConnectionOverlayState connection = const ConnectionOverlayState.hidden(connected: true),
      BridgeProcessState bridgeProcess = const BridgeProcessRunning(pid: 42),
      Stream<BridgeControlState> bridgeStates = const Stream.empty(),
      String? targetId,
    }) async {
      cubit = _MockSessionDetailCubit();
      when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
      when(() => cubit.isRouteVisible).thenReturn(true);
      final state = initialState ?? _loadedState(session: session).copyWith(promptDefaults: promptDefaults);
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, states, initialState: state);
      when(() => cubit.questionStream).thenAnswer((_) => const Stream.empty());
      when(() => cubit.permissionStream).thenAnswer((_) => const Stream.empty());
      when(() => cubit.noticeStream).thenAnswer((_) => const Stream.empty());
      when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());
      when(cubit.clearNotifications).thenReturn(null);
      when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
      openedParents = [];
      sesoriOpens = 0;
      sideChats = MockSideChatRepository();
      when(
        () => sideChats.listSideChats(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(const SideChatListResponse(sideChats: [_sideChat])));
      createdSideChats = [];
      overlay = _MockConnectionOverlayCubit();
      whenListen(overlay, const Stream<ConnectionOverlayState>.empty(), initialState: connection);
      bridge = _MockBridgeControlCubit();
      whenListen(bridge, bridgeStates, initialState: _bridgeState(process: bridgeProcess));
      when(bridge.recoverConnection).thenAnswer((_) async {});
      final startup = _MockLocalBridgeStartupCubit();
      whenListen(
        startup,
        const Stream<LocalBridgeStartupState>.empty(),
        initialState: LocalBridgeStartupState.settled,
      );
      final updatedNotice = _MockDesktopUpdatedNoticeCubit();
      whenListen(
        updatedNotice,
        const Stream<DesktopUpdatedNoticeState>.empty(),
        initialState: const DesktopUpdatedNoticeState.hidden(),
      );
      Widget page({required Key? key}) => _composerScope(
        imageClipboard: _MockImageClipboard.new,
        child: DesktopSessionDetailView(
          key: key,
          onReturnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          onOpenHarnessSettings: () {},
          onOpenBridgeSettings: () {},
          projectId: "project-1",
          projectName: null,
          sessionId: "session-1",
          sessionTitle: "Desktop session",
          hasToolbar: true,
          readOnly: readOnly,
          onOpenSesori: () => sesoriOpens++,
          onOpenParentSession: ({required parentSessionId}) => openedParents.add(parentSessionId),
          onOpenSession: ({
            required projectId,
            required sessionId,
            required sessionTitle,
            required readOnly,
          }) {},
          messageImageRepository: _MockMessageImageRepository.new,
          sessionRepository: _MockSessionRepository.new,
          createPendingPageCubit: ({required requestId, required sessionId}) => throw StateError("Unused fixture page"),
          createPendingFormCubit: ({required requestId, required sessionId}) => throw StateError("Unused fixture form"),
          createFilePreviewCubit: ({required reference, required computer}) =>
              throw UnimplementedError("File previews are not under test"),
          createExternalActionCubit: ({required requestId, required sessionId}) =>
              throw UnimplementedError("External actions are not under test"),
          createSideChatCubit:
              ({
                required computer,
                required sessionId,
                required pluginId,
                required availability,
                required isArchived,
                required initialQuestion,
              }) {
                final sideChat = SideChatCubit(
                  computer: const OnlyComputer(bridgeId: "bridge-a"),
                  repository: sideChats,
                  drafts: inMemoryComposerDraftRepository(),
                  productAnalyticsService: MockProductAnalyticsService(),
                  sessionId: sessionId,
                  pluginId: pluginId,
                  availability: availability,
                  isArchived: isArchived,
                  initialQuestion: initialQuestion,
                );
                createdSideChats.add(sideChat);
                return sideChat;
              },
        ),
      );
      pushablePage = () => page(key: null);
      await tester.binding.setSurfaceSize(const Size(1400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SessionDetailCubit>.value(value: cubit),
            // The shell's connection pill, over the page as in the cockpit.
            ..._bridgeCardProviders(bridge: bridge, overlay: overlay, targetId: targetId),
            BlocProvider<LocalBridgeStartupCubit>.value(value: startup),
            BlocProvider<DesktopUpdatedNoticeCubit>.value(value: updatedNotice),
            _panelCover(),
          ],
          // The desktop is a pointer surface: its menus draw shortcut labels.
          child: PregoInteractionScope(
            mode: PregoInteractionMode.pointer,
            child: MaterialApp(
              theme: ThemeData(
                extensions: [if (brightness == Brightness.light) PregoDesignSystem.light else PregoDesignSystem.dark],
              ),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              // The shell's pill floats over every page, as the cockpit's does.
              builder: (context, child) => Stack(
                fit: StackFit.expand,
                children: [
                  ?child,
                  const Positioned.fill(child: DesktopConnectionPillSlot()),
                ],
              ),
              home: page(key: pageKey),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    group("with this computer's bridge off", () {
      setUpAll(() async {
        // The test font is too wide for the message and its button to share a row.
        final font = FontLoader("packages/theme_prego/Satoshi Prego");
        for (final weight in ["Regular", "Medium", "Bold"]) {
          font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
        }
        await font.load();
      });

      final card = find.byKey(const Key("desktop-bridge-recovery"));
      final idle = _loadedState(session: _session);
      final waiting = idle.copyWith(
        queuedMessages: const [
          QueuedSessionSubmission.text(
            promptId: "prompt-1",
            text: "Sent while the bridge is off",
            inputMode: ComposerInputMode.typed,
            attachments: [],
            missingAttachmentCount: 0,
            agent: null,
            agentModel: null,
            fastMode: false,
          ),
        ],
      );
      const offline = ConnectionOverlayState.bridgeOffline();
      const off = BridgeProcessStopped();

      testWidgets("a failed message is asked to be retried, not called waiting", (tester) async {
        final states = StreamController<SessionDetailState>();
        addTearDown(states.close);
        await pumpPage(
          tester,
          session: _session,
          initialState: idle.copyWith(
            localSend: LocalSendFailed(
              submission: waiting.queuedMessages.single,
              failure: const PromptSendFailure.rejected(reason: null),
            ),
            queuedMessages: waiting.queuedMessages,
          ),
          states: states.stream,
          connection: offline,
          bridgeProcess: off,
        );
        expect(find.text("This computer's bridge is off. Start it, then retry your message."), findsOneWidget);

        states.add(waiting);
        await tester.pumpAndSettle();
        expect(find.text("This computer's bridge is off, so your message is waiting."), findsOneWidget);
        expect(card, findsOneWidget);
      });

      testWidgets("a waiting message brings Start bridge, which leaves as the bridge starts", (tester) async {
        final states = StreamController<SessionDetailState>();
        final bridgeStates = StreamController<BridgeControlState>();
        addTearDown(states.close);
        addTearDown(bridgeStates.close);
        await pumpPage(
          tester,
          session: _session,
          initialState: idle,
          states: states.stream,
          connection: offline,
          bridgeProcess: off,
          bridgeStates: bridgeStates.stream,
        );
        expect(card, findsNothing);
        final pageHeight = tester.getSize(find.byType(SessionDetailBody)).height;

        states.add(waiting);
        await tester.pumpAndSettle();
        expect(find.text("This computer's bridge is off, so your message is waiting."), findsOneWidget);
        expect(
          tester.getRect(find.byType(SessionDetailBody)).bottom,
          lessThanOrEqualTo(tester.getRect(card).top),
          reason: "the card docks under the composer, never over it",
        );
        final cardRect = tester.getRect(card);
        final composer = tester.getRect(find.byType(PromptInput));
        expect((cardRect.left, cardRect.right), (composer.left, composer.right));
        final startBridge = find.widgetWithText(PregoButtonsSolid, "Start bridge");
        expect(tester.getCenter(startBridge).dy, moreOrLessEquals(cardRect.center.dy, epsilon: 1));
        expect(tester.getRect(startBridge).right, greaterThan(cardRect.right - 24), reason: "beside the message");

        await tester.tap(startBridge);
        verify(bridge.recoverConnection).called(1);

        bridgeStates.add(_bridgeState(process: const BridgeProcessStarting()));
        await tester.pumpAndSettle();
        expect(card, findsNothing);
        expect(tester.getSize(find.byType(SessionDetailBody)).height, pageHeight);
      });

      testWidgets("no card while the app works on another computer", (tester) async {
        await pumpPage(
          tester,
          session: _session,
          initialState: waiting,
          connection: offline,
          bridgeProcess: off,
          targetId: "other-computer",
        );
        expect(card, findsNothing);
      });

      testWidgets("no card while the message can still go out", (tester) async {
        await pumpPage(tester, session: _session, initialState: waiting, bridgeProcess: off);
        expect(card, findsNothing);
      });
    });

    testWidgets("the toolbar can disable auto continuation for an unavailable harness", (tester) async {
      await pumpPage(
        tester,
        session: _session.copyWith(
          autoContinuation: const SessionAutoContinuationView(
            enabled: true,
            availability: AutoContinuationAvailability.unavailable,
            status: SessionAutoContinuationStatus.idle(),
          ),
        ),
      );
      when(() => cubit.setAutoContinuation(enabled: false)).thenAnswer((_) async {});
      await tester.tap(find.byKey(const Key("desktop-session-page-more")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("session-auto-continuation-toggle")));
      verify(() => cubit.setAutoContinuation(enabled: false)).called(1);
    });

    testWidgets("a read-only child names what it ran with in pills that hug their labels", (tester) async {
      await pumpPage(
        tester,
        session: _session,
        readOnly: true,
        promptDefaults: const SessionPromptDefaults(
          agent: null,
          model: AgentModel(providerID: "anthropic", modelID: "claude-sonnet-4-5", variant: "high"),
        ),
      );

      expect(find.byType(SessionDetailComposerControls), findsNothing);
      final pills = find.descendant(of: find.byType(ReadOnlyAgentModelPills), matching: find.byType(PregoPickerButton));
      // One pill reads the model and its level together. Without a catalog
      // entry the model shows its id.
      expect(pills, findsOneWidget);
      expect(find.descendant(of: pills, matching: find.text("claude-sonnet-4-5 · High")), findsOneWidget);
      expect(tester.getSize(pills).width, lessThan(desktopComposerWidth / 2));
      expect(find.descendant(of: find.byType(ReadOnlyAgentModelPills), matching: find.byType(InkWell)), findsNothing);
    });

    testWidgets("lies over a transcript column centred wider than its own", (tester) async {
      await pumpPage(tester, session: _session);

      final toolbar = tester.getRect(find.byType(DesktopPageToolbar));
      final list = tester.widget<SessionDetailMessageList>(find.byType(SessionDetailMessageList));
      // The transcript scrolls under the toolbar, starting below it.
      expect(toolbar.top, 0);
      expect(tester.getRect(find.byType(SessionDetailLoadedView)).top, 0);
      expect(list.topInset, toolbar.bottom);
      // The toolbar's scroll-edge fade lies between them.
      expect(tester.getRect(find.byType(PregoTopBarFade)), toolbar);
      // The title and the label beside it each keep that content off themselves.
      final toolbarFinder = find.byType(DesktopPageToolbar);
      for (final text in ["Desktop session", "OpenCode"]) {
        expect(
          find.ancestor(
            of: find.descendant(of: toolbarFinder, matching: find.text(text)),
            matching: find.descendant(of: toolbarFinder, matching: find.byType(PregoPageHalo)),
          ),
          findsOneWidget,
          reason: text,
        );
      }
      // The transcript reads in its own, wider column; the composer keeps the
      // narrower one, both centred in the same pane.
      expect(list.horizontalInset, (1400 - desktopTranscriptWidth) / 2);
      expect(
        tester.getSize(find.byType(SessionDetailComposerControls)).width,
        desktopComposerWidth,
      );
      expect(desktopTranscriptWidth, greaterThan(desktopComposerWidth));
    });

    testWidgets("a long draft scrolls in place so a minimum-size window keeps the selectors", (tester) async {
      await pumpPage(tester, session: _session);
      // The desktop minimum window, seen by layout and MediaQuery alike.
      await tester.binding.setSurfaceSize(null);
      tester.view
        ..physicalSize = const Size(560, 480)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpAndSettle();
      await tester.tap(find.text("Ask anything..."));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(EditableText), List.generate(30, (line) => "Line $line").join("\n"));
      await tester.pumpAndSettle();

      expect(tester.getSize(find.byType(TextField)).height, lessThanOrEqualTo(480 / 3));
      expect(
        tester.getRect(find.byKey(const ValueKey("sub_agents_pill"))).top,
        greaterThanOrEqualTo(tester.getRect(find.byType(SessionDetailLoadedView)).top),
      );
    });

    testWidgets("a subtask's breadcrumb leads the status slot and the bold title, and returns to its parent", (
      tester,
    ) async {
      await pumpPage(tester, session: _session);

      final breadcrumb = find.byKey(const Key("desktop-page-breadcrumb"));
      // One size with the title, quieter in weight and colour.
      final crumbText = tester.widget<Text>(find.descendant(of: breadcrumb, matching: find.text("Main session")));
      expect(crumbText.style?.fontSize, 16);
      expect(crumbText.style?.fontWeight, FontWeight.w500);
      expect(crumbText.style?.color, PregoDesignSystem.light.colors.textSecondary);
      final title = find.descendant(of: find.byType(DesktopPageToolbar), matching: find.text("Desktop session"));
      expect(tester.widget<Text>(title).style?.fontSize, 16);
      expect(tester.widget<Text>(title).style?.fontWeight, FontWeight.bold);
      // The pending question puts the awaiting glyph in the slot before the title.
      final signals = find.byType(DesktopSessionSignals);
      expect(tester.widget<DesktopSessionSignals>(signals).isAwaitingInput, isTrue);
      expect(tester.getTopLeft(breadcrumb).dx, lessThan(tester.getTopLeft(signals).dx));
      expect(tester.getTopLeft(signals).dx, lessThan(tester.getTopLeft(title).dx));

      await tester.tap(breadcrumb);
      expect(openedParents, ["parent-1"]);
      expect(sesoriOpens, 0);
    });

    testWidgets("a top-level session's breadcrumb goes back to Sesori", (tester) async {
      await pumpPage(tester, session: _session.copyWith(parentID: null));

      final breadcrumb = find.byKey(const Key("desktop-page-breadcrumb"));
      expect(find.descendant(of: breadcrumb, matching: find.text("Sesori")), findsOneWidget);

      await tester.tap(breadcrumb);
      expect(sesoriOpens, 1);
      expect(openedParents, isEmpty);
    });

    testWidgets("a loading session shows no breadcrumb, since it may be a subtask; a failed one leads to Sesori", (
      tester,
    ) async {
      final breadcrumb = find.byKey(const Key("desktop-page-breadcrumb"));
      await pumpPage(
        tester,
        session: _session,
        initialState: const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
      );
      expect(find.byType(DesktopPageToolbar), findsOneWidget);
      expect(breadcrumb, findsNothing);

      await pumpPage(
        tester,
        session: _session,
        initialState: const SessionDetailState.failed(reason: RemoteFailureReason.unknown),
        pageKey: const Key("failed"),
      );
      expect(find.descendant(of: breadcrumb, matching: find.text("Sesori")), findsOneWidget);
      await tester.tap(breadcrumb);
      expect(sesoriOpens, 1);
    });

    // The waiting amber, as on every waiting dot.
    for (final (brightness, amber) in [
      (Brightness.light, const Color(0xFFD98200)),
      (Brightness.dark, const Color(0xFFF79009)),
    ]) {
      testWidgets("the waiting dot before the title is the waiting amber in ${brightness.name}", (tester) async {
        await pumpPage(tester, session: _session, brightness: brightness);

        final signals = find.byType(DesktopSessionSignals);
        expect(tester.widget<DesktopSessionSignals>(signals).isAwaitingInput, isTrue);
        expect(
          tester.widget<Container>(find.descendant(of: signals, matching: find.byType(Container))).decoration,
          isA<BoxDecoration>().having((decoration) => decoration.color, "color", amber),
        );
      });
    }

    testWidgets("the Prompts button sits before More and opens the Prompts screen over the page", (tester) async {
      when(() => cubit.reportPromptsOpened(entry: AnalyticsPromptsEntry.sessionBar)).thenReturn(null);
      await pumpPage(tester, session: _session);
      final prompts = find.byKey(const Key("desktop-session-page-prompts"));
      expect(
        tester.getCenter(prompts).dx,
        lessThan(tester.getCenter(find.byKey(const Key("desktop-session-page-more"))).dx),
      );
      expect(tester.widget<IconButton>(prompts).tooltip, "Prompts");

      await tester.tap(prompts);
      await tester.pumpAndSettle();
      verify(() => cubit.reportPromptsOpened(entry: AnalyticsPromptsEntry.sessionBar)).called(1);
      expect(find.byTooltip("Close prompts"), findsOneWidget);

      await tester.tap(find.byTooltip("Close prompts"));
      await tester.pumpAndSettle();
      expect(find.byTooltip("Close prompts"), findsNothing);
    });

    testWidgets("Prompts fades in with the transcript and out when it leaves", (tester) async {
      const frame = Duration(milliseconds: 16);
      const notice = SessionDetailState.harnessUnavailable(
        session: _session,
        interaction: SessionInteractionState.blocked(
          reason: SessionInteractionBlockedReason.authenticationRequired,
          displayName: "Claude Code",
          actionHint: null,
          refreshError: null,
        ),
      );
      final loaded = _loadedState(session: _session);
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      await pumpPage(tester, session: _session, initialState: notice, states: states.stream);
      final prompts = find.byKey(const Key("desktop-session-page-prompts"));
      double opacityOf(Finder finder) => tester
          .widgetList<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)))
          .fold(1, (opacity, fade) => opacity * fade.opacity.value);
      expect(prompts, findsNothing);

      Future<void> expectFade({required SessionDetailState to, required bool arriving}) async {
        states.add(to);
        final seen = <double>[];
        for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 320); elapsed += frame) {
          await tester.pump(frame);
          if (prompts.evaluate().isEmpty) break;
          seen.add(opacityOf(prompts));
          if (!arriving) {
            // Leaving, it no longer acts on the transcript it leaves.
            expect(prompts.hitTestable(), findsNothing);
          }
        }
        expect(prompts, arriving ? findsOneWidget : findsNothing);
        expect(seen.where((opacity) => opacity > 0 && opacity < 1), hasLength(greaterThanOrEqualTo(10)));
        for (var i = 1; i < seen.length; i++) {
          expect(seen[i], arriving ? greaterThanOrEqualTo(seen[i - 1]) : lessThanOrEqualTo(seen[i - 1]));
        }
      }

      await expectFade(to: loaded, arriving: true);
      await expectFade(to: notice, arriving: false);
      // A reload from the transcript passes through loading, which has none.
      await expectFade(to: loaded, arriving: true);
      await expectFade(
        to: const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
        arriving: false,
      );
      await expectFade(to: loaded, arriving: true);
      await expectFade(to: const SessionDetailState.failed(reason: RemoteFailureReason.unknown), arriving: false);
      expect(tester.takeException(), isNull);
    });

    testWidgets("an absent Prompts leaves the title its room", (tester) async {
      await pumpPage(
        tester,
        session: _session,
        initialState: const SessionDetailState.harnessUnavailable(
          session: _session,
          interaction: SessionInteractionState.blocked(
            reason: SessionInteractionBlockedReason.authenticationRequired,
            displayName: "Claude Code",
            actionHint: null,
            refreshError: null,
          ),
        ),
      );
      final title = find.descendant(of: find.byType(DesktopPageToolbar), matching: find.byType(Expanded)).first;
      final more = find.byKey(const Key("desktop-session-page-more"));
      expect(tester.getRect(more).left - tester.getRect(title).right, PregoSpacing.md);
    });

    testWidgets("offers MCP in the menu", (tester) async {
      await pumpPage(tester, session: _session);
      await tester.tap(find.byKey(const Key("desktop-session-page-more")));
      await tester.pumpAndSettle();

      expect(find.text("MCP"), findsOneWidget);
    });

    testWidgets("leaves MCP out of the menu for a harness that answers no MCP for a session", (tester) async {
      // An editable root, so its menu still lists auto continuation.
      final root = _session.copyWith(parentID: null);
      await pumpPage(
        tester,
        session: root,
        initialState: _loadedState(session: root).copyWith(offersSessionMcp: false),
      );
      await tester.tap(find.byKey(const Key("desktop-session-page-more")));
      await tester.pumpAndSettle();
      expect(find.text("MCP"), findsNothing);
      expect(find.byKey(const Key("session-auto-continuation-toggle")), findsOneWidget);
    });

    testWidgets("has no More button when the page has nothing to offer", (tester) async {
      final root = _session.copyWith(parentID: null);
      await pumpPage(
        tester,
        session: root,
        initialState: _loadedState(session: root).copyWith(offersSessionMcp: false, isArchived: true),
      );

      expect(find.byKey(const Key("desktop-session-page-more")), findsNothing);
    });

    testWidgets("offers MCP, and none of the removed session actions", (tester) async {
      final root = _session.copyWith(parentID: null);
      await pumpPage(
        tester,
        session: root,
        initialState: _loadedState(session: root),
      );

      await tester.tap(find.byKey(const Key("desktop-session-page-more")));
      await tester.pumpAndSettle();

      expect(find.text("MCP"), findsOneWidget);
      expect(find.text("Past runs"), findsNothing);
      expect(find.text("Merge into…"), findsNothing);
      expect(find.text("Fork"), findsNothing);
      expect(find.text("Rename"), findsNothing);
      expect(find.text("Archive"), findsNothing);
      expect(find.text("Delete"), findsNothing);
      expect(find.text("Mark as read"), findsNothing);
      expect(find.text("Mark as unread"), findsNothing);
    });

    group("side chats", () {
      final root = _session.copyWith(parentID: null);
      final panel = find.byKey(DesktopSideChatPanelHost.panelKey);
      final composerControls = find.byType(SessionDetailComposerControls);
      final composerField = find.descendant(of: composerControls, matching: find.byType(EditableText));
      final send = find.byKey(PromptInput.sendButtonKey);
      Rect transcript(WidgetTester tester) => tester.getRect(find.text("Desktop transcript"));

      /// Whether a click on [target]'s centre reaches it rather than the panel.
      bool takesClick(WidgetTester tester, Finder target) => tester
          .hitTestOnBinding(tester.getCenter(target))
          .path
          .any((entry) => entry.target == tester.renderObject(target));

      SessionDetailLoaded sideChatState({bool archived = false}) => _loadedState(session: root).copyWith(
        sideQuestions: SideQuestionAvailability.available,
        pendingQuestions: const [],
        isArchived: archived,
        archivedSideChatCount: archived ? 1 : 0,
      );

      // The panel's field takes the focus, and its blinking caret never lets
      // the frames settle, so these tests pump past the slide instead.
      Future<void> openFromComposer(WidgetTester tester) async {
        await tester.tap(find.byKey(ComposerOptionsAccordion.sideQuestionButtonKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }

      testWidgets("the composer's button slides the panel in over the page, leaving the transcript in place", (
        tester,
      ) async {
        await pumpPage(tester, session: root, initialState: sideChatState());
        final before = transcript(tester);
        expect(panel, findsNothing);

        await tester.tap(find.byKey(ComposerOptionsAccordion.sideQuestionButtonKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        // Midway it is still partly past the window's edge, and the
        // transcript has neither moved nor been laid out again.
        expect(tester.getRect(panel).right, greaterThan(1400));
        expect(transcript(tester), before);

        await tester.pump(const Duration(milliseconds: 220));
        final rect = tester.getRect(panel);
        expect(rect.width, DesktopSideChatPanelHost.width);
        expect(rect.top, DesktopPageToolbar.height + PregoSpacing.lg);
        expect(rect.right, 1400 - PregoSpacing.lg);
        // It stops above the composer, which keeps its place and its clicks.
        expect(rect.bottom, tester.getRect(composerControls).top - PregoSpacing.lg);
        expect(tester.getRect(composerControls).right, greaterThan(rect.left));
        expect(takesClick(tester, send), isTrue);
        expect(transcript(tester), before);
        expect(find.descendant(of: panel, matching: find.text("Side question")), findsOneWidget);
        final field = tester.widget<EditableText>(
          find.descendant(of: find.byKey(SideChatView.questionFieldKey), matching: find.byType(EditableText)),
        );
        expect(field.focusNode.hasFocus, isTrue);

        // The page behind keeps taking clicks.
        await tester.tap(find.byKey(const Key("desktop-session-page-more")));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text("MCP"), findsOneWidget);
      });

      testWidgets("the panel's bottom edge follows the composer as a draft grows and folds", (tester) async {
        await pumpPage(tester, session: root, initialState: sideChatState());
        await openFromComposer(tester);
        final resting = tester.getRect(panel);

        await tester.enterText(composerField, List.generate(4, (line) => "Line $line").join("\n"));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        final grown = tester.getRect(panel);
        expect(grown.bottom, lessThan(resting.bottom));
        expect(grown.bottom, tester.getRect(composerControls).top - PregoSpacing.lg);
        expect(grown.top, resting.top, reason: "only the bottom edge moves");
        expect(takesClick(tester, send), isTrue);

        await tester.enterText(composerField, "");
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        expect(tester.getRect(panel), resting);
      });

      testWidgets("in the minimum window a tall draft keeps the panel usable and Send clear", (tester) async {
        await pumpPage(tester, session: root, initialState: sideChatState());
        await tester.binding.setSurfaceSize(null);
        tester.view
          ..physicalSize = const Size(560, 480)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpAndSettle();
        await openFromComposer(tester);

        await tester.enterText(composerField, List.generate(30, (line) => "Line $line").join("\n"));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump();
        // Too little room above the composer: the panel keeps its shortest
        // height over the draft's top, and the composer's Send row stays clear.
        expect(tester.getRect(panel).height, 300);
        expect(tester.getRect(panel).bottom, lessThan(tester.getRect(send).top));
        expect(takesClick(tester, send), isTrue);
      });

      testWidgets("the close button slides the panel away, and its chat ends once it has gone", (tester) async {
        await pumpPage(tester, session: root, initialState: sideChatState());
        await openFromComposer(tester);

        await tester.tap(find.descendant(of: panel, matching: find.byIcon(TablerRegular.x)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.getRect(panel).right, greaterThan(1400 - PregoSpacing.lg));
        expect(createdSideChats.single.isClosed, isFalse);
        final leaving = find.ancestor(of: panel, matching: find.byType(IgnorePointer)).first;
        expect(tester.widget<IgnorePointer>(leaving).ignoring, isTrue, reason: "a leaving panel takes no clicks");

        await tester.pump(const Duration(milliseconds: 200));
        expect(panel, findsNothing);
        expect(createdSideChats.single.isClosed, isTrue);
      });

      testWidgets("with the connection lost, the pill moves aside with the panel and both keep their clicks", (
        tester,
      ) async {
        await pumpPage(
          tester,
          session: root,
          initialState: sideChatState(),
          connection: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
        );
        final pill = find.byKey(const Key("desktop-connection-pill"));
        final resting = tester.getRect(pill);
        expect(resting.right, 1400 - PregoSpacing.xl);

        await tester.tap(find.byKey(ComposerOptionsAccordion.sideQuestionButtonKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        // It moves with the panel, never under it.
        expect(tester.getRect(pill).right, lessThan(resting.right));
        expect(tester.getRect(pill).right, lessThan(tester.getRect(panel).left));

        await tester.pump(const Duration(milliseconds: 220));
        expect(tester.getRect(pill).right, tester.getRect(panel).left - PregoSpacing.xl);
        expect(tester.getRect(pill).top, resting.top);
        await tester.tap(find.text("Reconnect"));
        verify(overlay.reconnect).called(1);

        await tester.tap(find.descendant(of: panel, matching: find.byIcon(TablerRegular.x)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.getRect(pill).right, lessThan(tester.getRect(panel).left));
        await tester.pump(const Duration(milliseconds: 200));
        expect(panel, findsNothing, reason: "the close button took the click");
        expect(tester.getRect(pill), resting);
      });

      testWidgets("in the narrowest window the pill heads for the middle, over the panel's top, to stay in view", (
        tester,
      ) async {
        await pumpPage(
          tester,
          session: root,
          initialState: sideChatState(),
          connection: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
        );
        await tester.binding.setSurfaceSize(const Size(560, 800));
        await tester.pump();
        final pill = find.byKey(const Key("desktop-connection-pill"));
        final resting = tester.getRect(pill);
        expect(resting.right, 560 - PregoSpacing.xl);

        await tester.tap(find.byKey(ComposerOptionsAccordion.sideQuestionButtonKey));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        // On its way it moves with the panel rather than jumping.
        final moving = tester.getRect(pill);
        expect(moving.left, lessThan(resting.left));
        expect(moving.center.dx, greaterThan(280));

        await tester.pump(const Duration(milliseconds: 220));
        final settled = tester.getRect(pill);
        expect(settled.center.dx, moreOrLessEquals(280));
        expect(settled.left, greaterThanOrEqualTo(0));
        expect(settled.right, lessThanOrEqualTo(560));
        await tester.tap(find.text("Reconnect"));
        verify(overlay.reconnect).called(1);

        // The panel's close button stays clear of it.
        await tester.tap(find.descendant(of: panel, matching: find.byIcon(TablerRegular.x)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(panel, findsNothing);
        expect(tester.getRect(pill), resting);
      });

      testWidgets("a subtask pushed over the open panel takes the pill back, and returning hands it over again", (
        tester,
      ) async {
        await pumpPage(
          tester,
          session: root,
          initialState: sideChatState(),
          connection: const ConnectionOverlayState.connectionLost(reason: ConnectionLostReason.dropped),
        );
        final pill = find.byKey(const Key("desktop-connection-pill"));
        final resting = tester.getRect(pill);
        await openFromComposer(tester);
        final aside = tester.getRect(pill);
        expect(aside.right, lessThan(resting.right));

        final navigator = tester.state<NavigatorState>(find.byType(Navigator));
        navigator.push(MaterialPageRoute<void>(builder: (_) => pushablePage()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.getRect(pill), resting, reason: "the subtask shows no panel");

        navigator.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(panel, findsOneWidget);
        expect(tester.getRect(pill), aside, reason: "the leaving subtask keeps the parent's cover");
        await tester.tap(find.descendant(of: panel, matching: find.byIcon(TablerRegular.x)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(panel, findsNothing);
      });

      testWidgets("Escape closes the panel at once, from its field or from the page's composer", (tester) async {
        await pumpPage(tester, session: root, initialState: sideChatState());
        final before = transcript(tester);
        await openFromComposer(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(panel, findsNothing);
        expect(transcript(tester), before);

        await openFromComposer(tester);
        final composerField = tester.widget<EditableText>(
          find.descendant(of: find.byType(SessionDetailComposerControls), matching: find.byType(EditableText)),
        );
        composerField.focusNode.requestFocus();
        await tester.pump();
        expect(composerField.focusNode.hasFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(panel, findsNothing);
        // The composer keeps its focus: Escape went to the panel alone.
        expect(composerField.focusNode.hasFocus, isTrue);
        expect(createdSideChats, hasLength(2));
      });

      testWidgets("switching sessions closes the panel", (tester) async {
        await pumpPage(tester, session: root, initialState: sideChatState(), pageKey: const ValueKey("session-1"));
        await openFromComposer(tester);
        expect(panel, findsOneWidget);

        await pumpPage(
          tester,
          session: root.copyWith(id: "session-2"),
          initialState: sideChatState(),
          pageKey: const ValueKey("session-2"),
        );
        expect(panel, findsNothing);
      });

      testWidgets("a /btw question replaces the open panel's chat with a new one asking it", (tester) async {
        final states = StreamController<SessionDetailState>();
        addTearDown(states.close);
        await pumpPage(tester, session: root, initialState: sideChatState(), states: states.stream);
        final answer = Completer<ApiResponse<AskSideQuestionResponse>>();
        when(
          () => sideChats.askSideQuestion(
            computer: any(named: "computer"),
            sessionId: any(named: "sessionId"),
            sideChatId: any(named: "sideChatId"),
            question: any(named: "question"),
          ),
        ).thenAnswer((_) => answer.future);
        await openFromComposer(tester);
        final shown = createdSideChats.single;

        // The composer enters side-question mode with a question typed.
        states.add(sideChatState().copyWith(composerMode: const SessionComposerMode.sideQuestion()));
        await tester.pump();
        final composer = find.byType(SessionDetailComposerControls);
        await tester.enterText(find.descendant(of: composer, matching: find.byType(EditableText)), "why so slow?");
        when(cubit.submitSideQuestion).thenReturn("why so slow?");
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(createdSideChats, hasLength(2));
        expect(shown.isClosed, isTrue);
        expect(
          find.descendant(
            of: panel,
            matching: find.text("why so slow?"),
          ),
          findsOneWidget,
        );
        verify(
          () => sideChats.askSideQuestion(
            computer: any(named: "computer"),
            sessionId: "session-1",
            sideChatId: null,
            question: "why so slow?",
          ),
        ).called(1);
      });

      testWidgets("an archived session's Side chats link opens its newest chat read-only in the panel", (
        tester,
      ) async {
        await pumpPage(tester, session: root, initialState: sideChatState(archived: true));

        await tester.tap(find.text("Side chats (1)"));
        await tester.pumpAndSettle();
        expect(
          find.descendant(of: panel, matching: find.text("This session is archived. Its side chats are read-only.")),
          findsOneWidget,
        );
        expect(find.descendant(of: panel, matching: find.byKey(SideChatView.questionFieldKey)), findsNothing);
        expect(createdSideChats.single.canAsk, isFalse);
        // With no composer, the panel runs to the page's bottom.
        expect(tester.getRect(panel).bottom, 800 - PregoSpacing.lg);

        // With no field to hold it, the panel keeps the focus for Escape.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(panel, findsNothing);
      });
    });
  });
}
