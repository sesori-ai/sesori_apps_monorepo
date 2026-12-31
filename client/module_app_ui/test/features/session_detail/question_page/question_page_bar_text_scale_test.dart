import "package:bloc_test/bloc_test.dart";
import "package:flutter/rendering.dart" show RenderParagraph;
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit {
  @override
  final VoiceSurface voiceSurface = VoiceSurface(
    item: "page",
    take: ({required field, required words}) => false,
    round: () => null,
  );
}

PendingPage _pageWith({required int questions}) => PendingPage(
  id: "page-1",
  sessionId: "session-1",
  displaySessionId: null,
  title: "Release plan",
  intro: null,
  sections: [
    PageSection(
      heading: null,
      body: null,
      images: const [],
      questions: [
        for (var i = 0; i < questions; i++)
          PageQuestion(
            id: "plan-$i",
            title: "Rollout plan",
            body: null,
            images: const [],
            kind: const PageSingleChoice(
              options: [PageOption(id: "canary", label: "Canary", description: null, image: null, recommended: false)],
            ),
            isRequired: true,
          ),
      ],
    ),
  ],
);

final _page = _pageWith(questions: 1);

Future<void> _pump({
  required WidgetTester tester,
  required Size size,
  required double textScale,
  required double keyboard,
  required PendingPageState state,
  required List<PageQuestion> unanswered,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
  addTearDown(tester.view.reset);
  final cubit = _MockPendingPageCubit();
  when(() => cubit.requiresAnswers).thenReturn(true);
  when(() => cubit.canReject).thenReturn(true);
  when(() => cubit.takesRejectNote).thenReturn(false);
  when(
    () => cubit.unanswered(
      replies: any(named: "replies"),
      page: any(named: "page"),
      draft: any(named: "draft"),
    ),
  ).thenReturn(unanswered);
  whenListen(
    cubit,
    const Stream<PendingPageState>.empty(),
    initialState: state,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: buildPregoThemeData(brightness: Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child ?? const SizedBox.shrink(),
      ),
      home: SessionDetailPresentationScope(
        returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
        openHarnessSettings: () {},
        openBridgeSettings: () {},
        openSideChat: null,
        messageImageRepository: () => throw UnimplementedError(),
        sessionRepository: () => throw UnimplementedError(),
        createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
        createPendingFormCubit: ({required computer, required requestId, required sessionId}) =>
            throw UnimplementedError(),
        createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
        createExternalActionCubit: ({required computer, required requestId, required sessionId}) =>
            throw UnimplementedError(),
        openExternalLink: ({required url, required mode}) async => false,
        openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
        child: BlocProvider<PendingPageCubit>.value(
          value: cubit,
          child: QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {}),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    registerFallbackValue(_page);
    registerFallbackValue(PageDraft.empty);
    registerFallbackValue(QuestionPageReplies.whole);
    final font = FontLoader(PregoTextTheme.fontFamily);
    for (final weight in ["Regular", "Medium", "Bold"]) {
      font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
    }
    await font.load();
  });

  for (final (name, feedback, message) in [
    (
      "a failed submit on a changed page",
      PageFeedbackFailed(action: PageAction.submit, cause: ApiError.generic(), pageChanged: true),
      "Couldn't send, and the page was updated. Check your answers.",
    ),
    (
      "a failed reject on a changed page",
      PageFeedbackFailed(action: PageAction.reject, cause: ApiError.generic(), pageChanged: true),
      "Couldn't reject, and the page was updated. Check it first.",
    ),
    ("a changed page", const PageFeedbackChanged(), "This page was updated. Your answers are kept; check them."),
    ("an unknown reply", const PageFeedbackUnknownResult(), "Couldn't read the reply. Update the app and try again."),
    (
      "a secret not kept",
      const PageFeedbackSecretNotKept(),
      "Couldn't save the secret. Restart Sesori on your computer.",
    ),
    ("a secret too long", const PageFeedbackSecretTooLong(), "Too long to save on this computer."),
  ]) {
    testWidgets("at 375 pt and 130% text, $name shows in full beside Submit", (tester) async {
      await _pump(
        tester: tester,
        size: const Size(375, 812),
        textScale: 1.3,
        keyboard: 0,
        unanswered: const [],
        state: PageEditing(round: QuestionPageRound.whole, page: _page, draft: PageDraft.empty, feedback: feedback),
      );

      expect(tester.takeException(), isNull);
      final paragraph = tester.renderObject<RenderParagraph>(find.text(message));
      expect(paragraph.maxLines, isNull);
      expect(paragraph.didExceedMaxLines, isFalse);
      // The whole message sits on screen, clear of the Submit button.
      final text = tester.getRect(find.text(message));
      final submit = tester.getRect(find.byKey(const Key("question-page-submit")));
      expect(text.right, lessThanOrEqualTo(submit.left));
      expect(text.bottom, lessThanOrEqualTo(812));
    });
  }

  final failure = ApiError.generic();
  final sentences = <PageFeedback>[
    for (final action in [PageAction.submit, PageAction.reject, PageAction.refine])
      for (final pageChanged in [false, true])
        PageFeedbackFailed(action: action, cause: failure, pageChanged: pageChanged),
    const PageFeedbackNothingAnswered(firstQuestionId: "plan-0"),
    const PageFeedbackWithSesori(),
    const PageFeedbackDecisionOnly(),
    const PageFeedbackUnknownResult(),
    const PageFeedbackSecretNotKept(),
    const PageFeedbackSecretTooLong(),
    const PageFeedbackChanged(),
    PageFeedbackInvalid(questionIds: const ["plan-0"]),
  ];
  for (final (layout, replies, total, left) in [
    ("Submit alone", QuestionPageReplies.whole, 1, 1),
    ("an answered Submit alone", QuestionPageReplies.whole, 1, 0),
    ("a decision's Submit", QuestionPageReplies.decision, 1, 1),
    ("Refine beside Submit", QuestionPageReplies.parts, 1, 1),
    ("Refine beside Send 2 of 5 answers", QuestionPageReplies.parts, 5, 3),
  ]) {
    for (final (size, textScale, keyboard) in [
      (const Size(320, 568), 3.12, 0.0),
      (const Size(320, 568), 3.12, 253.0),
      (const Size(320, 568), 2.35, 0.0),
      (const Size(320, 568), 1.5, 0.0),
      (const Size(320, 568), 1.35, 0.0),
      (const Size(375, 812), 3.12, 0.0),
    ]) {
      testWidgets(
        "on a ${size.width} pt wide phone at ${textScale}x text, keyboard $keyboard, no sentence moves $layout away",
        (
          tester,
        ) async {
          final page = _pageWith(questions: total);
          for (final feedback in sentences) {
            await tester.pumpWidget(const SizedBox.shrink());
            await _pump(
              tester: tester,
              size: size,
              textScale: textScale,
              keyboard: keyboard,
              unanswered: page.sections.single.questions.take(left).toList(),
              state: PageEditing(
                round: QuestionPageRound(
                  replies: replies,
                  whatChanged: null,
                  sentEarlier: const [],
                  updatedQuestionIds: feedback is PageFeedbackChanged ? const {"plan-0"} : const {},
                ),
                page: page,
                draft: PageDraft.empty,
                feedback: feedback,
              ),
            );

            expect(tester.takeException(), isNull, reason: "$feedback");
            for (final key in [
              "question-page-submit",
              if (replies == QuestionPageReplies.parts) "question-page-refine",
            ]) {
              final button = tester.getRect(find.byKey(Key(key)));
              final visible = Offset.zero & Size(size.width, size.height - keyboard);
              expect(visible.expandToInclude(button), visible, reason: "$key, $feedback");
              expect(find.byKey(Key(key)).hitTestable(), findsOneWidget, reason: "$key, $feedback");
            }
            // A label cut to fit is still read out whole.
            expect(
              find.bySemanticsLabel(
                replies == QuestionPageReplies.parts && left < total ? "Send 2 of 5 answers" : "Submit",
              ),
              findsOneWidget,
            );
            // With a keyboard up the sentence may have no room left.
            if (keyboard > 0) continue;
            // The sentence has room to be read, and scrolls to its end.
            final problem = find.byKey(const Key("question-page-problem"));
            final shown = tester.getSize(problem);
            expect(shown.width, greaterThan(size.width / 3), reason: "$feedback");
            expect(shown.height, greaterThanOrEqualTo(20 * textScale), reason: "$feedback");
            await tester.drag(problem, const Offset(0, -2000));
            await tester.pumpAndSettle();
            final sentence = find.descendant(of: problem, matching: find.byType(Text));
            expect(
              tester.getRect(sentence).bottom,
              lessThanOrEqualTo(tester.getRect(problem).bottom + 0.5),
              reason: "$feedback",
            );
          }
        },
      );
    }
  }
}
