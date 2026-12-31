import "dart:async";
import "dart:ui" show SemanticsAction, SemanticsFlag;

import "package:bloc_test/bloc_test.dart";
import "package:flutter/rendering.dart" show RenderParagraph;
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/transcript_laid_out_list_view.dart"
    show TranscriptBottomInset;
import "package:sesori_app_ui/src/widgets/chat_link.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

class _MockRepository() extends Mock implements SesoriOpeningRepository;

class _MockInboxCubit() extends MockCubit<InboxState> implements InboxCubit {
  @override
  VoiceSurface todoVoiceSurface({required String todoId}) =>
      VoiceSurface(item: todoId, take: ({required field, required words}) => false, round: () => null);
}

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit {
  @override
  final VoiceSurface voiceSurface = VoiceSurface(
    item: "page",
    take: ({required field, required words}) => false,
    round: () => null,
  );
}

class _MockConnectionService() extends Mock implements ConnectionService;

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _MockFileReferenceOpenService() extends Mock implements FileReferenceOpenService;

/// A page that waits for one reply, whose content a test can change.
class _LiveSource({required var PendingPage page}) implements QuestionPageSource {
  final StreamController<void> changed = StreamController.broadcast();
  int submits = 0;

  @override
  String get pageId => page.id;

  @override
  OnlyComputer get computer => const OnlyComputer(bridgeId: null);

  @override
  bool get requiresAnswers => false;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => const Stream.empty();

  @override
  Stream<void> get changes => changed.stream;

  @override
  Future<QuestionPageLookup> lookup() async => QuestionPageLookup.pending(page: page, round: QuestionPageRound.whole);

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) async {
    submits++;
    return const PageSubmitResult.accepted();
  }
}

