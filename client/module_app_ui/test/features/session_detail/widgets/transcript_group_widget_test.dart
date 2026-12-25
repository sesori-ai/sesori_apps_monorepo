import "package:bloc_test/bloc_test.dart";
import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_motion.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

MessagePart _tool({required String id, required String name, required ToolStatus status}) => MessagePart.tool(
  id: id,
  sessionID: "s",
  messageID: "m",
  tool: name,
  state: ToolState(status: status, title: null, shellCommand: null, output: null, error: null),
  sesoriTool: null,
  sesoriDetail: null,
);

MessagePart _thought({required String id, required String text}) =>
    MessagePart.reasoning(id: id, sessionID: "s", messageID: "m", text: text);

MessagePart _subAgent({required String id, required ToolStatus status, String? childSessionID}) => MessagePart.subtask(
  id: id,
  sessionID: "s",
  messageID: "m",
  description: "Explore the repo",
  taskState: ToolState(status: status, title: null, shellCommand: null, output: null, error: null),
  childSessionID: childSessionID,
);

TranscriptGroupBlock _group({required List<MessagePart> parts, Map<String, String> streamingText = const {}}) {
  final transcript = const TranscriptBuilder().build(
    messages: [
      MessageWithParts(
        info: const Message.assistant(
          id: "m",
          sessionID: "s",
          agent: null,
          modelID: null,
          providerID: null,
          time: null,
          notice: null,
        ),
        parts: parts,
      ),
    ],
    streamingText: streamingText,
    children: const [],
    childStatuses: const {},
  );
  return transcript.blocksFor(messageId: "m").whereType<TranscriptGroupBlock>().single;
}

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

const _chat = SessionDetailLoaded(
  interaction: SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
  messages: [],
  launchHandoff: null,
  olderMessagesCursor: null,
  userMessagesBeforeOldest: null,
  promptIndex: null,
  streamingText: {},
  sessionStatus: SessionStatus.idle(),
  pendingQuestions: [],
  pendingPermissions: [],
  sessionTitle: null,
  session: testConstSession,
  pluginId: "opencode",
  supportsPromptAttachments: false,
  supportsFileUploads: false,
  offersSessionMcp: true,
  sideQuestions: SideQuestionAvailability.unresolved,
  assistantAgentModel: null,
  children: [],
  childStatuses: {},
  isRootSession: true,
  isArchived: false,
  queuedMessages: [],
  bridgePromptAttachments: {},
  localSend: LocalSendPhase.idle(),
  availableAgents: [],
  availableProviders: [],
  availableCommands: [],
  selectedAgent: "build",
  selectedAgentModel: null,
  promptDefaults: null,
  fastMode: false,
  stagedCommand: null,
  isRefreshing: false,
  cannotContinueMessage: null,
  namesCommandInvocations: false,
);

