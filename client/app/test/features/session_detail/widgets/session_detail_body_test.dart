import "dart:async";
import "dart:math" as math;
import "dart:ui" show PointerDeviceKind;

import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart" show kSecondaryButton;
import "package:flutter/rendering.dart" show OffsetLayer;
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart";
import "package:flutter_markdown_plus/flutter_markdown_plus.dart";
import "package:flutter_test/flutter_test.dart";
import "package:get_it/get_it.dart";
import "package:go_router/go_router.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/edit_message_banner.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/model_effort/model_effort_chip.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/sent_bubble_landing.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/session_harness_unavailable_notice.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_motion.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_row_reporter.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_sticky_prompt_overlay.dart";
import "package:sesori_app_ui/src/features/session_prompts/session_prompts_view.dart";
import "package:sesori_app_ui/src/features/session_prompts/widgets/prompt_spine_row.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart" as core_testing;
import "package:sesori_mobile/features/session_detail/widgets/session_detail_composer_controls.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../../helpers/test_helpers.dart";

class MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit {
  @override
  final VoiceSurface voiceSurface = VoiceSurface(
    item: "page",
    take: ({required field, required words}) => false,
    round: () => null,
  );
}

class MockComposerAttachmentDispatcher() extends Mock implements ComposerAttachmentDispatcher;

void _stubImagePick(MockComposerAttachmentDispatcher dispatcher, ComposerAttachment Function() image) {
  when(
    () => dispatcher.pick(
      source: ComposerPickSource.photos,
      attachmentsSupported: any(named: "attachmentsSupported"),
      fileUploadsSupported: any(named: "fileUploadsSupported"),
      stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
    ),
  ).thenAnswer((_) async => _stagedOutcome(attachment: image()));
}

ComposerAttachOutcome _stagedOutcome({required ComposerAttachment attachment}) =>
    ComposerAttachOutcome(attachments: [attachment], insertedText: null, rejections: const {});

class MockImageClipboard() extends Mock implements ImageClipboard;

class MockMessageImageRepository() extends Mock implements MessageImageRepository;

class MockSessionRepository() extends Mock implements SessionRepository;

/// A valid 1x1 transparent PNG so `Image.memory` thumbnails decode in tests.
final Uint8List _tinyPng = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, //
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, //
  0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x62, 0x00, 0x01, 0x00, 0x00, //
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, //
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

