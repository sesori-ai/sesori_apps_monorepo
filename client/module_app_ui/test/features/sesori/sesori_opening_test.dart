import "dart:ui" show SemanticsAction, SemanticsFlag;

import "package:bloc_test/bloc_test.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

class _MockRepository() extends Mock implements SesoriOpeningRepository;

const _transcriptText = "THE TRANSCRIPT";
const _composerText = "THE COMPOSER";
const _firstLine = "Claude Code and Codex are ready on Studio Mac.";
const _secondLine = "Want a quick recap of where you left off?";

void main() {
  late _MockSessionDetailCubit sessionCubit;
  late _MockRepository repository;

  setUp(() {
    sessionCubit = _MockSessionDetailCubit();
    repository = _MockRepository();
    when(() => repository.isDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async => false);
    when(() => repository.markDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async {});
  });

  Future<SesoriOpeningCubit> pumpOpening(
    WidgetTester tester, {
    required SessionDetailLoaded state,
    bool reducedMotion = false,
    bool screenReader = false,
    VoidCallback? onComposerTap,
    Widget? composer,
  }) async {
    when(() => sessionCubit.state).thenReturn(state);
    final opening = SesoriOpeningCubit(repository: repository, sessionId: "ses-1");
    addTearDown(opening.close);
    await tester.pumpWidget(
      _app(
        sessionCubit: sessionCubit,
        opening: opening,
        state: state,
        reducedMotion: reducedMotion,
        screenReader: screenReader,
        composer: composer ?? TextButton(onPressed: onComposerTap ?? () {}, child: const Text(_composerText)),
      ),
    );
    // The cubit reads the repository.
    await tester.pump();
    await tester.pump();
    return opening;
  }

  /// Shows the chat's next [state] under the same cubits, as the chat does.
  Future<void> showState(
    WidgetTester tester, {
    required SesoriOpeningCubit opening,
    required SessionDetailLoaded state,
    bool showsChat = true,
  }) async {
    when(() => sessionCubit.state).thenReturn(state);
    await tester.pumpWidget(
      _app(
        sessionCubit: sessionCubit,
        opening: opening,
        state: state,
        reducedMotion: false,
        screenReader: false,
        composer: const Text(_composerText),
        showsChat: showsChat,
      ),
    );
  }

  group("show and hide", () {
    testWidgets("a chat the user has not acted in shows the ring and Sesori's lines, not the transcript", (
      tester,
    ) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [
            _harnessSet(),
            _reply(id: "a1", text: _firstLine),
          ],
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(_centredRing, findsOneWidget);
      expect(find.text(_firstLine), findsOneWidget);
      expect(find.text(_transcriptText), findsNothing);
    });

    testWidgets("a chat the user already acted in on this device shows the transcript", (tester) async {
      when(() => repository.isDone(sessionId: any(named: "sessionId"))).thenAnswer((_) async => true);
      await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_transcriptText), findsOneWidget);
      expect(_centredRing, findsNothing);
    });

    testWidgets("a chat that holds the user's words shows the transcript, whatever the flag says", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [
            _reply(id: "a1", text: _firstLine),
            _user(id: "u1"),
          ],
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_transcriptText), findsOneWidget);
      expect(_centredRing, findsNothing);
    });

    testWidgets("a chat answered only from the Inbox shows the transcript", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [
            _reply(id: "a1", text: _firstLine),
            _pagesAnswered(),
          ],
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_transcriptText), findsOneWidget);
      expect(find.text(_firstLine), findsNothing);
    });

    testWidgets("a chat with an older page shows the transcript, whatever the loaded page holds", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
          olderMessagesCursor: 1700000000000,
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_transcriptText), findsOneWidget);
      expect(find.text(_firstLine), findsNothing);
    });

    testWidgets("a turn waiting to retry says so under Sesori's lines", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
          status: const SessionStatus.retry(attempt: 1, message: "Rate limited", next: 0, since: null),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_firstLine), findsOneWidget);
      expect(find.byType(RetryErrorMessageCard), findsOneWidget);
    });

    testWidgets("Sesori's lines are selectable, as in the transcript", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(
        find.ancestor(
          of: find.textContaining(_firstLine, findRichText: true),
          matching: find.byType(PregoReadableSelectionArea),
        ),
        findsOneWidget,
      );
    });

    testWidgets("the user's first send ends the opening for good", (tester) async {
      final before = _state(
        messages: [_reply(id: "a1", text: _firstLine)],
      );
      // The send counts while it is still on its way, before the bridge echoes it.
      final after = _state(
        messages: [_reply(id: "a1", text: _firstLine)],
        localSend: const LocalSendPhase.sending(
          submission: QueuedSessionSubmission.text(
            promptId: "prompt-1",
            text: "Catch me up on web",
            inputMode: ComposerInputMode.typed,
            attachments: [],
            agent: null,
            agentModel: null,
            fastMode: false,
          ),
        ),
      );
      final opening = await pumpOpening(tester, state: before);
      await tester.pump();
      expect(find.descendant(of: find.byType(SesoriRingSlot), matching: find.byType(PregoPresence)), findsOneWidget);
      await showState(tester, opening: opening, state: after);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      expect(opening.state, SesoriOpeningState.done);
      verify(() => repository.markDone(sessionId: "ses-1")).called(1);
      // The ring flew from the opening into the header.
      expect(find.descendant(of: find.byType(SesoriRingDock), matching: find.byType(PregoPresence)), findsOneWidget);
      expect(tester.getSize(find.byType(PregoPresence)), const Size.square(SesoriRingHost.dockedDiameter));
    });

    testWidgets("a chat already settled when it opens is marked done once", (tester) async {
      final opening = await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
          olderMessagesCursor: 1700000000000,
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(opening.state, SesoriOpeningState.done);
      verify(() => repository.markDone(sessionId: "ses-1")).called(1);
    });

    testWidgets("once done, the chat stays a transcript when the older page's cursor clears", (tester) async {
      final opening = await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
          olderMessagesCursor: 1700000000000,
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      // Scrolled to the chat's first page: no cursor, and no answer on it.
      await showState(
        tester,
        opening: opening,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_transcriptText), findsOneWidget);
      expect(find.text(_firstLine), findsNothing);
    });
  });

  group("pacing", () {
    testWidgets("lines already there arrive one at a time, lifting into place", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [
            _reply(id: "a1", text: _firstLine),
            _reply(id: "a2", text: _secondLine),
          ],
        ),
      );

      await _pumpFor(tester, milliseconds: 300);
      expect(_opacityOf(tester, text: _firstLine), greaterThan(0));
      expect(_opacityOf(tester, text: _secondLine), 0);
      expect(_liftOf(tester, text: _firstLine), greaterThan(0));

      await _pumpFor(tester, milliseconds: 1200);
      expect(_opacityOf(tester, text: _firstLine), 1);
      expect(_opacityOf(tester, text: _secondLine), greaterThan(0));

      await _pumpFor(tester, milliseconds: 1000);
      expect(_opacityOf(tester, text: _secondLine), 1);
      expect(_liftOf(tester, text: _secondLine), 0);
    });

    testWidgets("under reduced motion each line is a short fade with no lift, still one at a time", (tester) async {
      await pumpOpening(
        tester,
        reducedMotion: true,
        state: _state(
          messages: [
            _reply(id: "a1", text: _firstLine),
            _reply(id: "a2", text: _secondLine),
          ],
        ),
      );

      await _pumpFor(tester, milliseconds: 150);
      expect(_opacityOf(tester, text: _firstLine), inExclusiveRange(0, 1));
      expect(_liftOf(tester, text: _firstLine), 0);

      await _pumpFor(tester, milliseconds: 200);
      expect(_opacityOf(tester, text: _firstLine), 1);
      expect(_opacityOf(tester, text: _secondLine), 0);

      await _pumpFor(tester, milliseconds: 600);
      expect(_opacityOf(tester, text: _secondLine), 1);
      expect(_liftOf(tester, text: _secondLine), 0);
    });
  });

  group("speaking", () {
    bool speaking(WidgetTester tester) => tester.widget<PregoPresence>(find.byType(PregoPresence)).speaking;

    /// Streams [words] into reply a1 of a chat holding [messages] first.
    Future<void> stream(
      WidgetTester tester, {
      required SesoriOpeningCubit opening,
      required String words,
      List<MessageWithParts> before = const [],
    }) async {
      await showState(
        tester,
        opening: opening,
        state: _state(
          messages: [
            ...before,
            _reply(id: "a1", text: ""),
          ],
          streamingText: {"a1-text": words},
          status: const SessionStatus.busy(since: null),
        ),
      );
      // The opening reports after the frame; the host redraws the ring.
      await tester.pump();
    }

    testWidgets("the centred ring speaks from the first streamed words until the hold after the last", (tester) async {
      final opening = await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: "")],
        ),
      );
      await tester.pump();
      expect(speaking(tester), isFalse);

      await stream(tester, opening: opening, words: "Claude Code");
      expect(speaking(tester), isTrue);
      // A pause shorter than the hold keeps it speaking.
      await _pumpFor(tester, milliseconds: 400);
      await stream(tester, opening: opening, words: "Claude Code and Codex");
      await _pumpFor(tester, milliseconds: 400);
      expect(speaking(tester), isTrue);

      await _pumpFor(tester, milliseconds: 150);
      expect(speaking(tester), isFalse);
    });

    testWidgets("the docked ring speaks while Sesori streams in the transcript", (tester) async {
      final before = [_user(id: "u1")];
      final opening = await pumpOpening(
        tester,
        state: _state(
          messages: [
            ...before,
            _reply(id: "a1", text: ""),
          ],
        ),
      );
      await _pumpFor(tester, milliseconds: 800);
      expect(tester.getSize(find.byType(PregoPresence)), const Size.square(SesoriRingHost.dockedDiameter));
      expect(speaking(tester), isFalse);

      await stream(tester, opening: opening, words: "On it", before: before);
      expect(speaking(tester), isTrue);

      await _pumpFor(tester, milliseconds: 550);
      expect(speaking(tester), isFalse);
    });

    testWidgets("the same words shown again do not extend the hold", (tester) async {
      final opening = await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: "")],
        ),
      );
      await tester.pump();
      await stream(tester, opening: opening, words: "Claude Code");
      await _pumpFor(tester, milliseconds: 400);
      // A new state with the same streamed words, as another field changes.
      await stream(tester, opening: opening, words: "Claude Code");
      await _pumpFor(tester, milliseconds: 150);
      expect(speaking(tester), isFalse);
    });

    testWidgets("a chat that leaves mid-hold stops the ring speaking", (tester) async {
      final before = [_user(id: "u1")];
      final opening = await pumpOpening(
        tester,
        state: _state(
          messages: [
            ...before,
            _reply(id: "a1", text: ""),
          ],
        ),
      );
      await _pumpFor(tester, milliseconds: 800);
      await stream(tester, opening: opening, words: "On it", before: before);
      expect(speaking(tester), isTrue);

      await showState(
        tester,
        opening: opening,
        state: _state(
          messages: [
            ...before,
            _reply(id: "a1", text: ""),
          ],
        ),
        showsChat: false,
      );
      await tester.pump();
      expect(speaking(tester), isFalse);
      // Its hold ended with it: no timer is left behind.
      await _pumpFor(tester, milliseconds: 600);
    });

    testWidgets("words that are not Sesori's own reply never make it speak", (tester) async {
      final opening = await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: "")],
        ),
      );
      await tester.pump();
      await showState(
        tester,
        opening: opening,
        state: _state(
          messages: [_reply(id: "a1", text: "")],
          streamingText: {"other-part": "thinking"},
          status: const SessionStatus.busy(since: null),
        ),
      );
      await tester.pump();
      expect(speaking(tester), isFalse);
    });
  });

  group("composer", () {
    testWidgets("waits while Sesori's first turn runs, yet a tap reaches it and shows it", (tester) async {
      var taps = 0;
      await pumpOpening(
        tester,
        onComposerTap: () => taps++,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
          status: const SessionStatus.busy(since: null),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(_composerOpacity(tester), 0);

      await tester.tap(find.text(_composerText), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));

      expect(taps, 1);
      expect(_composerOpacity(tester), 1);
    });

    testWidgets("a key press into the focused composer shows it, as desktop focuses it on open", (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await pumpOpening(
        tester,
        composer: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(_composerText),
            TextField(controller: controller, autofocus: true),
          ],
        ),
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
          status: const SessionStatus.busy(since: null),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(_composerOpacity(tester), 0);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pump(const Duration(seconds: 1));

      // The key still went to the composer, which kept its focus.
      expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextField>(), isNotNull);
      expect(_composerOpacity(tester), 1);
    });

    testWidgets("fades in once Sesori's first turn is done", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(_composerOpacity(tester), 1);
    });

    testWidgets("stays hidden while Sesori has said nothing yet", (tester) async {
      await pumpOpening(tester, state: _state(messages: [_harnessSet()]));
      await tester.pump(const Duration(seconds: 1));

      expect(_composerOpacity(tester), 0);
    });

    testWidgets("a screen reader focusing it finds it shown", (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpOpening(
        tester,
        screenReader: true,
        composer: const Column(mainAxisSize: MainAxisSize.min, children: [Text(_composerText), TextField()]),
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
          status: const SessionStatus.busy(since: null),
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      tester.semantics.performAction(find.semantics.byFlag(SemanticsFlag.isTextField), SemanticsAction.focus);
      await tester.pump(const Duration(seconds: 1));

      expect(FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TextField>(), isNotNull);
      expect(_composerOpacity(tester), 1);
      semantics.dispose();
    });

    testWidgets("fades in when Sesori's first turn ends without a word", (tester) async {
      final busy = _state(messages: [_harnessSet()], status: const SessionStatus.busy(since: null));
      final opening = await pumpOpening(tester, state: busy);
      await tester.pump(const Duration(seconds: 1));
      expect(_composerOpacity(tester), 0);

      Widget app({required SessionDetailLoaded state}) => _app(
        sessionCubit: sessionCubit,
        opening: opening,
        state: state,
        reducedMotion: false,
        screenReader: false,
        composer: const Text(_composerText),
      );
      await tester.pumpWidget(app(state: _state(messages: [_harnessSet()])));
      await tester.pump(const Duration(seconds: 1));

      expect(_composerOpacity(tester), 1);
    });

    testWidgets("fades in after the longest wait, even if Sesori's turn never ends", (tester) async {
      await pumpOpening(
        tester,
        state: _state(messages: [_harnessSet()], status: const SessionStatus.busy(since: null)),
      );
      await tester.pump(SesoriOpening.composerMaxWait - const Duration(milliseconds: 100));
      expect(_composerOpacity(tester), 0);

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(seconds: 1));

      expect(_composerOpacity(tester), 1);
    });
  });
}

