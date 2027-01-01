import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../support/image_actions_fixture.dart";

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit {
  @override
  final VoiceSurface voiceSurface = VoiceSurface(
    item: "page",
    take: ({required field, required words}) => false,
    round: () => null,
  );
}

PageQuestion _choice({required String id, required String title}) => PageQuestion(
  id: id,
  title: title,
  body: null,
  images: const [],
  kind: const PageSingleChoice(
    options: [
      PageOption(id: "a", label: "Yes", description: null, image: null, recommended: false),
      PageOption(id: "b", label: "No", description: null, image: null, recommended: false),
    ],
  ),
  isRequired: false,
);

PageQuestion _text({required String id, required String title}) => PageQuestion(
  id: id,
  title: title,
  body: null,
  images: const [],
  kind: const PageTextInput(),
  isRequired: false,
);

final PageQuestion _tent = _choice(id: "tent", title: "Rent a tent?");
final PageQuestion _lamps = _choice(id: "lamps", title: "Bring lamps?");
final PageQuestion _sign = _text(id: "sign", title: "What goes on the sign?");

PendingPage _page({required List<PageQuestion> questions, String intro = "What we bring."}) => PendingPage(
  id: "page",
  sessionId: "orchestrator",
  displaySessionId: null,
  title: "Spring market",
  intro: intro,
  sections: [
    for (final question in questions) PageSection(heading: null, body: null, images: const [], questions: [question]),
  ],
);

QuestionPageRound _round({
  QuestionPageReplies replies = QuestionPageReplies.parts,
  String? whatChanged,
  List<SesoriInboxSentPart> sentEarlier = const [],
  Set<String> updated = const {},
}) => QuestionPageRound(
  replies: replies,
  whatChanged: whatChanged,
  sentEarlier: sentEarlier,
  updatedQuestionIds: updated,
);

const _submit = Key("question-page-submit");
const _refine = Key("question-page-refine");
const _message = Key("question-page-refine-note");