Widget _app({
  required TranscriptGroupBlock group,
  SessionDetailState chat = _chat,
  bool disableAnimations = false,
  double width = 400,
  PregoInteractionMode mode = PregoInteractionMode.touch,
  String? projectId,
  SessionDetailSessionOpener? openSession,
  bool showsLoneStep = false,
  // A fresh router per pump would drop widget state, so only a test that
  // pumps once and pops a sheet through go_router asks for one.
  bool routed = false,
  // Lets a test take the row away while its panel stays open.
  ValueListenable<bool>? rowShown,
}) {
  final cubit = _MockSessionDetailCubit();
  when(() => cubit.state).thenReturn(chat);
  final row = TranscriptGroupWidget(
    key: ValueKey(group.id),
    projectId: projectId,
    group: group,
    showsLoneStep: showsLoneStep,
  );
  final page = SessionDetailPresentationScope(
    messageImageRepository: () => throw UnimplementedError(),
    imageSaver: () => throw UnimplementedError(),
    imageClipboard: () => throw UnimplementedError(),
    imageSharer: () => throw UnimplementedError(),
    sessionRepository: () => throw UnimplementedError("Prompt search is not under test"),
    createPendingPageCubit: ({required requestId, required sessionId}) => throw StateError("Unused fixture page"),
    createPendingFormCubit: ({required requestId, required sessionId}) => throw StateError("Unused fixture form"),
    createFilePreviewCubit: ({required reference}) => throw UnimplementedError("File previews are not under test"),
    createExternalActionCubit: ({required requestId, required sessionId}) =>
        throw UnimplementedError("External actions are not under test"),
    canShareImages: false,
    openExternalLink: ({required url, required mode}) async => false,
    openSession: openSession ?? ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
    returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
    openHarnessSettings: () {},
    openBridgeSettings: () {},
    openSideChat: null,
    child: BlocProvider<SessionDetailCubit>.value(
      value: cubit,
      child: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: rowShown == null
                  ? row
                  : ValueListenableBuilder(
                      valueListenable: rowShown,
                      builder: (_, shown, _) => shown ? row : const SizedBox(),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
  final theme = buildPregoThemeData(brightness: Brightness.light);
  return PregoInteractionScope(
    mode: mode,
    child: routed
        ? MaterialApp.router(
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: GoRouter(
              routes: [GoRoute(path: "/", builder: (_, _) => page)],
            ),
          )
        : MaterialApp(
            theme: theme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: page,
          ),
  );
}

final _finishedParts = [
  _thought(id: "r1", text: "Plan the change"),
  _tool(id: "t1", name: "read", status: ToolStatus.completed),
  _tool(id: "t2", name: "grep", status: ToolStatus.error),
  _subAgent(id: "k1", status: ToolStatus.completed),
];

double _height(WidgetTester tester) => tester.getSize(find.byType(TranscriptGroupWidget)).height;

void main() {
  testWidgets("Sesori's chat shows that it thinks, not the words", (tester) async {
    final sesoriChat = _chat.copyWith(sesoriChatMatch: SesoriChatMatch.sesoriChat);
    final thinking = _group(
      parts: [_thought(id: "r1", text: "")],
      streamingText: const {"r1": "send the message with the work_item"},
    );
    await tester.pumpWidget(_app(group: thinking, chat: sesoriChat, disableAnimations: true, showsLoneStep: true));
    expect(find.text("Thinking..."), findsOneWidget);
    expect(find.textContaining("work_item"), findsNothing);

    final done = _group(
      parts: [_thought(id: "r1", text: "send the message with the work_item")],
    );
    await tester.pumpWidget(_app(group: done, chat: sesoriChat, disableAnimations: true, showsLoneStep: true));
    await tester.pumpAndSettle();
    expect(find.text("Thought"), findsOneWidget);
    expect(find.textContaining("work_item"), findsNothing);
  });

  testWidgets("under a pointer a group opens its steps in a popover, closed by Esc or an outside click", (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        group: _group(parts: _finishedParts),
        mode: PregoInteractionMode.pointer,
      ),
    );

    // Every thinking block, tool call and sub-agent is one step; a failure is
    // not counted apart.
    expect(find.text("4 steps"), findsOneWidget);
    expect(find.textContaining("failed"), findsNothing);
    expect(find.text("Read"), findsNothing);
    final collapsed = _height(tester);

    await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.r1")));
    await tester.pumpAndSettle();
    expect(find.byType(PregoPopover), findsOneWidget);
    expect(find.text("Thought Plan the change"), findsOneWidget);
    expect(find.text("Read"), findsOneWidget);
    expect(find.text("Grep"), findsOneWidget);
    expect(find.text("Agent Explore the repo"), findsOneWidget);
    // Finished rows say nothing; the failure keeps one red signal.
    expect(find.text("Done"), findsNothing);
    expect(find.text("Failed"), findsNothing);
    final alert = tester.widget<Icon>(find.byIcon(TablerSolid.alert_circle));
    expect(alert.color, tester.element(find.text("Grep")).prego.colors.fgErrorPrimary);
    // The popover sits below the summary and leaves the transcript alone.
    expect(tester.getTopLeft(find.text("Read")).dy, greaterThan(tester.getBottomLeft(find.text("4 steps")).dy));
    expect(_height(tester), collapsed);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text("Read"), findsNothing);

    await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.r1")));
    await tester.pumpAndSettle();
    expect(find.text("Read"), findsOneWidget);
    await tester.tapAt(const Offset(700, 580));
    await tester.pumpAndSettle();
    expect(find.text("Read"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("under touch a group opens its steps in a sheet titled with its summary", (tester) async {
    await tester.pumpWidget(_app(group: _group(parts: _finishedParts)));
    final collapsed = _height(tester);

    await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.r1")));
    await tester.pumpAndSettle();
    expect(find.byType(PregoBottomSheet), findsOneWidget);
    expect(find.descendant(of: find.byType(PregoBottomSheet), matching: find.text("4 steps")), findsOneWidget);
    expect(find.text("Read"), findsOneWidget);
    expect(find.text("Agent Explore the repo"), findsOneWidget);
    expect(_height(tester), collapsed);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text("Read"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final mode in PregoInteractionMode.values) {
    testWidgets("opening a sub-agent from the ${mode.name} panel closes the panel first", (tester) async {
      final opened = <String>[];
      await tester.pumpWidget(
        _app(
          group: _group(
            parts: [_subAgent(id: "k1", status: ToolStatus.completed, childSessionID: "child")],
          ),
          mode: mode,
          projectId: "p",
          routed: true,
          openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
              opened.add(sessionId),
        ),
      );
      await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.k1")));
      await tester.pumpAndSettle();

      await tester.tap(find.text("Agent Explore the repo"));
      await tester.pumpAndSettle();
      expect(opened, ["child"]);
      expect(find.text("Agent Explore the repo"), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final mode in PregoInteractionMode.values) {
    testWidgets("the ${mode.name} panel rebuilds after its row has gone", (tester) async {
      final rowShown = ValueNotifier(true);
      addTearDown(rowShown.dispose);
      await tester.pumpWidget(
        _app(
          group: _group(parts: _finishedParts),
          mode: mode,
          rowShown: rowShown,
        ),
      );
      await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.r1")));
      await tester.pumpAndSettle();
      expect(find.text("Read"), findsOneWidget);

      // The row scrolls away while the panel stays open.
      rowShown.value = false;
      await tester.pumpAndSettle();
      expect(find.byType(TranscriptGroupWidget), findsNothing);

      // A resize rebuilds the panel's route.
      tester.view.physicalSize = const Size(1000, 1400);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text("Read"), findsOneWidget);
    });
  }

  testWidgets("the panel's steps are selectable", (tester) async {
    await tester.pumpWidget(
      _app(
        group: _group(parts: _finishedParts),
        mode: PregoInteractionMode.pointer,
      ),
    );
    await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.r1")));
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.text("Read"), matching: find.byType(PregoReadableSelectionArea)), findsOneWidget);
  });

  testWidgets("reduced motion opens a group's popover at once", (tester) async {
    await tester.pumpWidget(
      _app(
        group: _group(parts: _finishedParts),
        mode: PregoInteractionMode.pointer,
        disableAnimations: true,
      ),
    );
    final collapsed = _height(tester);

    await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.r1")));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text("Read"), findsOneWidget);
    final fades = tester.widgetList<Opacity>(find.ancestor(of: find.text("Read"), matching: find.byType(Opacity)));
    expect(fades.every((fade) => fade.opacity == 1), isTrue);
    expect(_height(tester), collapsed);
  });

  testWidgets("a large group's popover scrolls within its cap and never grows the transcript", (tester) async {
    final large = _group(
      parts: [for (var i = 0; i < 60; i++) _tool(id: "t$i", name: "tool $i", status: ToolStatus.completed)],
    );
    await tester.pumpWidget(_app(group: large, mode: PregoInteractionMode.pointer));
    final collapsed = _height(tester);

    await tester.tap(find.byKey(const ValueKey("transcriptGroup.toggle.t0")));
    await tester.pumpAndSettle();
    expect(find.text("Tool 0"), findsOneWidget);
    expect(_height(tester), collapsed);
    final panel = find.ancestor(of: find.text("Tool 0"), matching: find.byType(PregoSingleChildScrollView));
    expect(tester.getSize(panel).height, lessThanOrEqualTo(TranscriptGroupWidget.panelMaxHeight));
  });

  testWidgets("a lone finished step collapses to a one-step summary like any group", (tester) async {
    await tester.pumpWidget(
      _app(
        group: _group(
          parts: [_tool(id: "t1", name: "read", status: ToolStatus.completed)],
        ),
      ),
    );

    expect(find.text("1 step"), findsOneWidget);
    expect(find.text("Read"), findsNothing);
    expect(find.byType(ToolPartWidget), findsNothing);
  });

  testWidgets("a group that shows its lone step puts that step's row in place of the summary", (tester) async {
    final opened = <String>[];
    await tester.pumpWidget(
      _app(
        group: _group(
          parts: [_subAgent(id: "k1", status: ToolStatus.completed, childSessionID: "child")],
        ),
        projectId: "p",
        showsLoneStep: true,
        openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
            opened.add(sessionId),
      ),
    );

    expect(find.text("1 step"), findsNothing);
    expect(find.byKey(const ValueKey("transcriptGroup.toggle.k1")), findsNothing);
    expect(find.text("Agent Explore the repo"), findsOneWidget);

    await tester.tap(find.text("Agent Explore the repo"));
    await tester.pumpAndSettle();
    expect(opened, ["child"]);
    expect(find.byType(PregoBottomSheet), findsNothing);
  });

  testWidgets("a lone running step settles in place when its group shows lone steps", (tester) async {
    Widget app({required ToolStatus status}) => _app(
      group: _group(
        parts: [_tool(id: "t1", name: "read", status: status)],
      ),
      showsLoneStep: true,
    );
    await tester.pumpWidget(app(status: ToolStatus.running));
    final row = tester.element(find.byType(ToolPartWidget));

    await tester.pumpWidget(app(status: ToolStatus.completed));
    await tester.pumpAndSettle();
    expect(find.text("1 step"), findsNothing);
    expect(tester.element(find.byType(ToolPartWidget)), same(row));
  });

  testWidgets("a group that shows lone steps still counts two or more", (tester) async {
    await tester.pumpWidget(
      _app(
        group: _group(
          parts: [
            _subAgent(id: "k1", status: ToolStatus.completed),
            _tool(id: "t1", name: "read", status: ToolStatus.completed),
          ],
        ),
        showsLoneStep: true,
      ),
    );

    expect(find.text("2 steps"), findsOneWidget);
    expect(find.byType(SubtaskPartWidget), findsNothing);
    expect(find.byType(ToolPartWidget), findsNothing);
  });

  testWidgets("a running step is a live row below the summary and folds in when it finishes", (tester) async {
    List<MessagePart> parts({required ToolStatus last}) => [
      _tool(id: "t1", name: "read", status: ToolStatus.completed),
      _tool(id: "t2", name: "bash", status: last),
    ];
    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.running)),
      ),
    );

    expect(find.text("1 step"), findsOneWidget);
    expect(find.text("Bash"), findsOneWidget);
    expect(find.text("Read"), findsNothing);
    expect(tester.getTopLeft(find.text("Bash")).dy, greaterThan(tester.getTopLeft(find.text("1 step")).dy));

    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.completed)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text("2 steps"), findsOneWidget);
    expect(find.text("Bash"), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets("a finished live row folds into its group while the count rolls", (tester) async {
    List<MessagePart> parts({required ToolStatus last}) => [
      _tool(id: "t1", name: "Read", status: ToolStatus.completed),
      _tool(id: "t2", name: "Read", status: ToolStatus.completed),
      _tool(id: "t3", name: "notes", status: last),
    ];
    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.running)),
      ),
    );
    final live = _height(tester);
    expect(find.text("2 steps"), findsOneWidget);

    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.completed)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Midway the live row is still there, shorter and fading, and only the
    // number rolls: the old one leaves as the new one arrives.
    expect(find.text("Notes"), findsOneWidget);
    expect(_height(tester), lessThan(live));
    final opacities = tester.widgetList<Opacity>(find.ancestor(of: find.text("Notes"), matching: find.byType(Opacity)));
    expect(opacities.any((opacity) => opacity.opacity > 0 && opacity.opacity < 1), isTrue);
    expect(find.text("2"), findsOneWidget);
    expect(find.text("3"), findsOneWidget);
    expect(find.text(" steps"), findsOneWidget);
    expect(tester.getTopLeft(find.text("3")).dy, greaterThan(tester.getTopLeft(find.text("2")).dy));

    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text("Notes"), findsNothing);
    expect(find.text("3 steps"), findsOneWidget);
    expect(_height(tester), lessThan(live));
    expect(tester.takeException(), isNull);
  });

  testWidgets("a step that finishes before it has eased in folds straight into the summary", (tester) async {
    List<MessagePart> parts({required ToolStatus last}) => [
      _tool(id: "t1", name: "read", status: ToolStatus.completed),
      _tool(id: "t2", name: "bash", status: last),
    ];
    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.completed).take(1).toList()),
      ),
    );
    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.running)),
      ),
    );
    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.completed)),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();
    expect(find.text("Bash"), findsNothing);
    expect(find.text("2 steps"), findsOneWidget);
  });

  testWidgets("a row that turns around mid-ease carries its opacity on, either way", (tester) async {
    Widget row({required bool exiting}) => Directionality(
      textDirection: TextDirection.ltr,
      child: TranscriptPresence(
        entering: true,
        exiting: exiting,
        onEntered: null,
        onExited: null,
        child: const SizedBox(height: 40),
      ),
    );
    double opacity() => tester.widget<Opacity>(find.byType(Opacity)).opacity;

    await tester.pumpWidget(row(exiting: false));
    await tester.pump(const Duration(milliseconds: 100));
    final entered = opacity();
    expect(entered, 1, reason: "solid early in its ease");

    // It leaves before it has eased all the way in.
    await tester.pumpWidget(row(exiting: true));
    await tester.pump(const Duration(milliseconds: 1));
    expect(opacity(), moreOrLessEquals(entered, epsilon: 0.02));
    await tester.pump(const Duration(milliseconds: 40));
    final leaving = opacity();
    expect(leaving, lessThan(entered));

    // And runs again before it has folded away.
    await tester.pumpWidget(row(exiting: false));
    await tester.pump(const Duration(milliseconds: 1));
    expect(opacity(), moreOrLessEquals(leaving, epsilon: 0.02));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });

  testWidgets("reduced motion folds a finished row and changes the count at once", (tester) async {
    List<MessagePart> parts({required ToolStatus last}) => [
      _tool(id: "t1", name: "read", status: ToolStatus.completed),
      _tool(id: "t2", name: "bash", status: last),
    ];
    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.running)),
        disableAnimations: true,
      ),
    );
    await tester.pumpWidget(
      _app(
        group: _group(parts: parts(last: ToolStatus.completed)),
        disableAnimations: true,
      ),
    );

    expect(find.text("Bash"), findsNothing);
    expect(find.text("2 steps"), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets("a new live row and a group's first summary ease in", (tester) async {
    await tester.pumpWidget(
      _app(
        group: _group(
          parts: [_tool(id: "t1", name: "read", status: ToolStatus.running)],
        ),
      ),
    );
    final oneRow = _height(tester);

    await tester.pumpWidget(
      _app(
        group: _group(
          parts: [
            _tool(id: "t1", name: "read", status: ToolStatus.completed),
            _tool(id: "t2", name: "bash", status: ToolStatus.running),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    // The finished row folds while the summary and the new row grow.
    expect(find.text("1 step"), findsOneWidget);
    expect(find.text("Bash"), findsOneWidget);
    // The new summary already sits above the row folding into it.
    expect(tester.getTopLeft(find.text("1 step")).dy, lessThan(tester.getTopLeft(find.text("Read")).dy));
    expect(tester.getTopLeft(find.text("Read")).dy, lessThan(tester.getTopLeft(find.text("Bash")).dy));
    final midway = _height(tester);
    Iterable<String> presences() => tester.stateList(find.byType(TranscriptPresence)).map((state) => "$state");
    expect(presences().where((state) => state.contains("tracking 1 ticker")), isNotEmpty);

    await tester.pump(const Duration(milliseconds: 150));
    // Settled rows hold no controller or ticker.
    expect(presences().where((state) => state.contains("tracking 1 ticker")), isEmpty);
    expect(find.text("Read"), findsNothing);
    expect(_height(tester), greaterThan(oneRow));
    expect(midway, lessThan(_height(tester)));
  });

  testWidgets("a group of only running steps shows no summary", (tester) async {
    await tester.pumpWidget(
      _app(
        group: _group(
          parts: [
            _thought(id: "r1", text: ""),
            _subAgent(id: "k1", status: ToolStatus.running),
          ],
          streamingText: {"r1": "Reading the tests"},
        ),
      ),
    );

    expect(find.byType(TranscriptDisclosure), findsNothing);
    expect(find.text("Thinking..."), findsOneWidget);
    expect(find.text("Agent Explore the repo"), findsOneWidget);
  });
}