/// Pumps frame by frame, so timers that start an animation get the frames to run it.
Future<void> _pumpFor(WidgetTester tester, {required int milliseconds}) async {
  for (var elapsed = 0; elapsed < milliseconds; elapsed += 25) {
    await tester.pump(const Duration(milliseconds: 25));
  }
}

double _opacityOf(WidgetTester tester, {required String text}) =>
    tester.widget<Opacity>(find.ancestor(of: find.text(text), matching: find.byType(Opacity)).first).opacity;

double _liftOf(WidgetTester tester, {required String text}) => tester
    .widget<Transform>(find.ancestor(of: find.text(text), matching: find.byType(Transform)).first)
    .transform
    .getTranslation()
    .y;

double _composerOpacity(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(find.ancestor(of: find.text(_composerText), matching: find.byType(AnimatedOpacity)))
    .opacity;

Widget _app({
  required SessionDetailCubit sessionCubit,
  required SesoriOpeningCubit opening,
  required SessionDetailLoaded state,
  required bool reducedMotion,
  required bool screenReader,
  required Widget composer,
  bool showsChat = true,
}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reducedMotion, accessibleNavigation: screenReader),
    child: Scaffold(
      // As the shells do: the host draws the ring the opening reports.
      body: SesoriRingHost(
        sessionId: "ses-1",
        showsRing: true,
        child: MultiBlocProvider(
          providers: [
            BlocProvider<SessionDetailCubit>.value(value: sessionCubit),
            BlocProvider<SesoriOpeningCubit>.value(value: opening),
          ],
          child: SesoriOpening(
            sessionId: "ses-1",
            child: Builder(
              builder: (context) {
                final scope = SessionDetailOpeningScope.maybeOf(context);
                if (scope == null) return const SizedBox.shrink();
                return Column(
                  children: [
                    // Stands in for the shell's header.
                    const SesoriRingDock(),
                    Expanded(
                      // A chat that reloads shows its loading view instead.
                      child: showsChat
                          ? scope.transcriptBuilder(state: state, transcript: const Text(_transcriptText))
                          : const SizedBox.shrink(),
                    ),
                    scope.composerBuilder(
                      state: state,
                      composer: composer,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  ),
);

MessageWithParts _user({required String id}) => MessageWithParts(
  info: Message.user(
    id: id,
    sessionID: "ses-1",
    agent: null,
    time: null,
    promptId: null,
    invocation: null,
    handoff: null,
  ),
  parts: const [],
);

MessageWithParts _harnessSet() => const MessageWithParts(
  info: Message.assistant(
    id: "notice-1",
    sessionID: "ses-1",
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.sesori,
    time: null,
    notice: SesoriNotice.harnessSet(pluginId: "claude", harnessName: "Claude Code"),
  ),
  parts: [],
);

MessageWithParts _pagesAnswered() => const MessageWithParts(
  info: Message.assistant(
    id: "notice-answered",
    sessionID: "ses-1",
    agent: null,
    modelID: null,
    providerID: null,
    sender: MessageSender.sesori,
    time: null,
    notice: SesoriNotice.pagesAnswered(pageIds: ["page-1"], todoIds: []),
  ),
  parts: [],
);

MessageWithParts _reply({required String id, required String text}) => MessageWithParts(
  info: Message.assistant(
    id: id,
    sessionID: "ses-1",
    agent: null,
    modelID: null,
    providerID: null,
    time: null,
    notice: null,
  ),
  parts: [MessagePart.text(id: "$id-text", sessionID: "ses-1", messageID: id, text: text)],
);

SessionDetailLoaded _state({
  required List<MessageWithParts> messages,
  SessionStatus status = const SessionStatus.idle(),
  LocalSendPhase localSend = const LocalSendPhase.idle(),
  int? olderMessagesCursor,
  Map<String, String> streamingText = const {},
}) => SessionDetailLoaded(
  launchHandoff: null,
  interaction: const SessionInteractionState.available(displayName: "Claude Code", refreshError: null),
  messages: messages,
  olderMessagesCursor: olderMessagesCursor,
  userMessagesBeforeOldest: 0,
  promptIndex: null,
  streamingText: streamingText,
  sessionStatus: status,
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
  localSend: localSend,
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

/// Sesori's ring at its opening size, centred above the lines.
final _centredRing = find.byWidgetPredicate(
  (widget) => widget is PregoPresence && widget.diameter == SesoriOpening.ringDiameter,
);