Widget _buildApp({
  required SessionDetailCubit cubit,
  ChatInputMode chatInputMode = ChatInputMode.voiceFirst,
  StubChatInputModeCubit? chatInputModeCubit,
  bool startAtPreviousScreen = false,
  VoidCallback? onOpenHarnessSettings,
  VoidCallback? onOpenBridgeSettings,
  SessionDetailMenuEntriesBuilder? menuEntriesBuilder,
  bool readOnly = false,
  SessionExternalActionCubitFactory? createExternalActionCubit,
  PendingFormCubitFactory? createPendingFormCubit,
  PendingPageCubitFactory? createPendingPageCubit,
  SessionDetailPageChrome? pageChrome,
  SideChatOpener? openSideChat,
  bool inSesoriChat = false,
  bool underTabBar = false,
}) {
  final router = GoRouter(
    initialLocation: startAtPreviousScreen ? "/previous" : "/",
    routes: [
      GoRoute(
        path: "/previous",
        builder: (context, state) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => context.push("/"),
              child: const Text("Open session"),
            ),
          ),
        ),
      ),
      GoRoute(
        path: "/",
        builder: (context, state) => BlocProvider<SessionDetailCubit>.value(
          value: cubit,
          child: SessionDetailPresentationScope(
            returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
            openHarnessSettings: onOpenHarnessSettings ?? () {},
            openBridgeSettings: onOpenBridgeSettings ?? () {},
            openSideChat: openSideChat,
            messageImageRepository: MockMessageImageRepository.new,
            sessionRepository: MockSessionRepository.new,
            createPendingPageCubit:
                createPendingPageCubit ??
                ({required requestId, required sessionId}) => throw StateError("Unused fixture page"),
            createPendingFormCubit:
                createPendingFormCubit ??
                ({required requestId, required sessionId}) => throw StateError("Unused fixture form"),
            createFilePreviewCubit: ({required reference}) =>
                throw UnimplementedError("File previews are not under test"),
            createExternalActionCubit:
                createExternalActionCubit ??
                ({required requestId, required sessionId}) =>
                    throw UnimplementedError("External actions are not under test"),
            openExternalLink: ({required url, required mode}) async => false,
            openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
            child: _maybeInSesoriChat(
              inSesoriChat: inSesoriChat,
              child: _maybeUnderTabBar(
                underTabBar: underTabBar,
                child: SessionDetailBody(
                  projectId: "project-1",
                  sessionId: "session-1",
                  sessionTitle: "Session",
                  readOnly: readOnly,
                  banner: null,
                  onBack: context.pop,
                  pageChrome: pageChrome,
                  menuEntriesBuilder: menuEntriesBuilder,
                  bottomControlsBuilder:
                      ({required context, required projectId, required sessionId, required source}) =>
                          MobileSessionDetailComposerControls(
                            projectId: projectId,
                            sessionId: sessionId,
                            source: source,
                          ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  return MultiBlocProvider(
    providers: [
      BlocProvider<ConnectionOverlayCubit>(create: (_) => StubConnectionOverlayCubit()),
      BlocProvider<ChatInputModeCubit>(
        create: (_) => chatInputModeCubit ?? StubChatInputModeCubit(initialState: chatInputMode),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      theme: ThemeData(extensions: [PregoDesignSystem.light]),
      darkTheme: ThemeData(extensions: [PregoDesignSystem.dark]),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

SessionDetailLoaded _loadedState({
  required List<SesoriQuestionAsked> pendingQuestions,
  required List<SesoriPermissionAsked> pendingPermissions,
  List<MessageWithParts> messages = const [],
  List<Session> children = const [],
  Map<String, SessionStatus> childStatuses = const {},
  SessionStatus sessionStatus = const SessionStatus.idle(),
  String? pluginId = "opencode",
  bool? supportsPromptAttachments = true,
  int? userMessagesBeforeOldest,
}) {
  final provider = testProviderListResponse().items.first;
  return SessionDetailLoaded(
    interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
    messages: messages,
    launchHandoff: null,
    olderMessagesCursor: null,
    userMessagesBeforeOldest: userMessagesBeforeOldest,
    promptBeforeOldest: null,
    promptIndex: null,
    streamingText: const {},
    sessionStatus: sessionStatus,
    pendingQuestions: pendingQuestions,
    pendingPermissions: pendingPermissions,
    sessionTitle: "Session",
    session: testConstSession,
    pluginId: pluginId,
    supportsPromptAttachments: supportsPromptAttachments,
    supportsFileUploads: false,
    offersSessionMcp: true,
    sideQuestions: SideQuestionAvailability.unresolved,
    assistantAgentModel: null,
    children: children,
    childStatuses: childStatuses,
    isRootSession: true,
    isArchived: false,
    queuedMessages: const [],
    bridgePromptAttachments: const {},
    localSend: const LocalSendPhase.idle(),
    availableAgents: [testAgentInfo()],
    availableProviders: testProviderListResponse().items,
    availableCommands: const [],
    selectedAgent: "coder",
    selectedAgentModel: AgentModel(
      providerID: provider.id,
      modelID: provider.defaultModelID ?? fail("fixture provider has no default model"),
      variant: "xhigh",
    ),
    promptDefaults: null,
    fastMode: false,
    stagedCommand: null,
    isRefreshing: false,
    cannotContinueMessage: null,
    namesCommandInvocations: false,
    // A regular session, as Sesori's profiles tell once they load.
    sesoriChatMatch: SesoriChatMatch.otherSession,
    account: null,
    computerAccountEmail: null,
  );
}

/// The session page as Sesori's chat hosts it, or as the 1.x session page.
Widget _maybeInSesoriChat({required bool inSesoriChat, required Widget child}) => !inSesoriChat
    ? child
    : SesoriChatActions(
        openAnsweredPages: ({required pageIds}) {},
        openTodo: ({required todoId}) {},
        openSettledTodos: ({required todoIds}) {},
        undoSkillShare: ({required skillId}) => throw UnimplementedError("Skill shares are not under test"),
        createPendingPageCubit: ({required pageId}) => throw UnimplementedError("Question pages are not under test"),
        composerTakesKeyboard: false,
        child: child,
      );

/// The page running under Sesori's floating tab bar, which the home gives it as
/// its bottom safe area.
Widget _maybeUnderTabBar({required bool underTabBar, required Widget child}) => !underTabBar
    ? child
    : Builder(
        builder: (context) {
          final media = MediaQuery.of(context);
          return Stack(
            children: [
              Positioned.fill(
                child: MediaQuery(
                  data: media.copyWith(
                    padding: media.padding.copyWith(bottom: SesoriTabBar.extentOf(media: media)),
                  ),
                  child: child,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SesoriTabBar(
                  strip: null,
                  selected: SesoriTab.chat,
                  counts: null,
                  showsPullRequests: true,
                  onSelect: (_) {},
                ),
              ),
            ],
          );
        },
      );

/// Tabler's `shield-exclamation`, the YOLO glyph (see `YoloChip.icon`).
const _yoloIcon = IconData(0xF9C6, fontFamily: "TablerRegular", fontPackage: "theme_prego");

const _question = SesoriQuestionAsked(
  id: "question-1",
  sessionID: "session-1",
  displaySessionId: null,
  questions: [
    QuestionInfo(
      question: "Choose a release channel",
      header: "Release channel",
      options: [QuestionOption(label: "Stable", description: "Release to everyone")],
    ),
  ],
);

const _permission = SesoriPermissionAsked(
  requestID: "permission-1",
  sessionID: "session-1",
  displaySessionId: null,
  tool: "write_release_notes",
  description: "Allow writing the release notes",
);

/// The question as the open modal shows it, not the needs-you card's preview.
final _openQuestion = find.descendant(
  of: find.byType(QuestionModal),
  matching: find.text("Choose a release channel"),
);

List<Object?> _captureHapticFeedback({required bool throwsPlatformException}) {
  final feedback = <Object?>[];
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == "HapticFeedback.vibrate") {
      feedback.add(call.arguments);
      if (throwsPlatformException) throw PlatformException(code: "haptics-unavailable");
    }
    return null;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });
  return feedback;
}

/// The composer's labelled buttons keep their tooltip's words off the semantics
/// tree, which is what `find.byTooltip` reads.
Finder _tooltip(String message) => find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == message);

final _waitingBubble = find.byWidgetPredicate(
  (widget) => widget is QueuedMessageBubble && widget.presentation is! DeliveredMessageBubblePresentation,
);

const _userWords = MessageWithParts(
  info: Message.user(
    id: "first-words",
    sessionID: "session-1",
    agent: null,
    time: null,
    promptId: null,
    invocation: null,
    handoff: null,
  ),
  parts: [MessagePart.text(id: "first-words-text", sessionID: "session-1", messageID: "first-words", text: "Hi there")],
);

void main() {
  late MockSessionDetailCubit cubit;
  late MockVoiceTranscriptionService voiceTranscriptionService;
  late MockVoiceTranscriptionSession voiceSession;
  late MockComposerAttachmentDispatcher attachmentDispatcher;
  late MockImageClipboard imageClipboard;
  late StreamController<void> maxDurationReached;

  setUpAll(() {
    registerFallbackValue(ComposerDraft.typed(text: ""));
    registerFallbackValue(ComposerInputMode.typed);
    registerFallbackValue(AnalyticsVoiceFinish.sent);
    registerFallbackValue(_question);
    registerFallbackValue((accountId: null, bridgeId: null, question: _question));
    registerFallbackValue(AnalyticsVoiceMode.afterRecording);
    registerFallbackValue(SessionAbortSubAgentPolicy.stop);
    registerFallbackValue(
      const DeclineFormRequest(requestId: "fixture", sessionId: "fixture", choice: FormDismissalChoice.cancel),
    );
    registerFallbackValue(
      const ReplyToExternalActionRequest(
        requestId: "external",
        sessionId: "session-1",
        choice: ExternalActionChoice.decline,
      ),
    );
  });

  Finder semanticsWithLabel(String label) =>
      find.byWidgetPredicate((widget) => widget is Semantics && widget.properties.label == label);

  // Composer pickers force PregoAnchorMenu's flat cue path on every platform,
  // so the menu rows are Material InkWells.
  late StreamController<void> promptSent;

  setUp(() async {
    KeyboardVisibilityTesting.setVisibilityForTesting(false);
    await GetIt.instance.reset();
    cubit = MockSessionDetailCubit();
    when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
    voiceTranscriptionService = MockVoiceTranscriptionService();
    when(() => cubit.questionDraftKey(question: any(named: "question"))).thenReturn((
      accountId: null,
      bridgeId: null,
      question: _question,
    ));

    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    when(() => cubit.questionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.permissionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.noticeStream).thenAnswer((_) => const Stream.empty());
    promptSent = StreamController<void>.broadcast();
    addTearDown(promptSent.close);
    when(() => cubit.promptSentStream).thenAnswer((_) => promptSent.stream);
    when(() => cubit.isRouteVisible).thenReturn(true);
    when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: ""));
    when(
      () => cubit.saveComposerDraft(draft: any(named: "draft")),
    ).thenReturn(null);
    when(cubit.clearComposerDraft).thenReturn(null);
    when(
      () => cubit.reportVoiceTranscriptionCompleted(
        finish: any(named: "finish"),
        mode: any(named: "mode"),
      ),
    ).thenReturn(null);
    when(cubit.checkHarnessSetup).thenAnswer((_) async {});

    maxDurationReached = StreamController<void>.broadcast();
    addTearDown(maxDurationReached.close);
    voiceSession = stubVoiceTranscriptionService(
      service: voiceTranscriptionService,
      maxDurationStream: maxDurationReached.stream,
    );

    GetIt.instance.registerSingleton<VoiceTranscriptionService>(voiceTranscriptionService);
    GetIt.instance.registerFactory(() => VoiceDictation.create(service: voiceTranscriptionService));

    attachmentDispatcher = MockComposerAttachmentDispatcher();
    GetIt.instance.registerSingleton<ComposerAttachmentDispatcher>(attachmentDispatcher);

    imageClipboard = MockImageClipboard();
    when(imageClipboard.readImage).thenAnswer((_) async => null);
    GetIt.instance.registerSingleton<ImageClipboard>(imageClipboard);
  });

  tearDown(() async {
    await GetIt.instance.reset();
  });

  for (final auditState in [
    const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
    const SessionDetailState.failed(reason: RemoteFailureReason.unknown),
  ]) {
    testWidgets("an audit page keeps Back as its only way out in $auditState", (tester) async {
      when(() => cubit.state).thenReturn(auditState);
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: auditState);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pump();
      expect(find.byIcon(TablerRegular.chevron_left), findsOneWidget);
      // Back reaches the archived list, whose own bar closes the flow.
      expect(find.bySemanticsLabel("Close archived sessions"), findsNothing);
      expect(find.byIcon(TablerRegular.x), findsNothing);
    });
  }

  testWidgets("a sent dictation has a landing over the composer", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(SentBubbleLanding.of(context: tester.element(find.byType(PromptInput))), isNotNull);
  });

  testWidgets("the chat and its composer stay clear of a one-sided safe area", (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    tester.view.padding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(PromptInput)).right, lessThanOrEqualTo(466 - 84));
  });

  testWidgets("the header names the added account the session runs on", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      session: testConstSession.copyWith(pluginId: "codex", accountId: "account-1"),
      account: const HarnessAccountSummary(id: "account-1", label: "Work", email: null),
    );
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.text("Codex (Work)"), findsOneWidget);
  });

  testWidgets("the chat menu enables auto continuation through the shared cubit", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      session: testConstSession.copyWith(
        autoContinuation: const SessionAutoContinuationView(
          enabled: false,
          availability: AutoContinuationAvailability.conditional,
          status: SessionAutoContinuationStatus.idle(),
        ),
      ),
    );
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    when(() => cubit.setAutoContinuation(enabled: true)).thenAnswer((_) async {});
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("session-detail-more")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("session-auto-continuation-toggle")));
    verify(() => cubit.setAutoContinuation(enabled: true)).called(1);
  });

  testWidgets("the accepting-edits line fades in and out above a composer that stays put", (tester) async {
    final idle = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    final states = StreamController<SessionDetailState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: idle);
    when(cubit.stopAcceptingEdits).thenAnswer((_) async {});
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final turnOff = find.byKey(const Key("session-edits-auto-accepted-turn-off"));
    final composerBottom = tester.getBottomLeft(find.byType(PromptInput)).dy;
    expect(turnOff, findsNothing);

    states.add(idle.copyWith(editsAutoAccepted: true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Mid-fade: already there, still growing in.
    expect(find.text("Accepting edits ·"), findsOneWidget);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byType(PromptInput)).dy, composerBottom);

    await tester.tap(turnOff);
    verify(cubit.stopAcceptingEdits).called(1);

    states.add(idle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // It folds away as it last looked rather than vanishing.
    expect(find.text("Accepting edits ·"), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text("Accepting edits ·"), findsNothing);
    expect(tester.getBottomLeft(find.byType(PromptInput)).dy, composerBottom);
  });

  testWidgets("an archived chat without timestamps still hides auto continuation", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      isArchived: true,
      session: testConstSession.copyWith(
        time: null,
        autoContinuation: const SessionAutoContinuationView(
          enabled: true,
          availability: AutoContinuationAvailability.conditional,
          status: SessionAutoContinuationStatus.idle(),
        ),
      ),
    );
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("session-detail-more")), findsNothing);
    expect(find.byKey(const Key("session-auto-continuation-disable")), findsNothing);
  });

  testWidgets("a child session exposes shell-provided read-only menu entries", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      session: testConstSession.copyWith(id: "child-session", parentID: "parent-session"),
      isRootSession: false,
    );
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    String? inspectedSession;
    await tester.pumpWidget(
      _buildApp(
        cubit: cubit,
        readOnly: true,
        menuEntriesBuilder: ({required context, required session, required isBusy}) => [
          PregoMenuItem(
            leadingIcon: TablerRegular.plug,
            title: "MCP",
            subtitle: null,
            isSelected: false,
            shortcutLabel: null,
            onTap: () => inspectedSession = session.id,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("session-detail-more")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("MCP"));
    expect(inspectedSession, "child-session");
    expect(find.text("Rename"), findsNothing);
  });

  testWidgets("PromptInput consumes initial attachments once per identity or restoration", (tester) async {
    final first = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: "first.png",
    );
    final second = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: "second.png",
    );
    final surfaceStyle = ValueNotifier(PregoComposerSurfaceStyle.subtle);
    addTearDown(surfaceStyle.dispose);
    var consumed = 0;
    ComposerDraft? submittedDraft;
    List<ComposerAttachment>? submitted;

    Widget buildPrompt({
      required String draftIdentity,
      required Key? restorationKey,
      required ComposerDraft draft,
      required List<ComposerAttachment> attachments,
    }) {
      return MultiBlocProvider(
        providers: [
          BlocProvider<ChatInputModeCubit>(create: (_) => StubChatInputModeCubit()),
          BlocProvider<VoiceInputCubit>(
            create: (_) => VoiceInputCubit(
              dictation: VoiceDictation(service: voiceTranscriptionService, session: voiceSession),
            ),
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ComposerPresentationScope(
              voiceSupport: ComposerVoiceSupport.supported,
              inputMode: ChatInputMode.voiceFirst,
              isKeyboardVisible: false,
              sendKeyPolicy: ComposerSendKeyPolicy.modifierEnterSends,
              presentation: ComposerPresentation.touch,
              attachmentDispatcher: GetIt.instance.get<ComposerAttachmentDispatcher>,
              imageClipboard: GetIt.instance.get<ImageClipboard>,
              fileClipboard: null,
              droppedPaths: null,
              attachKind: ComposerAttachKind.photosAndFiles,
              child: PromptInput(
                initialSelection: null,
                onBusyChanged: null,
                onSelectionChanged: null,
                isBusy: false,
                hasMessages: false,
                canSend: true,
                lockedNote: null,
                submitAction: null,
                onSend: ({required draft, required command, required attachments}) {
                  submittedDraft = draft;
                  submitted = attachments;
                },
                onVoiceTranscriptionFinished: ({required finish, required mode}) {},
                onDraftChanged: (_) {},
                onDraftCleared: () {},
                onAbort: () {},
                surfaceStyleController: surfaceStyle,
                sideQuestion: null,
                composerHeader: null,
                composerTrailing: null,
                availableCommands: const [],
                stagedCommand: null,
                onCommandSelected: (_) {},
                onCommandCleared: () {},
                attachmentsSupported: true,
                fileUploadsSupported: false,
                draftIdentity: draftIdentity,
                restorationKey: restorationKey,
                initialDraft: draft,
                initialAttachments: attachments,
                onAttachmentsChanged: null,
                autofocus: false,
                onInitialAttachmentsConsumed: () => consumed++,
              ),
            ),
          ),
        ),
      );
    }

    await tester.pumpWidget(
      buildPrompt(
        draftIdentity: "first",
        restorationKey: null,
        draft: ComposerDraft.typed(text: ""),
        attachments: [first],
      ),
    );
    await tester.pump();
    expect(consumed, 1);

    await tester.pumpWidget(
      buildPrompt(
        draftIdentity: "first",
        restorationKey: null,
        draft: ComposerDraft.typed(text: ""),
        attachments: [first],
      ),
    );
    await tester.pump();
    expect(consumed, 1);

    final mixedDraft = ComposerDraft(
      text: " voice typed ",
      voiceSpans: [VoiceOriginSpan(start: 1, end: 6)],
    );
    surfaceStyle.value = PregoComposerSurfaceStyle.subtle;
    await tester.pumpWidget(
      buildPrompt(
        draftIdentity: "first",
        restorationKey: const ValueKey("failed-submission"),
        draft: mixedDraft,
        attachments: [second],
      ),
    );
    await tester.pump();
    expect(consumed, 2);
    expect(surfaceStyle.value, PregoComposerSurfaceStyle.emphasized);

    await tester.pumpWidget(
      buildPrompt(
        draftIdentity: "first",
        restorationKey: null,
        draft: mixedDraft,
        attachments: [second],
      ),
    );
    await tester.pump();
    expect(consumed, 2);

    await tester.pumpWidget(
      buildPrompt(
        draftIdentity: "second",
        restorationKey: null,
        draft: mixedDraft,
        attachments: [second],
      ),
    );
    await tester.pump();
    expect(consumed, 3);

    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();
    expect(
      submittedDraft,
      ComposerDraft(
        text: "voice typed",
        voiceSpans: [VoiceOriginSpan(start: 0, end: 5)],
      ),
    );
    expect(submitted, hasLength(1));
    expect(identical(submitted?.single, second), isTrue);
  });

  testWidgets("an empty user envelope keeps the empty transcript state visible", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      messages: const [
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "empty-user-envelope",
            sessionID: "session-1",
            agent: null,
            time: null,
          ),
          parts: [],
        ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.text("No messages yet"), findsOneWidget);
  });

  testWidgets("the floating controls fade the transcript behind them with halos in one layer", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final halos = find.descendant(of: find.byType(PromptInput), matching: find.byType(PregoPageHalo));
    // The composer and each picker pill carry a halo, all painted by the one
    // layer over the bottom controls.
    expect(halos, findsAtLeastNWidgets(2));
    for (final halo in halos.evaluate()) {
      expect(
        find.ancestor(of: find.byWidget(halo.widget), matching: find.byType(PregoPageHaloLayer)),
        findsOneWidget,
      );
    }
  });

  testWidgets("an empty newest page keeps older transcript paging reachable", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      olderMessagesCursor: 42,
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.byType(SessionDetailMessageList), findsOneWidget);
    expect(find.text("No messages yet"), findsNothing);
  });

  testWidgets("sending feedback replaces the empty transcript label", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      localSend: const LocalSendPhase.sending(
        submission: QueuedSessionSubmission.text(
          missingAttachmentCount: 0,
          promptId: "prompt-1",
          text: "Cold-start prompt",
          inputMode: ComposerInputMode.typed,
          attachments: [],
          agent: "coder",
          agentModel: null,
          fastMode: false,
        ),
      ),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();

    expect(find.text("No messages yet"), findsNothing);
    expect(find.text("Cold-start prompt"), findsOneWidget);
  });

  testWidgets("a launch's first message stands in for the empty transcript label", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      launchHandoff: SessionLaunchHandoff(
        submission: NewSessionSubmissionSnapshot.text(
          draft: ComposerDraft.typed(text: "Launch prompt"),
          attachments: const [],
        ),
        pluginId: "opencode",
        startedAt: DateTime.now(),
        followUpIds: const {},
        acceptedFollowUps: const [],
        composer: null,
      ),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();

    expect(find.text("No messages yet"), findsNothing);
    expect(find.descendant(of: find.byType(QueuedMessageBubble), matching: find.text("Launch prompt")), findsOneWidget);
  });

  testWidgets("a launch's composer is up before the first load and carries into the loaded view unmoved", (
    tester,
  ) async {
    final loaded = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    final planner = testAgentInfo().copyWith(name: "planner");
    // The launch committed a non-default agent, and its composer had focus.
    final composer = SessionLaunchComposer(
      agents: [testAgentInfo(), planner],
      agent: "planner",
      providers: loaded.availableProviders,
      agentModel: loaded.selectedAgentModel,
      commands: const [],
      fastMode: false,
      supportsPromptAttachments: true,
      supportsFileUploads: true,
      hadFocus: true,
      unsent: null,
      namesCommandInvocations: false,
    );
    final handoff = SessionLaunchHandoff(
      submission: NewSessionSubmissionSnapshot.text(
        draft: ComposerDraft.typed(text: "Launch prompt"),
        attachments: const [],
      ),
      pluginId: "opencode",
      startedAt: DateTime.now(),
      followUpIds: const {},
      acceptedFollowUps: const [],
      composer: composer,
    );
    final queued = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prm_follow_up",
      text: "Sent before the load",
      inputMode: ComposerInputMode.typed,
      attachments: const [],
      agent: "planner",
      agentModel: loaded.selectedAgentModel,
      fastMode: false,
    );
    final states = StreamController<SessionDetailState>();
    addTearDown(states.close);
    whenListen(
      cubit,
      states.stream,
      initialState: SessionDetailState.loading(
        launchHandoff: handoff,
        seededComposer: SeededComposer(composer: composer, stagedCommand: null),
        queuedMessages: [queued],
      ),
    );
    when(() => cubit.launchStartedAt).thenReturn(handoff.startedAt);
    when(() => cubit.launchAttachments).thenReturn([
      ComposerImageAttachment(
        mime: "image/png",
        bytes: _tinyPng,
        filename: "staged.png",
      ),
    ]);
    when(cubit.acknowledgeLaunchAttachments).thenReturn(null);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();
    await tester.pump();

    // The seeded composer: focused, showing the committed agent, and holding
    // the image staged on the new-session screen.
    final prompt = find.byType(PromptInput);
    expect(prompt, findsOneWidget);
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus, isTrue);
    expect(tester.widget<AgentModelButtons>(find.byType(AgentModelButtons)).selectedAgent, "planner");
    expect(find.descendant(of: prompt, matching: find.byType(Image)), findsOneWidget);
    expect(tester.widget<PromptInput>(prompt).fileUploadsSupported, isTrue);
    expect(find.byType(PregoLaunchStatus), findsNothing);
    final launchBubble = find.ancestor(of: find.text("Launch prompt"), matching: find.byType(QueuedMessageBubble));
    final queuedBubble = find.ancestor(
      of: find.text("Sent before the load"),
      matching: find.byType(QueuedMessageBubble),
    );
    final promptState = tester.state(prompt);
    final promptRect = tester.getRect(prompt);
    final launchRect = tester.getRect(launchBubble);
    final queuedRect = tester.getRect(queuedBubble);

    // The first load lands before the harness echoes anything.
    states.add(loaded.copyWith(launchHandoff: handoff, queuedMessages: [queued]));
    await tester.pump();
    await tester.pump();

    expect(tester.state(prompt), same(promptState));
    expect(tester.getRect(prompt), promptRect);
    expect(tester.getRect(launchBubble), launchRect);
    expect(tester.getRect(queuedBubble), queuedRect);
    expect(find.descendant(of: prompt, matching: find.byType(Image)), findsOneWidget);
    // The loaded state now answers for the bridge, which here saves no files.
    expect(tester.widget<PromptInput>(prompt).fileUploadsSupported, isFalse);
  });

  group("the list taking over from the launch view", () {
    const firstText = "Launch prompt";
    const frame = Duration(milliseconds: 16);
    const sendingLine = "Sending to Claude Code…";
    final bubble = find.ancestor(of: find.text(firstText), matching: find.byType(UserMessageBubble));
    const listedQueued = QueuedSessionPrompt(
      commandSource: null,
      handoff: null,
      id: "prm_first",
      text: firstText,
      command: null,
      attachmentCount: 0,
      createdAt: 1,
      dispatchState: QueuedPromptDispatchState.queued,
    );
    const echo = MessageWithParts(
      info: Message.user(
        invocation: null,
        handoff: null,
        promptId: "prm_first",
        id: "user-first",
        sessionID: "session-1",
        agent: null,
        time: null,
      ),
      parts: [MessagePart.text(id: "part-first", sessionID: "session-1", messageID: "user-first", text: firstText)],
    );

    double opacityOf(WidgetTester tester, Finder line) => tester
        .widgetList<FadeTransition>(find.ancestor(of: line, matching: find.byType(FadeTransition)))
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    late SessionLaunchHandoff handoff;

    /// Shows the launch view of a launch [age] old, returning the session's states.
    Future<StreamController<SessionDetailState>> showLaunchView(
      WidgetTester tester, {
      required Duration age,
      List<QueuedSessionSubmission> queuedMessages = const [],
      List<AwaitingBridgeSubmission> awaiting = const [],
    }) async {
      final loaded = _loadedState(pendingQuestions: const [], pendingPermissions: const [], pluginId: "claude");
      final startedAt = DateTime.now().subtract(age);
      final composer = SessionLaunchComposer(
        agents: [testAgentInfo()],
        agent: "coder",
        providers: loaded.availableProviders,
        agentModel: loaded.selectedAgentModel,
        commands: const [],
        fastMode: false,
        supportsPromptAttachments: true,
        supportsFileUploads: false,
        hadFocus: false,
        unsent: null,
        namesCommandInvocations: false,
      );
      handoff = SessionLaunchHandoff(
        submission: NewSessionSubmissionSnapshot.text(
          draft: ComposerDraft.typed(text: firstText),
          attachments: const [],
        ),
        pluginId: "claude",
        startedAt: startedAt,
        followUpIds: const {},
        acceptedFollowUps: const [],
        composer: composer,
      );
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      when(() => cubit.launchStartedAt).thenReturn(startedAt);
      when(() => cubit.launchAttachments).thenReturn(const []);
      when(cubit.acknowledgeLaunchAttachments).thenReturn(null);
      whenListen(
        cubit,
        states.stream,
        initialState: SessionDetailState.loading(
          launchHandoff: handoff,
          seededComposer: SeededComposer(composer: composer, stagedCommand: null),
          queuedMessages: queuedMessages,
          awaitingBridgeSubmissions: awaiting,
        ),
      );
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      return states;
    }

    /// The largest step [row] takes in any frame of the next half second.
    Future<double> largestStep(WidgetTester tester, Finder row) async {
      var largest = 0.0;
      var last = tester.getTopLeft(row).dy;
      for (var i = 0; i < 30; i++) {
        await tester.pump(frame);
        final top = tester.getTopLeft(row).dy;
        largest = math.max(largest, (top - last).abs());
        last = top;
      }
      return largest;
    }

    SessionDetailLoaded loaded() =>
        _loadedState(pendingQuestions: const [], pendingPermissions: const [], pluginId: "claude");

    testWidgets("a first load listing the message queued eases the row and cross-fades its line", (tester) async {
      final states = await showLaunchView(tester, age: const Duration(seconds: 3));
      final top = tester.getTopLeft(bubble).dy;
      expect(find.text(sendingLine), findsOneWidget);

      states.add(loaded().copyWith(bridgeQueuedPrompts: const [listedQueued]));
      await tester.pump();
      await tester.pump(frame);
      await tester.pump(frame);
      await tester.pump(const Duration(milliseconds: 96));
      expect(opacityOf(tester, find.text(sendingLine)), inExclusiveRange(0, 1));
      expect(opacityOf(tester, find.text("Queued")), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(bubble).dy, inExclusiveRange(top - 26, top));

      expect(await largestStep(tester, bubble), lessThan(8));
      expect(tester.getTopLeft(bubble).dy, moreOrLessEquals(top - 26, epsilon: 0.01));
      expect(find.text(sendingLine), findsNothing);
      expect(opacityOf(tester, find.text("Queued")), 1);
    });

    testWidgets("a first load with the message's echo eases the row down", (tester) async {
      final states = await showLaunchView(tester, age: const Duration(seconds: 3));
      final top = tester.getTopLeft(bubble).dy;

      states.add(loaded().copyWith(messages: const [echo]));
      await tester.pump();
      await tester.pump();

      var opacity = 1.0;
      var position = top;
      for (var i = 0; i < 15; i++) {
        expect(find.text(sendingLine), findsOneWidget, reason: "Frame $i");
        final next = opacityOf(tester, find.text(sendingLine));
        expect(next, inInclusiveRange(opacity - 0.07, opacity), reason: "Frame $i");
        expect(tester.getTopLeft(bubble).dy - position, inInclusiveRange(0, 8), reason: "Frame $i");
        opacity = next;
        position = tester.getTopLeft(bubble).dy;
        await tester.pump(frame);
      }
      await tester.pump(frame);
      await tester.pump(frame);
      expect(find.text(sendingLine), findsNothing);
      expect(tester.getTopLeft(bubble).dy, moreOrLessEquals(top + 22, epsilon: 0.01));
    });

    testWidgets("under reduced motion the echo's row takes its height at once and the line still fades", (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final states = await showLaunchView(tester, age: const Duration(seconds: 3));
      final top = tester.getTopLeft(bubble).dy;

      states.add(loaded().copyWith(messages: const [echo]));
      await tester.pump();
      await tester.pump(frame);
      await tester.pump(frame);
      await tester.pump(const Duration(milliseconds: 96));

      expect(tester.getTopLeft(bubble).dy, moreOrLessEquals(top + 22, epsilon: 0.01));
      expect(opacityOf(tester, find.text(sendingLine)), inExclusiveRange(0, 1));
    });

    testWidgets("a first load finding the session at work eases the working row in", (tester) async {
      final states = await showLaunchView(tester, age: Duration.zero);
      final top = tester.getTopLeft(bubble).dy;

      states.add(loaded().copyWith(messages: const [echo], sessionStatus: const SessionStatus.busy(since: 1)));
      await tester.pump();

      expect(await largestStep(tester, bubble), lessThan(9));
      // The working row's 60 less the 22 the launch kept for its line.
      expect(tester.getTopLeft(bubble).dy, moreOrLessEquals(top - 38, epsilon: 0.01));
    });

    testWidgets("under reduced motion the row takes its height at once and the line still fades", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final states = await showLaunchView(tester, age: const Duration(seconds: 3));
      final top = tester.getTopLeft(bubble).dy;

      states.add(loaded().copyWith(bridgeQueuedPrompts: const [listedQueued]));
      await tester.pump();
      await tester.pump(frame);
      await tester.pump(frame);
      await tester.pump(const Duration(milliseconds: 96));

      expect(tester.getTopLeft(bubble).dy, top - 26);
      expect(opacityOf(tester, find.text("Queued")), inExclusiveRange(0, 1));
    });

    testWidgets("a message queued under a launch under two seconds old keeps its row as the list takes over", (
      tester,
    ) async {
      const queued = QueuedSessionSubmission.text(
        missingAttachmentCount: 0,
        promptId: "prm_queued",
        text: "Typed next",
        inputMode: ComposerInputMode.typed,
        attachments: [],
        agent: null,
        agentModel: null,
        fastMode: false,
      );
      final states = await showLaunchView(tester, age: Duration.zero, queuedMessages: const [queued]);
      final row = find.ancestor(of: find.text("Typed next"), matching: find.byType(UserMessageBubble));
      final top = tester.getTopLeft(row).dy;

      states.add(loaded().copyWith(launchHandoff: handoff, queuedMessages: const [queued]));
      await tester.pump();

      expect(await largestStep(tester, row), 0);
      expect(tester.getTopLeft(row).dy, top);
    });

    group("a follow-up accepted during the launch", () {
      const typedNext = QueuedSessionSubmission.text(
        missingAttachmentCount: 0,
        promptId: "prm_follow",
        text: "Typed next",
        inputMode: ComposerInputMode.typed,
        attachments: [],
        agent: null,
        agentModel: null,
        fastMode: false,
      );
      final row = find.ancestor(of: find.text("Typed next"), matching: find.byType(UserMessageBubble));
      final line = find.descendant(
        of: find.ancestor(of: find.text("Typed next"), matching: find.byType(QueuedMessageBubble)),
        matching: find.text(sendingLine),
      );

      testWidgets("keeps its line and its place through a first load after two seconds", (tester) async {
        final awaiting = <AwaitingBridgeSubmission>[(submission: typedNext, since: DateTime.now())];
        final states = await showLaunchView(tester, age: Duration.zero, awaiting: awaiting);
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(frame);
        final top = tester.getTopLeft(row).dy;
        expect(line, findsOneWidget);
        expect(opacityOf(tester, line), 1);

        states.add(loaded().copyWith(messages: const [echo], awaitingBridgeSubmissions: awaiting));
        await tester.pump();
        for (var i = 0; i < 180; i++) {
          expect(line, findsOneWidget, reason: "Frame $i");
          expect(opacityOf(tester, line), 1, reason: "Frame $i");
          expect(tester.getTopLeft(row).dy, top, reason: "Frame $i");
          await tester.pump(frame);
        }
      });

      testWidgets("waits out what is left of its two seconds through an earlier first load", (tester) async {
        final awaiting = <AwaitingBridgeSubmission>[(submission: typedNext, since: DateTime.now())];
        final states = await showLaunchView(tester, age: Duration.zero, awaiting: awaiting);
        await tester.pump(const Duration(seconds: 1));
        final top = tester.getTopLeft(row).dy;

        states.add(loaded().copyWith(messages: const [echo], awaitingBridgeSubmissions: awaiting));
        await tester.pump();
        expect(await largestStep(tester, row), 0, reason: "No line for its first two seconds.");
        expect(line, findsNothing);

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(frame);
        expect(line, findsOneWidget, reason: "Timed from the send, not from the load.");
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(frame);
        expect(tester.getTopLeft(row).dy, moreOrLessEquals(top - 22, epsilon: 0.01));
      });

      testWidgets("delivered by the first load after two seconds, its line fades as the row eases", (tester) async {
        final states = await showLaunchView(
          tester,
          age: Duration.zero,
          awaiting: [(submission: typedNext, since: DateTime.now())],
        );
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(frame);
        final top = tester.getTopLeft(row).dy;
        expect(opacityOf(tester, line), 1);

        states.add(
          loaded().copyWith(
            messages: const [
              echo,
              MessageWithParts(
                info: Message.user(
                  invocation: null,
                  handoff: null,
                  promptId: "prm_follow",
                  id: "user-next",
                  sessionID: "session-1",
                  agent: null,
                  time: null,
                ),
                parts: [
                  MessagePart.text(id: "part-next", sessionID: "session-1", messageID: "user-next", text: "Typed next"),
                ],
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(tester.getTopLeft(row).dy, moreOrLessEquals(top, epsilon: 0.01));

        var opacity = 1.0;
        for (var i = 0; i < 15; i++) {
          expect(line, findsOneWidget, reason: "Frame $i");
          final next = opacityOf(tester, line);
          expect(next, inInclusiveRange(opacity - 0.07, opacity), reason: "Frame $i");
          opacity = next;
          await tester.pump(frame);
        }
        await tester.pump(frame);
        await tester.pump(frame);
        expect(line, findsNothing);
        expect(tester.getTopLeft(row).dy, moreOrLessEquals(top + 22, epsilon: 0.01));
      });

      testWidgets("listed by the first load under an older launch, still waits out its two seconds", (tester) async {
        final states = await showLaunchView(
          tester,
          age: const Duration(seconds: 3),
          awaiting: [(submission: typedNext, since: DateTime.now())],
        );
        await tester.pump(const Duration(seconds: 1));
        final top = tester.getTopLeft(row).dy;

        states.add(
          loaded().copyWith(
            messages: const [echo],
            bridgeQueuedPrompts: const [
              QueuedSessionPrompt(
                commandSource: null,
                handoff: null,
                id: "prm_follow",
                text: "Typed next",
                command: null,
                attachmentCount: 0,
                createdAt: 1,
                dispatchState: QueuedPromptDispatchState.queued,
              ),
            ],
          ),
        );
        await tester.pump();

        expect(await largestStep(tester, row), 0, reason: "No line for its first two seconds.");
        expect(find.text("Queued"), findsNothing);
        expect(tester.getTopLeft(row).dy, top);

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pump(frame);
        expect(find.text("Queued"), findsOneWidget);
      });

      testWidgets("listed by the first load after two seconds, its line cross-fades in place", (tester) async {
        final states = await showLaunchView(
          tester,
          age: Duration.zero,
          awaiting: [(submission: typedNext, since: DateTime.now())],
        );
        await tester.pump(const Duration(milliseconds: 2500));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(frame);
        final top = tester.getTopLeft(row).dy;
        expect(opacityOf(tester, line), 1);

        states.add(
          loaded().copyWith(
            messages: const [echo],
            bridgeQueuedPrompts: const [
              QueuedSessionPrompt(
                commandSource: null,
                handoff: null,
                id: "prm_follow",
                text: "Typed next",
                command: null,
                attachmentCount: 0,
                createdAt: 1,
                dispatchState: QueuedPromptDispatchState.queued,
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump(frame);
        await tester.pump(frame);
        await tester.pump(frame);
        expect(line, findsOneWidget, reason: "The line it had sees out its fade.");
        expect(find.text("Queued"), findsOneWidget);
        expect(await largestStep(tester, row), lessThan(9));
        expect(tester.getTopLeft(row).dy, moreOrLessEquals(top - 26, epsilon: 0.01));
      });
    });

    testWidgets("a load that follows a failed first load doesn't bring the launch's bubble back", (tester) async {
      final states = await showLaunchView(tester, age: const Duration(seconds: 3));

      states.add(const SessionDetailState.failed(reason: RemoteFailureReason.unknown));
      await tester.pump();
      states.add(const SessionDetailState.loading(launchHandoff: null, seededComposer: null));
      await tester.pump();
      states.add(loaded().copyWith(messages: const [echo]));
      for (var i = 0; i < 6; i++) {
        await tester.pump(frame);
        expect(_waitingBubble, findsNothing);
      }
      expect(find.text(firstText), findsOneWidget);
    });
  });

  testWidgets("messages sent before a failed first load stay in view, scrolling when many", (tester) async {
    final state = SessionDetailState.failed(
      reason: RemoteFailureReason.unknown,
      queuedMessages: [
        for (var i = 0; i < 20; i++)
          QueuedSessionSubmission.text(
            missingAttachmentCount: 0,
            promptId: "prm_follow_up_$i",
            text: "Sent before the load $i",
            inputMode: ComposerInputMode.typed,
            attachments: const [],
            agent: null,
            agentModel: null,
            fastMode: false,
          ),
      ],
    );
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();

    // Twenty rows outgrow the screen without overflowing it; the newest shows.
    expect(tester.takeException(), isNull);
    expect(find.byType(SessionDetailErrorView), findsOneWidget);
    expect(
      find.descendant(of: find.byType(QueuedMessageBubble), matching: find.text("Sent before the load 19")),
      findsOneWidget,
    );
  });

  testWidgets("a failed first load keeps the launch's follow-ups and Cancel on queued messages", (tester) async {
    QueuedSessionSubmission submission({required String promptId, required String text}) =>
        QueuedSessionSubmission.text(
          missingAttachmentCount: 0,
          promptId: promptId,
          text: text,
          inputMode: ComposerInputMode.typed,
          attachments: const [],
          agent: null,
          agentModel: null,
          fastMode: false,
        );
    final state = SessionDetailState.failed(
      reason: RemoteFailureReason.unknown,
      awaitingBridgeSubmissions: [
        (submission: submission(promptId: "prm_taken", text: "Taken by the bridge"), since: null),
      ],
      launchFollowUps: [
        LaunchFollowUp.queued(
          submission: submission(promptId: "prm_launch", text: "Sent while creating"),
          since: DateTime(2026),
        ),
      ],
      queuedMessages: [submission(promptId: "prm_early", text: "Sent before the load")],
    );
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();

    expect(find.text("Taken by the bridge"), findsOneWidget);
    expect(find.text("Sent while creating"), findsOneWidget);
    expect(find.text("Sent before the load"), findsOneWidget);
    final cancels = find.widgetWithText(TextButton, "Cancel");
    expect(cancels, findsNWidgets(2));
    await tester.tap(cancels.first);
    verify(() => cubit.removeLaunchFollowUp(promptId: "prm_launch")).called(1);
    await tester.tap(cancels.last);
    verify(() => cubit.cancelQueuedMessage(promptId: "prm_early")).called(1);
  });

  testWidgets("a busy session with no messages shows the Working row instead of the empty label", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      sessionStatus: const SessionStatus.busy(since: null),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();

    expect(find.text("No messages yet"), findsNothing);
    expect(find.text("Working…"), findsOneWidget);
  });

  testWidgets("settled user text renders Markdown inside the shared neutral bubble", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: const [
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "markdown-user",
            sessionID: "session-1",
            agent: null,
            time: null,
          ),
          parts: [
            MessagePart.text(
              id: "markdown-user-text",
              sessionID: "session-1",
              messageID: "markdown-user",
              text: "Please **review** `main.dart`",
            ),
          ],
        ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.descendant(of: find.byType(UserMessageBubble), matching: find.byType(MarkdownBody)), findsOneWidget);
    expect(find.textContaining("**review**"), findsNothing);
    expect(find.textContaining("`main.dart`"), findsNothing);
  });

  testWidgets("remote user Markdown images require an explicit open action", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: const [
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "remote-image-user",
            sessionID: "session-1",
            agent: null,
            time: null,
          ),
          parts: [
            MessagePart.text(
              id: "remote-image-user-text",
              sessionID: "session-1",
              messageID: "remote-image-user",
              text: "![diagram](https://example.com/diagram.png)",
            ),
          ],
        ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.byType(MarkdownMessageImage), findsNothing);
    expect(find.widgetWithText(TextButton, "diagram"), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets("an unknown attachment does not create an empty user bubble", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      messages: const [
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "unknown-attachment-user",
            sessionID: "session-1",
            agent: null,
            time: null,
          ),
          parts: [
            MessagePart.file(
              id: "unknown-file",
              sessionID: "session-1",
              messageID: "unknown-attachment-user",
              attachment: MessageAttachment.unknown(),
            ),
          ],
        ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.text("No messages yet"), findsOneWidget);
  });

  testWidgets("an empty message envelope keeps the first-prompt composer hint", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      messages: const [
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "empty-user",
            sessionID: "session-1",
            agent: null,
            time: null,
          ),
          parts: [],
        ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit, chatInputMode: ChatInputMode.textFirst));
    await tester.pumpAndSettle();

    expect(find.text("Ask anything..."), findsOneWidget);
    expect(find.text("Follow up..."), findsNothing);
  });

  testWidgets("an older bridge shows the read-only YOLO chip only while YOLO is on", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel("YOLO"), findsNothing);
    expect(find.byKey(const Key("session-approval-chip")), findsNothing);

    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
    ).copyWith(bridgeYolo: const YoloSettingsResponse(enabled: true));
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    var bridgeSettingsOpened = 0;
    await tester.pumpWidget(_buildApp(cubit: cubit, onOpenBridgeSettings: () => bridgeSettingsOpened++));
    await tester.pumpAndSettle();
    expect(find.byIcon(_yoloIcon), findsOneWidget);

    await tester.tap(find.byIcon(_yoloIcon));
    await tester.pumpAndSettle();
    expect(find.text("YOLO mode is on"), findsOneWidget);
    expect(
      find.text(
        "Approves tool permissions in sessions started outside Sesori, unless a session is set to ask. Sesori and its agents automatically approve tool permissions regardless of this setting.",
      ),
      findsOneWidget,
    );

    await tester.tap(find.text("Open Settings"));
    await tester.pumpAndSettle();
    expect(bridgeSettingsOpened, 1);
    expect(find.text("YOLO mode is on"), findsNothing);
    expect(find.byKey(const Key("session-approval-chip")), findsNothing);
  });

  testWidgets("a per-session bridge shows the session's mode and picks it from the menu", (tester) async {
    SessionDetailLoaded withOverride(SessionApprovalMode? approvalOverride) =>
        _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
          bridgeYolo: const YoloSettingsResponse(enabled: false, supportsSessionOverride: true),
          session: testConstSession.copyWith(approvalOverride: approvalOverride),
        );
    final asking = withOverride(null);
    when(() => cubit.state).thenReturn(asking);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: asking);
    when(() => cubit.setApprovalMode(mode: SessionApprovalMode.yolo)).thenAnswer((_) async {});
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // Asking is a quiet outline shield, named by its tooltip.
    final shield = tester.widget<Icon>(find.byIcon(TablerRegular.shield));
    final prego = tester.element(find.byIcon(TablerRegular.shield)).prego;
    expect(shield.color, prego.colors.textSecondary);
    expect(find.bySemanticsLabel("Ask for approval"), findsOneWidget);
    expect(find.byIcon(_yoloIcon), findsNothing);

    await tester.tap(find.byKey(const Key("session-approval-chip")));
    await tester.pumpAndSettle();
    expect(find.text("Ask for approval (default)"), findsOneWidget);
    expect(find.text("Approve everything (YOLO)"), findsOneWidget);
    final yoloTitle = tester.widget<Text>(find.text("Approve everything (YOLO)"));
    expect(yoloTitle.style?.color, prego.colors.textWarningPrimary);

    await tester.tap(find.text("Approve everything (YOLO)"));
    await tester.pumpAndSettle();
    verify(() => cubit.setApprovalMode(mode: SessionApprovalMode.yolo)).called(1);

    final yolo = withOverride(SessionApprovalMode.yolo);
    when(() => cubit.state).thenReturn(yolo);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: yolo);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(tester.widget<Icon>(find.byIcon(_yoloIcon)).color, prego.colors.fgWarningPrimary);
    expect(find.bySemanticsLabel("YOLO"), findsOneWidget);
    expect(find.byIcon(TablerRegular.shield), findsNothing);
  });

  testWidgets("Sesori's chat shows no approval mode, whatever the session's mode", (tester) async {
    for (final bridgeYolo in const [
      YoloSettingsResponse(enabled: true),
      YoloSettingsResponse(enabled: false, supportsSessionOverride: true),
    ]) {
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
        bridgeYolo: bridgeYolo,
        session: testConstSession.copyWith(approvalOverride: SessionApprovalMode.yolo),
      );
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
      await tester.pumpWidget(_buildApp(cubit: cubit, inSesoriChat: true));
      await tester.pumpAndSettle();

      expect(find.byType(PromptInput), findsOneWidget);
      expect(find.byIcon(_yoloIcon), findsNothing, reason: "$bridgeYolo");
      expect(find.byIcon(TablerRegular.shield), findsNothing, reason: "$bridgeYolo");
      expect(find.byKey(const Key("session-approval-chip")), findsNothing, reason: "$bridgeYolo");
    }
  });

  testWidgets("enabled auto continuation shows a model-row chip until a continuation is due", (tester) async {
    SessionDetailLoaded withContinuation(SessionAutoContinuationStatus status) =>
        _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
          bridgeYolo: const YoloSettingsResponse(enabled: true),
          session: testConstSession.copyWith(
            autoContinuation: SessionAutoContinuationView(
              enabled: true,
              availability: AutoContinuationAvailability.conditional,
              status: status,
            ),
          ),
        );
    final idle = withContinuation(const SessionAutoContinuationStatus.idle());
    when(() => cubit.state).thenReturn(idle);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: idle);
    when(() => cubit.setAutoContinuation(enabled: false)).thenAnswer((_) async {});
    // The narrowest supported phone row still fits both glyph chips beside the pickers.
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text("YOLO"), findsNothing);
    expect(find.bySemanticsLabel("YOLO"), findsOneWidget);
    expect(find.byIcon(_yoloIcon), findsOneWidget);
    expect(find.byIcon(TablerRegular.bolt), findsNothing);
    expect(find.bySemanticsLabel("Auto-continue"), findsOneWidget);
    expect(find.text("Auto continuation on"), findsNothing);

    await tester.tap(find.byKey(const Key("session-auto-continuation-chip")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Disable"));
    await tester.pumpAndSettle();
    verify(() => cubit.setAutoContinuation(enabled: false)).called(1);

    final due = withContinuation(const SessionAutoContinuationStatus.resetKnown(resetAt: 100000, continueAt: 220000));
    when(() => cubit.state).thenReturn(due);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: due);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key("session-auto-continuation-chip")), findsNothing);
    expect(find.bySemanticsLabel("YOLO"), findsOneWidget);
    expect(find.text("Auto continuation on"), findsOneWidget);
    expect(find.textContaining("Continues at"), findsOneWidget);
  });

  testWidgets("the options' Model row opens the list, and a level forwards model and level to the cubit", (
    tester,
  ) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.adjustments_horizontal));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AgentModelButtons.modelRowKey));
    await tester.pumpAndSettle();

    expect(find.byType(ModelPicker), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(ModelPicker), matching: find.text("Xhigh")));
    await tester.pumpAndSettle();

    verify(
      () => cubit.selectModel(
        providerID: "anthropic",
        modelID: "claude-3-5-sonnet",
        variant: const SessionVariant(id: "xhigh"),
      ),
    ).called(1);
    expect(find.byType(ModelPicker), findsNothing);
  });

  testWidgets("the options menu has no Mode row until Sesori's profiles tell this is not Sesori's chat", (
    tester,
  ) async {
    final unknown = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      availableAgents: [
        testAgentInfo(),
        testAgentInfo().copyWith(name: "planner"),
      ],
      sesoriChatMatch: SesoriChatMatch.unknown,
    );
    final known = unknown.copyWith(sesoriChatMatch: SesoriChatMatch.otherSession);
    final controller = StreamController<SessionDetailState>.broadcast();
    addTearDown(controller.close);
    when(() => cubit.state).thenReturn(unknown);
    when(() => cubit.stream).thenAnswer((_) => controller.stream);
    final tune = find.byIcon(TablerRegular.adjustments_horizontal);
    final modelRow = find.byKey(AgentModelButtons.modelRowKey);
    final modeRow = find.byKey(AgentModelButtons.modeRowKey);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await tester.tap(tune);
    await tester.pumpAndSettle();
    expect(modelRow, findsOneWidget);
    expect(modeRow, findsNothing);
    Navigator.of(tester.element(modelRow)).pop();
    await tester.pumpAndSettle();

    when(() => cubit.state).thenReturn(known);
    controller.add(known);
    await tester.pumpAndSettle();
    await tester.tap(tune);
    await tester.pumpAndSettle();

    expect(modelRow, findsOneWidget);
    expect(modeRow, findsOneWidget);
  });

  testWidgets("a level the cubit applies updates the options' Model row", (tester) async {
    final initialState = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    final updatedState = SessionDetailState.loaded(
      interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
      messages: const [],
      launchHandoff: null,
      olderMessagesCursor: null,
      userMessagesBeforeOldest: null,
      promptBeforeOldest: null,
      promptIndex: null,
      streamingText: const {},
      sessionStatus: const SessionStatus.idle(),
      pendingQuestions: const [],
      pendingPermissions: const [],
      sessionTitle: "Session",
      session: testConstSession,
      pluginId: "opencode",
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
      availableAgents: [testAgentInfo()],
      availableProviders: testProviderListResponse().items,
      availableCommands: const [],
      selectedAgent: "coder",
      selectedAgentModel: const AgentModel(
        providerID: "anthropic",
        modelID: "claude-3-5-sonnet",
        variant: "low",
      ),
      promptDefaults: null,
      fastMode: false,
      stagedCommand: null,
      isRefreshing: false,
      cannotContinueMessage: null,
      namesCommandInvocations: false,
      account: null,
      computerAccountEmail: null,
    );

    final controller = StreamController<SessionDetailState>.broadcast();
    addTearDown(controller.close);
    when(() => cubit.state).thenReturn(initialState);
    when(() => cubit.stream).thenAnswer((_) => controller.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final modelRow = find.byKey(AgentModelButtons.modelRowKey);
    Future<void> openOptions() async {
      await tester.tap(find.byIcon(TablerRegular.adjustments_horizontal));
      await tester.pumpAndSettle();
    }

    // Initially shows the selected level beside the model.
    await openOptions();
    expect(find.descendant(of: modelRow, matching: find.textContaining("· Xhigh")), findsOneWidget);
    Navigator.of(tester.element(modelRow)).pop();
    await tester.pumpAndSettle();

    // Emit the updated state to simulate the cubit update.
    when(() => cubit.state).thenReturn(updatedState);
    controller.add(updatedState);
    await tester.pumpAndSettle();

    await openOptions();
    expect(find.descendant(of: modelRow, matching: find.textContaining("· Low")), findsOneWidget);
  });

  testWidgets("the bar carries only Prompts and the menu", (tester) async {
    when(() => cubit.noticeStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // Nothing else may share the row with the centred title: back, Prompts,
    // menu.
    final barButtons = find.descendant(
      of: find.byType(PregoTopNavigation),
      matching: find.byType(PregoButtonsIconGlass),
    );
    expect(barButtons, findsNWidgets(3));
    expect(find.byIcon(TablerRegular.chevron_left), findsOneWidget);
    expect(find.byKey(const Key("session-detail-prompts")), findsOneWidget);
    expect(find.byKey(const Key("session-detail-more")), findsOneWidget);
    expect(find.byIcon(TablerRegular.x), findsNothing);
    expect(find.byType(PregoActivityIndicator), findsNothing);
  });

  testWidgets("a working session puts no spinner in the bar", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      sessionStatus: const SessionStatus.busy(since: null),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();

    expect(
      find.descendant(of: find.byType(PregoTopNavigation), matching: find.byType(PregoActivityIndicator)),
      findsNothing,
    );
  });

  group("the Prompts screen", () {
    MessageWithParts textMessage({required String id, required bool user, required String text}) => MessageWithParts(
      info: user
          ? Message.user(
              invocation: null,
              handoff: null,
              promptId: null,
              id: id,
              sessionID: "session-1",
              agent: null,
              time: null,
            )
          : Message.assistant(
              id: id,
              sessionID: "session-1",
              agent: null,
              modelID: null,
              providerID: null,
              time: null,
              notice: null,
            ),
      parts: [MessagePart.text(id: "$id-part", sessionID: "session-1", messageID: id, text: text)],
    );
    final turns = [
      for (var turn = 0; turn < 12; turn++) ...[
        textMessage(id: "u$turn", user: true, text: "Prompt $turn"),
        textMessage(
          id: "a$turn",
          user: false,
          text: List.generate(12, (index) => "Answer $turn.$index").join("\n\n"),
        ),
      ],
    ];
    final layer = find.byType(SessionPromptsView);

    ScrollPosition transcript(WidgetTester tester) => tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(const Key("session-detail-message-list-view")),
            matching: find.byType(Scrollable),
          ),
        )
        .position;

    Future<void> openPrompts(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key("session-detail-prompts")));
      await tester.pumpAndSettle();
      expect(layer, findsOneWidget);
    }

    setUp(() {
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: turns);
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
      when(() => cubit.reportPromptsOpened(entry: AnalyticsPromptsEntry.sessionBar)).thenReturn(null);
    });

    testWidgets("opens on the prompt being read, and back and close leave the transcript as it was", (tester) async {
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      transcript(tester).jumpTo(1500);
      await tester.pumpAndSettle();
      final offset = transcript(tester).pixels;

      await openPrompts(tester);
      verify(() => cubit.reportPromptsOpened(entry: AnalyticsPromptsEntry.sessionBar)).called(1);
      final anchored = tester.widgetList<PromptSpineRow>(find.byType(PromptSpineRow)).where((row) => row.highlighted);
      expect(anchored.single.entry.messageId, isNot("u11"), reason: "the reader scrolled back from the newest prompt");
      expect(find.byKey(const Key("session-detail-prompts")).hitTestable(), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(layer, findsNothing);
      expect(find.byType(SessionDetailBody), findsOneWidget, reason: "back closed the screen, not the page");
      expect(transcript(tester).pixels, offset);

      await openPrompts(tester);
      await tester.tap(find.byTooltip("Close prompts"));
      await tester.pumpAndSettle();
      expect(layer, findsNothing);
      expect(transcript(tester).pixels, offset);
    });

    testWidgets("numbers the prompts from the bridge's count, and not at all without one", (tester) async {
      Future<List<int?>> openedNumbers({required int? userMessagesBeforeOldest}) async {
        final state = _loadedState(
          pendingQuestions: const [],
          pendingPermissions: const [],
          messages: turns,
          userMessagesBeforeOldest: userMessagesBeforeOldest,
        );
        when(() => cubit.state).thenReturn(state);
        whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
        await tester.pumpWidget(_buildApp(cubit: cubit));
        await tester.pumpAndSettle();
        await openPrompts(tester);
        return [for (final row in tester.widgetList<PromptSpineRow>(find.byType(PromptSpineRow))) row.entry.number];
      }

      // The list is lazy, so only the rows around the newest prompt are built.
      final numbered = await openedNumbers(userMessagesBeforeOldest: 30);
      final numbers = numbered.whereType<int>().toList();
      expect(numbers, hasLength(numbered.length));
      expect(numbers, [for (var number = numbers.first; number <= 42; number++) number]);

      await tester.pumpWidget(const SizedBox());
      expect(await openedNumbers(userMessagesBeforeOldest: null), everyElement(isNull));
    });

    testWidgets("an older page landing while the screen is open leaves its rows in place", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: turns);
      whenListen(cubit, states.stream, initialState: state);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await openPrompts(tester);
      final top = tester.getTopLeft(find.text("Prompt 11").last).dy;

      final older = [
        for (var turn = 0; turn < 3; turn++) ...[
          textMessage(id: "older-u$turn", user: true, text: "Older $turn"),
          textMessage(id: "older-a$turn", user: false, text: "Older answer $turn"),
        ],
      ];
      final withOlder = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: [...older, ...turns],
      );
      when(() => cubit.state).thenReturn(withOlder);
      states.add(withOlder);
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(find.text("Prompt 11").last).dy, top);
    });

    testWidgets("Load earlier prompts pages the transcript back and adds its prompts in place", (tester) async {
      // More prompts than the screen holds, so the list can scroll past the
      // control rather than settle against its end.
      final newer = [
        for (var turn = 0; turn < 20; turn++) ...[
          textMessage(id: "u$turn", user: true, text: "Prompt $turn"),
          textMessage(id: "a$turn", user: false, text: "Answer $turn"),
        ],
      ];
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final state = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: newer,
      ).copyWith(olderMessagesCursor: 42);
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, states.stream, initialState: state);
      final withOlder = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: [
          for (var turn = 0; turn < 3; turn++) textMessage(id: "older-u$turn", user: true, text: "Older $turn"),
          ...newer,
        ],
      );
      when(() => cubit.loadOlderMessages()).thenAnswer((_) async {
        // As the cubit does: loading, then the page with loading cleared.
        states.add(state.copyWith(isLoadingOlderMessages: true));
        when(() => cubit.state).thenReturn(withOlder);
        states.add(withOlder);
      });
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await openPrompts(tester);
      final prompts = find.descendant(of: layer, matching: find.byType(CustomScrollView));
      await tester.drag(prompts, const Offset(0, 2000));
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(find.text("Prompt 0").last).dy;

      await tester.tap(find.byKey(const Key("session-prompts-load-earlier")));
      await tester.pumpAndSettle();

      verify(() => cubit.loadOlderMessages()).called(1);
      expect(find.byKey(const Key("session-prompts-load-earlier")), findsNothing);
      expect(tester.getTopLeft(find.text("Prompt 0").last).dy, top);
      await tester.drag(prompts, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(find.text("Older 0"), findsOneWidget);
    });

    testWidgets("the prompt index lists unloaded prompts, and a tap on one loads it and moves there", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final state = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: turns,
      ).copyWith(olderMessagesCursor: 42);
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, states.stream, initialState: state);
      final older = [
        textMessage(id: "older-u0", user: true, text: "Older 0"),
        textMessage(id: "older-a0", user: false, text: "Older answer 0"),
      ];
      final withOlder = state.copyWith(messages: [...older, ...turns], olderMessagesCursor: null);
      when(() => cubit.loadMessagesThrough(messageId: "older-u0", seq: 1)).thenAnswer((_) async {
        when(() => cubit.state).thenReturn(withOlder);
        states.add(withOlder);
        return const LoadThroughLoaded();
      });
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await openPrompts(tester);
      expect(find.byKey(const Key("session-prompts-load-earlier")), findsOneWidget);

      final indexed = state.copyWith(
        promptIndex: const [
          SessionPromptIndexEntry.opener(
            invocation: null,
            messageId: "older-u0",
            seq: 1,
            number: 1,
            createdAt: null,
            preview: "Older 0",
          ),
        ],
      );
      when(() => cubit.state).thenReturn(indexed);
      states.add(indexed);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("session-prompts-load-earlier")), findsNothing);
      await tester.drag(find.descendant(of: layer, matching: find.byType(CustomScrollView)), const Offset(0, 2000));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Older 0"));
      await tester.pumpAndSettle();

      verify(() => cubit.loadMessagesThrough(messageId: "older-u0", seq: 1)).called(1);
      expect(layer, findsNothing, reason: "the screen closes once the transcript has moved to the prompt");
    });

    testWidgets("once the prompt index has joined the open list, later changes leave the list as it was", (
      tester,
    ) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final state = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: turns,
      ).copyWith(olderMessagesCursor: 42);
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, states.stream, initialState: state);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await openPrompts(tester);
      final indexed = state.copyWith(
        promptIndex: const [
          SessionPromptIndexEntry.opener(
            invocation: null,
            messageId: "older-u0",
            seq: 1,
            number: 1,
            createdAt: null,
            preview: "Older 0",
          ),
        ],
      );
      states.add(indexed);
      await tester.pumpAndSettle();
      final listed = find.descendant(of: layer, matching: find.text("Newest prompt"));

      // A new prompt arriving is a change like any other.
      final withNewest = indexed.copyWith(
        messages: [
          ...turns,
          textMessage(id: "u-newest", user: true, text: "Newest prompt"),
        ],
      );
      states.add(withNewest);
      await tester.pumpAndSettle();
      expect(listed, findsNothing);

      // A refresh drops the index until it is fetched again.
      states.add(withNewest.copyWith(promptIndex: null));
      await tester.pumpAndSettle();
      expect(listed, findsNothing);
      expect(find.byKey(const Key("session-prompts-load-earlier")), findsNothing);
    });

    testWidgets("a far tap's load landing after the screen closed moves nothing", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final state =
          _loadedState(
            pendingQuestions: const [],
            pendingPermissions: const [],
            messages: turns,
          ).copyWith(
            olderMessagesCursor: 42,
            promptIndex: const [
              SessionPromptIndexEntry.opener(
                invocation: null,
                messageId: "older-u0",
                seq: 1,
                number: 1,
                createdAt: null,
                preview: "Older 0",
              ),
            ],
          );
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, states.stream, initialState: state);
      final load = Completer<void>();
      final withOlder = state.copyWith(
        messages: [
          textMessage(id: "older-u0", user: true, text: "Older 0"),
          textMessage(id: "older-a0", user: false, text: "Older answer 0"),
          ...turns,
        ],
        olderMessagesCursor: null,
      );
      when(() => cubit.loadMessagesThrough(messageId: "older-u0", seq: 1)).thenAnswer((_) async {
        await load.future;
        when(() => cubit.state).thenReturn(withOlder);
        states.add(withOlder);
        return const LoadThroughLoaded();
      });
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      final before = transcript(tester).pixels;
      await openPrompts(tester);
      await tester.drag(find.descendant(of: layer, matching: find.byType(CustomScrollView)), const Offset(0, 2000));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: layer, matching: find.text("Older 0")));
      await tester.pump();

      await tester.tap(find.byTooltip("Close prompts"));
      await tester.pump(const Duration(milliseconds: 16));
      load.complete();
      await tester.pumpAndSettle();

      expect(layer, findsNothing);
      expect(transcript(tester).pixels, before, reason: "closing the screen cancelled the move");
    });

    testWidgets("Load earlier prompts is disabled while the transcript refreshes", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final idle = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: [textMessage(id: "u0", user: true, text: "Prompt 0")],
      ).copyWith(olderMessagesCursor: 42);
      when(() => cubit.state).thenReturn(idle);
      whenListen(cubit, states.stream, initialState: idle);
      when(() => cubit.loadOlderMessages()).thenAnswer((_) async {});
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await openPrompts(tester);
      final control = find.byKey(const Key("session-prompts-load-earlier"));
      expect(tester.widget<TextButton>(control).onPressed, isNotNull);

      // The refresh's progress bar never settles, so frames are pumped singly.
      final refreshing = idle.copyWith(isRefreshing: true);
      when(() => cubit.state).thenReturn(refreshing);
      states.add(refreshing);
      await tester.idle();
      await tester.pump();
      expect(tester.widget<TextButton>(control).onPressed, isNull);
      // The short transcript has already paged back on its own.
      clearInteractions(cubit);
      await tester.tap(control, warnIfMissed: false);
      await tester.pump();
      verifyNever(() => cubit.loadOlderMessages());

      when(() => cubit.state).thenReturn(idle);
      states.add(idle);
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(control).onPressed, isNotNull);
    });

    testWidgets("an older page the transcript was already loading as the screen opened joins it", (tester) async {
      final newer = [
        for (var turn = 0; turn < 3; turn++) ...[
          textMessage(id: "u$turn", user: true, text: "Prompt $turn"),
          textMessage(id: "a$turn", user: false, text: "Answer $turn"),
        ],
      ];
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final loading = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: newer,
      ).copyWith(olderMessagesCursor: 42, isLoadingOlderMessages: true);
      when(() => cubit.state).thenReturn(loading);
      whenListen(cubit, states.stream, initialState: loading);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await openPrompts(tester);
      expect(find.descendant(of: layer, matching: find.text("Older 0")), findsNothing);

      // The session's last page lands, which also takes the control away.
      final withOlder = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: [
          textMessage(id: "older-u0", user: true, text: "Older 0"),
          ...newer,
        ],
      );
      when(() => cubit.state).thenReturn(withOlder);
      states.add(withOlder);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("session-prompts-load-earlier")), findsNothing);
      expect(find.descendant(of: layer, matching: find.text("Older 0")), findsOneWidget);
    });

    testWidgets("a tapped prompt closes the screen with the transcript on it", (tester) async {
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();

      await openPrompts(tester);
      await tester.tap(find.text("Prompt 2"));
      await tester.pump();
      await tester.pump();
      expect(layer, findsOneWidget, reason: "the screen covers the transcript until the move lands");
      await tester.pumpAndSettle();

      expect(layer, findsNothing);
      final top = tester.getTopLeft(find.byKey(const ValueKey("u2"))).dy;
      expect(top, inInclusiveRange(0, 200), reason: "the prompt rests under the bar");
    });
  });

  testWidgets("shows the can't-continue banner only while the session carries a message", (tester) async {
    final restricted = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
    ).copyWith(cannotContinueMessage: "Oh My Pi can no longer restore its model.");
    final controller = StreamController<SessionDetailState>.broadcast();
    addTearDown(controller.close);
    when(() => cubit.state).thenReturn(restricted);
    when(() => cubit.stream).thenAnswer((_) => controller.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.byType(SessionDetailCannotContinueNotice), findsOneWidget);
    expect(find.text("Can't continue this session"), findsOneWidget);
    expect(find.text("Oh My Pi can no longer restore its model."), findsOneWidget);
    expect(find.byType(PromptInput), findsOneWidget, reason: "the composer stays available");

    final cleared = restricted.copyWith(cannotContinueMessage: null);
    when(() => cubit.state).thenReturn(cleared);
    controller.add(cleared);
    await tester.pumpAndSettle();

    expect(find.byType(SessionDetailCannotContinueNotice), findsNothing);
  });

  group("archived from another device", () {
    final card = find.byType(SessionDetailNeedsYouCard);
    final transcriptLine = find.text("Hello, world!");
    double transcriptOffset(WidgetTester tester) => tester
        .state<ScrollableState>(find.ancestor(of: transcriptLine, matching: find.byType(Scrollable)).first)
        .position
        .pixels;

    Future<StreamController<SessionDetailState>> openWithPendingQuestion(WidgetTester tester) async {
      final loaded = _loadedState(
        pendingQuestions: const [_question],
        pendingPermissions: const [],
        messages: [testMessageWithParts()],
      );
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: loaded);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(find.byType(PromptInput), findsOneWidget);
      states.add(loaded.copyWith(isArchived: true));
      // Delivers the archive; the next frame shows it.
      await tester.pump();
      return states;
    }

    testWidgets("the card and composer leave in one glide while the transcript stays scrolled", (tester) async {
      await openWithPendingQuestion(tester);
      await tester.pump();
      final restingTop = tester.getTopLeft(transcriptLine).dy;
      expect(find.text("This session is archived and read-only."), findsOneWidget);

      // Halfway, both are still on their way out together.
      await tester.pump(transcriptMotionDuration ~/ 2);
      expect(card, findsOneWidget);
      expect(find.byType(PromptInput), findsOneWidget);

      // The transcript follows the room they give up a little each frame,
      // never in one jump, and its scroll position never changes.
      var previousTop = tester.getTopLeft(transcriptLine).dy;
      expect(previousTop, greaterThan(restingTop));
      for (var frame = 0; frame < 12; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        final top = tester.getTopLeft(transcriptLine).dy;
        expect(top - previousTop, inInclusiveRange(0, 40));
        expect(transcriptOffset(tester), 0);
        previousTop = top;
      }
      await tester.pumpAndSettle();

      expect(card, findsNothing);
      expect(find.byType(PromptInput), findsNothing);
      expect(tester.getTopLeft(transcriptLine).dy, previousTop);
    });

    testWidgets("with reduced motion, the card and composer leave at once", (tester) async {
      tester.binding.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await openWithPendingQuestion(tester);

      await tester.pump();
      final top = tester.getTopLeft(transcriptLine).dy;
      expect(card, findsNothing);
      expect(find.text("This session is archived and read-only."), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.byType(PromptInput), findsNothing);
      expect(tester.getTopLeft(transcriptLine).dy, top);
    });
  });

  testWidgets("archiving a loaded session disposes its composer-owned voice lifecycle", (tester) async {
    final loaded = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    final states = StreamController<SessionDetailState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: loaded);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(find.byType(PromptInput), findsOneWidget);

    states.add(loaded.copyWith(isArchived: true));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    expect(find.byType(PromptInput), findsNothing);
    verify(() => voiceTranscriptionService.invalidate(session: voiceSession)).called(1);
    verify(() => voiceTranscriptionService.close(session: voiceSession)).called(1);
  });

  const authRequired = SessionInteractionState.blocked(
    reason: SessionInteractionBlockedReason.authenticationRequired,
    displayName: "Claude Code",
    actionHint: null,
    refreshError: null,
  );
  testWidgets("unavailable harness has no input and opens settings", (tester) async {
    final state =
        _loadedState(
          pendingQuestions: const [_question],
          pendingPermissions: const [_permission],
          messages: [testMessageWithParts()],
        ).copyWith(
          interaction: authRequired,
          bridgeQueuedPrompts: const [
            QueuedSessionPrompt(
              commandSource: null,
              handoff: null,
              dispatchState: QueuedPromptDispatchState.queued,
              id: "remote",
              text: "Remote queued prompt",
              command: null,
              attachmentCount: 0,
              createdAt: 1,
            ),
          ],
          queuedMessages: const [
            QueuedSessionSubmission.text(
              missingAttachmentCount: 0,
              promptId: "local",
              text: "Local queued prompt",
              inputMode: ComposerInputMode.typed,
              attachments: [],
              agent: null,
              agentModel: null,
              fastMode: false,
            ),
          ],
        );
    when(() => cubit.state).thenReturn(state);
    var settingsOpened = 0;
    await tester.pumpWidget(_buildApp(cubit: cubit, onOpenHarnessSettings: () => settingsOpened++));
    await tester.pumpAndSettle();
    expect(find.byType(PromptInput), findsNothing);
    // The transcript stays readable; only the composer is replaced.
    expect(find.text("Hello, world!"), findsOneWidget);
    expect(find.text("Sign in to Claude Code to continue."), findsOneWidget);
    expect(find.text("1 pending question"), findsNothing);
    expect(find.text("1 pending permission request"), findsNothing);
    expect(
      find.byWidgetPredicate((widget) => widget is Semantics && (widget.properties.liveRegion ?? false)),
      findsWidgets,
    );
    final settingsAction = tester.getRect(find.byKey(const Key("session_harness_settings")));
    final recheckAction = tester.getRect(find.byKey(const Key("session_harness_recheck")));
    expect(find.text("Check setup"), findsOneWidget);
    expect(recheckAction.center.dy, settingsAction.center.dy);
    expect(find.text("Edit"), findsNothing, reason: "there is no composer to move it into");
    await tester.tap(find.widgetWithText(TextButton, "Cancel"));
    verify(() => cubit.cancelQueuedMessage(promptId: "local")).called(1);
    await tester.tap(find.byKey(const Key("session_harness_recheck")));
    verify(cubit.checkHarnessSetup).called(1);
    await tester.tap(find.byKey(const Key("session_harness_settings")));
    expect(settingsOpened, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a message a blocked harness had taken offers no action until a load can tell", (tester) async {
    const taken = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "taken",
      text: "Taken prompt",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: null,
      agentModel: null,
      fastMode: false,
    );
    final waiting = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
    ).copyWith(queuedMessages: const [taken], lockedPromptIds: const {"taken"});
    final held = waiting.copyWith(
      queuedMessages: const [],
      lockedPromptIds: const {},
      localSend: const LocalSendPhase.failed(
        submission: taken,
        failure: PromptSendFailure.notFound(canRetry: true, accepted: true),
      ),
    );
    Future<void> show(SessionDetailState state) async {
      when(() => cubit.state).thenReturn(state);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      expect(find.text("Taken prompt"), findsOneWidget);
    }

    for (final state in [waiting, held]) {
      await show(state.copyWith(interaction: authRequired));
      for (final label in ["Cancel", "Retry", "Edit", "Remove"]) {
        expect(find.text(label), findsNothing);
      }
    }
    // Usable again, but nothing said yet what became of it: a Cancel would only
    // drop this app's copy.
    await show(waiting);
    expect(find.text("Cancel"), findsNothing);
    expect(find.text("Edit"), findsNothing);
    await show(held);
    for (final label in ["Retry", "Edit", "Remove"]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets("the composer takes up a message Edit moved, with the caret at its end and what is missing over it", (
    tester,
  ) async {
    final states = StreamController<SessionDetailState>();
    addTearDown(states.close);
    final before = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    whenListen(cubit, states.stream, initialState: before);
    when(() => cubit.restoredAttachments).thenReturn(const []);
    when(cubit.acknowledgeRestoredAttachments).thenReturn(null);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final leftOut = find.text("1 attachment couldn't be brought back");
    expect(leftOut, findsNothing);

    when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: "hello\n\nhalf ty"));
    when(() => cubit.restoredSelection).thenReturn((base: 5, extent: 5));
    final moved = before.copyWith(composerRestorations: 1, composerLeftOutCount: 1);
    states.add(moved);
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(
      find.descendant(of: find.byType(PromptInput), matching: find.byType(EditableText)),
    );
    expect(field.controller.text, "hello\n\nhalf ty");
    expect(field.controller.selection, const TextSelection.collapsed(offset: 5));
    expect(field.focusNode.hasFocus, isTrue);
    expect(find.byType(EditMessageBanner), findsNothing);
    expect(tester.getBottomLeft(leftOut).dy, lessThanOrEqualTo(tester.getTopLeft(find.byType(EditableText)).dy));

    states.add(moved.copyWith(composerLeftOutCount: 0));
    await tester.pumpAndSettle();
    expect(leftOut, findsNothing);
  });

  for (final (refusal, text) in [
    (TakeBackRefusal.failed, "Couldn’t take the message back. Try again."),
    (TakeBackRefusal.otherEditOpen, "Finish or cancel your other edit first."),
    (TakeBackRefusal.alreadySent, "This message was already sent."),
  ]) {
    testWidgets("says why Edit left a message where it was: $text", (tester) async {
      final notices = StreamController<SessionDetailNotice>.broadcast();
      addTearDown(notices.close);
      when(() => cubit.noticeStream).thenAnswer((_) => notices.stream);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      notices.add(SessionDetailTakeBackRefused(refusal: refusal));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets("a harness that is installing says so and still opens settings", (tester) async {
    when(() => cubit.state).thenReturn(
      _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
        interaction: const SessionInteractionState.blocked(
          reason: SessionInteractionBlockedReason.installing,
          displayName: "GitHub Copilot",
          actionHint: null,
          refreshError: null,
        ),
      ),
    );
    var settingsOpened = 0;
    await tester.pumpWidget(_buildApp(cubit: cubit, onOpenHarnessSettings: () => settingsOpened++));
    await tester.pumpAndSettle();
    expect(find.byType(PromptInput), findsNothing);
    expect(find.text("GitHub Copilot is installing…"), findsOneWidget);
    expect(find.text("Check setup"), findsNothing);
    await tester.tap(find.byKey(const Key("session_harness_settings")));
    expect(settingsOpened, 1);
  });

  testWidgets(
    "a harness still being checked says so, and the draft is back once it is ready without taking the keyboard",
    (tester) async {
      final states = StreamController<SessionDetailState>.broadcast();
      addTearDown(states.close);
      final ready = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        pluginId: "codex",
        supportsPromptAttachments: true,
      );
      _stubImagePick(
        attachmentDispatcher,
        () => ComposerImageAttachment(mime: "image/png", bytes: _tinyPng, filename: "screenshot.png"),
      );
      final checking = ready.copyWith(
        interaction: const SessionInteractionState.blocked(
          reason: SessionInteractionBlockedReason.notInspected,
          displayName: "Hermes",
          actionHint: null,
          refreshError: null,
        ),
      );
      whenListen(cubit, states.stream, initialState: ready);
      var draft = ComposerDraft.typed(text: "Unsent words");
      when(() => cubit.composerDraft).thenAnswer((_) => draft);
      when(() => cubit.saveComposerDraft(draft: any(named: "draft"))).thenAnswer((invocation) {
        draft = invocation.namedArguments[#draft] as ComposerDraft;
      });
      Future<void> show(SessionDetailState state) async {
        when(() => cubit.state).thenReturn(state);
        states.add(state);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(TablerRegular.chevron_right));
      await tester.pumpAndSettle();
      await tester.tap(_tooltip("Attach image"));
      await tester.pumpAndSettle();
      expect(semanticsWithLabel("screenshot.png"), findsOneWidget);

      await show(checking);
      expect(find.text("Checking Hermes…"), findsOneWidget);
      expect(find.byType(PromptInput), findsNothing);
      // Nothing to do there until the check ends.
      expect(find.byKey(const Key("session_harness_settings")), findsNothing);
      expect(find.byKey(const Key("session_harness_recheck")), findsNothing);

      // The user types elsewhere meanwhile.
      final elsewhere = FocusNode();
      addTearDown(elsewhere.dispose);
      final field = OverlayEntry(
        builder: (_) => Align(
          alignment: Alignment.topCenter,
          child: Material(child: TextField(focusNode: elsewhere)),
        ),
      );
      addTearDown(field.dispose);
      tester.state<OverlayState>(find.byType(Overlay).first).insert(field);
      await tester.pump();
      elsewhere.requestFocus();
      await tester.pumpAndSettle();
      expect(elsewhere.hasPrimaryFocus, isTrue);

      await show(ready);
      expect(find.text("Checking Hermes…"), findsNothing);
      expect(find.text("Unsent words"), findsOneWidget);
      expect(semanticsWithLabel("screenshot.png"), findsOneWidget);
      expect(elsewhere.hasPrimaryFocus, isTrue);
      field.remove();
    },
  );

  testWidgets("Check setup shows that it is checking until the harness answers", (tester) async {
    final answer = Completer<void>();
    when(cubit.checkHarnessSetup).thenAnswer((_) => answer.future);
    when(() => cubit.state).thenReturn(
      _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(interaction: authRequired),
    );
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final notice = find.byType(SessionHarnessUnavailableNotice);
    final recheck = find.byKey(const Key("session_harness_recheck"));
    final spinner = find.descendant(of: recheck, matching: find.byType(PregoActivityIndicator));
    final noticeRect = tester.getRect(notice);
    final recheckRect = tester.getRect(recheck);
    const frame = Duration(milliseconds: 16);

    await tester.tap(recheck);
    for (var elapsed = frame; elapsed <= const Duration(milliseconds: 640); elapsed += frame) {
      await tester.pump(frame);
      expect(tester.getRect(notice), noticeRect);
      expect(tester.getRect(recheck), recheckRect);
      expect(spinner, elapsed < const Duration(milliseconds: 300) ? findsNothing : findsOneWidget);
      if (elapsed == const Duration(milliseconds: 112) || elapsed == const Duration(milliseconds: 496)) {
        await tester.tap(recheck, warnIfMissed: false);
      }
    }
    verify(cubit.checkHarnessSetup).called(1);
    // Screen readers hear a Check setup that takes no press while it checks.
    Matcher recheckSemantics({required bool enabled}) =>
        isSemantics(isButton: true, hasEnabledState: true, isEnabled: enabled, hasTapAction: enabled);
    expect(find.semantics.byLabel("Check setup").evaluate().single, recheckSemantics(enabled: false));

    answer.complete();
    for (var elapsed = Duration.zero; elapsed < const Duration(milliseconds: 400); elapsed += frame) {
      await tester.pump(frame);
    }
    expect(spinner, findsNothing);
    expect(find.semantics.byLabel("Check setup").evaluate().single, recheckSemantics(enabled: true));
    expect(tester.getRect(notice), noticeRect);
    expect(tester.getRect(recheck), recheckRect);
  });

  testWidgets("owed messages hold still from the launch through a blocked first load", (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 102);
    addTearDown(tester.view.resetPadding);
    QueuedSessionSubmission submission({required String promptId, required String text}) =>
        QueuedSessionSubmission.text(
          missingAttachmentCount: 0,
          promptId: promptId,
          text: text,
          inputMode: ComposerInputMode.typed,
          attachments: const [],
          agent: null,
          agentModel: null,
          fastMode: false,
        );
    final launchFollowUps = [
      LaunchFollowUp.queued(
        submission: submission(promptId: "prm_launch", text: "Sent while creating"),
        since: DateTime(2026),
      ),
    ];
    final queuedMessages = [submission(promptId: "prm_early", text: "Sent before the load")];
    final states = StreamController<SessionDetailState>();
    addTearDown(states.close);
    final startedAt = DateTime(2026);
    when(() => cubit.launchStartedAt).thenReturn(startedAt);
    whenListen(
      cubit,
      states.stream,
      initialState: SessionDetailState.loading(
        launchHandoff: SessionLaunchHandoff(
          submission: NewSessionSubmissionSnapshot.text(
            draft: ComposerDraft.typed(text: "Launch prompt"),
            attachments: const [],
          ),
          pluginId: "claude",
          startedAt: startedAt,
          followUpIds: const {"prm_launch"},
          acceptedFollowUps: const [],
          composer: null,
        ),
        seededComposer: null,
        launchFollowUps: launchFollowUps,
        queuedMessages: queuedMessages,
      ),
    );

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    Finder bubbleOf(String text) => find.ancestor(of: find.text(text), matching: find.byType(QueuedMessageBubble));
    final followUp = bubbleOf("Sent while creating");
    final last = bubbleOf("Sent before the load");
    final followUpRect = tester.getRect(followUp);
    final lastRect = tester.getRect(last);

    // The first load finds the harness blocked: the notice sits above the
    // owed messages, which neither move nor lose their actions.
    states.add(
      SessionDetailState.harnessUnavailable(
        session: testSession(),
        interaction: authRequired,
        launchFollowUps: launchFollowUps,
        queuedMessages: queuedMessages,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text("Sign in to Claude Code to continue."), findsOneWidget);
    expect(tester.getRect(followUp), followUpRect);
    expect(tester.getRect(last), lastRect);
    final cancels = find.widgetWithText(TextButton, "Cancel");
    expect(cancels, findsNWidgets(2));
    await tester.tap(cancels.first);
    verify(() => cubit.removeLaunchFollowUp(promptId: "prm_launch")).called(1);
    await tester.tap(cancels.last);
    verify(() => cubit.cancelQueuedMessage(promptId: "prm_early")).called(1);

    // The harness had already taken this one.
    states.add(
      SessionDetailState.harnessUnavailable(
        session: testSession(),
        interaction: authRequired,
        queuedMessages: queuedMessages,
        lockedPromptIds: const {"prm_early"},
      ),
    );
    await tester.pumpAndSettle();
    expect(last, findsOneWidget);
    expect(find.text("Cancel"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group("Check setup on an unavailable harness", () {
    const frame = Duration(milliseconds: 16);
    const gatewayHint =
        "The Anthropic-compatible gateway configured for Claude Code rejected the request. "
        "Check the gateway's credentials and configuration, then refresh setup.";
    SessionInteractionState unavailable({required String hint}) => SessionInteractionState.blocked(
      reason: SessionInteractionBlockedReason.unavailable,
      displayName: "Claude Code",
      actionHint: hint,
      refreshError: null,
    );
    SessionDetailLoaded loaded({required SessionInteractionState interaction}) => _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: [testMessageWithParts()],
    ).copyWith(interaction: interaction);
    final notice = find.byType(SessionHarnessUnavailableNotice);
    final checkSetup = find.byKey(const Key("session_harness_recheck"));
    double opacityOf({required WidgetTester tester, required Finder finder}) => tester
        .widgetList<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)))
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    testWidgets("offers Check setup beside the way to harness settings", (tester) async {
      when(() => cubit.state).thenReturn(loaded(interaction: unavailable(hint: gatewayHint)));
      var settingsOpened = 0;
      await tester.pumpWidget(_buildApp(cubit: cubit, onOpenHarnessSettings: () => settingsOpened++));
      await tester.pumpAndSettle();

      expect(find.text("Claude Code is unavailable."), findsOneWidget);
      expect(find.text(gatewayHint), findsOneWidget);
      expect(find.byType(PromptInput), findsNothing);
      expect(find.descendant(of: checkSetup, matching: find.text("Check setup")), findsOneWidget);
      await tester.tap(checkSetup);
      verify(cubit.checkHarnessSetup).called(1);
      await tester.tap(find.byKey(const Key("session_harness_settings")));
      expect(settingsOpened, 1);
    });

    testWidgets("a failed turn offers no Continue beside the notice, and one once the harness is ready", (
      tester,
    ) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      const error = MessageWithParts(
        info: Message.error(
          id: "error",
          sessionID: "session-1",
          agent: null,
          modelID: null,
          providerID: null,
          errorName: "api_error",
          errorMessage: "Not signed in.",
          time: null,
        ),
        parts: [],
      );
      final blocked = loaded(interaction: authRequired).copyWith(
        messages: [testMessageWithParts(), error],
        failedTurn: const FailedTurnView.shown(messageId: "error", continueRefusal: null),
      );
      whenListen(cubit, states.stream, initialState: blocked);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      expect(find.text("Not signed in."), findsOneWidget);
      expect(notice, findsOneWidget);
      expect(find.text("Continue"), findsNothing);

      states.add(
        blocked.copyWith(
          interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
        ),
      );
      await tester.pumpAndSettle();
      expect(notice, findsNothing);
      expect(find.text("Continue"), findsOneWidget);
    });

    testWidgets("cross-fades the notice into the composer when the check finds the harness ready", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final blocked = loaded(interaction: unavailable(hint: gatewayHint));
      whenListen(cubit, states.stream, initialState: blocked);
      final answer = Completer<void>();
      when(cubit.checkHarnessSetup).thenAnswer((_) => answer.future);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      final noticeBottom = tester.getRect(notice).bottom;

      await tester.tap(checkSetup);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey("session_harness_recheck_spinner")), findsOneWidget);

      states.add(
        blocked.copyWith(
          interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
        ),
      );
      answer.complete();
      final fades = <({double notice, double composer})>[];
      for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 320); elapsed += frame) {
        await tester.pump(frame);
        if (notice.evaluate().isEmpty) break;
        // The notice fades out where it stood, held to the bottom edge.
        expect(tester.getRect(notice).bottom, moreOrLessEquals(noticeBottom));
        fades.add((
          notice: opacityOf(tester: tester, finder: notice),
          composer: opacityOf(tester: tester, finder: find.byType(PromptInput)),
        ));
      }
      expect(notice, findsNothing);
      expect(find.byType(PromptInput), findsOneWidget);
      expect(opacityOf(tester: tester, finder: find.byType(PromptInput)), 1);
      expect(
        fades.where((fade) => fade.notice > 0 && fade.notice < 1 && fade.composer > 0 && fade.composer < 1),
        hasLength(greaterThanOrEqualTo(5)),
      );
      for (var i = 1; i < fades.length; i++) {
        expect(fades[i].notice, lessThanOrEqualTo(fades[i - 1].notice));
        expect(fades[i].composer, greaterThanOrEqualTo(fades[i - 1].composer));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets("shows the new hint in place when the check finds the harness still blocked", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final blocked = loaded(interaction: unavailable(hint: gatewayHint));
      whenListen(cubit, states.stream, initialState: blocked);
      final answer = Completer<void>();
      when(cubit.checkHarnessSetup).thenAnswer((_) => answer.future);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();

      await tester.tap(checkSetup);
      await tester.pump(const Duration(milliseconds: 400));
      const configHint = "Claude Code's settings could not be read. Fix them, then check setup again.";
      states.add(blocked.copyWith(interaction: unavailable(hint: configHint)));
      answer.complete();
      await tester.pump();

      // Still blocked: the same notice stays up, never fading, and says what
      // the check found.
      expect(find.text(gatewayHint), findsNothing);
      expect(find.text(configHint), findsOneWidget);
      expect(opacityOf(tester: tester, finder: notice), 1);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey("session_harness_recheck_spinner")), findsNothing);
      expect(find.byType(PromptInput), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets("the composer comes back after Check setup holding the send the block put back", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final ready = loaded(
        interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
      );
      whenListen(cubit, states.stream, initialState: ready);
      when(() => cubit.restoredAttachments).thenReturn(const []);
      when(cubit.acknowledgeRestoredAttachments).thenReturn(null);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      expect(find.byType(PromptInput), findsOneWidget);
      clearInteractions(cubit);

      // The block takes the composer's place as it returns the send to the
      // draft; the composer, hidden under the notice, takes it up there.
      when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: "Fix the build"));
      states.add(ready.copyWith(interaction: unavailable(hint: gatewayHint), composerRestorations: 1));
      await tester.pumpAndSettle();
      expect(notice, findsOneWidget);
      expect(find.byType(PromptInput), findsNothing);

      when(cubit.checkHarnessSetup).thenAnswer((_) async {});
      await tester.tap(checkSetup);
      states.add(ready.copyWith(composerRestorations: 1));
      await tester.pumpAndSettle();

      expect(notice, findsNothing);
      expect(find.descendant(of: find.byType(PromptInput), matching: find.text("Fix the build")), findsOneWidget);
      verify(cubit.acknowledgeRestoredAttachments).called(1);
      expect(tester.takeException(), isNull);
    });
  });

  group("Check setup from the unavailable notice", () {
    const frame = Duration(milliseconds: 16);
    final notice = find.byType(SessionHarnessUnavailableNotice);
    final transcript = find.text("Hello, world!");
    SessionDetailState shell() =>
        SessionDetailState.harnessUnavailable(session: testSession(), interaction: authRequired);
    double opacityOf({required WidgetTester tester, required Finder finder}) => tester
        .widgetList<FadeTransition>(find.ancestor(of: finder, matching: find.byType(FadeTransition)))
        .fold(1, (opacity, fade) => opacity * fade.opacity.value);

    /// Presses Check setup and holds the check open past its spinner's delay,
    /// with the notice up and unmoved throughout. Returns where it sits.
    Future<Rect> pressCheckSetup({
      required WidgetTester tester,
      required Stream<SessionDetailState> states,
      required Completer<void> answer,
    }) async {
      whenListen(cubit, states, initialState: shell());
      when(cubit.checkHarnessSetup).thenAnswer((_) => answer.future);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key("session_harness_recheck")));
      final noticeRect = tester.getRect(notice);
      await tester.tap(find.byKey(const Key("session_harness_recheck")));
      for (var elapsed = frame; elapsed <= const Duration(milliseconds: 640); elapsed += frame) {
        await tester.pump(frame);
        expect(find.byType(PregoLaunchStatus), findsNothing);
        expect(tester.getRect(notice), noticeRect);
        expect(opacityOf(tester: tester, finder: notice), 1);
      }
      return noticeRect;
    }

    /// The materialize progress of [button]'s glass, frame by frame, until it
    /// has had time to settle or has left. A [leaving] button takes no taps.
    Future<List<double>> materializing({
      required WidgetTester tester,
      required Finder button,
      required bool leaving,
    }) async {
      final progress = <double>[];
      for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 320); elapsed += frame) {
        await tester.pump(frame);
        if (button.evaluate().isEmpty) break;
        if (leaving) expect(button.hitTestable(), findsNothing);
        final transition = find.ancestor(of: button, matching: find.byType(GlassMaterializeTransition));
        progress.add(tester.widget<GlassMaterializeTransition>(transition).animation.value);
      }
      return progress;
    }

    void expectGradual({required List<double> progress, required bool arriving}) {
      expect(progress.where((value) => value > 0 && value < 1), hasLength(greaterThanOrEqualTo(10)));
      for (var i = 1; i < progress.length; i++) {
        expect(progress[i], arriving ? greaterThanOrEqualTo(progress[i - 1]) : lessThanOrEqualTo(progress[i - 1]));
      }
    }

    testWidgets("cross-fades the notice into the transcript once it loads", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final answer = Completer<void>();
      final noticeRect = await pressCheckSetup(tester: tester, states: states.stream, answer: answer);

      states.add(
        _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: [testMessageWithParts()]),
      );
      answer.complete();
      final fades = <({double notice, double transcript})>[];
      for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 320); elapsed += frame) {
        await tester.pump(frame);
        if (notice.evaluate().isEmpty) break;
        // The notice fades where it was, never moving or giving way at once,
        // and its Check setup keeps the spinner rather than turning back.
        expect(tester.getRect(notice), noticeRect);
        expect(find.byKey(const ValueKey("session_harness_recheck_spinner")), findsOneWidget);
        expect(opacityOf(tester: tester, finder: find.text("Check setup")), 0);
        fades.add((
          notice: opacityOf(tester: tester, finder: notice),
          transcript: opacityOf(tester: tester, finder: transcript),
        ));
      }
      expect(notice, findsNothing);
      expect(opacityOf(tester: tester, finder: transcript), 1);
      expect(find.byType(PromptInput), findsOneWidget);
      expect(find.byType(PregoLaunchStatus), findsNothing);
      for (var i = 1; i < fades.length; i++) {
        expect(fades[i].notice, lessThanOrEqualTo(fades[i - 1].notice));
        expect(fades[i].transcript, greaterThanOrEqualTo(fades[i - 1].transcript));
      }
      expect(
        fades.where((fade) => fade.notice > 0 && fade.notice < 1 && fade.transcript > 0 && fade.transcript < 1),
        hasLength(greaterThanOrEqualTo(10)),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets("leaves the notice where it was when the harness is still blocked", (tester) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final answer = Completer<void>();
      final noticeRect = await pressCheckSetup(tester: tester, states: states.stream, answer: answer);

      states.add(shell());
      answer.complete();
      for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 400); elapsed += frame) {
        await tester.pump(frame);
        expect(tester.getRect(notice), noticeRect);
        expect(opacityOf(tester: tester, finder: notice), 1);
        expect(find.byType(PregoLaunchStatus), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets("keeps only the cross-fade with reduced motion", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final answer = Completer<void>();
      final noticeRect = await pressCheckSetup(tester: tester, states: states.stream, answer: answer);

      states.add(
        _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: [testMessageWithParts()]),
      );
      answer.complete();
      await tester.pump();
      var together = 0;
      for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 400); elapsed += frame) {
        await tester.pump(frame);
        if (notice.evaluate().isEmpty) continue;
        expect(tester.getRect(notice), noticeRect);
        final leaving = opacityOf(tester: tester, finder: notice);
        final arriving = opacityOf(tester: tester, finder: transcript);
        if (leaving > 0 && leaving < 1 && arriving > 0 && arriving < 1) together++;
      }
      expect(together, greaterThanOrEqualTo(5));
      expect(notice, findsNothing);
      expect(opacityOf(tester: tester, finder: transcript), 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets("Prompts still materializes and leaves gradually with reduced motion", (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: shell());
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pump(const Duration(seconds: 1));
      final prompts = find.byKey(const Key("session-detail-prompts"));

      states.add(
        _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: [testMessageWithParts()]),
      );
      expectGradual(
        progress: await materializing(tester: tester, button: prompts, leaving: false),
        arriving: true,
      );

      states.add(shell());
      expectGradual(
        progress: await materializing(tester: tester, button: prompts, leaving: true),
        arriving: false,
      );
      expect(tester.takeException(), isNull);
    });

    // Enlarged text on a small screen makes both views taller than the page.
    for (final enlarged in [false, true]) {
      testWidgets("cross-fades the notice into the error view when its reload fails (enlarged text: $enlarged)", (
        tester,
      ) async {
        if (enlarged) {
          tester.view.physicalSize = const Size(320, 480);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        }
        final states = StreamController<SessionDetailState>();
        addTearDown(states.close);
        final answer = Completer<void>();
        final noticeRect = await pressCheckSetup(tester: tester, states: states.stream, answer: answer);
        final error = find.text("Retry");

        states.add(const SessionDetailState.failed(reason: RemoteFailureReason.unknown));
        answer.complete();
        final fades = <({double notice, double error})>[];
        Rect? errorRect;
        for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 320); elapsed += frame) {
          await tester.pump(frame);
          // The failed state sizes the slot from its first frame, so the error
          // view never moves, through the fade or once the notice has gone.
          errorRect ??= tester.getRect(error);
          expect(tester.getRect(error), errorRect);
          if (notice.evaluate().isEmpty) break;
          // Neither does the leaving notice.
          expect(tester.getRect(notice), noticeRect);
          expect(find.byKey(const ValueKey("session_harness_recheck_spinner")), findsOneWidget);
          fades.add((
            notice: opacityOf(tester: tester, finder: notice),
            error: opacityOf(tester: tester, finder: error),
          ));
        }
        expect(notice, findsNothing);
        expect(opacityOf(tester: tester, finder: error), 1);
        for (var i = 1; i < fades.length; i++) {
          expect(fades[i].notice, lessThanOrEqualTo(fades[i - 1].notice));
          expect(fades[i].error, greaterThanOrEqualTo(fades[i - 1].error));
        }
        expect(
          fades.where((fade) => fade.notice > 0 && fade.notice < 1 && fade.error > 0 && fade.error < 1),
          hasLength(greaterThanOrEqualTo(10)),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets("the leaving notice no longer offers its actions", (tester) async {
      // A long hint puts the notice's buttons below the error view, which then
      // covers nothing of them.
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      whenListen(
        cubit,
        states.stream,
        initialState: SessionDetailState.harnessUnavailable(
          session: testSession(),
          interaction: SessionInteractionState.blocked(
            reason: SessionInteractionBlockedReason.authenticationRequired,
            displayName: "Claude Code",
            actionHint: List.filled(8, "Sign in to Claude Code on the computer running the bridge.").join("\n"),
            refreshError: null,
          ),
        ),
      );
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      final settings = find.byKey(const Key("session_harness_settings"));
      expect(settings.hitTestable(), findsOneWidget);

      states.add(const SessionDetailState.failed(reason: RemoteFailureReason.unknown));
      var leavingFrames = 0;
      for (var elapsed = Duration.zero; elapsed <= const Duration(milliseconds: 320); elapsed += frame) {
        await tester.pump(frame);
        if (notice.evaluate().isEmpty) break;
        leavingFrames++;
        expect(settings.hitTestable(), findsNothing);
      }
      expect(leavingFrames, greaterThanOrEqualTo(10));
      expect(tester.takeException(), isNull);
    });

    for (final fromNotice in [true, false]) {
      testWidgets(
        "Prompts materializes with the transcript and leaves with it (${fromNotice ? "notice" : "loading"})",
        (
          tester,
        ) async {
          final states = StreamController<SessionDetailState>();
          addTearDown(states.close);
          whenListen(
            cubit,
            states.stream,
            initialState: fromNotice
                ? shell()
                : const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
          );
          await tester.pumpWidget(_buildApp(cubit: cubit));
          await tester.pump(const Duration(seconds: 1));
          final prompts = find.byKey(const Key("session-detail-prompts"));
          expect(prompts, findsNothing);

          states.add(
            _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: [testMessageWithParts()]),
          );
          final arriving = await materializing(tester: tester, button: prompts, leaving: false);
          expect(arriving.last, 1);
          expectGradual(progress: arriving, arriving: true);

          states.add(shell());
          final leaving = await materializing(tester: tester, button: prompts, leaving: true);
          expect(prompts, findsNothing);
          expectGradual(progress: leaving, arriving: false);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets("the menu leaves with the notice when its reload fails and returns with the transcript", (
      tester,
    ) async {
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      final answer = Completer<void>();
      await pressCheckSetup(tester: tester, states: states.stream, answer: answer);
      final menu = find.byKey(const Key("session-detail-more"));
      expect(menu, findsOneWidget);

      states.add(const SessionDetailState.failed(reason: RemoteFailureReason.unknown));
      answer.complete();
      final leaving = await materializing(tester: tester, button: menu, leaving: true);
      expect(menu, findsNothing);
      expectGradual(progress: leaving, arriving: false);

      states.add(
        _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: [testMessageWithParts()]),
      );
      final arriving = await materializing(tester: tester, button: menu, leaving: false);
      expect(arriving.last, 1);
      expectGradual(progress: arriving, arriving: true);
      expect(tester.takeException(), isNull);
    });

    testWidgets("an absent Prompts leaves the title its room", (tester) async {
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: shell());
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      final menu = find.byKey(const Key("session-detail-more"));
      final trailing = find.ancestor(
        of: menu,
        matching: find.byWidgetPredicate((widget) => widget is Row && widget.spacing == PregoSpacing.md),
      );
      expect(tester.getSize(trailing).width, tester.getSize(menu).width);
    });

    testWidgets("the error view scrolls under enlarged text instead of running past the page", (tester) async {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      whenListen(
        cubit,
        const Stream<SessionDetailState>.empty(),
        initialState: const SessionDetailState.failed(reason: RemoteFailureReason.unknown),
      );
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      final error = find.byType(SessionDetailErrorView);

      await tester.drag(error, const Offset(0, -480));
      await tester.pumpAndSettle();
      expect(tester.getRect(error).bottom, lessThanOrEqualTo(480));
      expect(tester.takeException(), isNull);
    });
  });

  for (final hasHistory in [false, true]) {
    testWidgets("blocked harness cannot enable continuation but can disable it (history: $hasHistory)", (
      tester,
    ) async {
      for (final enabled in [false, true]) {
        final session = testSession().copyWith(
          autoContinuation: SessionAutoContinuationView(
            enabled: enabled,
            availability: AutoContinuationAvailability.conditional,
            status: const SessionAutoContinuationStatus.resetKnown(resetAt: 100000, continueAt: 220000),
          ),
        );
        final state = hasHistory
            ? _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
                session: session,
                interaction: authRequired,
              )
            : SessionDetailState.harnessUnavailable(session: session, interaction: authRequired);
        whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
        when(() => cubit.setAutoContinuation(enabled: false)).thenAnswer((_) async {});
        await tester.pumpWidget(_buildApp(cubit: cubit));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key("session-auto-continuation-enable")), findsNothing);
        expect(find.textContaining("Continues at"), findsNothing);
        if (enabled) {
          await tester.tap(find.byKey(const Key("session-auto-continuation-disable")));
          verify(() => cubit.setAutoContinuation(enabled: false)).called(1);
        }
        await tester.tap(find.byKey(const Key("session-detail-more")));
        await tester.pumpAndSettle();
        final menu = tester.widget<PregoAnchorMenu>(find.byType(PregoAnchorMenu).first);
        final entry = menu.entriesBuilder().whereType<PregoMenuItem>().singleWhere(
          (item) => item.key == const Key("session-auto-continuation-toggle"),
        );
        expect(entry.isEnabled, enabled);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  }

  testWidgets("unavailable continuation controls scroll into view with enlarged text", (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final session = testSession().copyWith(
      autoContinuation: const SessionAutoContinuationView(
        enabled: true,
        availability: AutoContinuationAvailability.unavailable,
        status: SessionAutoContinuationStatus.resetKnown(resetAt: 100000, continueAt: 220000),
      ),
    );
    when(() => cubit.state).thenReturn(
      SessionDetailState.harnessUnavailable(session: session, interaction: authRequired),
    );
    when(() => cubit.setAutoContinuation(enabled: false)).thenAnswer((_) async {});
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key("session-auto-continuation-disable")));
    await tester.tap(find.byKey(const Key("session-auto-continuation-disable")));
    verify(() => cubit.setAutoContinuation(enabled: false)).called(1);
    await tester.ensureVisible(find.byKey(const Key("session_harness_recheck")));
    await tester.tap(find.byKey(const Key("session_harness_recheck")));
    verify(cubit.checkHarnessSetup).called(1);
  });

  testWidgets("unservable blocked history falls back to the full-screen notice", (tester) async {
    when(() => cubit.state).thenReturn(
      SessionDetailState.harnessUnavailable(session: testSession(), interaction: authRequired),
    );
    var settingsOpened = 0;
    await tester.pumpWidget(_buildApp(cubit: cubit, onOpenHarnessSettings: () => settingsOpened++));
    await tester.pumpAndSettle();
    expect(find.byType(PromptInput), findsNothing);
    expect(find.text("Sign in to Claude Code to continue."), findsOneWidget);
    expect(
      find.text("Chat history for this session still needs the harness. Enable it to load the transcript."),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key("session_harness_recheck")));
    verify(cubit.checkHarnessSetup).called(1);
    await tester.tap(find.byKey(const Key("session_harness_settings")));
    expect(settingsOpened, 1);
    expect(tester.takeException(), isNull);
  });

  group("under Sesori's floating tab bar", () {
    final settings = find.byKey(const Key("session_harness_settings"));
    final checkSetup = find.byKey(const Key("session_harness_recheck"));

    void usePhone({required WidgetTester tester, required Size size, required double textScale}) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    Future<void> expectActionsClearOfBar({required WidgetTester tester}) async {
      // The glass pill itself, without the margin around it.
      final barTop = tester.getRect(find.byType(SesoriTabBar)).bottom - 82;
      for (final action in [settings, checkSetup]) {
        await tester.ensureVisible(action);
        await tester.pumpAndSettle();
        expect(tester.getRect(action).bottom, lessThanOrEqualTo(barTop));
        expect(action.hitTestable(), findsOneWidget);
      }
    }

    // The smallest phone, and iOS's largest accessibility text size.
    for (final (:size, :textScale) in [
      (size: const Size(393, 852), textScale: 1.0),
      (size: const Size(320, 568), textScale: 1.0),
      (size: const Size(320, 568), textScale: 3.1),
    ]) {
      for (final hasHistory in [true, false]) {
        testWidgets("the sign-in card's buttons stay above the bar ($size, text x$textScale, history: $hasHistory)", (
          tester,
        ) async {
          usePhone(tester: tester, size: size, textScale: textScale);
          const interaction = SessionInteractionState.blocked(
            reason: SessionInteractionBlockedReason.authenticationRequired,
            displayName: "Claude Code",
            actionHint: "Log in from Sesori, or run `claude auth login` on this machine.",
            refreshError: null,
          );
          when(() => cubit.state).thenReturn(
            hasHistory
                ? _loadedState(
                    pendingQuestions: const [],
                    pendingPermissions: const [],
                    messages: [testMessageWithParts()],
                  ).copyWith(interaction: interaction)
                : SessionDetailState.harnessUnavailable(session: testSession(), interaction: interaction),
          );
          var settingsOpened = 0;
          await tester.pumpWidget(
            _buildApp(cubit: cubit, underTabBar: true, onOpenHarnessSettings: () => settingsOpened++),
          );
          await tester.pumpAndSettle();

          await expectActionsClearOfBar(tester: tester);
          await tester.tap(checkSetup);
          verify(cubit.checkHarnessSetup).called(1);
          await tester.ensureVisible(settings);
          await tester.pumpAndSettle();
          await tester.tap(settings);
          expect(settingsOpened, 1);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets("every blocked reason's card ends above the bar, with the last message above it", (tester) async {
      usePhone(tester: tester, size: const Size(320, 568), textScale: 1);
      for (final reason in SessionInteractionBlockedReason.values) {
        when(() => cubit.state).thenReturn(
          _loadedState(
            pendingQuestions: const [],
            pendingPermissions: const [],
            messages: [testMessageWithParts()],
          ).copyWith(
            interaction: SessionInteractionState.blocked(
              reason: reason,
              displayName: "Harness",
              actionHint: null,
              refreshError: null,
            ),
          ),
        );
        await tester.pumpWidget(_buildApp(cubit: cubit, underTabBar: true));
        await tester.pumpAndSettle();

        final card = tester.getRect(
          find.descendant(of: find.byType(SessionHarnessUnavailableNotice), matching: find.byType(GlassContainer)),
        );
        expect(card.bottom, lessThanOrEqualTo(568 - 82), reason: "$reason");
        expect(tester.getRect(find.text("Hello, world!")).bottom, lessThanOrEqualTo(card.top), reason: "$reason");
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets("a failed load's Retry stays above the bar at the largest text", (tester) async {
      usePhone(tester: tester, size: const Size(320, 568), textScale: 3.1);
      when(() => cubit.state).thenReturn(const SessionDetailState.failed(reason: RemoteFailureReason.unknown));
      when(cubit.reload).thenAnswer((_) async {});
      await tester.pumpWidget(_buildApp(cubit: cubit, underTabBar: true));
      await tester.pumpAndSettle();

      final retry = find.text("Retry");
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      expect(tester.getRect(retry).bottom, lessThanOrEqualTo(568 - 82));
      await tester.tap(retry);
      verify(cubit.reload).called(1);
    });
  });

  testWidgets("content restoration failure explains route recovery without actions", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      interaction: const SessionInteractionState.blocked(
        reason: SessionInteractionBlockedReason.contentLoadFailed,
        displayName: null,
        actionHint: null,
        refreshError: null,
      ),
    );
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(
      find.text(
        "The harness is available, but chat content or options could not be loaded. Reopen the chat to try again.",
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key("session_harness_settings")), findsNothing);
    expect(find.byKey(const Key("session_harness_recheck")), findsNothing);
    expect(find.byType(PromptInput), findsNothing);
  });

  for (final reason in SessionInteractionBlockedReason.values) {
    if (reason == SessionInteractionBlockedReason.authenticationRequired ||
        reason == SessionInteractionBlockedReason.unavailable ||
        reason == SessionInteractionBlockedReason.contentLoadFailed) {
      continue;
    }
    testWidgets("$reason omits Check setup", (tester) async {
      when(() => cubit.state).thenReturn(
        _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
          interaction: SessionInteractionState.blocked(
            reason: reason,
            displayName: "Harness",
            actionHint: null,
            refreshError: null,
          ),
        ),
      );
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key("session_harness_recheck")), findsNothing);
    });
  }

  testWidgets("external input remains a reviewable request after its modal is closed", (tester) async {
    final external = SesoriQuestionAsked(
      id: "external",
      sessionID: "session-1",
      displaySessionId: null,
      interactionKind: QuestionInteractionKind.externalAction,
      questions: _question.questions,
    );
    final state = _loadedState(pendingQuestions: [external], pendingPermissions: const []);
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(find.text("1 pending request"), findsOneWidget);
    expect(find.text("1 pending question"), findsNothing);
    final card = find.byType(SessionDetailNeedsYouCard);
    expect(find.descendant(of: card, matching: find.text("Review")), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text("Answer")), findsNothing);
  });

  testWidgets("a question page never opens by itself, and its card's Review opens it", (tester) async {
    const page = SesoriQuestionAsked(
      id: "sesori-page-1",
      sessionID: "session-1",
      displaySessionId: null,
      interactionKind: QuestionInteractionKind.page,
      questions: [
        QuestionInfo(
          question: "Pick a rollout plan",
          header: "Pick a rollout plan",
          options: [QuestionOption(label: "Cancel", description: "Needs an updated Sesori app")],
        ),
      ],
    );
    final questions = StreamController<SesoriQuestionAsked>.broadcast();
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(questions.close);
    addTearDown(states.close);
    final initial = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenReturn(initial);
    whenListen(cubit, states.stream, initialState: initial);
    when(() => cubit.questionStream).thenAnswer((_) => questions.stream);
    final pageCubit = _MockPendingPageCubit();
    whenListen(pageCubit, const Stream<PendingPageState>.empty(), initialState: const PageLoading());
    when(() => pageCubit.canReject).thenReturn(true);
    when(() => pageCubit.requiresAnswers).thenReturn(true);
    final opened = <(String, String)>[];

    await tester.pumpWidget(
      _buildApp(
        cubit: cubit,
        createPendingPageCubit: ({required requestId, required sessionId}) {
          opened.add((requestId, sessionId));
          return pageCubit;
        },
      ),
    );
    await tester.pumpAndSettle();
    final arrived = _loadedState(pendingQuestions: const [page], pendingPermissions: const []);
    when(() => cubit.state).thenReturn(arrived);
    states.add(arrived);
    questions.add(page);
    await tester.pumpAndSettle();

    expect(find.byType(QuestionPageScreen), findsNothing);
    expect(opened, isEmpty);
    final card = find.byType(SessionDetailNeedsYouCard);
    expect(find.descendant(of: card, matching: find.text("1 pending request")), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text("Pick a rollout plan")), findsOneWidget);

    await tester.tap(find.descendant(of: card, matching: find.text("Review")));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionPageScreen), findsOneWidget);
    expect(opened, [("sesori-page-1", "session-1")]);
  });

  for (final kind in [QuestionInteractionKind.externalAction, QuestionInteractionKind.form]) {
    testWidgets("SSE settlement opens the next question before a late $kind reply", (tester) async {
      final external = SesoriQuestionAsked(
        id: "external",
        sessionID: "session-1",
        displaySessionId: null,
        interactionKind: kind,
        questions: _question.questions,
      );
      const action = PendingExternalAction(
        id: "external",
        sessionID: "session-1",
        displaySessionId: null,
        title: "Fixture MCP",
        message: "Review the fixture request.",
        authorizationUrl: "https://fixture.example",
        purpose: ExternalActionPurpose.authorization,
        choices: [ExternalActionChoice.decline, ExternalActionChoice.cancel],
      );
      const connected = ConnectionStatus.connected(
        config: ServerConnectionConfig(relayUrl: "fixture", authToken: "fixture", bridgeId: "fixture"),
        health: HealthResponse(healthy: true, version: "1.9.2", filesystemAccessDegraded: false),
      );
      final connection = core_testing.MockConnectionService();
      final statuses = BehaviorSubject<ConnectionStatus>.seeded(connected);
      addTearDown(statuses.close);
      when(() => connection.currentStatus).thenReturn(connected);
      when(() => connection.status).thenAnswer((_) => statuses);
      final repository = MockSessionRepository();
      const form = PendingForm(
        id: "external",
        sessionID: "session-1",
        displaySessionId: null,
        title: "Fixture form",
        message: "Review the fixture request.",
        fields: [],
      );
      when(() => repository.getPendingForms(sessionId: "session-1"))
          .thenAnswer((_) async => ApiResponse.success(const PendingFormsResponse(data: [form])));
      final formReply = Completer<ApiResponse<FormReplyResult>>();
      when(() => repository.declineForm(request: any(named: "request"))).thenAnswer((_) => formReply.future);
      when(() => repository.getPendingExternalActions(sessionId: "session-1"))
          .thenAnswer((_) async => ApiResponse.success(const PendingExternalActionsResponse(data: [action])));
      final reply = Completer<ApiResponse<ExternalActionReplyResult>>();
      when(() => repository.replyToExternalAction(request: any(named: "request"))).thenAnswer((_) => reply.future);
      final questions = StreamController<SesoriQuestionAsked>.broadcast();
      final states = StreamController<SessionDetailState>.broadcast();
      addTearDown(() async {
        if (!reply.isCompleted) reply.complete(ApiResponse.success(const ExternalActionReplyAccepted()));
        if (!formReply.isCompleted) formReply.complete(ApiResponse.success(const FormReplyAccepted()));
        await questions.close();
        await states.close();
      });
      final state = _loadedState(pendingQuestions: [external, _question], pendingPermissions: const []);
      whenListen(cubit, states.stream, initialState: state);
      when(() => cubit.questionStream).thenAnswer((_) => questions.stream);
      await tester.pumpWidget(
        _buildApp(
          cubit: cubit,
          createPendingFormCubit: ({required requestId, required sessionId}) => PendingFormCubit(
            service: PendingFormService(repository: repository),
            connectionService: connection,
            requestId: requestId,
            sessionId: sessionId,
          ),
          createExternalActionCubit: ({required requestId, required sessionId}) => SessionExternalActionCubit(
            service: SessionExternalActionService(repository: repository),
            connectionService: connection,
            urlLauncher: core_testing.MockUrlLauncher(),
            requestId: requestId,
            sessionId: sessionId,
          ),
        ),
      );
      await tester.pumpAndSettle();
      questions.add(external);
      await tester.pumpAndSettle();
      expect(
        kind == QuestionInteractionKind.form ? find.byType(PendingFormModal) : find.byType(ExternalActionModal),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(PregoButtonsSolid, "Decline request"));
      await tester.pump();
      states.add(state.copyWith(pendingQuestions: const [_question]));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionModal), findsOneWidget);
      reply.complete(ApiResponse.success(const ExternalActionReplyAccepted()));
      formReply.complete(ApiResponse.success(const FormReplyAccepted()));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionModal), findsOneWidget);
    });
  }

  testWidgets("needs-you cards dock above the composer at its width and open their modals", (tester) async {
    final state = _loadedState(pendingQuestions: const [_question], pendingPermissions: const [_permission]);
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final cards = find.byType(SessionDetailNeedsYouCard);
    expect(cards, findsNWidgets(2));
    expect(find.text("1 pending question"), findsOneWidget);
    expect(find.text("Choose a release channel"), findsOneWidget);
    expect(find.text("1 pending permission request"), findsOneWidget);
    expect(find.text("Allow writing the release notes"), findsOneWidget);

    final composer = tester.getRect(find.byType(PromptInput));
    final permission = tester.getRect(cards.last);
    expect(tester.getRect(cards.first).bottom, lessThanOrEqualTo(permission.top));
    expect(permission.bottom, lessThanOrEqualTo(composer.top));
    final permissionCard = tester.getRect(
      find.descendant(of: cards.last, matching: find.byType(DecoratedBox)).first,
    );
    expect(permissionCard.left, composer.left);
    expect(permissionCard.right, composer.right);
    final amber = tester.widget<DecoratedBox>(
      find.descendant(of: cards.first, matching: find.byType(DecoratedBox)).first,
    );
    expect((amber.decoration as BoxDecoration).color, PregoDesignSystem.light.colors.bgWarningPrimary);

    await tester.tap(find.text("Answer"));
    await tester.pumpAndSettle();
    expect(_openQuestion, findsOneWidget);
  });

  testWidgets("harness block closes an open question without answering", (tester) async {
    final questions = StreamController<SesoriQuestionAsked>.broadcast();
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(questions.close);
    addTearDown(states.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => states.stream);
    when(() => cubit.questionStream).thenAnswer((_) => questions.stream);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    state = state.copyWith(pendingQuestions: const [_question]);
    questions.add(_question);
    await tester.pumpAndSettle();
    expect(_openQuestion, findsOneWidget);
    state = state.copyWith(interaction: authRequired);
    states.add(state);
    await tester.pumpAndSettle();
    expect(_openQuestion, findsNothing);
    expect(state.pendingQuestions, const [_question]);
    expect(find.byType(PromptInput), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("an archived session is read-only: no composer, no pending banners", (tester) async {
    // Archiving is permanent, so an archived session is audit-only.
    final state =
        _loadedState(
          pendingQuestions: const [_question],
          pendingPermissions: const [_permission],
        ).copyWith(
          isArchived: true,
          queuedMessages: const [
            QueuedSessionSubmission.text(
              missingAttachmentCount: 0,
              promptId: "prompt-1",
              text: "Queued before archive",
              inputMode: ComposerInputMode.typed,
              attachments: [],
              agent: "coder",
              agentModel: null,
              fastMode: false,
            ),
          ],
        );
    when(() => cubit.state).thenReturn(state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.byType(PromptInput), findsNothing);
    expect(find.text("This session is archived and read-only."), findsOneWidget);
    // Pending requests can never be answered on an archived session.
    expect(find.text("1 pending question"), findsNothing);
    expect(find.text("1 pending permission request"), findsNothing);
    expect(find.text("Queued before archive"), findsOneWidget);
    expect(find.text("Queued"), findsOneWidget);
    expect(find.widgetWithText(TextButton, "Cancel"), findsNothing);
    expect(
      tester.widget<UserMessageBubble>(find.byType(UserMessageBubble)).outlined,
      isTrue,
    );
    // Nothing names what it ran with, so no pill guesses from the composer's
    // catalog fallbacks.
    expect(find.byType(PregoPickerButton), findsNothing);
    expect(find.byType(ModelEffortChip), findsNothing);
  });

  group("read-only run details", () {
    const explore = AgentInfo(name: "explore", description: null, model: null, mode: AgentMode.subagent);
    final pills = find.byType(ReadOnlyAgentModelPills);
    Finder pill(String label) => find.descendant(of: pills, matching: find.text(label));

    testWidgets("a child session shows what it ran with in pills that open nothing", (tester) async {
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
        availableAgents: [testAgentInfo(), explore],
        promptDefaults: const SessionPromptDefaults(
          agent: "explore",
          model: AgentModel(providerID: "anthropic", modelID: "claude-3-5-sonnet", variant: "high"),
        ),
      );
      when(() => cubit.state).thenReturn(state);

      await tester.pumpWidget(_buildApp(cubit: cubit, readOnly: true));
      await tester.pumpAndSettle();

      expect(find.byType(PromptInput), findsNothing);
      expect(pill("explore"), findsOneWidget);
      // The model and its level read together, as the live composer's chip.
      expect(pill("Claude 3.5 Sonnet"), findsOneWidget);
      expect(pill(" · High"), findsOneWidget);
      // Quiet information: no caret, no press feedback, no button to announce.
      // The chip keeps its caret's room but never shows it.
      final caret = find.descendant(of: pills, matching: find.byIcon(TablerRegular.selector));
      expect(
        tester.widget<AnimatedOpacity>(find.ancestor(of: caret, matching: find.byType(AnimatedOpacity))).opacity,
        0,
      );
      expect(find.descendant(of: pills, matching: find.byType(InkWell)), findsNothing);
      expect(tester.getSemantics(pill(" · High")), isSemantics(isButton: false, hasTapAction: false));
      await tester.tap(find.ancestor(of: pill("explore"), matching: find.byType(PregoPickerButton)));
      await tester.pumpAndSettle();
      expect(find.text("Agent"), findsNothing);
    });

    testWidgets("an archived session names its latest reply's agent and model, never a variant", (tester) async {
      final state =
          _loadedState(
            pendingQuestions: const [],
            pendingPermissions: const [],
            messages: const [
              MessageWithParts(
                info: Message.assistant(
                  id: "reply",
                  sessionID: "session-1",
                  agent: "explore",
                  modelID: "claude-3-5-sonnet",
                  providerID: "anthropic",
                  time: null,
                  notice: null,
                ),
                parts: [],
              ),
            ],
          ).copyWith(
            isArchived: true,
            availableAgents: [testAgentInfo(), explore],
          );
      when(() => cubit.state).thenReturn(state);

      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();

      expect(pill("explore"), findsOneWidget);
      expect(pill("Claude 3.5 Sonnet"), findsOneWidget);
      // The composer's selection carries "xhigh"; a reply records no variant.
      expect(find.descendant(of: pills, matching: find.textContaining("·")), findsNothing);
    });

    testWidgets("a harness with one agent names none, and the harness notice stays above the pills", (tester) async {
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
        interaction: authRequired,
        promptDefaults: const SessionPromptDefaults(
          agent: "coder",
          model: AgentModel(providerID: "anthropic", modelID: "claude-3-5-sonnet", variant: null),
        ),
      );
      when(() => cubit.state).thenReturn(state);

      await tester.pumpWidget(_buildApp(cubit: cubit, readOnly: true));
      await tester.pumpAndSettle();

      expect(find.descendant(of: pills, matching: find.byType(PregoPickerButton)), findsNothing);
      expect(pill("Claude 3.5 Sonnet"), findsOneWidget);
      final notice = tester.getRect(find.text("Sign in to Claude Code to continue."));
      expect(notice.bottom, lessThanOrEqualTo(tester.getRect(pills).top));
    });

    testWidgets("only the pills below the harness notice keep clear of the device inset", (tester) async {
      tester.view.padding = FakeViewPadding(bottom: 34 * tester.view.devicePixelRatio);
      addTearDown(tester.view.reset);
      when(() => cubit.state).thenReturn(
        _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
          interaction: authRequired,
          promptDefaults: const SessionPromptDefaults(
            agent: "coder",
            model: AgentModel(providerID: "anthropic", modelID: "claude-3-5-sonnet", variant: null),
          ),
        ),
      );

      await tester.pumpWidget(_buildApp(cubit: cubit, readOnly: true));
      await tester.pumpAndSettle();

      final card = find.descendant(
        of: find.byType(SessionHarnessUnavailableNotice),
        matching: find.byType(GlassContainer),
      );
      expect(tester.getRect(pills).top - tester.getRect(card).bottom, 16);
    });
  });

  for (final (name, interaction, actionKey) in [
    // An old bridge offers its update steps in place of harness settings.
    ("legacy", const SessionInteractionState.legacyUnverified(), const Key("session_bridge_update")),
    (
      "refresh-error",
      SessionInteractionState.available(displayName: "Claude Code", refreshError: ApiError.generic()),
      const Key("session_harness_settings"),
    ),
  ]) {
    testWidgets("archiving hides the $name harness warning", (tester) async {
      final loaded = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
        interaction: interaction,
      );
      final states = StreamController<SessionDetailState>();
      addTearDown(states.close);
      whenListen(cubit, states.stream, initialState: loaded);

      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      expect(find.byKey(actionKey), findsOneWidget);
      expect(find.byType(PromptInput), findsOneWidget);

      states.add(loaded.copyWith(isArchived: true));
      await tester.pumpAndSettle();

      expect(find.byKey(actionKey), findsNothing);
      expect(find.text("This session is archived and read-only."), findsOneWidget);
      expect(find.byType(PromptInput), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets("covered current routes suppress questions, permissions and notices", (tester) async {
    final questions = StreamController<SesoriQuestionAsked>.broadcast();
    final permissions = StreamController<SesoriPermissionAsked>.broadcast();
    final notices = StreamController<SessionDetailNotice>.broadcast();
    addTearDown(questions.close);
    addTearDown(permissions.close);
    addTearDown(notices.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.questionStream).thenAnswer((_) => questions.stream);
    when(() => cubit.permissionStream).thenAnswer((_) => permissions.stream);
    when(() => cubit.noticeStream).thenAnswer((_) => notices.stream);
    when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.isRouteVisible).thenReturn(false);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final bodyContext = tester.element(find.byType(SessionDetailBody));
    expect(ModalRoute.of(bodyContext)?.isCurrent, isTrue);

    state = state.copyWith(pendingQuestions: const [_question], pendingPermissions: const [_permission]);
    questions.add(_question);
    permissions.add(_permission);
    notices.add(const SessionDetailPromptOptionsUpdated());
    await tester.pumpAndSettle();
    expect(_openQuestion, findsNothing);
    expect(find.text("write_release_notes"), findsNothing);
    expect(find.text("Prompt options changed. Updated settings and retrying your message."), findsNothing);

    when(() => cubit.isRouteVisible).thenReturn(true);
    questions.add(_question);
    await tester.pumpAndSettle();
    expect(_openQuestion, findsOneWidget);
  });

  testWidgets("shows an alert when stale prompt options are refreshed automatically", (tester) async {
    final notices = StreamController<SessionDetailNotice>.broadcast();
    addTearDown(notices.close);
    when(() => cubit.noticeStream).thenAnswer((_) => notices.stream);
    when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    notices.add(const SessionDetailPromptOptionsUpdated());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.text("Prompt options changed. Updated settings and retrying your message."),
      findsOneWidget,
    );
  });

  testWidgets("sending from history brings the chat back to its latest message", (tester) async {
    const jumpToLatest = Key("session-detail-jump-to-latest");
    final sent = StreamController<void>.broadcast();
    addTearDown(sent.close);
    when(() => cubit.promptSentStream).thenAnswer((_) => sent.stream);
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: [
        for (var index = 0; index < 40; index++)
          MessageWithParts(
            info: Message.user(
              invocation: null,
              handoff: null,
              promptId: null,
              id: "user-$index",
              sessionID: "session-1",
              agent: null,
              time: null,
            ),
            parts: [
              MessagePart.text(
                id: "user-$index-text",
                sessionID: "session-1",
                messageID: "user-$index",
                text: "Message $index",
              ),
            ],
          ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(SessionDetailMessageList), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.byKey(jumpToLatest), findsOneWidget);

    sent.add(null);
    await tester.pumpAndSettle();

    expect(find.byKey(jumpToLatest), findsNothing);
    expect(find.text("Message 39"), findsOneWidget);
  });

  testWidgets("shows privacy-safe authentication guidance from stale option recovery", (tester) async {
    final notices = StreamController<SessionDetailNotice>.broadcast();
    addTearDown(notices.close);
    when(() => cubit.noticeStream).thenAnswer((_) => notices.stream);
    when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    notices.add(const SessionDetailAuthenticationRequired(actionHint: "Authenticate locally, then retry."));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text("Provider login required"), findsOneWidget);
    expect(find.text("Authenticate locally, then retry."), findsOneWidget);
  });

  testWidgets("explains that refused cancellation was not confirmed", (tester) async {
    final notices = StreamController<SessionDetailNotice>.broadcast();
    addTearDown(notices.close);
    when(() => cubit.noticeStream).thenAnswer((_) => notices.stream);
    when(() => cubit.promptSentStream).thenAnswer((_) => const Stream.empty());
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    notices.add(const SessionDetailQueueCancellationFailed());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text("Cancellation was not confirmed. The message may already have been sent."), findsOneWidget);
  });

  testWidgets("closes an open question when it leaves pending state", (tester) async {
    final questions = StreamController<SesoriQuestionAsked>.broadcast();
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(questions.close);
    addTearDown(states.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => states.stream);
    when(() => cubit.questionStream).thenAnswer((_) => questions.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    state = state.copyWith(pendingQuestions: const [_question]);
    questions.add(_question);
    await tester.pumpAndSettle();
    expect(_openQuestion, findsOneWidget);

    state = state.copyWith(pendingQuestions: const []);
    states.add(state);
    await tester.pumpAndSettle();
    expect(_openQuestion, findsNothing);
  });

  testWidgets("does not leave a question stale when resolved during presentation", (tester) async {
    final questions = StreamController<SesoriQuestionAsked>.broadcast();
    addTearDown(questions.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.questionStream).thenAnswer((_) => questions.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    state = state.copyWith(pendingQuestions: const [_question]);
    questions.add(_question);
    await tester.idle();
    state = state.copyWith(pendingQuestions: const []);
    await tester.pumpAndSettle();

    expect(_openQuestion, findsNothing);
  });

  testWidgets("closes an open permission when it leaves pending state", (tester) async {
    final permissions = StreamController<SesoriPermissionAsked>.broadcast();
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(permissions.close);
    addTearDown(states.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => states.stream);
    when(() => cubit.permissionStream).thenAnswer((_) => permissions.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    state = state.copyWith(pendingPermissions: const [_permission]);
    permissions.add(_permission);
    await tester.pumpAndSettle();
    expect(find.text("write_release_notes"), findsOneWidget);

    state = state.copyWith(pendingPermissions: const []);
    states.add(state);
    await tester.pump();
    await tester.tap(find.text("Allow"), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text("write_release_notes"), findsNothing);
    verifyNever(
      () => cubit.replyToPermission(
        requestId: "permission-1",
        sessionId: "session-1",
        reply: PermissionReply.once,
      ),
    );
  });

  testWidgets("the permission card stays folded from one sheet to the next until a sheet is dismissed", (tester) async {
    const second = SesoriPermissionAsked(
      requestID: "permission-2",
      sessionID: "session-1",
      displaySessionId: null,
      tool: "delete_build_folder",
      description: "Allow deleting the build folder",
    );
    const third = SesoriPermissionAsked(
      requestID: "permission-3",
      sessionID: "session-1",
      displaySessionId: null,
      tool: "push_release_tag",
      description: "Allow pushing the release tag",
    );
    final permissions = StreamController<SesoriPermissionAsked>.broadcast();
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(permissions.close);
    addTearDown(states.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    void emit(List<SesoriPermissionAsked> pending) {
      state = state.copyWith(pendingPermissions: pending);
      states.add(state);
    }

    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => states.stream);
    when(() => cubit.permissionStream).thenAnswer((_) => permissions.stream);
    when(
      () => cubit.replyToPermission(requestId: "permission-1", sessionId: "session-1", reply: PermissionReply.once),
    ).thenAnswer((_) async {
      emit(const [second, third]);
      return PermissionReplyResult.settled;
    });
    final card = find.byType(SessionDetailNeedsYouCard);

    /// Pumps through to the next sheet, the card never showing on the way.
    Future<void> expectCardFoldedUntil(String tool) async {
      for (var frame = 0; frame < 40; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(card, findsNothing, reason: "frame $frame");
      }
      await tester.pumpAndSettle();
      expect(find.text(tool), findsOneWidget);
      expect(card, findsNothing);
    }

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    emit(const [_permission, second, third]);
    permissions.add(_permission);
    await tester.pumpAndSettle();
    expect(find.text("write_release_notes"), findsOneWidget);
    expect(card, findsNothing);

    // Answered: the next request's sheet opens over a still card row.
    await tester.tap(find.text("Allow"));
    await expectCardFoldedUntil("delete_build_folder");

    // Withdrawn, as by another device: the same.
    emit(const [third]);
    await expectCardFoldedUntil("push_release_tag");

    // Dismissed unanswered: the card comes back.
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text("push_release_tag"), findsNothing);
    expect(card, findsOneWidget);
  });

  testWidgets("presents a queued permission after answering an active question", (tester) async {
    final questionController = StreamController<SesoriQuestionAsked>.broadcast();
    final permissionController = StreamController<SesoriPermissionAsked>.broadcast();
    addTearDown(questionController.close);
    addTearDown(permissionController.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.questionStream).thenAnswer((_) => questionController.stream);
    when(() => cubit.permissionStream).thenAnswer((_) => permissionController.stream);
    when(
      () => cubit.replyToQuestion(
        requestId: "question-1",
        sessionId: "session-1",
        answers: any(named: "answers"),
      ),
    ).thenAnswer((_) async {
      state = state.copyWith(pendingQuestions: const []);
      return true;
    });

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    state = state.copyWith(pendingQuestions: const [_question]);
    questionController.add(_question);
    await tester.pumpAndSettle();
    expect(_openQuestion, findsOneWidget);

    state = state.copyWith(pendingPermissions: const [_permission]);
    permissionController.add(_permission);
    await tester.pumpAndSettle();
    expect(find.text("write_release_notes"), findsNothing);

    await tester.tap(find.text("Stable"));
    await tester.pump();
    await tester.tap(find.text("Submit answers"));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text("write_release_notes"), findsOneWidget);
  });

  testWidgets("says when an answer to a permission came too late", (tester) async {
    for (final (result, text) in [
      (PermissionReplyResult.unanswered, "Too late: nobody answered in time, so this step wasn't run"),
      (
        PermissionReplyResult.refusedOrUnanswered,
        "Too late: refused or not answered in time, so this step wasn't run",
      ),
      (PermissionReplyResult.alreadyAnswered, "This approval is already answered."),
    ]) {
      final permissions = StreamController<SesoriPermissionAsked>.broadcast();
      addTearDown(permissions.close);
      var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
      when(() => cubit.state).thenAnswer((_) => state);
      when(() => cubit.permissionStream).thenAnswer((_) => permissions.stream);
      when(
        () => cubit.replyToPermission(requestId: "permission-1", sessionId: "session-1", reply: PermissionReply.once),
      ).thenAnswer((_) async {
        state = state.copyWith(pendingPermissions: const []);
        return result;
      });
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();
      state = state.copyWith(pendingPermissions: const [_permission]);
      permissions.add(_permission);
      await tester.pumpAndSettle();

      await tester.tap(find.text("Allow"));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(text), findsOneWidget);
      expect(find.text("write_release_notes"), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    }
  });

  testWidgets("presents a queued question after answering an active permission", (tester) async {
    final questionController = StreamController<SesoriQuestionAsked>.broadcast();
    final permissionController = StreamController<SesoriPermissionAsked>.broadcast();
    addTearDown(questionController.close);
    addTearDown(permissionController.close);
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.questionStream).thenAnswer((_) => questionController.stream);
    when(() => cubit.permissionStream).thenAnswer((_) => permissionController.stream);
    when(
      () => cubit.replyToPermission(
        requestId: "permission-1",
        sessionId: "session-1",
        reply: PermissionReply.once,
      ),
    ).thenAnswer((_) async {
      state = state.copyWith(pendingPermissions: const []);
      return PermissionReplyResult.settled;
    });

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    state = state.copyWith(pendingPermissions: const [_permission]);
    permissionController.add(_permission);
    await tester.pumpAndSettle();
    expect(find.text("write_release_notes"), findsOneWidget);

    state = state.copyWith(pendingQuestions: const [_question]);
    questionController.add(_question);
    await tester.pumpAndSettle();
    expect(_openQuestion, findsNothing);

    await tester.tap(find.text("Allow"));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(_openQuestion, findsOneWidget);
  });

  // Only the input container is grouped with the text field via a
  // TextFieldTapRegion, so tapping the send button does not fire the field's
  // default `onTapOutside` (which unfocuses and dismisses the keyboard) —
  // without the region, send flickered the keyboard (hide then re-show). The
  // agent/model/variant pills live in the composer header, outside the region,
  // so tapping them is a tap "outside" the field and dismisses the keyboard by
  // design.
  FocusNode composerFocus(WidgetTester tester) => tester.widget<EditableText>(find.byType(EditableText)).focusNode;

  Color composerSurfaceBorderColor({required WidgetTester tester, required Finder surface}) {
    expect(surface, findsOneWidget);
    final decoratedBox = find.descendant(of: surface, matching: find.byType(DecoratedBox)).first;
    final decoration = tester.widget<DecoratedBox>(decoratedBox).decoration as BoxDecoration;
    final border = decoration.border;
    if (border is! Border) throw TestFailure("Expected a solid composer surface border");
    return border.top.color;
  }

  // A fresh session rests in the hold-to-talk pill, which hosts no text field;
  // the keyboard button switches the composer to its typing layout and focuses
  // the field (focus lands post-frame).
  Future<void> enterTypingMode(WidgetTester tester) async {
    await tester.tap(find.byIcon(TablerRegular.keyboard));
    await tester.pumpAndSettle();
  }

  // Sliding the hold onto the pencil makes the release put the words in the box.
  Future<void> slideOntoPencil({required WidgetTester tester, required TestGesture gesture}) async {
    await gesture.moveTo(tester.getCenter(find.byType(PregoVoiceTarget)));
    await tester.pump();
  }

  // Sliding the hold well above the pill arms the cancel.
  Future<void> slideOutOfPill({required WidgetTester tester, required TestGesture gesture}) async {
    await gesture.moveTo(tester.getCenter(find.byType(PregoVoiceTarget)) - const Offset(0, 120));
    await tester.pump();
  }

  testWidgets("a question sheet closed by a notification keeps its picks for the next time", (tester) async {
    final questions = StreamController<SesoriQuestionAsked>.broadcast();
    addTearDown(questions.close);
    final state = _loadedState(pendingQuestions: const [_question], pendingPermissions: const []);
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    when(() => cubit.questionStream).thenAnswer((_) => questions.stream);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    questions.add(_question);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(QuestionModal), matching: find.text("Stable")));
    await tester.pumpAndSettle();

    Navigator.of(tester.element(find.byType(QuestionModal)), rootNavigator: true).popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(find.byType(QuestionModal), findsNothing);

    final kept = verify(
      () => cubit.keepQuestionDrafts(
        key: (accountId: null, bridgeId: null, question: _question),
        drafts: captureAny(named: "drafts"),
      ),
    ).captured.single;
    expect(kept, [
      isA<QuestionDraft>().having((draft) => draft.selectedLabels, "picked", {"Stable"}),
    ]);
  });

  testWidgets("reconnect management refresh preserves composer focus and typing", (tester) async {
    var loaded = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    final states = StreamController<SessionDetailState>();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: loaded);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "before reconnect");
    final composer = tester.state(find.byType(PromptInput));

    const config = ServerConnectionConfig(relayUrl: "relay.example", authToken: null, bridgeId: null);
    for (final status in [
      const ConnectionStatus.connectionLost(config: config),
      const ConnectionStatus.reconnecting(config: config),
      ConnectionStatus.connected(config: config, health: testHealthResponse()),
    ]) {
      loaded = loaded.copyWith(
        interaction: const SessionInteractionCalculator().calculate(
          pluginId: "opencode",
          managementResult: const PluginManagementLoadResult.loading(),
          connectionStatus: status,
          previous: loaded.interaction,
        ),
      );
      states.add(loaded);
      await tester.pumpAndSettle();
      expect(find.byType(PromptInput), findsOneWidget);
      expect(tester.state(find.byType(PromptInput)), same(composer));
      expect(composerFocus(tester).hasFocus, isTrue);
      expect(find.text("before reconnect"), findsOneWidget);
      expect(find.byKey(const Key("session_harness_settings")), findsNothing);
    }

    await tester.enterText(find.byType(EditableText), "continue while management loads");
    expect(find.text("continue while management loads"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("pressing send keeps the composer field focused", (tester) async {
    when(
      () => cubit.sendMessage(
        text: "ship it",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // Focus the field — the keyboard would rise.
    await enterTypingMode(tester);
    expect(composerFocus(tester).hasFocus, isTrue);

    await tester.enterText(find.byType(EditableText), "ship it");
    await tester.pump();

    // Focus retention here proves the tap itself didn't unfocus the field
    // (which is what produced the hide/re-show flicker).
    await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
    await tester.pump();
    expect(composerFocus(tester).hasFocus, isTrue, reason: "send must not dismiss the keyboard");
  });

  testWidgets("send stays disabled until the composer holds text", (tester) async {
    VoidCallback? sendAction() =>
        tester.widget<PregoButtonsSolid>(find.widgetWithIcon(PregoButtonsSolid, TablerRegular.arrow_up).last).onPressed;

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await enterTypingMode(tester);
    expect(sendAction(), isNull, reason: "an empty composer has nothing to send");

    await tester.enterText(find.byType(EditableText), "ship it");
    await tester.pump();
    expect(sendAction(), isNotNull);

    // Whitespace alone is not sendable content either.
    await tester.enterText(find.byType(EditableText), "   ");
    await tester.pump();
    expect(sendAction(), isNull);
  });

  testWidgets("system back dismisses the composer keyboard before popping the route", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit, startAtPreviousScreen: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Open session"));
    await tester.pumpAndSettle();

    await enterTypingMode(tester);
    final focusNode = composerFocus(tester);
    expect(focusNode.hasFocus, isTrue);
    final fieldContext = tester.element(find.byType(EditableText));
    expect(Theme.of(fieldContext).platform, TargetPlatform.android);

    // Focus changes before the platform reports the raised IME. The composer
    // must subscribe to this later visibility update so its PopScope activates.
    KeyboardVisibilityTesting.setVisibilityForTesting(true);
    await tester.pumpAndSettle();
    expect(focusNode.hasFocus, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(focusNode.hasFocus, isFalse);
    expect(find.byType(SessionDetailBody), findsOneWidget);
    expect(find.text("Open session"), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(SessionDetailBody), findsNothing);
    expect(find.text("Open session"), findsOneWidget);
  });

  testWidgets("toolbar back pops the route while the Android keyboard is visible", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit, startAtPreviousScreen: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Open session"));
    await tester.pumpAndSettle();

    await enterTypingMode(tester);
    expect(composerFocus(tester).hasFocus, isTrue);
    KeyboardVisibilityTesting.setVisibilityForTesting(true);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.chevron_left));
    await tester.pumpAndSettle();

    expect(find.byType(SessionDetailBody), findsNothing);
    expect(find.text("Open session"), findsOneWidget);
  });

  testWidgets("iOS back navigation stays available while the composer is focused", (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(_buildApp(cubit: cubit, startAtPreviousScreen: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Open session"));
      await tester.pumpAndSettle();
      await enterTypingMode(tester);
      expect(composerFocus(tester).hasFocus, isTrue);
      KeyboardVisibilityTesting.setVisibilityForTesting(true);
      await tester.pumpAndSettle();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(SessionDetailBody), findsNothing);
      expect(find.text("Open session"), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets("opening the shared flat composer menu dismisses the keyboard on iOS", (tester) async {
    // Force iOS to guard that the composer still uses the Android flat menu path
    // there, and that opening its modal route dismisses the field as expected.
    // Reset in a finally so a failed expect can't leak the override into later
    // tests (the binding asserts foundation debug vars are clear before
    // tearDowns run).
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pumpAndSettle();

      await enterTypingMode(tester);
      expect(composerFocus(tester).hasFocus, isTrue);

      // The unfocused, empty composer collapses back to its resting pill,
      // unmounting the field, while the Android-style menu remains open.
      await tester.tap(find.byIcon(TablerRegular.adjustments_horizontal));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(AgentModelButtons.modelRowKey));
      await tester.pumpAndSettle();
      expect(find.byType(ModelPicker), findsOneWidget);
      // The list's own search field waits for a tap; the composer's is gone.
      expect(
        find.descendant(of: find.byType(SessionDetailBody), matching: find.byType(EditableText)),
        findsNothing,
        reason: "opening a composer menu must dismiss the keyboard and collapse the composer",
      );
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets("fresh session rests in hold-to-talk and the keyboard button enters typing", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // Hold-to-talk pill: no text field, no mic/send circles — the pill itself
    // records and the keyboard button switches to typing.
    expect(find.byType(EditableText), findsNothing);
    expect(find.text("Hold to talk"), findsOneWidget);
    expect(find.byIcon(TablerRegular.arrow_up), findsNothing);

    await enterTypingMode(tester);

    expect(find.byType(EditableText), findsOneWidget);
    expect(composerFocus(tester).hasFocus, isTrue);
    expect(find.byIcon(TablerRegular.arrow_up), findsOneWidget);
    // Voice-first typing nests a hold-to-talk pill along the bottom instead
    // of the text-first mic button.
    expect(find.byIcon(TablerRegular.microphone), findsNothing);
    expect(find.text("Hold to talk"), findsOneWidget);
  });

  testWidgets("the tune control and the sub-agents pill follow the composer surface style", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      children: [testSession(id: "child-1", title: "Child task", parentID: "session-1")],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final picker = find.ancestor(of: find.byIcon(TablerRegular.adjustments_horizontal), matching: find.byType(Tooltip));
    final taskCard = find.byType(BackgroundTasksBar);
    expect(
      composerSurfaceBorderColor(tester: tester, surface: picker),
      PregoColorsLight.borderSecondary,
    );
    expect(
      composerSurfaceBorderColor(tester: tester, surface: taskCard),
      PregoColorsLight.borderSecondary,
    );

    await tester.tap(find.byIcon(TablerRegular.keyboard));
    await tester.pump();

    // Adjacent surfaces switch in the same frame as the composer rather than
    // briefly retaining the previous outline treatment.
    expect(
      composerSurfaceBorderColor(tester: tester, surface: picker),
      PregoColorsLight.borderPrimary,
    );
    expect(
      composerSurfaceBorderColor(tester: tester, surface: taskCard),
      PregoColorsLight.borderPrimary,
    );

    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), "draft");
    composerFocus(tester).unfocus();
    await tester.pumpAndSettle();

    expect(
      composerSurfaceBorderColor(tester: tester, surface: picker),
      PregoColorsLight.borderPrimary,
    );
    expect(
      composerSurfaceBorderColor(tester: tester, surface: taskCard),
      PregoColorsLight.borderPrimary,
    );

    await tester.tap(find.text("draft"));
    await tester.enterText(find.byType(EditableText), "");
    composerFocus(tester).unfocus();
    await tester.pumpAndSettle();

    expect(
      composerSurfaceBorderColor(tester: tester, surface: picker),
      PregoColorsLight.borderSecondary,
    );
    expect(
      composerSurfaceBorderColor(tester: tester, surface: taskCard),
      PregoColorsLight.borderSecondary,
    );
  });

  testWidgets("parent-driven staged command changes update adjacent surface styles", (tester) async {
    var state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      children: [testSession(id: "child-1", title: "Child task", parentID: "session-1")],
    );
    final stateController = StreamController<SessionDetailState>.broadcast();
    addTearDown(stateController.close);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => stateController.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final picker = find.ancestor(of: find.byIcon(TablerRegular.adjustments_horizontal), matching: find.byType(Tooltip));
    final taskCard = find.byType(BackgroundTasksBar);
    expect(
      composerSurfaceBorderColor(tester: tester, surface: picker),
      PregoColorsLight.borderSecondary,
    );
    expect(
      composerSurfaceBorderColor(tester: tester, surface: taskCard),
      PregoColorsLight.borderSecondary,
    );

    state = state.copyWith(stagedCommand: testCommandInfo());
    stateController.add(state);
    await tester.pumpAndSettle();

    expect(find.byType(EditableText), findsOneWidget);
    // The staged-command chip takes the selectors' place, not the pill's.
    expect(
      composerSurfaceBorderColor(tester: tester, surface: taskCard),
      PregoColorsLight.borderPrimary,
    );

    composerFocus(tester).unfocus();
    await tester.pumpAndSettle();

    state = state.copyWith(stagedCommand: null);
    stateController.add(state);
    await tester.pumpAndSettle();

    expect(find.byType(EditableText), findsNothing);
    expect(
      composerSurfaceBorderColor(tester: tester, surface: picker),
      PregoColorsLight.borderSecondary,
    );
    expect(
      composerSurfaceBorderColor(tester: tester, surface: taskCard),
      PregoColorsLight.borderSecondary,
    );
  });

  testWidgets("voice-first session with messages still rests in hold-to-talk", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: [testMessageWithParts()],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.text("Hold to talk"), findsOneWidget);
    expect(find.text("Follow up..."), findsNothing);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets("a chat only the assistant wrote in keeps the first-prompt hint until the user writes", (tester) async {
    final opening = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: [testMessageWithParts()],
    );
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(states.close);
    whenListen(cubit, states.stream, initialState: opening);

    await tester.pumpWidget(_buildApp(cubit: cubit, chatInputMode: ChatInputMode.textFirst));
    await tester.pumpAndSettle();

    expect(find.text("Ask anything..."), findsOneWidget);
    expect(find.text("Follow up..."), findsNothing);

    states.add(
      opening.copyWith(
        messages: [...opening.messages, _userWords],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("Follow up..."), findsOneWidget);
    expect(find.text("Ask anything..."), findsNothing);
  });

  testWidgets("text-first session with messages rests as a follow-up field that expands on tap", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: [_userWords],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit, chatInputMode: ChatInputMode.textFirst));
    await tester.pumpAndSettle();

    expect(find.text("Hold to talk"), findsNothing);
    expect(find.text("Follow up..."), findsOneWidget);

    await tester.tap(find.text("Follow up..."));
    await tester.pumpAndSettle();

    expect(find.byType(EditableText), findsOneWidget);
    expect(composerFocus(tester).hasFocus, isTrue);
  });

  testWidgets("text-first fresh session rests as a tap-to-type field with the mic alongside", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit, chatInputMode: ChatInputMode.textFirst));
    expect(
      composerSurfaceBorderColor(
        tester: tester,
        surface: find.ancestor(of: find.byIcon(TablerRegular.adjustments_horizontal), matching: find.byType(Tooltip)),
      ),
      PregoColorsLight.borderPrimary,
    );
    await tester.pumpAndSettle();

    expect(find.text("Hold to talk"), findsNothing);
    expect(find.byIcon(TablerRegular.microphone), findsOneWidget);
    expect(find.text("Ask anything..."), findsOneWidget);

    await tester.tap(find.text("Ask anything..."));
    await tester.pumpAndSettle();

    expect(find.byType(EditableText), findsOneWidget);
    expect(composerFocus(tester).hasFocus, isTrue);
  });

  testWidgets("busy composer shows stop instead of send and forwards abort", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: [testMessageWithParts()],
      sessionStatus: const SessionStatus.busy(since: null),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    when(() => cubit.abort(subAgents: any(named: "subAgents")))
        .thenAnswer((_) async => const SessionAbortOutcome.aborted());

    await tester.pumpWidget(_buildApp(cubit: cubit));
    // Bounded pumps throughout: the busy status keeps an activity indicator
    // animating in the message area, so pumpAndSettle would never settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Nothing to send yet, so the dark action button is the stop control —
    // reachable next to the keyboard button even in the resting voice pill.
    expect(find.byIcon(TablerRegular.arrow_up), findsNothing);
    await tester.tap(find.byIcon(TablerSolid.player_stop));
    verify(() => cubit.abort(subAgents: SessionAbortSubAgentPolicy.confirm)).called(1);

    // Typed text flips the same button back to send: sending queues while the
    // agent works, so it must stay reachable.
    await tester.tap(find.byIcon(TablerRegular.keyboard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byType(EditableText), "follow-up");
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(TablerRegular.arrow_up), findsOneWidget);
    expect(find.byIcon(TablerSolid.player_stop), findsNothing);
  });

  testWidgets("prewarms the voice recorder when the composer mounts", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    verify(() => voiceTranscriptionService.prewarm(session: voiceSession)).called(1);
  });

  testWidgets("voice hold acknowledges touch-down and stays silent for an empty transcript", (tester) async {
    final feedback = _captureHapticFeedback(throwsPlatformException: false);
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: ""));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    expect(feedback, ["HapticFeedbackType.lightImpact"]);

    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(feedback, ["HapticFeedbackType.lightImpact"]);
  });

  testWidgets("a successful transcript gives feedback when its text is inserted", (tester) async {
    final feedback = _captureHapticFeedback(throwsPlatformException: false);
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    expect(feedback, ["HapticFeedbackType.lightImpact"]);

    await tester.pump(const Duration(milliseconds: 250));
    await slideOntoPencil(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pump();
    expect(feedback, ["HapticFeedbackType.lightImpact", "HapticFeedbackType.selectionClick"]);

    stopCompleter.complete("dictated words");
    await tester.pump();

    expect(find.text("dictated words"), findsOneWidget);
    expect(feedback, [
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.lightImpact",
    ]);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(feedback, [
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.heavyImpact",
    ]);
  });

  testWidgets("retryable failure keeps persistent Retry and Discard until eventual success", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.networkError(innerError: null),
    );
    when(() => voiceTranscriptionService.retry(session: voiceSession)).thenAnswer((_) async => "retried words");

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text("Recording saved"), findsOneWidget);
    expect(find.byKey(const Key("voice_saved_retry")), findsOneWidget);
    expect(find.byKey(const Key("voice_saved_discard")), findsOneWidget);
    verifyNever(
      () => cubit.reportVoiceTranscriptionCompleted(
        finish: any(named: "finish"),
        mode: any(named: "mode"),
      ),
    );

    await tester.tap(find.byKey(const Key("voice_saved_retry")));
    await tester.pumpAndSettle();

    expect(find.text("retried words"), findsOneWidget);
    expect(find.text("Recording saved"), findsNothing);
    verify(() => voiceTranscriptionService.retry(session: voiceSession)).called(1);
    verify(
      () => cubit.reportVoiceTranscriptionCompleted(
        finish: AnalyticsVoiceFinish.edited,
        mode: AnalyticsVoiceMode.afterRecording,
      ),
    ).called(1);
  });

  testWidgets("sending other content serializes discard before submission", (tester) async {
    final discardCompleter = Completer<void>();
    final calls = <String>[];
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.networkError(innerError: null),
    );
    when(() => voiceTranscriptionService.discard(session: voiceSession)).thenAnswer((_) {
      calls.add("discard");
      return discardCompleter.future;
    });
    when(
      () => cubit.sendMessage(
        text: "send instead",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      ),
    ).thenAnswer((_) async => calls.add("send"));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text("Recording saved"), findsOneWidget);

    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "send instead");
    await tester.pump();
    await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
    await tester.pump();
    expect(calls, ["discard"]);

    await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
    await tester.pump();
    expect(calls, ["discard"], reason: "a second send must not bypass the in-flight discard");

    discardCompleter.complete();
    await tester.pumpAndSettle();
    expect(calls, ["discard", "send"]);
    verify(
      () => cubit.sendMessage(
        text: "send instead",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      ),
    ).called(1);
    expect(find.text("Recording saved"), findsNothing);
    expect(find.byKey(const Key("voice_saved_retry")), findsNothing);
  });

  testWidgets("sending other content cancels and discards an active retry", (tester) async {
    final retryCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.networkError(innerError: null),
    );
    when(() => voiceTranscriptionService.retry(session: voiceSession)).thenAnswer((_) => retryCompleter.future);
    when(
      () => cubit.sendMessage(
        text: "replace retry",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();

    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "replace retry");
    await tester.tap(find.byKey(const Key("voice_saved_retry")));
    await tester.pump();
    await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
    await tester.pumpAndSettle();

    verifyInOrder([
      () => voiceTranscriptionService.cancel(session: voiceSession),
      () => voiceTranscriptionService.discard(session: voiceSession),
      () => cubit.sendMessage(
        text: "replace retry",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      ),
    ]);
    expect(find.text("Recording saved"), findsNothing);
    retryCompleter.completeError(VoiceTranscriptionError.cancelled());
    await tester.pump();
    expect(find.text("replace retry"), findsNothing);
  });

  testWidgets("cancelling a manual retry restores persistent saved-recording actions", (tester) async {
    final retryCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.networkError(innerError: null),
    );
    when(() => voiceTranscriptionService.retry(session: voiceSession)).thenAnswer((_) => retryCompleter.future);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("voice_saved_retry")));
    await tester.pump();
    expect(
      find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == "Cancel transcription"),
      findsOneWidget,
    );
    await tester.tap(find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == "Cancel transcription"));
    await tester.pumpAndSettle();

    expect(find.text("Recording saved"), findsOneWidget);
    expect(find.byKey(const Key("voice_saved_retry")), findsOneWidget);
    retryCompleter.completeError(VoiceTranscriptionError.cancelled());
    await tester.pump();
    expect(find.text("Recording saved"), findsOneWidget);
  });

  testWidgets("Discard removes the persistent saved-recording actions", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.retryableServerError(statusCode: 503, innerError: null),
    );

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text("Recording saved"), findsOneWidget);

    await tester.tap(find.byKey(const Key("voice_saved_discard")));
    await tester.pumpAndSettle();

    expect(find.text("Recording saved"), findsNothing);
    verify(() => voiceTranscriptionService.discard(session: voiceSession)).called(1);
    verifyNever(() => voiceTranscriptionService.retry(session: voiceSession));
  });

  testWidgets("terminal transcription failure never offers saved-recording Retry", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.serverError(statusCode: 400, innerError: null),
    );

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pump();

    expect(find.text("Transcription failed. Record again or type instead."), findsOneWidget);
    expect(find.byKey(const Key("voice_saved_retry")), findsNothing);
    expect(find.byKey(const Key("voice_saved_discard")), findsNothing);
  });

  testWidgets("missing saved recording clears Retry and explains the terminal outcome", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.networkError(innerError: null),
    );
    when(() => voiceTranscriptionService.retry(session: voiceSession)).thenThrow(
      VoiceTranscriptionError.missingRecording(),
    );

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await gesture.up();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key("voice_saved_retry")));
    await tester.pumpAndSettle();

    expect(
      find.text("The saved recording is no longer available. Record again or type instead."),
      findsOneWidget,
    );
    expect(find.byKey(const Key("voice_saved_retry")), findsNothing);
  });

  testWidgets("crossing into and out of the slide-up cancel gives one tick at each boundary", (tester) async {
    final feedback = _captureHapticFeedback(throwsPlatformException: false);
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: ""));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final holdCenter = tester.getCenter(find.text("Hold to talk"));
    final gesture = await tester.startGesture(holdCenter);
    expect(feedback, ["HapticFeedbackType.lightImpact"]);
    await tester.pump(const Duration(milliseconds: 250));

    // The pencil sits 6 px below the pill's top edge; the cancel arms 64 px above it.
    final armedPosition = tester.getTopLeft(find.byType(PregoVoiceTarget)) - const Offset(0, 6 + 64);
    await gesture.moveTo(Offset(holdCenter.dx, armedPosition.dy));
    expect(feedback, ["HapticFeedbackType.lightImpact", "HapticFeedbackType.selectionClick"]);

    // A small retreat remains armed so finger tremor cannot chatter across the
    // cancel boundary.
    await gesture.moveTo(Offset(holdCenter.dx, armedPosition.dy + 10));
    await tester.pump();
    expect(find.text("Release to cancel"), findsOneWidget);
    expect(feedback, ["HapticFeedbackType.lightImpact", "HapticFeedbackType.selectionClick"]);

    await gesture.moveTo(holdCenter);
    expect(feedback, [
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.selectionClick",
    ]);

    await gesture.up();
    await tester.pumpAndSettle();
    verify(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).called(1);
    expect(feedback, [
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.selectionClick",
    ]);
  });

  testWidgets("haptic platform failures do not interrupt voice recording", (tester) async {
    _captureHapticFeedback(throwsPlatformException: true);
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: "dictated words"));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    await slideOntoPencil(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    verify(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).called(1);
    expect(find.text("dictated words"), findsOneWidget);
  });

  testWidgets("transcription cancel after a recovered drag gives a fresh dismiss tick", (tester) async {
    final feedback = _captureHapticFeedback(throwsPlatformException: false);
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final holdCenter = tester.getCenter(find.text("Hold to talk"));
    final gesture = await tester.startGesture(holdCenter);
    await tester.pump(const Duration(milliseconds: 250));
    await slideOutOfPill(tester: tester, gesture: gesture);
    await gesture.moveTo(holdCenter);
    await gesture.up();
    await tester.pump();

    await tester.tap(find.byWidgetPredicate((widget) => widget is Tooltip && widget.message == "Cancel transcription"));
    await tester.pump();

    // The default Android button emits its normal tap pulse before the voice
    // interaction emits a fresh dismiss tick.
    expect(feedback, [
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
    ]);

    stopCompleter.complete("stale words");
    await tester.pump();
    expect(find.textContaining("stale words"), findsNothing);
    expect(feedback, [
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.selectionClick",
      "HapticFeedbackType.lightImpact",
      "HapticFeedbackType.selectionClick",
    ]);
  });

  testWidgets("a very short tap starts recording immediately but never transcribes", (tester) async {
    final feedback = _captureHapticFeedback(throwsPlatformException: false);
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    verify(() => voiceTranscriptionService.start(session: voiceSession)).called(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    verify(() => voiceTranscriptionService.cancel(session: voiceSession)).called(1);
    verifyNever(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession));
    expect(feedback, ["HapticFeedbackType.lightImpact"]);
  });

  testWidgets("a secondary pointer button does not start recording", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.text("Hold to talk")),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryButton,
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    verifyNever(() => voiceTranscriptionService.start(session: voiceSession));
    verifyNever(() => voiceTranscriptionService.cancel(session: voiceSession));
    verifyNever(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession));
  });

  testWidgets("the recording morph starts while the recorder is still starting", (tester) async {
    final startCompleter = Completer<void>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) => startCompleter.future);
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump();

    expect(find.byType(PregoVoiceTarget), findsOneWidget);
    expect(find.byType(PregoVoiceWaveform), findsOneWidget);
    expect(find.text("Release to send · slide up to cancel"), findsOneWidget);
    expect(
      find.ancestor(of: find.byIcon(TablerRegular.keyboard), matching: find.byType(Tooltip)).first.hitTestable(),
      findsNothing,
    );

    final recordingSwitcher = tester.widget<AnimatedSwitcher>(
      find.byWidgetPredicate(
        (widget) => widget is AnimatedSwitcher && widget.child?.key == const ValueKey("edit-target"),
      ),
    );
    expect(recordingSwitcher.duration, const Duration(milliseconds: 220));

    await tester.pump(const Duration(milliseconds: 110));
    final recordingFades = tester.widgetList<FadeTransition>(
      find.ancestor(of: find.byType(PregoVoiceTarget), matching: find.byType(FadeTransition)),
    );
    expect(
      recordingFades.any((transition) => transition.opacity.value > 0 && transition.opacity.value < 1),
      isTrue,
    );

    await tester.tap(find.byType(PregoVoiceTarget));
    await tester.pump();
    verifyNever(() => voiceTranscriptionService.cancel(session: voiceSession));

    startCompleter.complete();
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();
    verify(() => voiceTranscriptionService.cancel(session: voiceSession)).called(1);
    verifyNever(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession));
  });

  testWidgets("a short one-word recording still transcribes", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: "yes"));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await slideOntoPencil(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pumpAndSettle();

    verify(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).called(1);
    verifyNever(() => voiceTranscriptionService.cancel(session: voiceSession));
    expect(find.text("yes"), findsOneWidget);
  });

  testWidgets("the recording limit stops and transcribes the active hold", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: "limit words"));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 250));
    maxDurationReached.add(null);
    await tester.pump();
    await tester.pumpAndSettle();

    verify(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).called(1);
    expect(find.text("Recording limit reached (15 minutes)"), findsOneWidget);
    expect(find.text("limit words"), findsOneWidget);

    await gesture.up();
  });

  testWidgets("release during recorder startup discards the incomplete recording", (tester) async {
    final startCompleter = Completer<void>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) => startCompleter.future);
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // Recording is requested on touch-down, then the finger lifts before the
    // recorder finishes starting up.
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    verify(() => voiceTranscriptionService.start(session: voiceSession)).called(1);
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pump();
    verifyNever(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession));

    // The recorder finishes starting after the finger already lifted, so the
    // incomplete local recording is discarded instead of uploaded.
    startCompleter.complete();
    await tester.pump();
    await tester.pumpAndSettle();
    verify(() => voiceTranscriptionService.cancel(session: voiceSession)).called(1);
    verifyNever(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession));
  });

  testWidgets("restored mixed draft keeps voice-assisted input mode when sent", (tester) async {
    when(() => cubit.composerDraft).thenReturn(
      ComposerDraft(
        text: "typed transcript",
        voiceSpans: [VoiceOriginSpan(start: 6, end: 16)],
      ),
    );
    when(
      () => cubit.sendMessage(
        attachments: const [],
        text: "typed transcript",
        command: null,
        inputMode: ComposerInputMode.voiceAssisted,
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(find.text("typed transcript"), findsOneWidget);

    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();

    verify(
      () => cubit.sendMessage(
        attachments: const [],
        text: "typed transcript",
        command: null,
        inputMode: ComposerInputMode.voiceAssisted,
      ),
    ).called(1);
  });

  testWidgets("replacing a restored voice draft resets input mode", (tester) async {
    when(() => cubit.composerDraft).thenReturn(
      ComposerDraft(
        text: "transcript",
        voiceSpans: [VoiceOriginSpan(start: 0, end: 10)],
      ),
    );
    when(
      () => cubit.sendMessage(
        attachments: const [],
        text: "typed replacement",
        command: null,
        inputMode: ComposerInputMode.typed,
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    editable.controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: editable.controller.text.length,
    );
    await tester.enterText(find.byType(EditableText), "typed replacement");
    await tester.pump();
    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();

    verify(
      () => cubit.sendMessage(
        attachments: const [],
        text: "typed replacement",
        command: null,
        inputMode: ComposerInputMode.typed,
      ),
    ).called(1);
  });

  testWidgets("trimmed voice-only whitespace does not make a typed submission voice-assisted", (tester) async {
    when(() => cubit.composerDraft).thenReturn(
      ComposerDraft(
        text: " typed",
        voiceSpans: [VoiceOriginSpan(start: 0, end: 1)],
      ),
    );
    when(
      () => cubit.sendMessage(
        attachments: const [],
        text: "typed",
        command: null,
        inputMode: ComposerInputMode.typed,
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();

    verify(
      () => cubit.sendMessage(
        attachments: const [],
        text: "typed",
        command: null,
        inputMode: ComposerInputMode.typed,
      ),
    ).called(1);
  });

  testWidgets("a second hold during recorder startup does not start a second recording", (tester) async {
    final startCompleter = Completer<void>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) => startCompleter.future);
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      messages: [testMessageWithParts()],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    // Text-first keeps the mic button as the hold surface.
    await tester.pumpWidget(_buildApp(cubit: cubit, chatInputMode: ChatInputMode.textFirst));
    await tester.pumpAndSettle();

    // First hold on the mic reaches the recorder; a second press (e.g. a
    // second finger on the same surface after a stray release) while the
    // recorder is still starting must not start again.
    final first = await tester.startGesture(tester.getCenter(find.byIcon(TablerRegular.microphone)));
    await tester.pump(const Duration(milliseconds: 100));
    await first.up();
    await tester.pump();
    final second = await tester.startGesture(tester.getCenter(find.byIcon(TablerRegular.microphone)));
    await tester.pump(const Duration(milliseconds: 100));
    await second.up();
    await tester.pump();
    verify(() => voiceTranscriptionService.start(session: voiceSession)).called(1);

    // Both holds released before startup finished, so the incomplete
    // recording is discarded as soon as startup settles.
    startCompleter.complete();
    await tester.pump();
    verify(() => voiceTranscriptionService.cancel(session: voiceSession)).called(1);
    await tester.pumpAndSettle();
  });

  testWidgets("a recorder-start failure reverts eager feedback and does not block later recordings", (
    tester,
  ) async {
    final firstStartCompleter = Completer<void>();
    var startCalls = 0;
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) {
      startCalls++;
      return startCalls == 1 ? firstStartCompleter.future : Future<void>.value();
    });
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: ""));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // The eager morph runs while native startup is pending.
    final first = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump();
    expect(find.byType(PregoVoiceTarget), findsOneWidget);

    // A later platform/filesystem failure reverts the optimistic presentation,
    // surfaces the error, and releases the startup guard.
    firstStartCompleter.completeError(StateError("recorder unavailable"));
    await tester.pumpAndSettle();
    expect(find.byType(PregoVoiceTarget), findsNothing);
    expect(find.text("Hold to talk"), findsOneWidget);
    expect(find.text("Recording failed. Please try again."), findsOneWidget);
    expect(tester.takeException(), isNull);

    await first.up();
    await tester.pump();

    // Let the error snackbar time out — it floats over the composer pill and
    // would swallow the next hold.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // A later hold reaches the recorder again.
    final second = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    expect(startCalls, 2);
    await second.up();
    await tester.pumpAndSettle();
  });

  testWidgets("accordion reveals the slash-commands action and opens the picker", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.byIcon(TablerRegular.slash), findsNothing);

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    expect(find.byIcon(TablerRegular.slash), findsOneWidget);

    await tester.tap(find.byIcon(TablerRegular.slash));
    // Bounded pumps: the picker shows a spinner while its entries are
    // prepared, which never settles.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CommandPicker), findsOneWidget);
  });

  testWidgets("the picker's search taking focus keeps the empty typing composer under it", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    final composerField = find.descendant(of: find.byType(PromptInput), matching: find.byType(EditableText));
    expect(composerField, findsOneWidget);

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerRegular.slash));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.descendant(of: find.byType(CommandPicker), matching: find.byType(EditableText)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(CommandPicker), findsOneWidget);
    expect(composerField, findsOneWidget);
  });

  testWidgets("expand button opens the fullscreen editor sharing the composer text", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "long prompt");
    await tester.pump();

    await tester.tap(find.byIcon(TablerRegular.maximize));
    await tester.pumpAndSettle();

    expect(find.byType(PromptEditorSheet), findsOneWidget);
    // The sheet edits the same controller, so it shows the composer's text.
    expect(
      find.descendant(of: find.byType(PromptEditorSheet), matching: find.text("long prompt")),
      findsOneWidget,
    );
  });

  testWidgets("expanded editor keyboard paste stages an image attachment", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: null,
    );
    when(imageClipboard.readImage).thenAnswer((_) async => _tinyPng);
    when(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenAnswer((_) async => _stagedOutcome(attachment: attachment));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.tap(find.byIcon(TablerRegular.maximize));
    await tester.pumpAndSettle();

    final sheetEditor = find.descendant(of: find.byType(PromptEditorSheet), matching: find.byType(EditableText));
    final actionContext = tester.element(
      find.descendant(of: sheetEditor, matching: find.byType(RawGestureDetector)).first,
    );
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pumpAndSettle();

    verify(imageClipboard.readImage).called(1);
    verify(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).called(1);
    Navigator.of(tester.element(find.byType(PromptEditorSheet))).pop();
    await tester.pumpAndSettle();
    expect(semanticsWithLabel("Attached image"), findsOneWidget);
  });

  testWidgets("recording swaps the pill chrome for the pencil target and waveform", (tester) async {
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final restingComposerHeight = tester.getSize(find.byType(PromptInput)).height;
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    // Let the swap-in transitions finish (bounded: the waveform never settles).
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.getSize(find.byType(PromptInput)).height, closeTo(restingComposerHeight, 0.01));
    expect(find.byType(PregoVoiceTarget), findsOneWidget);
    // The pencil target must keep the full 44pt footprint (a CustomPaint with
    // a child would otherwise shrink to its icon).
    expect(tester.getSize(find.byType(PregoVoiceTarget)), const Size(44, 44));
    expect(find.byType(PregoVoiceWaveform), findsOneWidget);
    expect(find.text("Release to send · slide up to cancel"), findsOneWidget);
    // The keyboard button fades out where it rests and takes no touches.
    expect(
      find.ancestor(of: find.byIcon(TablerRegular.keyboard), matching: find.byType(Tooltip)).first.hitTestable(),
      findsNothing,
    );

    await slideOntoPencil(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pump();
    stopCompleter.complete("dictated words");
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text("dictated words"), findsOneWidget);
  });

  testWidgets("sliding the hold out of the pill discards the recording", (tester) async {
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));

    await slideOutOfPill(tester: tester, gesture: gesture);
    expect(find.text("Release to cancel"), findsOneWidget);

    await gesture.up();
    await tester.pump();
    verify(() => voiceTranscriptionService.cancel(session: voiceSession)).called(1);
    verifyNever(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession));

    // The pill rests again with nothing transcribed.
    await tester.pumpAndSettle();
    expect(find.text("Hold to talk"), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets("dragging toward cancel during recorder startup is preserved", (tester) async {
    final startCompleter = Completer<void>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) => startCompleter.future);
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: ""));
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final holdCenter = tester.getCenter(find.text("Hold to talk"));
    final gesture = await tester.startGesture(holdCenter);
    await gesture.moveTo(holdCenter - const Offset(0, 120));
    await tester.pump();

    // The recorder starts after the finger has already left the pill. No further movement should be needed to preserve that intent or
    // update the drag feedback.
    startCompleter.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    expect(find.text("Release to cancel"), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();
    verify(() => voiceTranscriptionService.cancel(session: voiceSession)).called(1);
    verifyNever(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession));
  });

  testWidgets("a hold during an in-flight cancel does not present a phantom recording", (tester) async {
    final cancelCompleter = Completer<void>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) => cancelCompleter.future);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // Record, then discard by releasing above the pill.
    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    await slideOutOfPill(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pump();
    verify(() => voiceTranscriptionService.start(session: voiceSession)).called(1);

    // The platform cancel is still in flight: the service would silently
    // ignore a start, so the composer must not enter a recording that never
    // began. The label is still cross-fading back, so two copies stand here.
    final second = await tester.startGesture(tester.getCenter(find.text("Hold to talk").last));
    await tester.pump(const Duration(milliseconds: 600));
    await second.up();
    await tester.pump();
    verifyNever(() => voiceTranscriptionService.start(session: voiceSession));

    // Once the cancel settles, recording works again.
    cancelCompleter.complete();
    await tester.pumpAndSettle();
    final third = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    verify(() => voiceTranscriptionService.start(session: voiceSession)).called(1);
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: ""));
    await third.up();
    await tester.pumpAndSettle();
  });

  testWidgets("transcribing shows the shimmer and its X discards the transcription", (tester) async {
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    // Bounded pumps: the transcribing shimmer sweeps until the upload ends.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text("Transcribing..."), findsOneWidget);
    // The keyboard affordance returns while transcription runs.
    expect(find.byIcon(TablerRegular.keyboard), findsOneWidget);

    await tester.tap(find.byIcon(TablerRegular.x));
    await tester.pump();
    verify(() => voiceTranscriptionService.cancel(session: voiceSession)).called(1);

    // The cancel path resets the composer without waiting for the in-flight
    // upload (the real service fails it with a cancellation error).
    await tester.pumpAndSettle();
    expect(find.text("Hold to talk"), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets("a cancelled transcription settling late cannot corrupt the next recording", (tester) async {
    final stopCompleters = <Completer<String>>[];
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession)).thenAnswer((_) {
      final completer = Completer<String>();
      stopCompleters.add(completer);
      return core_testing.afterRecordingResultOf(transcript: completer.future);
    });
    when(() => voiceTranscriptionService.cancel(session: voiceSession)).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    // Record and release into a slow transcription, then discard it.
    final first = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    await first.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byIcon(TablerRegular.x));
    await tester.pumpAndSettle();

    // Start a new recording, then let the cancelled upload settle mid-hold:
    // its continuation must neither insert the stale transcript nor reset
    // this newer interaction back to idle.
    final second = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    stopCompleters.first.complete("stale words");
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PregoVoiceTarget), findsOneWidget);
    expect(find.text("Release to send · slide up to cancel"), findsOneWidget);

    // The new interaction still completes normally.
    await slideOntoPencil(tester: tester, gesture: second);
    await second.up();
    await tester.pump();
    stopCompleters.last.complete("fresh words");
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text("fresh words"), findsOneWidget);
    expect(find.textContaining("stale words"), findsNothing);
  });

  testWidgets("the keyboard button enters typing while transcription continues", (tester) async {
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byIcon(TablerRegular.keyboard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(EditableText), findsOneWidget);
    expect(composerFocus(tester).hasFocus, isTrue);

    // The transcript lands in the already-focused field.
    stopCompleter.complete("dictated words");
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text("dictated words"), findsOneWidget);
    expect(composerFocus(tester).hasFocus, isTrue);
  });

  testWidgets("switching the chat input mode re-shapes the resting composer live", (tester) async {
    final modeCubit = StubChatInputModeCubit();

    await tester.pumpWidget(_buildApp(cubit: cubit, chatInputModeCubit: modeCubit));
    await tester.pumpAndSettle();
    expect(find.text("Hold to talk"), findsOneWidget);
    expect(
      composerSurfaceBorderColor(
        tester: tester,
        surface: find.ancestor(of: find.byIcon(TablerRegular.adjustments_horizontal), matching: find.byType(Tooltip)),
      ),
      PregoColorsLight.borderSecondary,
    );

    await modeCubit.select(mode: ChatInputMode.textFirst);
    await tester.pumpAndSettle();

    expect(find.text("Hold to talk"), findsNothing);
    expect(find.text("Ask anything..."), findsOneWidget);
    expect(find.byIcon(TablerRegular.microphone), findsOneWidget);
    expect(
      composerSurfaceBorderColor(
        tester: tester,
        surface: find.ancestor(of: find.byIcon(TablerRegular.adjustments_horizontal), matching: find.byType(Tooltip)),
      ),
      PregoColorsLight.borderPrimary,
    );
  });

  testWidgets("holding the typing container's voice pill records while the text stays", (tester) async {
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "draft");
    await tester.pump();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk more")));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));

    // The field (and its text) stay while the bottom pill hosts the chrome.
    expect(find.byType(EditableText), findsOneWidget);
    expect(find.text("draft"), findsOneWidget);
    expect(find.byType(PregoVoiceTarget), findsOneWidget);
    expect(find.byType(PregoVoiceWaveform), findsOneWidget);
    expect(find.text("Release to send · slide up to cancel"), findsOneWidget);
    expect(
      find.ancestor(of: find.byIcon(TablerRegular.arrow_up), matching: find.byType(Tooltip)).first.hitTestable(),
      findsNothing,
      reason: "Send has faded where it rests, and takes no touches.",
    );

    await slideOntoPencil(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pump();
    stopCompleter.complete("more words");
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text("draft more words"), findsOneWidget);
  });

  testWidgets("releasing a hold sends the transcript and the resting pill returns unfocused", (tester) async {
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));
    when(
      () => cubit.sendMessage(
        text: "dictated words",
        command: null,
        inputMode: ComposerInputMode.voiceAssisted,
        attachments: const [],
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.up();
    await tester.pump();

    stopCompleter.complete("dictated words");
    await tester.pump();
    await tester.pumpAndSettle();

    verify(
      () => cubit.sendMessage(
        text: "dictated words",
        command: null,
        inputMode: ComposerInputMode.voiceAssisted,
        attachments: const [],
      ),
    ).called(1);
    verify(
      () => cubit.reportVoiceTranscriptionCompleted(
        finish: AnalyticsVoiceFinish.sent,
        mode: AnalyticsVoiceMode.afterRecording,
      ),
    ).called(1);
    expect(find.text("dictated words"), findsNothing);
    expect(find.text("Hold to talk"), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets("a voice-first transcript slid onto the pencil rests unfocused for review before sending", (
    tester,
  ) async {
    final stopCompleter = Completer<String>();
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: stopCompleter.future));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    await slideOntoPencil(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pump();

    stopCompleter.complete("dictated words");
    await tester.pump();
    await tester.pumpAndSettle();

    // The transcript rests in the typing container for review: send is one
    // tap away, the keyboard only rises if the text itself is tapped.
    expect(find.text("dictated words"), findsOneWidget);
    expect(find.byIcon(TablerRegular.arrow_up), findsOneWidget);
    expect(composerFocus(tester).hasFocus, isFalse);
    expect(find.text("Hold to talk more"), findsOneWidget);
  });

  testWidgets("long voice-first transcript rests scrolled to its end without focus", (tester) async {
    final transcript = List.generate(80, (index) => "dictated phrase $index").join(" ");
    when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
    when(() => voiceTranscriptionService.amplitudeStream(session: voiceSession))
        .thenAnswer((_) => const Stream<double>.empty());
    when(() => voiceTranscriptionService.stopAndTranscribe(session: voiceSession))
        .thenAnswer((_) async => core_testing.afterRecordingResult(transcript: transcript));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk")));
    await tester.pump(const Duration(milliseconds: 600));
    await slideOntoPencil(tester: tester, gesture: gesture);
    await gesture.up();
    await tester.pumpAndSettle();

    final editable = tester.widget<EditableText>(find.byType(EditableText));
    final scrollController = editable.scrollController ?? fail("composer has no scroll controller");
    expect(editable.focusNode.hasFocus, isFalse);
    expect(editable.controller.selection, TextSelection.collapsed(offset: transcript.length));
    expect(scrollController.position.maxScrollExtent, greaterThan(0));
    expect(scrollController.offset, scrollController.position.maxScrollExtent);
  });

  testWidgets("accordion attach action stages a removable thumbnail without raising the keyboard", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: "screenshot.png",
    );
    _stubImagePick(attachmentDispatcher, () => attachment);
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      pluginId: "codex",
      supportsPromptAttachments: true,
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    // The staged image switches the composer to the typing layout so the
    // thumbnail is visible, but the keyboard stays down for review parity
    // with the voice transcript flow.
    expect(semanticsWithLabel("screenshot.png"), findsOneWidget);
    expect(find.byIcon(TablerRegular.arrow_up), findsOneWidget);
    expect(composerFocus(tester).hasFocus, isFalse);

    expect(tester.getSize(find.byType(PregoImageAttachmentPreview)), const Size(52, 52));
    final removeButton = semanticsWithLabel("Remove attachment");
    expect(tester.getSize(removeButton), const Size(24, 24));
    await tester.tap(removeButton);
    await tester.pumpAndSettle();
    expect(semanticsWithLabel("screenshot.png"), findsNothing);
    // Nothing left to show: the composer collapses back to its resting pill.
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets("image-only context-menu paste stages an attachment", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: null,
    );
    when(imageClipboard.readImage).thenAnswer((_) async => _tinyPng);
    when(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenAnswer((_) async => _stagedOutcome(attachment: attachment));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);

    final textField = tester.widget<TextField>(find.byType(TextField));
    final editableTextState = tester.state<EditableTextState>(find.byType(EditableText));
    final toolbar = (textField.contextMenuBuilder ?? fail("composer has no context menu"))(
      tester.element(find.byType(TextField)),
      editableTextState,
    ) as AdaptiveTextSelectionToolbar;
    final pasteItem = (toolbar.buttonItems ?? fail("context menu has no button items")).singleWhere(
      (item) => item.type == ContextMenuButtonType.paste,
    );

    (pasteItem.onPressed ?? fail("paste is disabled"))();
    await tester.pumpAndSettle();

    expect(semanticsWithLabel("Attached image"), findsOneWidget);
    verify(imageClipboard.readImage).called(1);
    verify(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).called(1);
  });

  testWidgets("keyboard image paste stages an attachment without inserting text", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: null,
    );
    when(imageClipboard.readImage).thenAnswer((_) async => _tinyPng);
    when(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenAnswer((_) async => _stagedOutcome(attachment: attachment));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);

    final actionContext = tester.element(
      find.descendant(of: find.byType(EditableText), matching: find.byType(RawGestureDetector)).first,
    );
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pumpAndSettle();

    expect(semanticsWithLabel("Attached image"), findsOneWidget);
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, isEmpty);
    verify(imageClipboard.readImage).called(1);
  });

  testWidgets("plain text paste still delegates to Flutter's text action", (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.getData") return <String, Object>{"text": "pasted"};
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "before after");
    final editableText = tester.widget<EditableText>(find.byType(EditableText));
    editableText.controller.selection = const TextSelection(baseOffset: 0, extentOffset: 6);

    final actionContext = tester.element(
      find.descendant(of: find.byType(EditableText), matching: find.byType(RawGestureDetector)).first,
    );
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pumpAndSettle();

    expect(editableText.controller.text, "pasted after");
    verify(imageClipboard.readImage).called(1);
    verifyNever(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    );
  });

  testWidgets("an unsupported pasted image falls back to text paste", (tester) async {
    final bytes = Uint8List.fromList(const [0, 1, 2, 3, 4, 5, 6, 7]);
    when(imageClipboard.readImage).thenAnswer((_) async => bytes);
    when(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: bytes,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenThrow(const UnsupportedAttachmentImageError());
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.getData") return <String, Object>{"text": "pasted"};
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "before after");
    final editableText = tester.widget<EditableText>(find.byType(EditableText));
    editableText.controller.selection = const TextSelection(baseOffset: 0, extentOffset: 6);

    final actionContext = tester.element(
      find.descendant(of: find.byType(EditableText), matching: find.byType(RawGestureDetector)).first,
    );
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.pumpAndSettle();

    expect(find.text("That image format isn't supported."), findsOneWidget);
    expect(editableText.controller.text, "pasted after");
  });

  testWidgets("delayed context-menu text fallback uses the original selection", (tester) async {
    final imageRead = Completer<Uint8List?>();
    when(imageClipboard.readImage).thenAnswer((_) => imageRead.future);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.getData") return <String, Object>{"text": "pasted"};
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "before after");
    final editableText = tester.widget<EditableText>(find.byType(EditableText));
    editableText.controller.selection = const TextSelection(baseOffset: 0, extentOffset: 6);

    final textField = tester.widget<TextField>(find.byType(TextField));
    final editableTextState = tester.state<EditableTextState>(find.byType(EditableText));
    final toolbar = (textField.contextMenuBuilder ?? fail("composer has no context menu"))(
      tester.element(find.byType(TextField)),
      editableTextState,
    ) as AdaptiveTextSelectionToolbar;
    final pasteItem = (toolbar.buttonItems ?? fail("context menu has no button items")).singleWhere(
      (item) => item.type == ContextMenuButtonType.paste,
    );

    (pasteItem.onPressed ?? fail("paste is disabled"))();
    editableText.controller.selection = TextSelection.collapsed(offset: editableText.controller.text.length);
    imageRead.complete(null);
    await tester.pumpAndSettle();

    expect(editableText.controller.text, "pasted after");
  });

  testWidgets("delayed text paste uses the selection from the original intent", (tester) async {
    final imageRead = Completer<Uint8List?>();
    when(imageClipboard.readImage).thenAnswer((_) => imageRead.future);
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == "Clipboard.getData") return <String, Object>{"text": "pasted"};
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "before after");
    final editableText = tester.widget<EditableText>(find.byType(EditableText));
    editableText.controller.selection = const TextSelection(baseOffset: 0, extentOffset: 6);

    final actionContext = tester.element(
      find.descendant(of: find.byType(EditableText), matching: find.byType(RawGestureDetector)).first,
    );
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    editableText.controller.selection = TextSelection.collapsed(offset: editableText.controller.text.length);
    imageRead.complete(null);
    await tester.pumpAndSettle();

    expect(editableText.controller.text, "pasted after");
  });

  testWidgets("Send waits for a clipboard image still being read and sends it with the prompt", (tester) async {
    final imageRead = Completer<Uint8List?>();
    when(imageClipboard.readImage).thenAnswer((_) => imageRead.future);
    when(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenAnswer(
      (_) async => _stagedOutcome(
        attachment: ComposerImageAttachment(
          mime: "image/png",
          bytes: _tinyPng,
          filename: null,
        ),
      ),
    );
    when(
      () => cubit.sendMessage(
        text: any(named: "text"),
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: any(named: "attachments"),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "send now");
    await tester.pump();

    final actionContext = tester.element(
      find.descendant(of: find.byType(EditableText), matching: find.byType(RawGestureDetector)).first,
    );
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
    await tester.pump();
    verifyNever(
      () => cubit.sendMessage(
        text: any(named: "text"),
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: any(named: "attachments"),
      ),
    );

    imageRead.complete(_tinyPng);
    await tester.pumpAndSettle();

    final sentAttachments = verify(
      () => cubit.sendMessage(
        text: "send now",
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: captureAny(named: "attachments"),
      ),
    ).captured.single;
    expect(
      sentAttachments,
      isA<List<ComposerAttachment>>().having((it) => [for (final a in it) _bytesOf(a)], "bytes", [_tinyPng]),
    );
  });

  testWidgets("a clipboard image is discarded after attachment support toggles", (tester) async {
    final stateController = StreamController<SessionDetailState>();
    addTearDown(stateController.close);
    final opencodeState = _loadedState(pendingQuestions: const [], pendingPermissions: const []);
    when(() => cubit.state).thenReturn(opencodeState);
    whenListen(cubit, stateController.stream, initialState: opencodeState);
    final imageRead = Completer<Uint8List?>();
    when(imageClipboard.readImage).thenAnswer((_) => imageRead.future);
    when(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenAnswer(
      (_) async => _stagedOutcome(
        attachment: ComposerImageAttachment(
          mime: "image/png",
          bytes: _tinyPng,
          filename: null,
        ),
      ),
    );

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);

    final actionContext = tester.element(
      find.descendant(of: find.byType(EditableText), matching: find.byType(RawGestureDetector)).first,
    );
    Actions.invoke(actionContext, const PasteTextIntent(SelectionChangedCause.keyboard));
    stateController.add(opencodeState.copyWith(supportsPromptAttachments: false));
    await tester.pumpAndSettle();
    stateController.add(opencodeState);
    await tester.pumpAndSettle();
    imageRead.complete(_tinyPng);
    await tester.pumpAndSettle();

    expect(semanticsWithLabel("Attached image"), findsNothing);
    verifyNever(
      () => attachmentDispatcher.routeImageBytes(
        source: ComposerAttachmentSource.paste,
        bytes: _tinyPng,
        filename: null,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    );
  });

  testWidgets("accordion offers no attach action when the plugin declares no support", (tester) async {
    final state = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      pluginId: "opencode",
      supportsPromptAttachments: false,
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(_tooltip("Attach image"), findsNothing);
    // Its one other action shows directly, without a chevron.
    expect(find.byIcon(TablerRegular.chevron_right), findsNothing);
    expect(find.byIcon(TablerRegular.slash), findsOneWidget);
  });

  testWidgets("staged attachment survives unresolved support but cannot send", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: "screenshot.png",
    );
    _stubImagePick(attachmentDispatcher, () => attachment);
    when(
      () => cubit.sendMessage(
        text: any(named: "text"),
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: any(named: "attachments"),
      ),
    ).thenAnswer((_) async {});
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(states.close);
    final supported = _loadedState(
      pendingQuestions: const [],
      pendingPermissions: const [],
      pluginId: "codex",
      supportsPromptAttachments: true,
    );
    whenListen(cubit, states.stream, initialState: supported);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    states.add(supported.copyWith(supportsPromptAttachments: null));
    await tester.pumpAndSettle();
    expect(semanticsWithLabel("screenshot.png"), findsOneWidget);
    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();
    verifyNever(
      () => cubit.sendMessage(
        text: any(named: "text"),
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: any(named: "attachments"),
      ),
    );

    states.add(supported.copyWith(supportsPromptAttachments: false));
    await tester.pumpAndSettle();
    expect(semanticsWithLabel("screenshot.png"), findsNothing);
  });

  testWidgets("send includes the staged attachment and clears the strip", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: "screenshot.png",
    );
    _stubImagePick(attachmentDispatcher, () => attachment);
    when(
      () => cubit.sendMessage(
        text: any(named: "text"),
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: any(named: "attachments"),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(EditableText), "with image");
    await tester.pump();
    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();

    verify(
      () => cubit.sendMessage(
        text: "with image",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: [attachment],
      ),
    ).called(1);
    await tester.pumpAndSettle();
    expect(semanticsWithLabel("screenshot.png"), findsNothing);
  });

  testWidgets("an attachment alone is sendable", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: null,
    );
    _stubImagePick(attachmentDispatcher, () => attachment);
    when(
      () => cubit.sendMessage(
        text: any(named: "text"),
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: any(named: "attachments"),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    expect(semanticsWithLabel("Attached image"), findsOneWidget);
    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pump();

    verify(
      () => cubit.sendMessage(
        text: "",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: [attachment],
      ),
    ).called(1);
  });

  testWidgets("an image pushing the strip past the per-message budget is rejected", (tester) async {
    // Two picks: a tiny renderable image, then one whose size alone nearly
    // fills the outbound composer budget — staging it would push the combined
    // strip past the limit, so it is refused with a notice instead.
    final huge = Uint8List(maxComposerPromptAttachmentBytes - 32);
    huge.setAll(0, const [0xFF, 0xD8, 0xFF]);
    final answers = <ComposerAttachment>[
      ComposerImageAttachment(mime: "image/png", bytes: _tinyPng, filename: "small.png"),
      ComposerImageAttachment(mime: "image/jpeg", bytes: huge, filename: "huge.jpg"),
    ];
    _stubImagePick(attachmentDispatcher, () => answers.removeAt(0));

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();
    expect(semanticsWithLabel("small.png"), findsOneWidget);

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    expect(find.text("Attachments are limited to 50 MB per message."), findsOneWidget);
    // The refused image was never staged; the first one is untouched.
    expect(semanticsWithLabel("small.png"), findsOneWidget);
    expect(semanticsWithLabel("huge.jpg"), findsNothing);
  });

  testWidgets("an oversized image is rejected with a notice", (tester) async {
    when(
      () => attachmentDispatcher.pick(
        source: ComposerPickSource.photos,
        attachmentsSupported: any(named: "attachmentsSupported"),
        fileUploadsSupported: any(named: "fileUploadsSupported"),
        stagedAttachmentBytes: any(named: "stagedAttachmentBytes"),
      ),
    ).thenAnswer(
      (_) async => const ComposerAttachOutcome(
        attachments: [],
        insertedText: null,
        rejections: {ComposerAttachRejectionReason.overBudget: 1},
      ),
    );

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    expect(find.text("An attachment wasn't added. Attachments are limited to 50 MB per message."), findsOneWidget);
    // Nothing was staged, so the composer stays in its resting pill.
    expect(find.byType(EditableText), findsNothing);
  });

  testWidgets("send is refused while both a command and attachments are staged", (tester) async {
    final attachment = ComposerImageAttachment(
      mime: "image/png",
      bytes: _tinyPng,
      filename: "screenshot.png",
    );
    _stubImagePick(attachmentDispatcher, () => attachment);
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      stagedCommand: const CommandInfo(
        name: "review",
        template: null,
        hints: null,
        description: null,
        agent: null,
        model: null,
        provider: null,
        source: null,
        subtask: null,
      ),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.chevron_right));
    await tester.pumpAndSettle();
    await tester.tap(_tooltip("Attach image"));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerRegular.arrow_up));
    await tester.pumpAndSettle();

    // The bridge's command paths carry only text, so the send is refused and
    // both the command chip and the image stay staged.
    expect(find.text("Attachments can't be sent with slash commands."), findsOneWidget);
    expect(semanticsWithLabel("screenshot.png"), findsOneWidget);
    verifyNever(
      () => cubit.sendMessage(
        text: any(named: "text"),
        command: any(named: "command"),
        inputMode: any(named: "inputMode"),
        attachments: any(named: "attachments"),
      ),
    );
  });

  testWidgets("queued and legacy rows offer cancellation, unsent ones Retry; dispatched rows remain read-only", (
    tester,
  ) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      bridgeQueuedPrompts: [
        for (final dispatchState in QueuedPromptDispatchState.values)
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            id: dispatchState.name,
            text: dispatchState.name,
            command: null,
            createdAt: 1,
            dispatchState: dispatchState,
          ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
    when(() => cubit.cancelBridgeQueuedPrompt(promptId: "queued")).thenAnswer((_) async {});
    for (final id in ["notSent", "maybeSent"]) {
      when(() => cubit.retryBridgeQueuedPrompt(promptId: id)).thenAnswer((_) async {});
      when(() => cubit.cancelBridgeQueuedPrompt(promptId: id)).thenAnswer((_) async {});
    }
    when(() => cubit.cancelBridgeQueuedPrompt(promptId: "unknown")).thenAnswer((_) async {});
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(QueuedMessageBubble), findsNWidgets(5));
    expect(find.text("Cancel"), findsNWidgets(2));
    expect(find.text("Queued"), findsNWidgets(2));
    expect(find.text("Retry"), findsNWidgets(2));
    // A dispatched row takes a slow send's line, without a cancel action.
    await tester.pump(const Duration(seconds: 2));
    expect(find.text("Sending to Claude Code…"), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey("session-detail-prompt-dispatched")),
        matching: find.byType(PregoActivityIndicator),
      ),
      findsOneWidget,
    );
    for (final id in ["notSent", "maybeSent"]) {
      final row = find.byKey(ValueKey("session-detail-prompt-$id"));
      await tester.tap(find.descendant(of: row, matching: find.text("Retry")));
      verify(() => cubit.retryBridgeQueuedPrompt(promptId: id)).called(1);
      await tester.tap(find.descendant(of: row, matching: find.text("Remove")));
      verify(() => cubit.cancelBridgeQueuedPrompt(promptId: id)).called(1);
    }
    for (final id in ["queued", "unknown"]) {
      await tester.tap(
        find.descendant(
          of: find.byKey(ValueKey("session-detail-prompt-$id")),
          matching: find.text("Cancel"),
        ),
      );
      verify(() => cubit.cancelBridgeQueuedPrompt(promptId: id)).called(1);
    }
    verifyNever(() => cubit.cancelBridgeQueuedPrompt(promptId: "dispatched"));
  });

  for (final inputMode in ChatInputMode.values) {
    testWidgets("queue stays in transcript for $inputMode and cancellation preserves draft focus", (tester) async {
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
        bridgeQueuedPrompts: const [
          QueuedSessionPrompt(
            commandSource: null,
            handoff: null,
            dispatchState: QueuedPromptDispatchState.queued,
            id: "remote",
            text: "One line\nthen another",
            command: "review",
            attachmentCount: 1,
            createdAt: 1,
          ),
        ],
      );
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
      when(() => cubit.cancelBridgeQueuedPrompt(promptId: "remote")).thenAnswer((_) async {});
      await tester.pumpWidget(_buildApp(cubit: cubit, chatInputMode: inputMode));
      await tester.pumpAndSettle();
      expect(find.byType(QueuedMessageBubble), findsOneWidget);
      expect(
        find.descendant(of: find.byType(PromptInput), matching: find.byType(QueuedMessageBubble)),
        findsNothing,
      );
      expect(
        find.descendant(of: find.byType(SessionDetailMessageList), matching: find.byType(QueuedMessageBubble)),
        findsOneWidget,
      );
      if (inputMode == ChatInputMode.voiceFirst) {
        await tester.tap(find.byIcon(TablerRegular.keyboard));
      } else {
        await tester.tap(find.text("Follow up..."));
      }
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), "Keep my draft");
      await tester.pumpAndSettle();
      expect(find.byType(QueuedMessageBubble), findsOneWidget);
      expect(
        tester.widget<QueuedMessageBubble>(find.byType(QueuedMessageBubble)).displayText,
        "/review One line\nthen another",
      );
      expect(find.text("1 attachment"), findsOneWidget);
      await tester.tap(find.text("Cancel"));
      await tester.pumpAndSettle();
      verify(() => cubit.cancelBridgeQueuedPrompt(promptId: "remote")).called(1);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, "Keep my draft");
      expect(field.focusNode?.hasFocus, isTrue);
    });
  }

  testWidgets("acceptance handoff is read-only, deduplicated, and replaced by delivered content", (tester) async {
    const submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "handoff",
      text: "Follow-up prompt",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: null,
      agentModel: null,
      fastMode: false,
    );
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      awaitingBridgeSubmissions: const [(submission: submission, since: null)],
    );
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(states.close);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => states.stream);
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    expect(find.text("Follow-up prompt"), findsOneWidget);
    expect(find.text("Cancel"), findsNothing);
    state = state.copyWith(
      bridgeQueuedPrompts: const [
        QueuedSessionPrompt(
          commandSource: null,
          handoff: null,
          dispatchState: QueuedPromptDispatchState.queued,
          id: "handoff",
          text: "Follow-up prompt",
          command: null,
          attachmentCount: 0,
          createdAt: 1,
        ),
      ],
    );
    states.add(state);
    await tester.pumpAndSettle();
    expect(find.text("Follow-up prompt"), findsOneWidget);
    expect(find.text("Cancel"), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text("Cancel"), findsOneWidget);
    state = state.copyWith(
      messages: const [
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            id: "delivered",
            sessionID: "session-1",
            promptId: "handoff",
            agent: null,
            time: null,
          ),
          parts: [
            MessagePart.text(id: "part", sessionID: "session-1", messageID: "delivered", text: "Follow-up prompt"),
          ],
        ),
      ],
    );
    states.add(state);
    await tester.idle();
    await tester.pump();
    expect(_waitingBubble, findsNothing);
    expect(find.text("Follow-up prompt"), findsOneWidget);
    expect(find.byType(UserMessageCard), findsOneWidget);
  });

  testWidgets("a queued attachment-only submission shows its thumbnail and image count", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      queuedMessages: [
        QueuedSessionSubmission.text(
          missingAttachmentCount: 0,
          promptId: "prompt-1",
          text: "",
          inputMode: ComposerInputMode.typed,
          attachments: [
            ComposerImageAttachment(mime: "image/png", bytes: _tinyPng, filename: null),
          ],
          agent: "coder",
          agentModel: null,
          fastMode: false,
        ),
      ],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(find.text("1 attachment"), findsOneWidget);
    expect(find.descendant(of: find.byType(QueuedMessageBubble), matching: find.byType(Image)), findsOneWidget);
  });

  testWidgets("a queued submission renders inline with the transcript", (tester) async {
    final submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "Please **review** `main.dart`",
      inputMode: ComposerInputMode.typed,
      attachments: [
        ComposerImageAttachment(
          mime: "image/png",
          bytes: _tinyPng,
          filename: "reference.png",
        ),
      ],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      queuedMessages: [submission],
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(SessionDetailMessageList),
        matching: find.byType(QueuedMessageBubble),
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.byType(QueuedMessageBubble),
        matching: find.byWidgetPredicate(
          (widget) => widget is ListView && widget.reverse,
        ),
      ),
      findsOneWidget,
    );
    final bubble = tester.widget<UserMessageBubble>(
      find.descendant(of: find.byType(QueuedMessageBubble), matching: find.byType(UserMessageBubble)),
    );
    expect(bubble.outlined, isTrue);
    expect(find.descendant(of: find.byType(QueuedMessageBubble), matching: find.byType(MarkdownBody)), findsOneWidget);
    expect(find.descendant(of: find.byType(QueuedMessageBubble), matching: find.byType(Image)), findsOneWidget);
    expect(find.text("Queued"), findsOneWidget);
    expect(find.text("Cancel"), findsOneWidget);
    expect(tester.getSize(find.widgetWithText(TextButton, "Cancel")).height, 44);

    await tester.tap(find.text("Cancel"));
    verify(() => cubit.cancelQueuedMessage(promptId: "prompt-1")).called(1);
  });

  testWidgets("the same inline queued bubble becomes sending in place", (tester) async {
    const submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "Cold-start prompt",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    const followingSubmission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-2",
      text: "Next prompt",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      queuedMessages: const [submission, followingSubmission],
    );
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(states.close);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => states.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    final submissionFinder = find.byWidgetPredicate(
      (widget) => widget is QueuedMessageBubble && widget.displayText == "Cold-start prompt",
    );
    final before = tester.element(submissionFinder);
    expect(
      find.descendant(of: find.byType(SessionDetailMessageList), matching: submissionFinder),
      findsOneWidget,
    );
    expect(
      tester
          .widget<UserMessageBubble>(
            find.descendant(of: submissionFinder, matching: find.byType(UserMessageBubble)),
          )
          .outlined,
      isTrue,
    );
    state = state.copyWith(
      queuedMessages: const [followingSubmission],
      localSend: const LocalSendPhase.sending(submission: submission),
    );
    states.add(state);
    await tester.idle();
    await tester.pump();

    expect(identical(tester.element(submissionFinder), before), isTrue);
    // The outgoing status rail cross-fades out; settle it before counting.
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .widget<UserMessageBubble>(
            find.descendant(of: submissionFinder, matching: find.byType(UserMessageBubble)),
          )
          .outlined,
      isFalse,
    );
    expect(find.text("Cancel"), findsOneWidget);
    expect(find.descendant(of: submissionFinder, matching: find.text("Cancel")), findsNothing);
  });

  testWidgets("reduced motion fades queued feedback, with no gap on its way to Sending", (tester) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue);

    const submission = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "Cold-start prompt",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );
    var state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      queuedMessages: const [submission],
    );
    final states = StreamController<SessionDetailState>.broadcast();
    addTearDown(states.close);
    when(() => cubit.state).thenAnswer((_) => state);
    when(() => cubit.stream).thenAnswer((_) => states.stream);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();

    state = state.copyWith(
      queuedMessages: const [],
      localSend: const LocalSendPhase.sending(submission: submission),
    );
    states.add(state);
    await tester.idle();
    await tester.pump();

    expect(find.text("Sending to Claude Code…"), findsOneWidget);
    expect(find.byType(PregoActivityIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text("Cancel"), findsNothing);
    expect(find.text("Sending to Claude Code…"), findsOneWidget);
  });

  testWidgets("an in-flight submission stays visible without a cancel action", (tester) async {
    final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
      localSend: const LocalSendPhase.sending(
        submission: QueuedSessionSubmission.text(
          missingAttachmentCount: 0,
          promptId: "prompt-1",
          text: "Cold-start prompt",
          inputMode: ComposerInputMode.typed,
          attachments: [],
          agent: "coder",
          agentModel: null,
          fastMode: false,
        ),
      ),
    );
    when(() => cubit.state).thenReturn(state);
    whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pump();

    expect(find.text("Cold-start prompt"), findsOneWidget);
    expect(find.text("Cancel"), findsNothing);
  });

  testWidgets("a long-press in the composer opens its text menu, halo or not", (tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
    await enterTypingMode(tester);
    await tester.enterText(find.byType(EditableText), "Draft");
    await tester.pumpAndSettle();

    await tester.longPressAt(tester.getTopLeft(find.byType(EditableText)) + const Offset(20, 8));
    await tester.pumpAndSettle();
    // iOS places the caret and offers "Select All"; Android selects the word and offers "Copy".
    expect(find.textContaining(RegExp(r"^(Copy|Select All)$")), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}));

  group("the transcript under a composer changing height", () {
    final panes = {
      "on a phone": (size: const Size(393, 852), pageChrome: null),
      "on a wide pane": (
        size: const Size(1400, 1000),
        pageChrome: SessionDetailPageChrome(
          headerBuilder: ({
            required context,
            required title,
            required isBusy,
            required session,
            required onShowPrompts,
          }) => const SizedBox(height: 56),
          columnWidths: const SessionDetailColumnWidths(transcript: 760, composer: 680),
          isSesoriChat: false,
          searchChipSize: PregoFilterChipSize.regular,
        ),
      ),
    };
    final transcript = [
      for (var i = 0; i < 12; i++)
        MessageWithParts(
          info: Message.user(
            invocation: null,
            handoff: null,
            promptId: null,
            id: "user-$i",
            sessionID: "session-1",
            agent: null,
            time: null,
          ),
          parts: [MessagePart.text(id: "part-$i", sessionID: "session-1", messageID: "user-$i", text: "Prompt $i")],
        ),
    ];
    const sixLines = "line 1\nline 2\nline 3\nline 4\nline 5\nline 6";

    double newestRowBottom() => [
      for (final row in find.byType(TranscriptRowReporter).evaluate())
        if (row.renderObject case final RenderBox box when box.hasSize)
          box.localToGlobal(Offset(0, box.size.height)).dy,
    ].reduce(math.max);

    /// The composer's height and how far its top stands above the newest row.
    ({double height, double gap}) measure({required WidgetTester tester}) {
      final controls = find.ancestor(of: find.byType(PromptInput), matching: find.byType(PregoPageHaloLayer));
      return (height: tester.getSize(controls).height, gap: tester.getTopLeft(controls).dy - newestRowBottom());
    }

    /// How much of each area the test font's solid glyphs fill on screen.
    Future<List<double>> darkShares({required WidgetTester tester, required List<Rect> areas}) async {
      final layer = tester.binding.renderViews.single.debugLayer;
      if (layer is! OffsetLayer) fail("the view has no layer");
      final shares = await tester.runAsync(() async {
        final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
        final pixels = await image.toByteData();
        if (pixels == null) fail("the frame has no pixels");
        final width = image.width;
        image.dispose();
        return [
          for (final area in areas)
            [
                  for (var y = area.top.ceil(); y < area.bottom; y++)
                    for (var x = area.left.ceil(); x < area.right; x++)
                      if (pixels.getUint8((y * width + x) * 4) < 0x60) x,
                ].length /
                (area.width * area.height),
        ];
      });
      if (shares == null) fail("the frame could not be read");
      return shares;
    }

    Future<StreamController<SessionDetailState>> pumpSession({
      required WidgetTester tester,
      required String draft,
      required ChatInputMode mode,
      required Size size,
      required SessionDetailPageChrome? pageChrome,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: transcript);
      final states = StreamController<SessionDetailState>.broadcast();
      addTearDown(states.close);
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, states.stream, initialState: state);
      when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: draft));
      await tester.pumpWidget(_buildApp(cubit: cubit, chatInputMode: mode, pageChrome: pageChrome));
      await tester.pumpAndSettle();
      return states;
    }

    panes.forEach((pane, config) {
      testWidgets("the transcript shows beside the pin and between the floating controls, $pane", (tester) async {
        debugDisableShadows = false;
        addTearDown(() => debugDisableShadows = true);
        final states = await pumpSession(
          tester: tester,
          draft: "",
          mode: ChatInputMode.voiceFirst,
          size: config.size,
          pageChrome: config.pageChrome,
        );
        final current = cubit.state;
        if (current is! SessionDetailLoaded) fail("the session is not loaded");
        final long = current.copyWith(
          messages: [
            for (var i = 0; i < 6; i++) ...[
              transcript[i],
              MessageWithParts(
                info: Message.assistant(
                  id: "a-$i",
                  sessionID: "session-1",
                  agent: null,
                  modelID: null,
                  providerID: null,
                  time: null,
                  notice: null,
                ),
                parts: [
                  MessagePart.text(id: "q-$i", sessionID: "session-1", messageID: "a-$i", text: "word " * 400),
                ],
              ),
            ],
          ],
        );
        when(() => cubit.state).thenReturn(long);
        states.add(long);
        await tester.pumpAndSettle();
        await tester.dragFrom(Offset(config.size.width / 2, 300), const Offset(0, 500));
        await tester.pumpAndSettle();

        final pin = tester.getRect(
          find
              .descendant(of: find.byType(TranscriptStickyPromptOverlay), matching: find.textContaining("Prompt"))
              .first,
        );
        final column = tester.getRect(find.byType(SessionDetailMessageList)).center.dx;
        final pickers = tester.getRect(
          find.descendant(of: find.byType(AgentModelButtons), matching: find.byType(PregoPageHalo)).first,
        );
        final beside = [
          Rect.fromLTRB(column - 150, pin.top, column, pin.bottom),
          Rect.fromLTRB(pickers.right + 30, pickers.top, pickers.right + 230, pickers.bottom),
        ];
        for (final share in await darkShares(tester: tester, areas: beside)) {
          expect(share, greaterThan(0.4));
        }

        final editing = long.copyWith(
          composerMode: const SessionComposerMode.editing(
            messageId: "user-5",
            phase: SessionEditPhase.composing,
            leftOutCount: 0,
          ),
        );
        when(() => cubit.state).thenReturn(editing);
        states.add(editing);
        await tester.pumpAndSettle();
        final banner = find.byType(EditMessageBanner);
        expect(find.descendant(of: banner, matching: find.byType(PregoPageHalo)), findsOneWidget);
        debugDisableShadows = true;
      });
    });

    panes.forEach((pane, config) {
      for (final (cadence, slowFrame) in const [
        ("at 60 Hz", null),
        ("past a slow frame", Duration(milliseconds: 50)),
      ]) {
        testWidgets("a send keeps the newest row's gap on every frame, $pane, $cadence", (tester) async {
          final states = await pumpSession(
            tester: tester,
            draft: sixLines,
            mode: ChatInputMode.voiceFirst,
            size: config.size,
            pageChrome: config.pageChrome,
          );
          when(
            () => cubit.sendMessage(
              text: any(named: "text"),
              command: any(named: "command"),
              inputMode: any(named: "inputMode"),
              attachments: any(named: "attachments"),
            ),
          ).thenAnswer((_) async {
            final current = cubit.state;
            if (current is! SessionDetailLoaded) return;
            states.add(
              current.copyWith(
                localSend: const LocalSendPhase.sending(
                  submission: QueuedSessionSubmission.text(
                    missingAttachmentCount: 0,
                    promptId: "prompt-1",
                    text: sixLines,
                    inputMode: ComposerInputMode.typed,
                    attachments: [],
                    agent: "coder",
                    agentModel: null,
                    fastMode: false,
                  ),
                ),
              ),
            );
          });
          final before = measure(tester: tester);

          await tester.tap(find.byIcon(TablerRegular.arrow_up));
          for (var frame = 0; frame < 40; frame++) {
            await tester.pump(
              frame == 1 ? slowFrame ?? const Duration(milliseconds: 16) : const Duration(milliseconds: 16),
            );
            expect(measure(tester: tester).gap, moreOrLessEquals(before.gap, epsilon: 0.01), reason: "frame $frame");
          }

          expect(measure(tester: tester).height, lessThan(before.height), reason: "The composer has shrunk.");
        });
      }

      testWidgets("a composer growing as text wraps keeps the newest row's gap on every frame, $pane", (tester) async {
        await pumpSession(
          tester: tester,
          draft: "draft",
          mode: ChatInputMode.textFirst,
          size: config.size,
          pageChrome: config.pageChrome,
        );
        final before = measure(tester: tester);

        tester.widget<EditableText>(find.byType(EditableText)).controller.text = sixLines;
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(measure(tester: tester).gap, moreOrLessEquals(before.gap, epsilon: 0.01), reason: "frame $frame");
        }

        expect(measure(tester: tester).height, greaterThan(before.height), reason: "The composer has grown.");
      });

      testWidgets("a needs-you card coming and going keeps the newest row's gap on every frame, $pane", (tester) async {
        final states = await pumpSession(
          tester: tester,
          draft: "draft",
          mode: ChatInputMode.textFirst,
          size: config.size,
          pageChrome: config.pageChrome,
        );
        final loaded = cubit.state;
        if (loaded is! SessionDetailLoaded) fail("The session should be loaded.");
        final before = measure(tester: tester);

        /// The controls' heights on the frames between, each holding the gap.
        /// The transcript follows the card by its inset alone: its list is
        /// not rebuilt on the frames the card moves.
        Future<List<double>> expectGapHeld() async {
          final heights = <double>[];
          final lists = <Widget>[];
          for (var frame = 0; frame < 30; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            final now = measure(tester: tester);
            expect(now.gap, moreOrLessEquals(before.gap, epsilon: 0.01), reason: "frame $frame");
            heights.add(now.height);
            final list = tester.widget(find.byType(SessionDetailMessageList));
            if (!lists.any((shown) => identical(shown, list))) lists.add(list);
          }
          // Once for the new state; a leaving card's state catches up once more
          // after it has folded.
          expect(lists.length, lessThanOrEqualTo(2), reason: "The transcript rebuilt while the card moved.");
          return heights;
        }

        states.add(loaded.copyWith(pendingQuestions: [_question]));
        final arriving = await expectGapHeld();
        final arrived = measure(tester: tester).height;
        expect(arrived, greaterThan(before.height), reason: "The card has arrived.");
        bool between(double height) => height > before.height + 1 && height < arrived - 1;
        expect(arriving.where(between), isNotEmpty, reason: "The card grows into its room.");

        states.add(loaded);
        final leaving = await expectGapHeld();
        expect(measure(tester: tester).height, moreOrLessEquals(before.height), reason: "The card has gone.");
        expect(leaving.where(between), isNotEmpty, reason: "The card folds away.");
      });

      testWidgets("a permission sheet takes its card as it opens, and answering it moves nothing, $pane", (
        tester,
      ) async {
        final permissions = StreamController<SesoriPermissionAsked>.broadcast();
        addTearDown(permissions.close);
        when(() => cubit.permissionStream).thenAnswer((_) => permissions.stream);
        final states = await pumpSession(
          tester: tester,
          draft: "",
          mode: ChatInputMode.textFirst,
          size: config.size,
          pageChrome: config.pageChrome,
        );
        final loaded = cubit.state;
        if (loaded is! SessionDetailLoaded) fail("The session should be loaded.");
        var current = loaded.copyWith(pendingPermissions: const [_permission]);
        when(() => cubit.state).thenAnswer((_) => current);
        when(
          () => cubit.replyToPermission(requestId: "permission-1", sessionId: "session-1", reply: PermissionReply.once),
        ).thenAnswer((_) async {
          // As the cubit does, the request resolves before the reply is sent.
          current = loaded;
          states.add(current);
          return PermissionReplyResult.settled;
        });

        states.add(current);
        permissions.add(_permission);
        await tester.pumpAndSettle();
        expect(find.text("write_release_notes"), findsOneWidget);
        expect(find.byType(SessionDetailNeedsYouCard), findsNothing, reason: "The sheet offers the request.");
        final resting = newestRowBottom();

        await tester.tap(find.text("Allow"));
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(newestRowBottom(), resting, reason: "frame $frame");
        }
        expect(find.text("write_release_notes"), findsNothing);
        expect(find.byType(SessionDetailNeedsYouCard), findsNothing);
      });

      testWidgets("a turn ending as its request goes waits for the card to fold, $pane", (tester) async {
        final states = await pumpSession(
          tester: tester,
          draft: "",
          mode: ChatInputMode.textFirst,
          size: config.size,
          pageChrome: config.pageChrome,
        );
        final loaded = cubit.state;
        if (loaded is! SessionDetailLoaded) fail("The session should be loaded.");
        states.add(loaded.copyWith(pendingPermissions: const [_permission]));
        await tester.pumpAndSettle();
        expect(find.byType(SessionDetailNeedsYouCard), findsOneWidget);

        states.add(
          loaded.copyWith(
            messages: [
              ...transcript,
              const MessageWithParts(
                info: Message.user(
                  invocation: null,
                  handoff: null,
                  promptId: null,
                  id: "user-12",
                  sessionID: "session-1",
                  agent: null,
                  time: null,
                ),
                parts: [
                  MessagePart.text(id: "part-12", sessionID: "session-1", messageID: "user-12", text: "Prompt 12"),
                ],
              ),
            ],
          ),
        );
        final prompt12 = find.text("Prompt 12", skipOffstage: false);
        for (var frame = 0; frame < 12; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(prompt12, findsNothing, reason: "frame $frame");
        }
        await tester.pump(const Duration(milliseconds: 50));
        expect(prompt12, findsWidgets, reason: "The turn's change follows the fold.");
        await tester.pumpAndSettle();
      });
    });

    group("a send with the keyboard down", () {
      final composerBox = find.descendant(
        of: find.byType(PromptInput),
        matching: find.byWidgetPredicate(
          (widget) => widget is AnimatedSize && widget.alignment == Alignment.bottomCenter,
        ),
      );
      // The layout the send left is fading out, which finders treat as offstage.
      final typingSurface = find.ancestor(
        of: find.byType(EditableText, skipOffstage: false),
        matching: find.byWidgetPredicate((widget) {
          if (widget is! DecoratedBox) return false;
          final decoration = widget.decoration;
          return decoration is BoxDecoration && decoration.boxShadow != null;
        }, skipOffstage: false),
      );
      Clip composerClip(WidgetTester tester) => tester
          .widget<ClipRRect>(find.ancestor(of: composerBox.last, matching: find.byType(ClipRRect)).first)
          .clipBehavior;
      double restingRow(WidgetTester tester) => tester.getBottomLeft(find.text("Prompt 11")).dy;

      void stubSentRow({required StreamController<SessionDetailState> states, required String text}) {
        when(
          () => cubit.sendMessage(
            text: any(named: "text"),
            command: any(named: "command"),
            inputMode: any(named: "inputMode"),
            attachments: any(named: "attachments"),
          ),
        ).thenAnswer((_) async {
          final current = cubit.state;
          if (current is! SessionDetailLoaded) return;
          promptSent.add(null);
          states.add(
            current.copyWith(
              localSend: LocalSendPhase.sending(
                submission: QueuedSessionSubmission.text(
                  missingAttachmentCount: 0,
                  promptId: "prompt-1",
                  text: text,
                  inputMode: ComposerInputMode.typed,
                  attachments: const [],
                  agent: "coder",
                  agentModel: null,
                  fastMode: false,
                ),
              ),
            ),
          );
        });
      }

      Future<StreamController<SessionDetailState>> pumpPhone({required WidgetTester tester, required String draft}) =>
          pumpSession(
            tester: tester,
            draft: draft,
            mode: ChatInputMode.voiceFirst,
            size: const Size(393, 852),
            pageChrome: null,
          );

      /// The row above the send's follows the composer down as the send's row
      /// pushes it up, so it only ever moves the one way, and stops with the rise.
      Future<void> expectOneMotion({required WidgetTester tester}) async {
        final startHeight = measure(tester: tester).height;
        final positions = [restingRow(tester)];
        var cutSurface = false;
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          positions.add(restingRow(tester));
          if (frame == 1) expect(measure(tester: tester).height, lessThan(startHeight), reason: "It closes at once.");
          if (typingSurface.evaluate().isEmpty) continue;
          if (tester.getTopLeft(typingSurface.first).dy < tester.getTopLeft(composerBox.last).dy - 0.01) {
            cutSurface = true;
            expect(composerClip(tester), isNot(Clip.none), reason: "Frame $frame must cut what stands above the box.");
          }
        }

        final direction = (positions.last - positions.first).sign;
        for (final (index, position) in positions.indexed.skip(1)) {
          final step = (position - positions[index - 1]) * direction;
          expect(step, greaterThanOrEqualTo(-0.01), reason: "Frame $index reverses the motion.");
        }
        // The rise takes 200 ms from the second frame; nothing moves after it.
        for (final position in positions.skip(15)) {
          expect(position, moreOrLessEquals(positions.last, epsilon: 0.01), reason: "The row moved after the rise.");
        }
        expect(cutSurface, isTrue, reason: "The layout the send left stands above the closing box.");
        expect(composerClip(tester), Clip.none, reason: "A settled composer paints its shadow in full.");
      }

      for (final (label, draft) in const [("a grown draft", sixLines), ("a one-line draft", "draft")]) {
        testWidgets("makes the rise and the shrink one motion with $label", (tester) async {
          final states = await pumpPhone(tester: tester, draft: draft);
          stubSentRow(states: states, text: draft);

          await tester.tap(find.byIcon(TablerRegular.arrow_up));
          await expectOneMotion(tester: tester);
        });

        testWidgets("lands at once with $label under reduced motion", (tester) async {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            disableAnimations: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
          final states = await pumpPhone(tester: tester, draft: draft);
          stubSentRow(states: states, text: draft);

          await tester.tap(find.byIcon(TablerRegular.arrow_up));
          await tester.pump(const Duration(milliseconds: 16));
          final landed = (height: measure(tester: tester).height, row: restingRow(tester));
          await tester.pumpAndSettle();

          expect(measure(tester: tester).height, landed.height);
          expect(restingRow(tester), landed.row);
        });
      }

      testWidgets("moves the rows of a far send only with its glide and the composer", (tester) async {
        final states = await pumpPhone(tester: tester, draft: "draft");
        final loaded = cubit.state;
        if (loaded is! SessionDetailLoaded) fail("The session should be loaded.");
        final long = loaded.copyWith(
          messages: [
            for (var i = 0; i < 80; i++)
              MessageWithParts(
                info: Message.user(
                  invocation: null,
                  handoff: null,
                  promptId: null,
                  id: "long-$i",
                  sessionID: "session-1",
                  agent: null,
                  time: null,
                ),
                parts: [
                  MessagePart.text(id: "long-part-$i", sessionID: "session-1", messageID: "long-$i", text: "Prompt $i"),
                ],
              ),
          ],
        );
        when(() => cubit.state).thenReturn(long);
        states.add(long);
        await tester.pumpAndSettle();
        stubSentRow(states: states, text: "draft");
        final position = tester
            .state<ScrollableState>(
              find.descendant(of: find.byType(SessionDetailMessageList), matching: find.byType(Scrollable)).first,
            )
            .position;
        position.jumpTo(2500);
        await tester.pumpAndSettle();

        final controls = find.ancestor(of: find.byType(PromptInput), matching: find.byType(PregoPageHaloLayer));
        Map<String, double> rows() => {
          for (final element in find.textContaining(RegExp(r"^Prompt \d+$")).evaluate())
            if (element.renderObject case final RenderBox box when box.hasSize)
              switch (element.widget) {
                Text(:final textSpan?) => textSpan.toPlainText(),
                _ => fail("A row's words are rich text."),
              }: box
                  .localToGlobal(Offset.zero)
                  .dy,
        };

        await tester.tap(find.byIcon(TablerRegular.arrow_up));
        var rowsBefore = rows();
        var composerBefore = tester.getTopLeft(controls).dy;
        var pixelsBefore = position.pixels;
        var frames = 0;
        while (true) {
          await tester.pump(const Duration(milliseconds: 16));
          // The sent row adds its own eased rise from here, and no step.
          final riseAllowance = find.text("draft").evaluate().isEmpty ? 0.01 : 7.0;
          if (position.pixels == 0 && riseAllowance > 1) break;
          final rowsNow = rows();
          final composerNow = tester.getTopLeft(controls).dy;
          final expected = composerNow - composerBefore + position.pixels - pixelsBefore;
          for (final MapEntry(key: row, value: y) in rowsNow.entries) {
            final before = rowsBefore[row];
            if (before == null) continue;
            expect(y - before, moreOrLessEquals(expected, epsilon: riseAllowance), reason: "$row on frame $frames");
          }
          rowsBefore = rowsNow;
          composerBefore = composerNow;
          pixelsBefore = position.pixels;
          frames++;
          if (frames > 600) fail("The list never returned to its latest message.");
        }

        expect(frames, greaterThan(8), reason: "The glide carried the list most of the way.");
      });

      testWidgets("eases back open without a step when tapping to type during the close", (tester) async {
        final states = await pumpPhone(tester: tester, draft: "draft");
        stubSentRow(states: states, text: "draft");
        await tester.tap(find.byIcon(TablerRegular.arrow_up));
        for (var frame = 0; frame < 6; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }

        await tester.tap(find.byIcon(TablerRegular.keyboard));
        await tester.pump(const Duration(milliseconds: 16));
        final heights = [measure(tester: tester).height];
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          heights.add(measure(tester: tester).height);
        }

        var largest = 0.0;
        for (final (index, height) in heights.indexed.skip(1)) {
          final step = height - heights[index - 1];
          expect(step, greaterThanOrEqualTo(-0.01), reason: "Frame $index closes again.");
          if (index > 2) expect(step, lessThanOrEqualTo(largest + 0.01), reason: "Frame $index steps.");
          if (step > largest) largest = step;
        }
      });

      testWidgets("makes them one motion when dictating more onto a draft", (tester) async {
        when(() => voiceTranscriptionService.start(session: voiceSession)).thenAnswer((_) async {});
        when(
          () => voiceTranscriptionService.amplitudeStream(session: voiceSession),
        ).thenAnswer((_) => const Stream<double>.empty());
        final transcript = Completer<String>();
        when(
          () => voiceTranscriptionService.stopAndTranscribe(session: voiceSession),
        ).thenAnswer((_) => core_testing.afterRecordingResultOf(transcript: transcript.future));
        final states = await pumpPhone(tester: tester, draft: "draft");
        stubSentRow(states: states, text: "draft and more");

        final gesture = await tester.startGesture(tester.getCenter(find.text("Hold to talk more")));
        await tester.pump(const Duration(milliseconds: 250));
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 400));
        transcript.complete("and more");
        await expectOneMotion(tester: tester);
      });

      testWidgets("leaves clearing the text alone: the box holds through the fade", (tester) async {
        await pumpPhone(tester: tester, draft: "draft");
        final startHeight = measure(tester: tester).height;

        tester.widget<EditableText>(find.byType(EditableText)).controller.text = "";
        for (var frame = 0; frame < 14; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(measure(tester: tester).height, startHeight, reason: "frame $frame");
          expect(composerClip(tester), Clip.none, reason: "frame $frame");
        }
        await tester.pumpAndSettle();

        expect(measure(tester: tester).height, lessThan(startHeight));
      });
    });

    testWidgets("the first frame already clears the composer", (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const [], messages: transcript);
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);

      await tester.pumpWidget(_buildApp(cubit: cubit));

      final firstFrame = measure(tester: tester).gap;
      await tester.pumpAndSettle();
      expect(firstFrame, measure(tester: tester).gap);
    });
  });

  group("failed send actions", () {
    const failedPrompt = QueuedSessionSubmission.text(
      missingAttachmentCount: 0,
      promptId: "prompt-1",
      text: "Failed prompt",
      inputMode: ComposerInputMode.typed,
      attachments: [],
      agent: "coder",
      agentModel: null,
      fastMode: false,
    );

    Future<void> pumpFailed(
      WidgetTester tester, {
      required PromptSendFailure failure,
      required SessionInteractionState interaction,
    }) async {
      final state = _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(
        localSend: LocalSendPhase.failed(submission: failedPrompt, failure: failure),
        interaction: interaction,
      );
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
      await tester.pumpWidget(_buildApp(cubit: cubit));
      await tester.pump();
    }

    testWidgets("a lost response offers Retry without Remove", (tester) async {
      await pumpFailed(
        tester,
        failure: const PromptSendFailure.uncertain(mayHaveArrived: false),
        interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
      );

      expect(find.text("Couldn’t send"), findsOneWidget);
      expect(find.text("Retry"), findsOneWidget);
      expect(find.text("Remove"), findsNothing);
    });

    testWidgets("a blocked harness hides Retry but keeps Remove", (tester) async {
      await pumpFailed(
        tester,
        failure: const PromptSendFailure.rejected(reason: null),
        interaction: const SessionInteractionState.blocked(
          reason: SessionInteractionBlockedReason.authenticationRequired,
          displayName: "Claude Code",
          actionHint: null,
          refreshError: null,
        ),
      );

      expect(find.text("Couldn’t send"), findsOneWidget);
      expect(find.text("Retry"), findsNothing);
      await tester.tap(find.text("Remove"));
      verify(() => cubit.removeFailedSend(promptId: "prompt-1")).called(1);
    });
  });

  group("side questions", () {
    final opened =
        <({String pluginId, SideQuestionAvailability availability, bool isArchived, String? initialQuestion})>[];
    void openSideChat({
      required BuildContext context,
      required String sessionId,
      required String pluginId,
      required SideQuestionAvailability availability,
      required bool isArchived,
      required String? initialQuestion,
    }) => opened.add(
      (pluginId: pluginId, availability: availability, isArchived: isArchived, initialQuestion: initialQuestion),
    );

    setUp(opened.clear);

    final sideQuestionButton = find.byKey(ComposerOptionsAccordion.sideQuestionButtonKey);

    Future<void> pumpComposer(WidgetTester tester, {required SessionDetailLoaded state}) async {
      when(() => cubit.state).thenReturn(state);
      await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ComposerOptionsAccordion),
          matching: find.byIcon(TablerRegular.chevron_right),
        ),
      );
      await tester.pumpAndSettle();
    }

    SessionDetailLoaded withSideQuestions(SideQuestionAvailability availability) =>
        _loadedState(pendingQuestions: const [], pendingPermissions: const []).copyWith(sideQuestions: availability);

    testWidgets("the composer's side-question action opens the side chat", (tester) async {
      await pumpComposer(tester, state: withSideQuestions(SideQuestionAvailability.available));

      await tester.tap(sideQuestionButton);
      await tester.pumpAndSettle();

      expect(opened, [
        (
          pluginId: "opencode",
          availability: SideQuestionAvailability.available,
          isArchived: false,
          initialQuestion: null,
        ),
      ]);
    });

    testWidgets("an old bridge answers the tap with why", (tester) async {
      await pumpComposer(tester, state: withSideQuestions(SideQuestionAvailability.bridgeUpdateRequired));

      await tester.tap(sideQuestionButton);
      await tester.pump();

      expect(find.text("Update Sesori on this computer to ask side questions."), findsOneWidget);
      expect(opened, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });

    testWidgets("a harness without side questions answers the tap with why", (tester) async {
      await pumpComposer(tester, state: withSideQuestions(SideQuestionAvailability.harnessUnsupported));

      await tester.tap(sideQuestionButton);
      await tester.pump();

      expect(find.text("OpenCode can't answer side questions in Sesori yet."), findsOneWidget);
      expect(opened, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });

    testWidgets("the action holds its place disabled until availability is known", (tester) async {
      await pumpComposer(tester, state: withSideQuestions(SideQuestionAvailability.unresolved));

      final tappable = tester.widget<PregoTappable>(
        find.descendant(of: sideQuestionButton, matching: find.byType(PregoTappable)),
      );
      expect(tappable.onTap, isNull);
    });

    testWidgets("a sub-agent session offers no side questions", (tester) async {
      final state = withSideQuestions(
        SideQuestionAvailability.available,
      ).copyWith(session: testConstSession.copyWith(parentID: "parent-session"));
      await pumpComposer(tester, state: state);

      expect(sideQuestionButton, findsNothing);
    });

    group("typed with /btw", () {
      // ignore: deprecated_member_use, the composer chip is still a GlassChip
      final strip = find.widgetWithText(GlassChip, "Side question");
      double borderOpacity(WidgetTester tester) => tester
          .widget<AnimatedOpacity>(
            // The nearest fade is the border's own.
            find
                .ancestor(of: find.byKey(PromptInput.sideQuestionBorderKey), matching: find.byType(AnimatedOpacity))
                .first,
          )
          .opacity;

      SessionDetailLoaded asking() => withSideQuestions(
        SideQuestionAvailability.available,
      ).copyWith(composerMode: const SessionComposerMode.sideQuestion());

      testWidgets("the composer shows the side-question strip and border, and the strip's x leaves", (tester) async {
        when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: "why so slow?"));
        when(() => cubit.state).thenReturn(asking());
        await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
        await tester.pumpAndSettle();

        expect(strip, findsOneWidget);
        expect(borderOpacity(tester), 1);

        await tester.tap(find.descendant(of: strip, matching: find.byIcon(TablerRegular.x)));
        verify(cubit.leaveSideQuestion).called(1);
      });

      for (final (name, state) in [
        ("side question", asking),
        (
          "staged command",
          () => withSideQuestions(SideQuestionAvailability.available).copyWith(stagedCommand: testCommandInfo()),
        ),
      ]) {
        testWidgets("the $name chip's x keeps the keyboard up", (tester) async {
          when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: "why so slow?"));
          when(() => cubit.state).thenReturn(state());
          await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(EditableText));
          await tester.pump();
          expect(composerFocus(tester).hasFocus, isTrue);

          // ignore: deprecated_member_use, the composer chip is still a GlassChip
          await tester.tap(find.descendant(of: find.byType(GlassChip), matching: find.byIcon(TablerRegular.x)));
          await tester.pump();

          expect(composerFocus(tester).hasFocus, isTrue);
        });
      }

      testWidgets("a normal composer has neither", (tester) async {
        when(() => cubit.state).thenReturn(withSideQuestions(SideQuestionAvailability.available));
        await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
        await tester.pumpAndSettle();
        await enterTypingMode(tester);

        expect(strip, findsNothing);
        expect(borderOpacity(tester), 0);
      });

      testWidgets("send asks the question in a new side chat instead of the session", (tester) async {
        when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: "why so slow?"));
        when(cubit.submitSideQuestion).thenReturn("why so slow?");
        when(() => cubit.state).thenReturn(asking());
        await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
        await tester.pumpAndSettle();

        expect(opened, [
          (
            pluginId: "opencode",
            availability: SideQuestionAvailability.available,
            isArchived: false,
            initialQuestion: "why so slow?",
          ),
        ]);
        verifyNever(
          () => cubit.sendMessage(
            text: any(named: "text"),
            command: any(named: "command"),
            inputMode: any(named: "inputMode"),
            attachments: any(named: "attachments"),
          ),
        );
      });

      testWidgets("the composer keeps its height as the side chat takes the question", (tester) async {
        final states = StreamController<SessionDetailState>();
        addTearDown(states.close);
        whenListen(cubit, states.stream, initialState: asking());
        when(() => cubit.composerDraft).thenReturn(ComposerDraft.typed(text: "why so slow?"));
        when(cubit.submitSideQuestion).thenReturn("why so slow?");
        when(() => cubit.state).thenReturn(asking());
        await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(EditableText));
        await tester.pumpAndSettle();
        final height = tester.getSize(find.byType(PromptInput)).height;

        await tester.tap(find.byIcon(TablerRegular.arrow_up).last);
        final normal = withSideQuestions(SideQuestionAvailability.available);
        when(() => cubit.state).thenReturn(normal);
        states.add(normal);
        await tester.pump();
        // The sheet's field takes the focus.
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();

        expect(tester.getSize(find.byType(PromptInput)).height, height);
      });

      Future<CommandPicker> openPicker(WidgetTester tester, {required SideQuestionAvailability availability}) async {
        await pumpComposer(tester, state: withSideQuestions(availability));
        await tester.tap(find.byIcon(TablerRegular.slash));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        return tester.widget<CommandPicker>(find.byType(CommandPicker));
      }

      testWidgets("the / picker offers /btw on a session that asks side questions", (tester) async {
        final picker = await openPicker(tester, availability: SideQuestionAvailability.available);

        switch (picker.onSideQuestion) {
          case final onSideQuestion?:
            onSideQuestion();
          case null:
            fail("the picker offers no /btw row");
        }
        await tester.pumpAndSettle();
        verify(cubit.startSideQuestion).called(1);
      });

      testWidgets("the / picker offers no /btw where side questions can't be asked", (tester) async {
        final picker = await openPicker(tester, availability: SideQuestionAvailability.harnessUnsupported);

        expect(picker.onSideQuestion, isNull);
      });

      testWidgets("the / picker offers no /btw while editing a message", (tester) async {
        await pumpComposer(
          tester,
          state: withSideQuestions(SideQuestionAvailability.available).copyWith(
            composerMode: const SessionComposerMode.editing(
              messageId: "m1",
              phase: SessionEditPhase.composing,
              leftOutCount: 0,
            ),
          ),
        );
        await tester.tap(find.byIcon(TablerRegular.slash));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(tester.widget<CommandPicker>(find.byType(CommandPicker)).onSideQuestion, isNull);
      });
    });

    group("archived", () {
      final link = find.byKey(SessionDetailArchivedNotice.sideChatsLinkKey);

      SessionDetailLoaded archived({required int sideChatCount}) => withSideQuestions(
        SideQuestionAvailability.available,
      ).copyWith(isArchived: true, archivedSideChatCount: sideChatCount);

      testWidgets("links its side chats and opens them read-only", (tester) async {
        when(() => cubit.state).thenReturn(archived(sideChatCount: 2));
        await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
        await tester.pumpAndSettle();

        expect(link, findsOneWidget);
        await tester.tap(find.text("Side chats (2)"));
        await tester.pumpAndSettle();

        expect(opened, [
          (
            pluginId: "opencode",
            availability: SideQuestionAvailability.available,
            isArchived: true,
            initialQuestion: null,
          ),
        ]);
      });

      testWidgets("shows no link without side chats", (tester) async {
        when(() => cubit.state).thenReturn(archived(sideChatCount: 0));
        await tester.pumpWidget(_buildApp(cubit: cubit, openSideChat: openSideChat));
        await tester.pumpAndSettle();

        expect(find.byType(SessionDetailArchivedNotice), findsOneWidget);
        expect(link, findsNothing);
      });

      testWidgets("shows no link where the shell has no side chat", (tester) async {
        when(() => cubit.state).thenReturn(archived(sideChatCount: 2));
        await tester.pumpWidget(_buildApp(cubit: cubit));
        await tester.pumpAndSettle();

        expect(link, findsNothing);
      });
    });
  });

  group("Jump to latest beside a tall draft", () {
    const jumpToLatest = Key("session-detail-jump-to-latest");

    // The test font's square letters wrap where the app's do not.
    // Last in this file: a loaded font stays, and a test above reads pixels
    // drawn with the test font.
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in const ["Regular", "Medium", "Bold"]) {
        font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
      }
      await font.load();
    });

    /// Opens a long chat on [screen] and scrolls into its history, ready to type.
    Future<void> openHistory({
      required WidgetTester tester,
      required Size screen,
      required FakeViewPadding safeArea,
      required double keyboard,
      required double textScale,
      required bool underTabBar,
    }) async {
      tester.view
        ..physicalSize = screen
        ..devicePixelRatio = 1
        ..viewPadding = safeArea
        ..padding = keyboard > 0 ? FakeViewPadding(top: safeArea.top) : safeArea
        ..viewInsets = FakeViewPadding(bottom: keyboard);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final state = _loadedState(
        pendingQuestions: const [],
        pendingPermissions: const [],
        messages: [
          for (var index = 0; index < 40; index++)
            MessageWithParts(
              info: Message.user(
                invocation: null,
                handoff: null,
                promptId: null,
                id: "user-$index",
                sessionID: "session-1",
                agent: null,
                time: null,
              ),
              parts: [
                MessagePart.text(
                  id: "user-$index-text",
                  sessionID: "session-1",
                  messageID: "user-$index",
                  text: "Message $index",
                ),
              ],
            ),
        ],
      );
      when(() => cubit.state).thenReturn(state);
      whenListen(cubit, const Stream<SessionDetailState>.empty(), initialState: state);
      await tester.pumpWidget(_buildApp(cubit: cubit, underTabBar: underTabBar, inSesoriChat: underTabBar));
      await tester.pumpAndSettle();
      await tester.dragFrom(Offset(screen.width / 2, safeArea.top + 90), const Offset(0, 180));
      await tester.pumpAndSettle();
      await enterTypingMode(tester);
    }

    Future<void> draft({required WidgetTester tester, required int lines}) async {
      await tester.enterText(find.byType(EditableText), List.filled(lines, "Bake").join("\n"));
      // Would time out if the pill came and went at the limit.
      await tester.pumpAndSettle();
    }

    void expectWholePillTappable({required String reason}) {
      for (final edge in const [Alignment(0, -0.95), Alignment.center, Alignment(0, 0.95)]) {
        expect(find.byKey(jumpToLatest).hitTestable(at: edge), findsOneWidget, reason: "$reason at $edge");
      }
    }

    const small = FakeViewPadding(top: 20);
    const large = FakeViewPadding(top: 62, bottom: 34);
    // The most draft lines, of the composer's six, that leave the pill room at
    // each text size.
    for (final (name, screen, safeArea, keyboard, underTabBar, roomUpTo) in const [
      ("320x640", Size(320, 640), FakeViewPadding(top: 24), 0.0, false, [(1.0, 6), (1.35, 6), (2.0, 6), (3.12, 4)]),
      ("375x667", Size(375, 667), small, 0.0, false, [(1.0, 6), (1.35, 6), (2.0, 6), (3.12, 5)]),
      ("375x667 with the keyboard", Size(375, 667), small, 260.0, false, [(1.0, 6), (1.35, 4), (2.0, 2), (3.12, 1)]),
      ("375x667 with the tab bar", Size(375, 667), small, 0.0, true, [(1.0, 6), (1.35, 6), (2.0, 6), (3.12, 3)]),
      ("402x874", Size(402, 874), large, 0.0, false, [(1.0, 6), (1.35, 6), (2.0, 6), (3.12, 6)]),
      ("402x874 with the keyboard", Size(402, 874), large, 336.0, false, [(1.0, 6), (1.35, 6), (2.0, 5), (3.12, 2)]),
      ("402x874 with the tab bar", Size(402, 874), large, 0.0, true, [(1.0, 6), (1.35, 6), (2.0, 6), (3.12, 5)]),
    ]) {
      for (final (textScale, mostLines) in roomUpTo) {
        testWidgets("shows whole or not at all on $name at text size $textScale", (tester) async {
          await openHistory(
            tester: tester,
            screen: screen,
            safeArea: safeArea,
            keyboard: keyboard,
            textScale: textScale,
            underTabBar: underTabBar,
          );
          for (var lines = 1; lines <= 6; lines++) {
            await draft(tester: tester, lines: lines);
            if (lines <= mostLines) {
              expectWholePillTappable(reason: "$lines lines");
            } else {
              expect(find.byKey(jumpToLatest), findsNothing, reason: "$lines lines");
            }
          }
        });
      }
    }

    testWidgets("comes back when the keyboard closes, and still jumps", (tester) async {
      await openHistory(
        tester: tester,
        screen: const Size(375, 667),
        safeArea: small,
        keyboard: 260,
        textScale: 1.35,
        underTabBar: false,
      );
      await draft(tester: tester, lines: 6);
      expect(find.byKey(jumpToLatest), findsNothing);

      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expectWholePillTappable(reason: "keyboard closed");

      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(find.byKey(jumpToLatest), findsNothing);

      await draft(tester: tester, lines: 1);
      await tester.tap(find.byKey(jumpToLatest));
      await tester.pumpAndSettle();
      expect(find.byKey(jumpToLatest), findsNothing);
      expect(find.text("Message 39").hitTestable(), findsOneWidget);
    });
  });
}

Uint8List? _bytesOf(ComposerAttachment? attachment) => switch (attachment) {
  ComposerImageAttachment(:final bytes) || ComposerFileAttachment(:final bytes) => bytes,
  ComposerHostFileAttachment() || null => null,
};
