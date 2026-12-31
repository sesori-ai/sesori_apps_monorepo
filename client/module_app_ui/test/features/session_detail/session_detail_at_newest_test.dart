import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_sticky_prompt_overlay.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

class _MockMessageImageRepository() extends Mock implements MessageImageRepository;

class _MockSessionRepository() extends Mock implements SessionRepository;

class _StubConnectionOverlayCubit() extends Cubit<ConnectionOverlayState> implements ConnectionOverlayCubit {
  this : super(const ConnectionOverlayState.hidden(connected: true));

  @override
  void reconnect() {}
}

/// The whole session page without a composer, so these tests hold whatever the
/// page puts around the transcript.
Widget _buildApp({required SessionDetailCubit cubit}) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: "/",
        builder: (context, state) => BlocProvider<SessionDetailCubit>.value(
          value: cubit,
          child: SessionDetailPresentationScope(
            returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
            openHarnessSettings: () {},
            openBridgeSettings: () {},
            openSideChat: null,
            messageImageRepository: _MockMessageImageRepository.new,
            sessionRepository: _MockSessionRepository.new,
            createPendingPageCubit: ({required requestId, required sessionId}) =>
                throw StateError("Unused fixture page"),
            createPendingFormCubit: ({required computer, required requestId, required sessionId}) =>
                throw UnimplementedError("Forms are not under test"),
            createFilePreviewCubit: ({required reference}) =>
                throw UnimplementedError("File previews are not under test"),
            createExternalActionCubit: ({required computer, required requestId, required sessionId}) =>
                throw UnimplementedError("External actions are not under test"),
            openExternalLink: ({required url, required mode}) async => false,
            openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
            child: SessionDetailBody(
              projectId: "project-1",
              sessionId: "session-1",
              sessionTitle: "Session",
              readOnly: false,
              banner: null,
              onBack: context.pop,
              pageChrome: null,
              menuEntriesBuilder: null,
              bottomControlsBuilder: null,
            ),
          ),
        ),
      ),
    ],
  );

  return MultiBlocProvider(
    providers: [
      BlocProvider<ConnectionOverlayCubit>(create: (_) => _StubConnectionOverlayCubit()),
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

SessionDetailLoaded _loadedState({required List<MessageWithParts> messages}) {
  final provider = testProviderListResponse().items.first;
  return SessionDetailLoaded(
    interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
    messages: messages,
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
    supportsPromptAttachments: true,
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
    availableProviders: [provider],
    availableCommands: const [],
    selectedAgent: "coder",
    selectedAgentModel: AgentModel(providerID: provider.id, modelID: "model-1", variant: null),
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

MessageWithParts _message({required String id, required bool user, required String text}) => MessageWithParts(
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

/// What a chat at its newest message does: it must not change when the page
/// learns to show older parts of the chat.
void main() {
  late _MockSessionDetailCubit cubit;
  late StreamController<SessionDetailState> states;
  late StreamController<void> promptSent;

  final turns = [
    for (var turn = 0; turn < 12; turn++) ...[
      _message(id: "u$turn", user: true, text: "Prompt $turn"),
      _message(id: "a$turn", user: false, text: List.generate(12, (line) => "Answer $turn.$line").join("\n\n")),
    ],
  ];
  final loaded = _loadedState(messages: turns);
  final jumpToLatest = find.byKey(const Key("session-detail-jump-to-latest"));

  setUp(() {
    cubit = _MockSessionDetailCubit();
    states = StreamController<SessionDetailState>.broadcast();
    promptSent = StreamController<void>.broadcast();
    addTearDown(states.close);
    addTearDown(promptSent.close);
    when(() => cubit.questionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.permissionStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.noticeStream).thenAnswer((_) => const Stream.empty());
    when(() => cubit.promptSentStream).thenAnswer((_) => promptSent.stream);
    when(() => cubit.isRouteVisible).thenReturn(true);
    when(cubit.checkHarnessSetup).thenAnswer((_) async {});
    whenListen(cubit, states.stream, initialState: loaded);
  });

  ScrollPosition position(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(const Key("session-detail-message-list-view")),
          matching: find.byType(Scrollable),
        ),
      )
      .position;
  Finder text(String text) => find.descendant(
    of: find.byType(SessionDetailMessageList),
    matching: find.text(text, findRichText: true),
  );
  Set<String> pinned(WidgetTester tester) => {
    for (final pin
        in tester
            .renderObject<RenderTranscriptStickyPrompts>(find.byType(TranscriptStickyPromptOverlay))
            .stickyLayout
            .pinned)
      pin.openerId,
  };

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(_buildApp(cubit: cubit));
    await tester.pumpAndSettle();
  }

  Future<void> show(WidgetTester tester, {required SessionDetailState state}) async {
    states.add(state);
    await tester.pump();
    await tester.pumpAndSettle();
  }

  /// Scrolls back until the line "Answer 5.6" sits in the page, and says where.
  Future<double> scrollBack(WidgetTester tester) async {
    final line = text("Answer 5.6");
    for (var jumps = 0; line.evaluate().isEmpty && jumps < 40; jumps++) {
      position(tester).jumpTo(position(tester).pixels + 200);
      await tester.pumpAndSettle();
    }
    expect(line, findsOneWidget);
    position(tester).jumpTo(position(tester).pixels + 160 - tester.getTopLeft(line).dy);
    await tester.pumpAndSettle();
    return tester.getTopLeft(line).dy;
  }

  final reply = _message(id: "late", user: false, text: "Late reply");

  testWidgets("a live reply joins at the foot and the page follows it", (tester) async {
    await open(tester);
    expect(text("Answer 11.11"), findsOneWidget);
    expect(position(tester).pixels, position(tester).minScrollExtent);
    expect(jumpToLatest, findsNothing);

    await show(tester, state: loaded.copyWith(messages: [...turns, reply]));
    expect(text("Late reply"), findsOneWidget);
    expect(position(tester).pixels, position(tester).minScrollExtent);

    final grown = _message(id: "late", user: false, text: "Late reply\n\nand its last line");
    await show(tester, state: loaded.copyWith(messages: [...turns, grown]));
    expect(text("and its last line"), findsOneWidget);
    expect(position(tester).pixels, position(tester).minScrollExtent);
    expect(jumpToLatest, findsNothing);
  });

  testWidgets("a live reply never moves a reader who scrolled back, and Jump to latest shows it", (tester) async {
    await open(tester);
    final top = await scrollBack(tester);

    await show(tester, state: loaded.copyWith(messages: [...turns, reply]));
    expect(tester.getTopLeft(text("Answer 5.6")).dy, top);
    expect(text("Late reply"), findsNothing);

    await tester.tap(jumpToLatest);
    await tester.pumpAndSettle();
    expect(text("Late reply"), findsOneWidget);
    expect(position(tester).pixels, position(tester).minScrollExtent);
    expect(jumpToLatest, findsNothing);
  });

  testWidgets("sending returns a reader who scrolled back to the prompt at the foot", (tester) async {
    await open(tester);
    await scrollBack(tester);

    promptSent.add(null);
    await show(
      tester,
      state: loaded.copyWith(
        messages: [
          ...turns,
          _message(id: "sent", user: true, text: "Bake two more"),
        ],
      ),
    );
    expect(text("Bake two more"), findsOneWidget);
    expect(position(tester).pixels, position(tester).minScrollExtent);
    expect(jumpToLatest, findsNothing);
  });

  testWidgets("the prompt of the turn on screen pins, at the foot and scrolled back", (tester) async {
    await open(tester);
    expect(pinned(tester), {"u10"}, reason: "the last prompt is on screen itself");

    await scrollBack(tester);
    expect(pinned(tester), {"u5"});
  });

  for (final scrolledBack in [false, true]) {
    testWidgets("coming back from the background refreshes in place (scrolled back: $scrolledBack)", (tester) async {
      await open(tester);
      final top = scrolledBack ? await scrollBack(tester) : null;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      states.add(loaded.copyWith(isRefreshing: true));
      // Its spinner never settles.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      if (top != null) expect(tester.getTopLeft(text("Answer 5.6")).dy, top);
      await show(tester, state: loaded.copyWith(messages: [...turns, reply]));

      if (top == null) {
        expect(text("Late reply"), findsOneWidget);
        expect(position(tester).pixels, position(tester).minScrollExtent);
      } else {
        expect(tester.getTopLeft(text("Answer 5.6")).dy, top);
        await tester.tap(jumpToLatest);
        await tester.pumpAndSettle();
        expect(text("Late reply"), findsOneWidget);
      }
    });
  }
}