const _transcriptText = "THE TRANSCRIPT";
const _composerText = "THE COMPOSER";
const _firstLine = "Claude Code and Codex are ready on Studio Mac.";
const _headerKey = Key("header");
const _headerHeight = 54.0;
const _transcriptWidth = 960.0;
const _foundLine =
    "Projects: web-app has unfinished changes; garden-notes has none; two more folders have no recorded state.";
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
    testWidgets("a tapped web link opens, and a file link says it can't be opened", (tester) async {
      _openedLinks.clear();
      await pumpOpening(
        tester,
        state: _state(
          messages: [
            _harnessSet(),
            _reply(id: "a1", text: "See [the guide](https://example.com/guide) and [notes](lib/notes.dart)."),
          ],
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      await tester.tap(find.byType(ChatLink).first);
      await tester.pump();
      expect(_openedLinks, [Uri.parse("https://example.com/guide")]);
      expect(find.text("This link can't be opened"), findsNothing);

      await tester.tap(find.byType(ChatLink).last);
      await tester.pump();
      expect(_openedLinks, hasLength(1));
      expect(find.text("This link can't be opened"), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });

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

    testWidgets("in a wide window Sesori's lines keep to the transcript's column", (tester) async {
      tester.view.physicalSize = const Size(1600, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpOpening(
        tester,
        state: _state(
          messages: [_reply(id: "a1", text: _firstLine)],
        ),
      );
      await tester.pump(const Duration(seconds: 2));

      expect(tester.getTopLeft(find.text(_firstLine)).dx, (1600 - _transcriptWidth) / 2 + PregoSpacing.xl);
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

    testWidgets("a first turn that failed before any message shows the transcript with its error", (tester) async {
      await pumpOpening(
        tester,
        state: _state(
          messages: [
            _harnessSet(),
            const MessageWithParts(
              info: Message.error(
                id: "failed-1",
                sessionID: "ses-1",
                agent: null,
                modelID: null,
                providerID: null,
                errorName: "claude_error",
                errorMessage: "Claude Code could not complete the request.",
                kind: MessageErrorKind.failure,
                time: null,
              ),
              parts: [],
            ),
          ],
        ),
      );
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(_transcriptText), findsOneWidget);
      expect(_centredRing, findsNothing);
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
            missingAttachmentCount: 0,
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

  group("one-tap card", () {
    late _MockInboxCubit inbox;
    late _MockPendingPageCubit page;
    late List<String> pageCubitsMade;

    setUp(() {
      inbox = _MockInboxCubit();
      when(() => inbox.computer).thenReturn(const OnlyComputer(bridgeId: "bridge-a"));
      page = _MockPendingPageCubit();
      pageCubitsMade = [];
      when(
        () => page.state,
      ).thenReturn(
        PageEditing(
          round: QuestionPageRound.whole,
          page: _pastSessions.page,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      when(() => page.submit()).thenAnswer((_) async {});
      when(() => page.retry()).thenAnswer((_) async {});
    });

    Future<SesoriOpeningCubit> pumpCard(
      WidgetTester tester, {
      required List<SesoriInboxPage> waiting,
      SessionDetailLoaded? state,
      bool reducedMotion = false,
      Size screen = const Size(390, 844),
      double textScale = 1,
      double keyboard = 0,
      bool chatInView = true,
      Widget composer = const Text(_composerText),
      bool topBar = false,
      PendingPageCubit? pageCubit,
    }) async {
      final shown =
          state ??
          _state(
            messages: [_reply(id: "a1", text: _firstLine)],
            status: const SessionStatus.busy(since: null),
          );
      tester.view.physicalSize = screen;
      tester.view.devicePixelRatio = 1;
      // The keyboard, as the system reports it to the view.
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      addTearDown(tester.view.reset);
      when(() => inbox.state).thenReturn(_inboxWith(waiting: waiting));
      when(() => sessionCubit.state).thenReturn(shown);
      final opening = SesoriOpeningCubit(repository: repository, sessionId: "ses-1");
      addTearDown(opening.close);
      await tester.pumpWidget(
        _app(
          sessionCubit: sessionCubit,
          opening: opening,
          state: shown,
          reducedMotion: reducedMotion,
          screenReader: false,
          composer: composer,
          textScale: textScale,
          keyboard: keyboard,
          chatInView: chatInView,
          topBar: topBar,
          inbox: inbox,
          createPageCubit: ({required pageId}) {
            pageCubitsMade.add(pageId);
            return pageCubit ?? page;
          },
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      return opening;
    }

    for (final (screen, keyboard) in [
      (const Size(375, 667), 300.0),
      (const Size(320, 568), 260.0),
      // A short desktop window, with no on-screen keyboard.
      (const Size(560, 480), 0.0),
    ]) {
      for (final textScale in [1.3, 2.0]) {
        for (final expanded in [false, true]) {
          final name = "${screen.width.toInt()}×${screen.height.toInt()}, keyboard $keyboard, text ${textScale}x";
          testWidgets("with the keyboard up at large text the card scrolls, and all of it stays in reach "
              "($name, ${expanded ? "Other ideas open" : "closed"})", (tester) async {
            when(
              () => page.state,
            ).thenReturn(
              PageEditing(
                round: QuestionPageRound.whole,
                page: _bigOffer.page,
                draft: PageDraft.empty,
                feedback: const PageFeedbackNone(),
              ),
            );
            await pumpCard(
              tester,
              waiting: [_bigOffer],
              screen: screen,
              textScale: textScale,
              keyboard: keyboard,
              composer: const SizedBox(height: 64, child: Text(_composerText)),
            );
            final primary = find.byKey(const Key("sesori-opening-card-suggested"));
            final composer = find.text(_composerText);
            // The card opens at its answers. At 2x text with the keyboard up the
            // wrapped suggested answer can be taller than the card's room, so its
            // lower part is what shows, and taps.
            expect(primary.hitTestable(at: const Alignment(0, 0.8)), findsOneWidget);
            if (expanded) {
              await tester.tap(find.byKey(const Key("sesori-opening-card-other-ideas")));
              await tester.pump();
              await tester.pump(const Duration(seconds: 1));
              for (final option in ["example", "other", "later"]) {
                final row = find.byKey(Key("sesori-opening-card-option-$option"));
                await tester.ensureVisible(row);
                await tester.pump();
                expect(row.hitTestable(), findsOneWidget, reason: option);
              }
            }
            // Scrolled back to its top, the card shows the question's first line.
            final question = find.text("Want me to tidy yesterday's unfinished changes in web-app?");
            await tester.drag(find.byKey(const Key("sesori-opening-card")), const Offset(0, 2000));
            await tester.pump();
            expect(question.hitTestable(at: const Alignment(0, -0.95)), findsOneWidget);
            expect(composer.hitTestable(), findsOneWidget);

            await tester.ensureVisible(primary);
            await tester.pump();
            await tester.tap(primary);
            verify(() => page.setChoice(questionId: "q-big", optionId: "yes, tidy them")).called(1);
          });
        }
      }
    }

    // A phone with the tab bar under the chat, a small phone, and a desktop
    // window, which shares this page.
    for (final screen in [const Size(390, 680), const Size(320, 568), const Size(900, 640)]) {
      testWidgets("Sesori's last line stays above the card, as it shows and as Other ideas opens "
          "(${screen.width.toInt()}×${screen.height.toInt()})", (tester) async {
        when(
          () => page.state,
        ).thenReturn(
          PageEditing(
            round: QuestionPageRound.whole,
            page: _bigOffer.page,
            draft: PageDraft.empty,
            feedback: const PageFeedbackNone(),
          ),
        );
        await pumpCard(
          tester,
          waiting: [_bigOffer],
          screen: screen,
          state: _state(
            messages: [
              _reply(id: "a1", text: _firstLine),
              _reply(id: "a2", text: _foundLine),
            ],
            status: const SessionStatus.busy(since: null),
          ),
          composer: const SizedBox(height: 64, child: Text(_composerText)),
        );
        await tester.pump(const Duration(seconds: 2));
        final card = find.byKey(const Key("sesori-opening-card"));
        void expectLastLineAboveCard(String when) {
          final line = tester.getRect(find.text(_foundLine));
          final cardTop = tester.getTopLeft(card).dy;
          expect(line.bottom, lessThanOrEqualTo(cardTop), reason: "$when: line $line, card top $cardTop");
          // On a small phone a tall card leaves room for the line's end only.
          expect(line.bottom, greaterThan(0), reason: "$when: line $line in view");
        }

        expectLastLineAboveCard("card shown");
        await tester.tap(find.byKey(const Key("sesori-opening-card-other-ideas")));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        expectLastLineAboveCard("Other ideas opening");
        await tester.pump(const Duration(seconds: 1));
        expectLastLineAboveCard("Other ideas open");
      });
    }

    // Under the session page's header, at large text: the card never grows
    // so tall that it hides the last line of Sesori's words.
    for (final screen in [const Size(320, 568), const Size(390, 680)]) {
      for (final textScale in [1.3, 2.0]) {
        testWidgets("at ${textScale}x text Sesori's last line stays fully in view between the header and the card "
            "(${screen.width.toInt()}×${screen.height.toInt()})", (tester) async {
          when(
            () => page.state,
          ).thenReturn(
            PageEditing(
              round: QuestionPageRound.whole,
              page: _bigOffer.page,
              draft: PageDraft.empty,
              feedback: const PageFeedbackNone(),
            ),
          );
          await pumpCard(
            tester,
            waiting: [_bigOffer],
            screen: screen,
            textScale: textScale,
            topBar: true,
            state: _state(
              messages: [
                _reply(id: "a1", text: _firstLine),
                _reply(id: "a2", text: _foundLine),
              ],
              status: const SessionStatus.busy(since: null),
            ),
            composer: const SizedBox(height: 64, child: Text(_composerText)),
          );
          await tester.pump(const Duration(seconds: 2));
          void expectLastLineInView(String when) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: find.text(_foundLine), matching: find.byType(RichText), matchRoot: true).first,
            );
            final boxes = paragraph.getBoxesForSelection(
              const TextSelection(baseOffset: _foundLine.length - 1, extentOffset: _foundLine.length),
            );
            final lastLine = boxes.last.toRect().shift(paragraph.localToGlobal(Offset.zero));
            final headerBottom = tester.getBottomLeft(find.byKey(_headerKey)).dy;
            final cardTop = tester.getTopLeft(find.byKey(const Key("sesori-opening-card"))).dy;
            final reason = "$when: last line $lastLine, header bottom $headerBottom, card top $cardTop";
            expect(lastLine.top, greaterThanOrEqualTo(headerBottom), reason: reason);
            expect(lastLine.bottom, lessThanOrEqualTo(cardTop), reason: reason);
          }

          expectLastLineInView("card shown");
          await tester.tap(find.byKey(const Key("sesori-opening-card-other-ideas")));
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expectLastLineInView("Other ideas open");
        });
      }
    }

    // Every answer reads in full at 2x text: a long label wraps and its button
    // grows, rather than ending in an ellipsis.
    for (final screen in [const Size(320, 568), const Size(390, 680)]) {
      testWidgets("at 2x text every answer's label shows in full (${screen.width.toInt()}×${screen.height.toInt()})", (
        tester,
      ) async {
        when(
          () => page.state,
        ).thenReturn(
          PageEditing(
            round: QuestionPageRound.whole,
            page: _longAnswers.page,
            draft: PageDraft.empty,
            feedback: const PageFeedbackNone(),
          ),
        );
        await pumpCard(
          tester,
          waiting: [_longAnswers],
          screen: screen,
          textScale: 2,
          composer: const SizedBox(height: 64, child: Text(_composerText)),
        );
        await tester.tap(find.byKey(const Key("sesori-opening-card-other-ideas")));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final cardRect = tester.getRect(find.byKey(const Key("sesori-opening-card")));
        for (final label in _longAnswerLabels) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: find.text(label), matching: find.byType(RichText), matchRoot: true).first,
          );
          final rect = paragraph.localToGlobal(Offset.zero) & paragraph.size;
          expect(paragraph.didExceedMaxLines, isFalse, reason: "$label is cut off");
          expect(paragraph.text.toPlainText(), label);
          expect(rect.left, greaterThanOrEqualTo(cardRect.left), reason: "$label overflows the card");
          expect(rect.right, lessThanOrEqualTo(cardRect.right), reason: "$label overflows the card");
        }
      });
    }

    testWidgets("an updated page shows as opened, and a tap answers that version", (tester) async {
      final updated = _inboxPage(
        id: _pastSessions.page.id,
        sessionId: testConstSession.id,
        title: "Past sessions",
        intro: null,
        question: _single(id: "q-past-2", title: "Read your recent chats?", body: null, labels: ["Read them", "Skip"]),
        opening: SesoriOpeningPage.pastSessions,
      );
      when(
        () => page.state,
      ).thenReturn(
        PageEditing(
          round: QuestionPageRound.whole,
          page: updated.page,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      await pumpCard(tester, waiting: [_pastSessions]);

      expect(find.text("Read your recent chats?"), findsOneWidget);
      expect(find.text("Learn from your past sessions?"), findsNothing);
      await tester.tap(find.byKey(const Key("sesori-opening-card-suggested")));
      verify(() => page.setChoice(questionId: "q-past-2", optionId: "read them")).called(1);
      verify(() => page.submit()).called(1);
    });

    testWidgets("an opened page that is no longer one choice shows no card, stays in the Inbox and is reported once", (
      tester,
    ) async {
      final states = StreamController<PendingPageState>();
      addTearDown(states.close);
      whenListen(page, states.stream, initialState: const PageLoading());
      final opening = await pumpCard(tester, waiting: [_pastSessions]);
      expect(find.byKey(const Key("sesori-opening-card")), findsOneWidget);

      // Sesori changed the page since the Inbox listed it: one required text
      // question under the same page id.
      final textRevision = _inboxPage(
        id: _pastSessions.page.id,
        sessionId: testConstSession.id,
        title: "Past sessions",
        intro: null,
        question: const PageQuestion(
          id: "q-notes",
          title: "Anything to add?",
          body: null,
          images: [],
          kind: PageQuestionKind.text(),
          isRequired: true,
        ),
        opening: SesoriOpeningPage.pastSessions,
      ).page;
      states.add(
        PageEditing(
          round: QuestionPageRound.whole,
          page: textRevision,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byKey(const Key("sesori-opening-card")), findsNothing);
      verifyNever(
        () => page.setChoice(
          questionId: any(named: "questionId"),
          optionId: any(named: "optionId"),
        ),
      );
      verifyNever(() => page.submit());
      expect(opening.state, isNot(SesoriOpeningState.done));
      verify(
        () => inbox.reportInvalidOpeningPage(
          pageId: _pastSessions.page.id,
          opening: SesoriOpeningPage.pastSessions,
          reason: any(named: "reason"),
        ),
      ).called(1);
    });

    testWidgets("Sesori's question and its body are selectable, the answers are not", (tester) async {
      await pumpCard(tester, waiting: [_pastSessions]);

      for (final text in ["Learn from your past sessions?", "I'll read only what you allow."]) {
        expect(
          find.ancestor(of: find.text(text), matching: find.byType(PregoReadableSelectionArea)),
          findsOneWidget,
          reason: text,
        );
      }
      expect(
        find.ancestor(
          of: find.byKey(const Key("sesori-opening-card-suggested")),
          matching: find.byType(PregoReadableSelectionArea),
        ),
        findsNothing,
      );
    });

    testWidgets("a chat out of view leaves the page unopened until it shows", (tester) async {
      await pumpCard(tester, waiting: [_pastSessions], chatInView: false);
      expect(pageCubitsMade, isEmpty);
      expect(find.byKey(const Key("sesori-opening-card")), findsNothing);

      await pumpCard(tester, waiting: [_pastSessions]);
      expect(pageCubitsMade, [_pastSessions.page.id]);
    });

    testWidgets("Sesori's past-sessions question shows over the composer, which shows with it", (tester) async {
      await pumpCard(tester, waiting: [_pastSessions]);

      expect(find.text("Learn from your past sessions?"), findsOneWidget);
      expect(find.text("I'll read only what you allow."), findsOneWidget);
      expect(find.text("Learn from my past sessions"), findsOneWidget);
      // The other answer waits behind "Other ideas".
      expect(find.text("Start fresh"), findsNothing);
      expect(find.text("Other ideas"), findsOneWidget);
      expect(pageCubitsMade, [_pastSessions.page.id]);
      // Sesori's turn still runs, yet the composer shows with the card.
      expect(_composerOpacity(tester), 1);
    });

    testWidgets("a tap on the suggested answer sends it and ends the opening", (tester) async {
      final opening = await pumpCard(tester, waiting: [_pastSessions]);

      await tester.tap(find.byKey(const Key("sesori-opening-card-suggested")));
      await tester.pump();

      verify(() => page.setChoice(questionId: "q-past", optionId: "learn")).called(1);
      verify(() => page.submit()).called(1);
      await tester.pump();
      expect(opening.state, SesoriOpeningState.done);
    });

    testWidgets("Other ideas opens the other answers in place, and one answers with it", (tester) async {
      final states = StreamController<PendingPageState>();
      addTearDown(states.close);
      whenListen(
        page,
        states.stream,
        initialState: PageEditing(
          round: QuestionPageRound.whole,
          page: _pastSessions.page,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      await pumpCard(tester, waiting: [_pastSessions]);

      await tester.tap(find.byKey(const Key("sesori-opening-card-other-ideas")));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key("sesori-opening-card-option-fresh")));
      await tester.pump();

      verify(() => page.setChoice(questionId: "q-past", optionId: "fresh")).called(1);
      verify(() => page.submit()).called(1);

      // The wait shows on the answer the user tapped, not on the suggested one.
      states.add(
        PageSubmitting(
          round: QuestionPageRound.whole,
          page: _pastSessions.page,
          draft: PageDraft.empty,
          action: PageAction.submit,
        ),
      );
      await tester.pump();
      expect(
        tester.widget<PregoButtonsSolid>(find.byKey(const Key("sesori-opening-card-suggested"))).isLoading,
        isFalse,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key("sesori-opening-card-option-fresh")),
          matching: find.byType(PregoActivityIndicator),
        ),
        findsOneWidget,
      );
    });

    testWidgets("under reduced motion Other ideas opens at once", (tester) async {
      await pumpCard(tester, waiting: [_pastSessions], reducedMotion: true);

      await tester.tap(find.byKey(const Key("sesori-opening-card-other-ideas")));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text("Start fresh"), findsOneWidget);
    });

    testWidgets("until the page opens, the answer shows it is busy, and a tap sends nothing", (tester) async {
      when(() => page.state).thenReturn(const PageLoading());
      await pumpCard(tester, waiting: [_pastSessions]);

      expect(
        tester.widget<PregoButtonsSolid>(find.byKey(const Key("sesori-opening-card-suggested"))).isLoading,
        isTrue,
      );
      await tester.tap(find.byKey(const Key("sesori-opening-card-suggested")));
      verifyNever(() => page.submit());
    });

    testWidgets("an answer that didn't send says so, and the next tap sends again", (tester) async {
      when(() => page.state).thenReturn(
        PageEditing(
          round: QuestionPageRound.whole,
          page: _pastSessions.page,
          draft: PageDraft.empty,
          feedback: PageFeedbackFailed(action: PageAction.submit, cause: ApiError.generic(), pageChanged: false),
        ),
      );
      await pumpCard(tester, waiting: [_pastSessions]);

      expect(find.text("That didn't reach Sesori. Tap your answer again."), findsOneWidget);
      await tester.tap(find.byKey(const Key("sesori-opening-card-suggested")));
      verify(() => page.submit()).called(1);
    });

    testWidgets("a page Sesori changes while it shows says so, not that an answer failed", (tester) async {
      final connection = _MockConnectionService();
      when(() => connection.status).thenAnswer((_) => BehaviorSubject.seeded(const ConnectionStatus.disconnected()));
      when(() => connection.currentStatus).thenReturn(const ConnectionStatus.disconnected());
      when(() => connection.dataMayBeStale).thenAnswer((_) => const Stream.empty());
      final source = _LiveSource(page: _pastSessions.page);
      addTearDown(source.changed.close);
      final live = PendingPageCubit(
        source: source,
        drafts: inMemoryPageDraftRepository(authSession: FakeAuthSession(initialState: const AuthState.initial())),
        filePreviews: _MockFilePreviewRepository(),
        connectionService: connection,
        fileReferenceOpener: _MockFileReferenceOpenService(),
      );
      await pumpCard(tester, waiting: [_pastSessions], pageCubit: live);
      expect(find.text("Learn from your past sessions?"), findsOneWidget);

      source
        ..page = _inboxPage(
          id: _pastSessions.page.id,
          sessionId: testConstSession.id,
          title: "Past sessions",
          intro: null,
          question: _single(id: "q-past", title: "Read your recent chats?", body: null, labels: ["Read them", "Skip"]),
          opening: SesoriOpeningPage.pastSessions,
        ).page
        ..changed.add(null);
      // Sesori's ring never settles.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text("Read your recent chats?"), findsOneWidget);
      expect(source.submits, 0);
      expect(find.text("That didn't reach Sesori. Tap your answer again."), findsNothing);
      expect(find.text("Sesori updated this question. Tap your answer."), findsOneWidget);
    });

    testWidgets("an answer to a page already back with Sesori says that nothing was sent", (tester) async {
      when(() => page.state).thenReturn(
        PageEditing(
          round: QuestionPageRound.whole,
          page: _pastSessions.page,
          draft: PageDraft.empty,
          feedback: const PageFeedbackWithSesori(),
        ),
      );
      await pumpCard(tester, waiting: [_pastSessions]);
      expect(find.text("Sesori is already working on this page. Nothing was sent."), findsOneWidget);
      expect(find.text("That didn't reach Sesori. Tap your answer again."), findsNothing);
    });

    testWidgets("a page that didn't open says so, and a tap opens it again", (tester) async {
      when(() => page.state).thenReturn(PageLoadFailed(cause: ApiError.generic()));
      await pumpCard(tester, waiting: [_pastSessions]);

      expect(find.text("Couldn't open this question. Tap an answer to try again."), findsOneWidget);
      await tester.tap(find.byKey(const Key("sesori-opening-card-suggested")));
      verify(() => page.retry()).called(1);
    });

    testWidgets("the offer still shows after the opening ended, until the user writes", (tester) async {
      final answered = _state(
        messages: [
          _reply(id: "a1", text: _firstLine),
          _pagesAnswered(),
        ],
      );
      when(
        () => page.state,
      ).thenReturn(
        PageEditing(
          round: QuestionPageRound.whole,
          page: _offer.page,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      await pumpCard(tester, waiting: [_offer], state: answered);
      expect(find.text("Want me to tidy yesterday's changes?"), findsOneWidget);
      // The opening ended with the first answer; the transcript shows.
      expect(find.text(_transcriptText), findsOneWidget);

      await pumpCard(
        tester,
        waiting: [_offer],
        state: _state(messages: [_user(id: "u1")]),
      );
      expect(find.byKey(const Key("sesori-opening-card")), findsNothing);
    });

    testWidgets("every other page stays in the Inbox: a contextual approval, or another chat's question", (
      tester,
    ) async {
      await pumpCard(
        tester,
        waiting: [
          _moveAgentApproval,
          _inAgentChat,
        ],
      );

      expect(find.byKey(const Key("sesori-opening-card")), findsNothing);
      expect(find.text("Move Reviewer to Work?"), findsNothing);
      expect(pageCubitsMade, isEmpty);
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

/// The web links the opening asked the shell to open.
final List<Uri> _openedLinks = [];

Widget _app({
  required SessionDetailCubit sessionCubit,
  required SesoriOpeningCubit opening,
  required SessionDetailLoaded state,
  required bool reducedMotion,
  required bool screenReader,
  required Widget composer,
  bool showsChat = true,
  InboxCubit? inbox,
  PendingPageCubit Function({required String pageId})? createPageCubit,
  double textScale = 1,
  double keyboard = 0,
  bool chatInView = true,
  bool topBar = false,
}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        disableAnimations: reducedMotion,
        accessibleNavigation: screenReader,
        textScaler: TextScaler.linear(textScale),
        viewInsets: EdgeInsets.only(bottom: keyboard),
      ),
      child: Scaffold(
        // As the shells do: the host draws the ring the opening reports.
        body: SesoriRingHost(
          sessionId: "ses-1",
          chatInView: true,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<SessionDetailCubit>.value(value: sessionCubit),
              BlocProvider<SesoriOpeningCubit>.value(value: opening),
            ],
            child: _inSesoriShell(
              inbox: inbox,
              createPageCubit: createPageCubit,
              chatInView: chatInView,
              child: SesoriOpening(
                sessionId: "ses-1",
                transcriptWidth: _transcriptWidth,
                openExternalLink: ({required url, required mode}) async {
                  _openedLinks.add(url);
                  return true;
                },
                child: Builder(
                  builder: (context) {
                    final scope = SessionDetailOpeningScope.maybeOf(context);
                    if (scope == null) return const SizedBox.shrink();
                    // As the session page lays them out: the composer floats
                    // over the bottom of the transcript, which keeps clear of
                    // the controls floating over it. A chat that reloads shows
                    // its loading view instead.
                    final chat = PregoFloatingBottomControlsLayout(
                      contentBuilder: (context, controlsHeight) => TranscriptBottomInset(
                        inset: controlsHeight,
                        child: showsChat
                            ? scope.transcriptBuilder(state: state, transcript: const Text(_transcriptText))
                            : const SizedBox.shrink(),
                      ),
                      controls: scope.composerBuilder(state: state, composer: composer),
                    );
                    if (topBar) {
                      // The session page's header, over the top of the chat.
                      return PregoTopBarOverlay(
                        backgroundColor: const Color(0xFFFFFFFF),
                        bar: const SizedBox(key: _headerKey, height: _headerHeight, child: SesoriRingDock()),
                        // As the session page does: the chat fills the page
                        // and insets its top by the header's height.
                        child: Builder(
                          builder: (context) => ClipRect(
                            child: PregoTopBarInsetScope(
                              baseInset: MediaQuery.paddingOf(context).top,
                              bannerHeight: const AlwaysStoppedAnimation<double>(0),
                              child: chat,
                            ),
                          ),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        // Stands in for the shell's header.
                        const SesoriRingDock(),
                        Expanded(child: chat),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

SesoriInboxPage _inboxPage({
  required String id,
  required String sessionId,
  required String title,
  required String? intro,
  required PageQuestion question,
  required SesoriOpeningPage? opening,
}) => SesoriInboxPage(
  page: PendingPage(
    id: id,
    sessionId: sessionId,
    displaySessionId: null,
    title: title,
    intro: intro,
    sections: [
      PageSection(heading: null, body: null, images: const [], questions: [question]),
    ],
  ),
  priority: SesoriInboxPriority.normal,
  forAgent: null,
  createdAt: 1,
  openedAt: null,
  updatedAt: null,
  revision: 0,
  state: const SesoriInboxPageState.pending(),
  lastReadAt: null,
  readAt: null,
  snoozedUntil: null,
  returnedAt: null,
  notificationId: null,
  handedOverAt: null,
  result: null,
  sentParts: null,
  refineNote: null,
  replyMode: null,
  opening: opening,
);

PageQuestion _single({
  required String id,
  required String title,
  required String? body,
  required List<String> labels,
}) => PageQuestion(
  id: id,
  title: title,
  body: body,
  images: const [],
  kind: PageQuestionKind.single(
    options: [
      for (final label in labels)
        PageOption(
          id: switch (label) {
            "Learn from my past sessions" => "learn",
            "Start fresh" => "fresh",
            _ => label.toLowerCase(),
          },
          label: label,
          description: null,
          image: null,
          recommended: false,
        ),
    ],
  ),
  isRequired: true,
);

final _pastSessions = _inboxPage(
  id: "page-past",
  sessionId: testConstSession.id,
  title: "Past sessions",
  intro: null,
  question: _single(
    id: "q-past",
    title: "Learn from your past sessions?",
    body: "I'll read only what you allow.",
    labels: ["Learn from my past sessions", "Start fresh"],
  ),
  opening: SesoriOpeningPage.pastSessions,
);

final _offer = _inboxPage(
  id: "page-offer",
  sessionId: testConstSession.id,
  title: "First offer",
  intro: null,
  question: _single(
    id: "q-offer",
    title: "Want me to tidy yesterday's changes?",
    body: null,
    labels: ["Tidy them", "Show me an example"],
  ),
  opening: SesoriOpeningPage.offer,
);

/// An offer with three other ideas and a long question, for tight layouts.
const _longAnswerLabels = [
  "Learn from my past sessions",
  "Start fresh and skip the past sessions",
  "Ask me again after the first helper",
];

/// A past-sessions question whose answers are too long for one line at 2x.
final _longAnswers = _inboxPage(
  id: "page-long",
  sessionId: testConstSession.id,
  title: "Past sessions",
  intro: null,
  question: _single(id: "q-long", title: "Learn from your past sessions?", body: null, labels: _longAnswerLabels),
  opening: SesoriOpeningPage.pastSessions,
);

final _bigOffer = _inboxPage(
  id: "page-big",
  sessionId: testConstSession.id,
  title: "First offer",
  intro: null,
  question: _single(
    id: "q-big",
    title: "Want me to tidy yesterday's unfinished changes in web-app?",
    body: "A helper can finish them while you look at something else. Nothing is pushed without you.",
    labels: ["Yes, tidy them", "Example", "Other", "Later"],
  ),
  opening: SesoriOpeningPage.offer,
);

/// Sesori's question filed for an agent's chat, not this one.
final _inAgentChat = _inboxPage(
  id: "page-agent",
  sessionId: "agent-1",
  title: "Past sessions",
  intro: null,
  question: _single(id: "q-agent", title: "Learn from your past sessions?", body: null, labels: ["Start fresh"]),
  opening: SesoriOpeningPage.pastSessions,
);

/// A contextual approval Sesori files in its own chat: it keeps its intro and
/// Reject in the Inbox's page, never a card.
final _moveAgentApproval = _inboxPage(
  id: "page-move",
  sessionId: testConstSession.id,
  title: "Move Reviewer to Work?",
  intro: "Reviewer works on the Work projects now.",
  question: _single(id: "q-move", title: "Move Reviewer to Work?", body: null, labels: ["Move it", "Keep it"]),
  opening: null,
);

InboxState _inboxWith({required List<SesoriInboxPage> waiting}) => InboxState.loaded(
  waitingPages: waiting,
  answeredPages: const [],
  olderPages: const InboxOlder.none(),
  openTodos: const [],
  settledTodos: const [],
  olderTodos: const InboxOlder.none(),
  filter: InboxFilter.open,
  itemFilter: InboxItemFilter.none,
  todoOutcomes: const {},
  tracksRead: true,
  handsOver: false,
  handedOverPages: const [],
  handedOverTodos: const [],
);

/// The chat as the shells host it, with the profile's Inbox and its pages,
/// when the test gives them.
Widget _inSesoriShell({
  required InboxCubit? inbox,
  required PendingPageCubit Function({required String pageId})? createPageCubit,
  required bool chatInView,
  required Widget child,
}) => switch ((inbox, createPageCubit)) {
  (final inbox?, final createPageCubit?) => SessionDetailRouteVisibility(
    isVisible: chatInView,
    child: BlocProvider<InboxCubit>.value(
      value: inbox,
      child: SesoriChatActions(
        openAnsweredPages: ({required pageIds}) {},
        openTodo: ({required todoId}) {},
        openSettledTodos: ({required todoIds}) {},
        undoSkillShare: ({required skillId}) => throw UnimplementedError("Skill shares are not under test"),
        createPendingPageCubit: createPageCubit,
        composerTakesKeyboard: false,
        child: child,
      ),
    ),
  ),
  _ => child,
};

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
  promptBeforeOldest: null,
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
  account: null,
  computerAccountEmail: null,
);

/// Sesori's ring at its opening size, centred above the lines.
final _centredRing = find.byWidgetPredicate(
  (widget) => widget is PregoPresence && widget.diameter == SesoriOpening.ringDiameter,
);