void main() {
  late _MockPendingPageCubit cubit;
  late StreamController<PendingPageState> states;

  /// The unsent notes, which the sheets' fields follow.
  late String? refineNote;
  late String? rejectNote;
  final page = _page(questions: [_tent, _lamps, _sign]);
  final one = PageDraft.empty.withChoice(questionId: "tent", optionId: "a");
  final all = one.withChoice(questionId: "lamps", optionId: "b").withText(questionId: "sign", text: "Bread");

  setUpAll(() async {
    registerFallbackValue(page);
    registerFallbackValue(PageDraft.empty);
    registerFallbackValue(QuestionPageReplies.parts);
    final font = FontLoader(PregoTextTheme.fontFamily);
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
  });

  setUp(() {
    cubit = _MockPendingPageCubit();
    states = StreamController<PendingPageState>.broadcast();
    addTearDown(states.close);
    when(() => cubit.requiresAnswers).thenReturn(false);
    when(() => cubit.canReject).thenReturn(true);
    when(() => cubit.takesRejectNote).thenReturn(true);
    refineNote = null;
    rejectNote = null;
    when(() => cubit.refineNote).thenAnswer((_) => refineNote);
    when(() => cubit.rejectNote).thenAnswer((_) => rejectNote);
    when(() => cubit.setRefineNote(note: any(named: "note"))).thenAnswer(
      (invocation) => refineNote = invocation.namedArguments[#note] as String,
    );
    when(() => cubit.setRejectNote(note: any(named: "note"))).thenAnswer(
      (invocation) => rejectNote = invocation.namedArguments[#note] as String,
    );
    when(() => cubit.submit()).thenAnswer((_) async {});
    when(() => cubit.sendAnswers()).thenAnswer((_) async {});
    when(() => cubit.refine(note: any(named: "note"))).thenAnswer((_) async {});
    when(
      () => cubit.unanswered(
        page: any(named: "page"),
        draft: any(named: "draft"),
        replies: any(named: "replies"),
      ),
    ).thenAnswer(
      (invocation) => (invocation.namedArguments[#draft] as PageDraft).unansweredIn(
        page: invocation.namedArguments[#page] as PendingPage,
        noteAnswers: invocation.namedArguments[#replies] != QuestionPageReplies.decision,
      ),
    );
  });

  PageEditing editing({
    PendingPage? of,
    required PageDraft draft,
    QuestionPageRound? round,
    PageFeedback feedback = const PageFeedbackNone(),
  }) => PageEditing(page: of ?? page, round: round ?? _round(), draft: draft, feedback: feedback);

  Future<void> pumpScreen(WidgetTester tester, {required PendingPageState state, double textScale = 1}) async {
    tester.view.physicalSize = const Size(375 * 3, 667 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(cubit, states.stream, initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: imageActionsScope(saver: RecordingImageSaver(), child: child),
        ),
        home: SessionDetailPresentationScope(
          returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          openHarnessSettings: () {},
          openBridgeSettings: () {},
          openSideChat: null,
          messageImageRepository: () => throw UnimplementedError(),
          sessionRepository: () => throw UnimplementedError(),
          createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
          createPendingFormCubit: ({required requestId, required sessionId}) => throw UnimplementedError(),
          createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
          createExternalActionCubit: ({required requestId, required sessionId}) => throw UnimplementedError(),
          openExternalLink: ({required url, required mode}) async => false,
          openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          child: BlocProvider<PendingPageCubit>.value(
            value: cubit,
            child: QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {}),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> emit(WidgetTester tester, PendingPageState state) async {
    states.add(state);
    await tester.pumpAndSettle();
  }

  String submitLabel(WidgetTester tester) => tester.widget<PregoButtonsSolid>(find.byKey(_submit)).label ?? "";

  Finder field(Key key) => find.descendant(of: find.byKey(key), matching: find.byType(TextField));

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key("question-page-menu")));
    await tester.pumpAndSettle();
  }

  testWidgets("the one main button sends the answers so far, and submits once all are given", (tester) async {
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));
    expect(submitLabel(tester), "Submit");
    expect(find.text("3 left"), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(_refine)).dx,
      lessThan(tester.getTopLeft(find.byKey(_submit)).dx),
    );

    await emit(tester, editing(draft: one));
    expect(submitLabel(tester), "Send 1 of 3 answers");
    expect(find.text("2 left"), findsNothing);
    await tester.tap(find.byKey(_submit));
    await tester.pumpAndSettle();
    verify(() => cubit.sendAnswers()).called(1);
    verifyNever(() => cubit.submit());

    await emit(tester, editing(draft: all));
    expect(submitLabel(tester), "Submit");
    await tester.tap(find.byKey(_submit));
    await tester.pumpAndSettle();
    verify(() => cubit.submit()).called(1);
  });

  testWidgets("with nothing answered a tap goes to the first question and says why", (tester) async {
    final state = editing(draft: PageDraft.empty);
    await pumpScreen(tester, state: state);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final refused = editing(
      draft: PageDraft.empty,
      feedback: const PageFeedbackNothingAnswered(firstQuestionId: "tent"),
    );
    when(() => cubit.sendAnswers()).thenAnswer((_) async {
      when(() => cubit.state).thenReturn(refused);
      states.add(refused);
    });
    await tester.tap(find.byKey(_submit));
    await tester.pumpAndSettle();
    expect(find.text("Answer a question first, or use Refine to write to Sesori."), findsOneWidget);
    expect(tester.getTopLeft(find.text("Rent a tent?")).dy, inInclusiveRange(0, 200));
  });

  testWidgets("Refine asks for a message, keeps it when closed, and sends it", (tester) async {
    await pumpScreen(tester, state: editing(draft: one));
    await tester.tap(find.byKey(_refine));
    await tester.pumpAndSettle();
    expect(find.text("Refine this page"), findsOneWidget);
    expect(find.textContaining("Your answer stays as it is and isn't sent yet."), findsOneWidget);
    expect(find.textContaining("Secrets you typed"), findsNothing);

    // An empty message says why it isn't sent.
    await tester.tap(find.byKey(const Key("question-page-refine-confirm")));
    await tester.pumpAndSettle();
    expect(find.text("Write what Sesori should know or change"), findsOneWidget);
    verifyNever(() => cubit.refine(note: any(named: "note")));

    await tester.enterText(field(_message), "  Fewer questions ");
    await tester.tap(find.byKey(const Key("question-page-refine-cancel")));
    await tester.pumpAndSettle();
    verifyNever(() => cubit.refine(note: any(named: "note")));

    await tester.tap(find.byKey(_refine));
    await tester.pumpAndSettle();
    expect(find.text("  Fewer questions "), findsOneWidget);
    await tester.tap(find.byKey(const Key("question-page-refine-confirm")));
    await tester.pumpAndSettle();
    verify(() => cubit.refine(note: "Fewer questions")).called(1);
  });

  testWidgets("a page answered elsewhere and given back while open starts with an empty message", (tester) async {
    refineNote = "Shorter";
    await pumpScreen(tester, state: editing(draft: one));
    refineNote = null;
    await emit(
      tester,
      PageReadOnly(
        page: page,
        sentEarlier: const [],
        draft: one,
        reason: const PageAnsweredElsewhere(followUp: null),
      ),
    );
    await emit(tester, editing(draft: PageDraft.empty));
    await tester.tap(find.byKey(_refine));
    await tester.pumpAndSettle();
    expect(find.text("Shorter"), findsNothing);
  });

  testWidgets("the Refine and Reject sheets start from the unsent notes and save what is typed", (tester) async {
    refineNote = "Shorter";
    rejectNote = "Not now";
    await pumpScreen(tester, state: editing(draft: one));
    await tester.tap(find.byKey(_refine));
    await tester.pumpAndSettle();
    expect(find.text("Shorter"), findsOneWidget);
    await tester.enterText(field(_message), "Shorter, please");
    verify(() => cubit.setRefineNote(note: "Shorter, please")).called(1);
    await tester.tap(find.byKey(const Key("question-page-refine-cancel")));
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(find.byKey(const Key("question-page-reject")));
    await tester.pumpAndSettle();
    expect(find.text("Not now"), findsOneWidget);
    await tester.enterText(field(const Key("question-page-reject-note")), "Not this week");
    verify(() => cubit.setRejectNote(note: "Not this week")).called(1);
  });

  group("a page that changes before the user sends", () {
    const updated = "This page was updated. Your answers are kept; check them.";

    /// The new version. An edit since cleared the line that said it changed.
    PageEditing changed({required QuestionPageReplies replies}) => editing(
      of: _page(questions: [_lamps, _sign, _tent]),
      draft: one,
      round: _round(replies: replies),
    );

    void nothingSent() {
      verifyNever(() => cubit.submit());
      verifyNever(() => cubit.sendAnswers());
      verifyNever(() => cubit.refine(note: any(named: "note")));
      verifyNever(() => cubit.reject(note: any(named: "note")));
      expect(find.text(updated).hitTestable(), findsOneWidget);
    }

    setUp(() {
      when(() => cubit.reject(note: any(named: "note"))).thenAnswer((_) async {});
      when(() => cubit.showPageChanged()).thenAnswer((_) {
        final PageEditing(:page, :draft, :round) = cubit.state as PageEditing;
        states.add(editing(of: page, draft: draft, round: round, feedback: const PageFeedbackChanged()));
      });
    });

    testWidgets("under the menu does not submit and skip the rest", (tester) async {
      await pumpScreen(tester, state: editing(draft: one));
      await openMenu(tester);
      await emit(tester, changed(replies: QuestionPageReplies.parts));
      await tester.tap(find.byKey(const Key("question-page-skip-rest")));
      await tester.pumpAndSettle();
      nothingSent();

      await openMenu(tester);
      await tester.tap(find.byKey(const Key("question-page-skip-rest")));
      await tester.pumpAndSettle();
      verify(() => cubit.submit()).called(1);
    });

    testWidgets("under the Refine sheet is not sent back, and the message stays for the next try", (tester) async {
      await pumpScreen(tester, state: editing(draft: one));
      await tester.tap(find.byKey(_refine));
      await tester.pumpAndSettle();
      await tester.enterText(field(_message), "Fewer questions");
      await emit(tester, changed(replies: QuestionPageReplies.parts));
      await tester.tap(find.byKey(const Key("question-page-refine-confirm")));
      await tester.pumpAndSettle();
      nothingSent();

      await tester.tap(find.byKey(_refine));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("question-page-refine-confirm")));
      await tester.pumpAndSettle();
      verify(() => cubit.refine(note: "Fewer questions")).called(1);
    });

    testWidgets("under the menu opens no Reject sheet", (tester) async {
      await pumpScreen(tester, state: editing(draft: one));
      await openMenu(tester);
      await emit(tester, changed(replies: QuestionPageReplies.parts));
      await tester.tap(find.byKey(const Key("question-page-reject")));
      await tester.pumpAndSettle();
      nothingSent();
      expect(find.byKey(const Key("question-page-reject-confirm")), findsNothing);
    });

    for (final takesNote in [true, false]) {
      testWidgets("under the Reject sheet is not rejected (note: $takesNote)", (tester) async {
        when(() => cubit.takesRejectNote).thenReturn(takesNote);
        await pumpScreen(tester, state: editing(draft: one));
        await openMenu(tester);
        await tester.tap(find.byKey(const Key("question-page-reject")));
        await tester.pumpAndSettle();
        if (takesNote) await tester.enterText(field(const Key("question-page-reject-note")), "Not this week");
        await emit(tester, changed(replies: QuestionPageReplies.parts));
        await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
        await tester.pumpAndSettle();
        nothingSent();

        await openMenu(tester);
        await tester.tap(find.byKey(const Key("question-page-reject")));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
        await tester.pumpAndSettle();
        verify(() => cubit.reject(note: takesNote ? "Not this week" : null)).called(1);
      });
    }

    testWidgets("under the question about gaps is not submitted", (tester) async {
      await pumpScreen(
        tester,
        state: editing(
          draft: one,
          round: _round(replies: QuestionPageReplies.whole),
        ),
      );
      await tester.tap(find.byKey(_submit));
      await tester.pumpAndSettle();
      await emit(tester, changed(replies: QuestionPageReplies.whole));
      await tester.tap(find.byKey(const Key("question-page-gaps-submit")));
      await tester.pumpAndSettle();
      nothingSent();
    });

    for (final (name, draft) in [("Submit", all), ("Send 1 of 3 answers", one)]) {
      testWidgets("right before a tap on $name, not on screen yet, is not sent", (tester) async {
        await pumpScreen(tester, state: editing(draft: draft));
        expect(submitLabel(tester), name);
        states.add(
          editing(
            of: _page(questions: [_lamps, _sign, _tent]),
            draft: draft,
          ),
        );
        // The state arrives, but no frame shows it.
        await tester.idle();
        await tester.tap(find.byKey(_submit));
        await tester.pumpAndSettle();
        nothingSent();
      });
    }
  });

  testWidgets("Refine says that typed secrets are not kept", (tester) async {
    await pumpScreen(
      tester,
      state: editing(
        draft: one.withSecretKey(questionId: "sign", key: "fixture"),
      ),
    );
    await tester.tap(find.byKey(_refine));
    await tester.pumpAndSettle();
    expect(find.textContaining("Secrets you typed aren't kept."), findsOneWidget);
    expect(find.textContaining("Your answer stays"), findsOneWidget);
  });

  testWidgets("the menu can submit and skip the rest while some questions are answered", (tester) async {
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));
    await openMenu(tester);
    expect(find.byKey(const Key("question-page-reject")), findsOneWidget);
    expect(find.byKey(const Key("question-page-skip-rest")), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await emit(tester, editing(draft: one));
    await openMenu(tester);
    await tester.tap(find.byKey(const Key("question-page-skip-rest")));
    await tester.pumpAndSettle();
    verify(() => cubit.submit()).called(1);
    verifyNever(() => cubit.sendAnswers());

    await emit(tester, editing(draft: all));
    await openMenu(tester);
    expect(find.byKey(const Key("question-page-reject")), findsOneWidget);
    expect(find.byKey(const Key("question-page-skip-rest")), findsNothing);
  });

  for (final replies in [QuestionPageReplies.decision, QuestionPageReplies.whole]) {
    testWidgets("a page taking ${replies.name} replies offers no Refine and no parts", (tester) async {
      await pumpScreen(
        tester,
        state: editing(
          draft: one,
          round: _round(replies: replies),
        ),
      );
      expect(find.byKey(_refine), findsNothing);
      expect(submitLabel(tester), "Submit");
      expect(find.text("2 left"), findsOneWidget);
      await openMenu(tester);
      expect(find.byKey(const Key("question-page-skip-rest")), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_submit));
      await tester.pumpAndSettle();
      verifyNever(() => cubit.sendAnswers());
      switch (replies) {
        // An older bridge's page still asks before it skips questions.
        case QuestionPageReplies.whole:
          expect(find.byKey(const Key("question-page-gaps-submit")), findsOneWidget);
          verifyNever(() => cubit.submit());
        case QuestionPageReplies.decision || QuestionPageReplies.parts:
          verify(() => cubit.submit()).called(1);
      }
    });
  }

  for (final action in [PageAction.refine, PageAction.sendAnswers]) {
    testWidgets("while ${action.name} is on its way its button is busy and neither sends again", (tester) async {
      await pumpScreen(
        tester,
        state: PageSubmitting(page: page, round: _round(), draft: one, action: action),
      );
      PregoButtonsSolid button(Key key) => tester.widget<PregoButtonsSolid>(find.byKey(key));
      expect(button(_refine).onPressed, isNull);
      expect(button(_submit).onPressed, isNull);
      expect(button(_refine).isLoading, action == PageAction.refine);
      expect(button(_submit).isLoading, action == PageAction.sendAnswers);
    });
  }

  testWidgets("a returned page says what changed, marks it, and unfolds the answers sent before", (tester) async {
    await pumpScreen(
      tester,
      state: editing(
        of: _page(questions: [_lamps, _sign]),
        draft: PageDraft.empty,
        round: _round(
          whatChanged: "Split the tent question.",
          updated: {"lamps"},
          sentEarlier: [
            SesoriInboxSentPart(
              question: _tent,
              answer: const PageAnswer(
                questionId: "tent",
                value: PageChoiceAnswer(optionId: "a"),
                note: "The big one",
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.text("This page was updated"), findsOneWidget);
    expect(find.text("Split the tent question."), findsOneWidget);
    expect(find.byKey(const Key("question-page-updated-lamps")).hitTestable(), findsOneWidget);
    expect(find.byKey(const Key("question-page-updated-sign")).hitTestable(), findsNothing);
    expect(find.text("1 answer sent"), findsOneWidget);
    expect(find.text("Rent a tent?").hitTestable(), findsNothing);

    await tester.tap(find.byKey(const Key("question-page-sent-toggle")));
    await tester.pumpAndSettle();
    expect(find.text("Rent a tent?").hitTestable(), findsOneWidget);
    expect(find.text("The big one").hitTestable(), findsOneWidget);
    await tester.tap(find.byKey(const Key("question-page-sent-toggle")));
    await tester.pumpAndSettle();
    expect(find.text("Rent a tent?").hitTestable(), findsNothing);
  });

  testWidgets("the heading over what changed shows whole at the largest text", (tester) async {
    await pumpScreen(
      tester,
      state: editing(
        draft: PageDraft.empty,
        round: _round(whatChanged: "Split the tent question.", updated: const {}),
      ),
      textScale: 3.12,
    );
    final heading = find.text("This page was updated");
    final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: heading, matching: find.byType(RichText)),
    );
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(tester.getRect(heading).left, greaterThanOrEqualTo(0));
    expect(tester.getRect(heading).right, lessThanOrEqualTo(375));
    expect(tester.takeException(), isNull);
  });

  testWidgets("a live change moves nothing in view and keeps what is being typed", (tester) async {
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));
    final sign = field(const Key("question-page-answer-sign"));
    await tester.ensureVisible(sign);
    await tester.pumpAndSettle();
    await tester.enterText(sign, "Fresh bre");
    await tester.pumpAndSettle();
    // The question under the finger is the first one in view.
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    scroll.jumpTo(scroll.pixels + tester.getTopLeft(find.text("Bring lamps?")).dy - 80);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text("Bring lamps?"));

    final typed = PageDraft.empty.withText(questionId: "sign", text: "Fresh bre");
    states.add(
      editing(
        of: _page(
          questions: [
            _choice(id: "new", title: "Is it outside?"),
            _choice(id: "new-2", title: "Who drives?"),
            _tent,
            _lamps,
            _sign,
          ],
        ),
        draft: typed,
        round: _round(whatChanged: "Added two questions.", updated: {"new", "new-2"}),
        feedback: const PageFeedbackChanged(),
      ),
    );
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.getTopLeft(find.text("Bring lamps?")).dy, moreOrLessEquals(before.dy, epsilon: 0.5));
    }
    await tester.pumpAndSettle();
    expect(find.text("Fresh bre"), findsOneWidget);
    expect(find.text("This page was updated. Check the questions marked Updated."), findsOneWidget);
  });

  testWidgets("a live change at the top of a long introduction keeps the title in view", (tester) async {
    final long = _page(
      questions: [_tent, _lamps],
      intro: List.filled(60, "What we bring to the market this spring.").join(" "),
    );
    await pumpScreen(
      tester,
      state: editing(of: long, draft: PageDraft.empty),
    );
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final title = find.byKey(const Key("question-page-title"));
    final before = tester.getTopLeft(title);
    expect(tester.getTopLeft(find.text("Rent a tent?")).dy, greaterThan(667));

    states.add(
      editing(
        of: _page(questions: [_tent, _lamps, _sign], intro: long.intro ?? ""),
        draft: PageDraft.empty,
        round: _round(whatChanged: "Added the sign.", updated: {"sign"}),
        feedback: const PageFeedbackChanged(),
      ),
    );
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(scroll.pixels, 0);
    }
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(title), before);
    expect(find.text("This page was updated").hitTestable(), findsOneWidget);
  });

  testWidgets("a page with Sesori shows what went and takes nothing", (tester) async {
    PageReadOnly withSesori({
      required String? refineNote,
      required PageDraft draft,
      bool sendRefused = false,
    }) => PageReadOnly(
      page: page,
      sentEarlier: const [],
      draft: draft,
      reason: PageWithSesori(refineNote: refineNote, sendRefused: sendRefused),
    );
    await pumpScreen(
      tester,
      state: withSesori(refineNote: null, draft: one),
    );
    expect(find.text("With Sesori · You sent 1 answer"), findsOneWidget);
    expect(find.byKey(const Key("question-page-menu")).hitTestable(), findsNothing);
    expect(find.byKey(_submit), findsNothing);

    await emit(tester, withSesori(refineNote: null, draft: one, sendRefused: true));
    expect(find.text("Sesori is already working on this page. Nothing was sent."), findsOneWidget);

    await emit(tester, withSesori(refineNote: "Fewer questions", draft: PageDraft.empty));
    await tester.tap(find.textContaining("Fewer questions"));
    await tester.pumpAndSettle();
    expect(find.text("Fewer questions"), findsOneWidget);
  });

  for (final (feedback, text) in [
    (const PageFeedbackWithSesori(), "Sesori is already working on this page. Nothing was sent."),
    (const PageFeedbackDecisionOnly(), "This page only takes a decision. Pick one and submit."),
    (
      PageFeedbackFailed(action: PageAction.refine, cause: ApiError.generic(), pageChanged: false),
      "Couldn't send your message. Try again.",
    ),
    (
      PageFeedbackFailed(action: PageAction.refine, cause: ApiError.generic(), pageChanged: true),
      "Couldn't send your message, and the page was updated. Check it first.",
    ),
  ]) {
    testWidgets("at 160% text the bar shows '$text' in full over both buttons", (tester) async {
      await pumpScreen(
        tester,
        state: editing(draft: one, feedback: feedback),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
      expect(find.text(text), findsOneWidget);
      expect(find.byKey(_refine).hitTestable(), findsOneWidget);
      expect(find.byKey(_submit).hitTestable(), findsOneWidget);
    });
  }
}
