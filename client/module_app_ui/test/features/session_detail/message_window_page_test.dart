import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/message_window_transcript.dart";
import "package:sesori_app_ui/src/features/session_prompts/session_prompts_view.dart";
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
Widget _buildApp({required SessionDetailCubit cubit, required SessionRepository repository}) {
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
            sessionRepository: () => repository,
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

SessionDetailLoaded _loadedState({
  required List<MessageWithParts> messages,
  required List<SessionPromptIndexEntry> promptIndex,
}) {
  final provider = testProviderListResponse().items.first;
  return SessionDetailLoaded(
    interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
    messages: messages,
    launchHandoff: null,
    olderMessagesCursor: 400,
    userMessagesBeforeOldest: null,
    promptBeforeOldest: null,
    promptIndex: promptIndex,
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

/// Turn [turn] of a history whose prompts sit at every tenth `seq`.
List<MessageWithParts> _turn(int turn) => [
  _message(id: "u$turn", user: true, text: "Prompt $turn"),
  _message(id: "a$turn", user: false, text: List.generate(12, (line) => "Answer $turn.$line").join("\n\n")),
];

/// Turns [from] to [to] of a history that ends with turn 51.
SessionMessageWindowAvailable _window({required int from, required int to}) => SessionMessageWindowAvailable(
  messages: [for (var turn = from; turn <= to; turn++) ..._turn(turn)],
  olderCursor: from == 0 ? null : from * 10,
  newerCursor: to == 51 ? null : to * 10 + 1,
  promptBefore: const SessionPromptBefore.none(),
);

void main() {
  setUpAll(() => registerFallbackValue(const OnlyComputer(bridgeId: null)));

  setUpAll(() => registerFallbackValue(const SessionMessageWindowPosition.around(seq: 0)));

  late _MockSessionDetailCubit cubit;
  late _MockSessionRepository repository;
  late StreamController<SessionDetailState> states;
  late StreamController<void> promptSent;

  /// The page below the window, which overlaps it by its last message.
  late Completer<SessionMessageWindowResult> newerPage;

  // The loaded page starts at turn 40; the history goes back to turn 0.
  final newest = [for (var turn = 40; turn <= 51; turn++) ..._turn(turn)];
  final loaded = _loadedState(
    messages: newest,
    promptIndex: [
      for (var turn = 0; turn <= 51; turn++)
        SessionPromptIndexEntry.opener(
          messageId: "u$turn",
          seq: turn * 10,
          number: turn + 1,
          createdAt: null,
          preview: "Prompt $turn",
          invocation: null,
        ),
    ],
  );
  final jumpToLatest = find.byKey(const Key("session-detail-jump-to-latest"));
  final window = find.byType(MessageWindowTranscript);
  final prompts = find.byType(SessionPromptsView);
  final reply = _message(id: "late", user: false, text: "Late reply");

  void onWindow(SessionMessageWindowPosition position, SessionMessageWindowResult result) => when(
    () => repository.getMessageWindow(
      computer: any(named: "computer"),
      sessionId: "session-1",
      position: position,
      limit: any(named: "limit"),
    ),
  ).thenAnswer((_) async => result);

  setUp(() {
    cubit = _MockSessionDetailCubit();
    when(() => cubit.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
    repository = _MockSessionRepository();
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
    when(cubit.loadOlderMessages).thenAnswer((_) async {});
    whenListen(cubit, states.stream, initialState: loaded);
  });

  Finder inWindow(String text) => find.descendant(of: window, matching: find.text(text, findRichText: true));
  ScrollPosition position(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.descendant(of: window, matching: find.byKey(const Key("session-detail-message-list-view"))),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  /// Opens the Prompts screen and taps [turn]'s prompt, far above the loaded page.
  Future<void> tapPrompt(WidgetTester tester, {required int turn}) async {
    await tester.pumpWidget(_buildApp(cubit: cubit, repository: repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("session-detail-prompts")));
    await tester.pumpAndSettle();
    final row = find.descendant(of: prompts, matching: find.textContaining("Prompt $turn", findRichText: true));
    await tester.scrollUntilVisible(
      row,
      -200,
      scrollable: find.descendant(of: prompts, matching: find.byType(Scrollable)).last,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  Future<void> openWindow(WidgetTester tester) async {
    // Made here, since a completer from setUp completes outside the test's clock.
    newerPage = Completer();
    onWindow(const SessionMessageWindowPosition.around(seq: 100), _window(from: 6, to: 14));
    when(
      () => repository.getMessageWindow(
        computer: any(named: "computer"),
        sessionId: "session-1",
        position: const SessionMessageWindowPosition.after(seq: 140),
        limit: any(named: "limit"),
      ),
    ).thenAnswer((_) => newerPage.future);
    await tapPrompt(tester, turn: 10);
  }

  testWidgets("a far prompt opens its own part of the chat, without loading what lies between", (tester) async {
    await openWindow(tester);

    expect(prompts, findsNothing);
    expect(inWindow("Answer 10.0"), findsOneWidget);
    expect(tester.getTopLeft(inWindow("Prompt 10").first).dy, lessThan(200));
    expect(jumpToLatest, findsWidgets);
    verifyNever(
      () => cubit.loadMessagesThrough(
        messageId: any(named: "messageId"),
        seq: any(named: "seq"),
      ),
    );
  });

  testWidgets("a live reply waits beneath the window, and Jump to latest goes to it", (tester) async {
    await openWindow(tester);
    final top = tester.getTopLeft(inWindow("Answer 10.0")).dy;

    states.add(loaded.copyWith(messages: [...newest, reply]));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(inWindow("Answer 10.0")).dy, top);
    expect(inWindow("Late reply"), findsNothing);

    await tester.tap(find.descendant(of: window, matching: jumpToLatest));
    await tester.pumpAndSettle();
    expect(window, findsNothing);
    expect(find.text("Late reply", findRichText: true).hitTestable(), findsOneWidget);
    expect(jumpToLatest, findsNothing);
  });

  testWidgets("sending from the window goes to the prompt at the newest end", (tester) async {
    await openWindow(tester);

    promptSent.add(null);
    states.add(
      loaded.copyWith(
        messages: [
          ...newest,
          _message(id: "sent", user: true, text: "Bake two more"),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(window, findsNothing);
    expect(find.text("Bake two more", findRichText: true).hitTestable(), findsOneWidget);
    expect(jumpToLatest, findsNothing);
  });

  testWidgets("the page below joins without moving a row, and the reader can scroll into it", (tester) async {
    await openWindow(tester);
    position(tester).jumpTo(40);
    await tester.pumpAndSettle();
    final line = inWindow("Answer 14.8");
    final top = tester.getTopLeft(line).dy;

    final page = _window(from: 14, to: 20);
    newerPage.complete(
      SessionMessageWindowAvailable(
        messages: page.messages.skip(1).toList(),
        olderCursor: page.olderCursor,
        newerCursor: null,
        promptBefore: page.promptBefore,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.getTopLeft(line).dy, moreOrLessEquals(top, epsilon: 0.5));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(line).dy, moreOrLessEquals(top, epsilon: 0.5));

    // Each drag carries on from the row the last one reached.
    for (var drags = 0; drags < 20 && inWindow("Answer 20.11").evaluate().isEmpty; drags++) {
      await tester.drag(window, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(inWindow("Answer 20.11"), findsOneWidget);
    expect(
      find.descendant(of: window, matching: jumpToLatest),
      findsOneWidget,
      reason: "it is still not the live end",
    );
  });

  // The list corrects its position once for each row it builds below the reader,
  // and Flutter throws at the tenth correction in one layout. One-word rows at the
  // smallest text size a phone offers need the most.
  for (final (width, size) in [("phone", const Size(390, 844)), ("computer", const Size(1000, 760))]) {
    for (final (rows, isPrompt) in [
      ("prompts", (int _) => true),
      ("replies", (int _) => false),
    ]) {
      final short = [
        for (var row = 0; row < 50; row++) _message(id: "short$row", user: isPrompt(row), text: "Yes$row"),
      ];

      Future<void> expectStill(WidgetTester tester, {required Finder line, required VoidCallback join}) async {
        final top = tester.getTopLeft(line).dy;
        join();
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull, reason: "frame $frame");
          expect(tester.getTopLeft(line).dy, moreOrLessEquals(top, epsilon: 0.5), reason: "frame $frame");
        }
      }

      testWidgets("50 one-word $rows joining below move no row on a $width", (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await openWindow(tester);
        tester.platformDispatcher.textScaleFactorTestValue = 0.8;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        position(tester).jumpTo(0);
        await tester.pumpAndSettle();
        await expectStill(
          tester,
          line: inWindow("Answer 14.11"),
          join: () => newerPage.complete(
            SessionMessageWindowAvailable(
              messages: [_window(from: 14, to: 14).messages.last, ...short],
              olderCursor: 141,
              newerCursor: null,
              promptBefore: const SessionPromptBefore.none(),
            ),
          ),
        );
        expect(position(tester).pixels, greaterThan(0));
      });

      testWidgets("50 one-word $rows joining above move no row on a $width", (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final olderPage = Completer<ApiResponse<MessageWithPartsResponse>>();
        when(
          () => repository.getMessages(
            computer: any(named: "computer"),
            sessionId: "session-1",
            limit: any(named: "limit"),
            before: 61,
            storedOnly: true,
          ),
        ).thenAnswer((_) => olderPage.future);
        await openWindow(tester);
        tester.platformDispatcher.textScaleFactorTestValue = 0.8;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        position(tester).jumpTo(position(tester).maxScrollExtent);
        await tester.pumpAndSettle();
        final extent = position(tester).maxScrollExtent;
        await expectStill(
          tester,
          line: inWindow("Answer 6.5"),
          join: () => olderPage.complete(
            ApiResponse.success(
              MessageWithPartsResponse(
                messages: [...short, _window(from: 6, to: 6).messages.first],
                nextCursor: null,
                replayedPromptDefaults: null,
                userMessagesBefore: 0,
                promptBefore: const SessionPromptBefore.none(),
                cannotContinueMessage: null,
              ),
            ),
          ),
        );
        expect(position(tester).maxScrollExtent, greaterThan(extent));
      });
    }
  }

  testWidgets("a reload of the live transcript keeps the window working", (tester) async {
    await openWindow(tester);
    states.add(const SessionDetailState.loading(launchHandoff: null, seededComposer: null));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(window, findsNothing);
    states.add(loaded);
    await tester.pumpAndSettle();
    expect(inWindow("Answer 10.0"), findsOneWidget);

    await tester.tap(find.descendant(of: window, matching: jumpToLatest));
    await tester.pumpAndSettle();
    expect(window, findsNothing);
    expect(jumpToLatest, findsNothing);
  });

  for (final leaves in [false, true]) {
    testWidgets("the prompt pinned above a window opens its part${leaves ? ", unless the reader left" : ""}", (
      tester,
    ) async {
      final pinned = Completer<SessionMessageWindowResult>();
      final page = _window(from: 6, to: 14);
      when(
        () => repository.getMessageWindow(
          computer: any(named: "computer"),
          sessionId: "session-1",
          position: any(named: "position"),
          limit: any(named: "limit"),
        ),
      ).thenAnswer((_) => Completer<SessionMessageWindowResult>().future);
      onWindow(
        const SessionMessageWindowPosition.around(seq: 100),
        SessionMessageWindowAvailable(
          messages: page.messages.skip(1).toList(),
          olderCursor: 61,
          newerCursor: page.newerCursor,
          promptBefore: const SessionPromptBefore.prompt(
            messageId: "u6",
            seq: 60,
            number: 7,
            createdAt: null,
            preview: "Prompt 6",
            invocation: null,
          ),
        ),
      );
      when(
        () => repository.getMessageWindow(
          computer: any(named: "computer"),
          sessionId: "session-1",
          position: const SessionMessageWindowPosition.around(seq: 60),
          limit: any(named: "limit"),
        ),
      ).thenAnswer((_) => pinned.future);
      when(
        () => repository.getMessages(
          computer: any(named: "computer"),
          sessionId: "session-1",
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) => Completer<ApiResponse<MessageWithPartsResponse>>().future);
      await tapPrompt(tester, turn: 10);
      position(tester).jumpTo(position(tester).maxScrollExtent);
      await tester.pump(const Duration(seconds: 1));

      await tester.tapAt(tester.getCenter(inWindow("Prompt 6").first));
      await tester.pump(const Duration(milliseconds: 300));
      if (leaves) {
        await tester.tap(find.descendant(of: window, matching: jumpToLatest));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      pinned.complete(_window(from: 2, to: 10));
      await tester.pumpAndSettle();

      expect(inWindow("Answer 6.0"), leaves ? findsNothing : findsOneWidget);
      expect(window, leaves ? findsNothing : findsOneWidget);
      expect(find.textContaining("The session just refreshed"), findsNothing);
    });
  }

  for (final (name, turn, result) in [
    ("an older bridge", 10, const SessionMessageWindowUnsupported()),
    ("a prompt near the loaded messages", 38, null),
  ]) {
    testWidgets("$name loads up to the prompt as before", (tester) async {
      if (result != null) onWindow(SessionMessageWindowPosition.around(seq: turn * 10), result);
      when(() => cubit.loadMessagesThrough(messageId: "u$turn", seq: turn * 10)).thenAnswer((_) async {
        final state = loaded.copyWith(messages: [..._turn(turn), ...newest]);
        states.add(state);
        return const LoadThroughLoaded();
      });
      await tapPrompt(tester, turn: turn);

      expect(prompts, findsNothing);
      expect(window, findsNothing);
      expect(find.text("Answer $turn.0", findRichText: true).hitTestable(), findsOneWidget);
    });
  }

  testWidgets("a window that fails to load says so and stays on the Prompts screen", (tester) async {
    onWindow(
      const SessionMessageWindowPosition.around(seq: 100),
      SessionMessageWindowFailure(error: ApiError.nonSuccessCode(errorCode: 500, rawErrorString: null)),
    );
    await tapPrompt(tester, turn: 10);

    expect(prompts, findsOneWidget);
    expect(window, findsNothing);
    expect(find.textContaining("Couldn't open this prompt"), findsOneWidget);
  });
}
