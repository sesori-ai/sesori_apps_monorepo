import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../support/image_actions_fixture.dart";

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit;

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

void main() {
  late _MockPendingPageCubit cubit;
  late StreamController<PendingPageState> states;
  final page = _page(questions: [_tent, _lamps, _sign]);
  final one = PageDraft.empty.withChoice(questionId: "tent", optionId: "a");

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
    when(() => cubit.submit()).thenAnswer((_) async {});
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

  Future<void> pumpScreen(WidgetTester tester, {required PendingPageState state}) async {
    tester.view.physicalSize = const Size(375 * 3, 667 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    whenListen(cubit, states.stream, initialState: state);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPregoThemeData(brightness: Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => imageActionsScope(saver: RecordingImageSaver(), child: child),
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

  Finder field(Key key) => find.descendant(of: find.byKey(key), matching: find.byType(TextField));

  for (final replies in QuestionPageReplies.values) {
    testWidgets("a page taking ${replies.name} replies counts what is left and can be submitted", (tester) async {
      await pumpScreen(
        tester,
        state: editing(
          draft: one,
          round: _round(replies: replies),
        ),
      );
      expect(find.text("2 left"), findsOneWidget);
      await tester.tap(find.byKey(_submit));
      await tester.pumpAndSettle();
      switch (replies) {
        // Without a pick there is no decision, so Submit flags it at once.
        case QuestionPageReplies.decision:
          break;
        case QuestionPageReplies.whole || QuestionPageReplies.parts:
          verifyNever(() => cubit.submit());
          await tester.tap(find.byKey(const Key("question-page-gaps-submit")));
          await tester.pumpAndSettle();
      }
      verify(() => cubit.submit()).called(1);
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
    expect(find.text("Sesori updated this page"), findsOneWidget);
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
    expect(find.text("Sesori updated this page").hitTestable(), findsOneWidget);
  });

  testWidgets("a page with Sesori shows what went and takes nothing", (tester) async {
    PageReadOnly withSesori({required String? refineNote, required PageDraft draft}) => PageReadOnly(
      page: page,
      sentEarlier: const [],
      draft: draft,
      reason: PageWithSesori(refineNote: refineNote),
    );
    await pumpScreen(
      tester,
      state: withSesori(refineNote: null, draft: one),
    );
    expect(find.text("With Sesori · You sent 1 answer"), findsOneWidget);
    expect(find.byKey(const Key("question-page-menu")).hitTestable(), findsNothing);
    expect(find.byKey(_submit), findsNothing);

    await emit(tester, withSesori(refineNote: "Fewer questions", draft: PageDraft.empty));
    await tester.tap(find.textContaining("Fewer questions"));
    await tester.pumpAndSettle();
    expect(find.text("Fewer questions"), findsOneWidget);
  });
}
