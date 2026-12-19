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

class _MockPendingPageCubit() extends MockCubit<PendingPageState> implements PendingPageCubit;

const _page = PendingPage(
  id: "page-1",
  sessionId: "session-1",
  displaySessionId: null,
  title: "Release plan",
  intro: null,
  sections: [
    PageSection(
      heading: null,
      body: null,
      images: [],
      questions: [
        PageQuestion(
          id: "plan",
          title: "Rollout plan",
          body: null,
          images: [],
          kind: PageSingleChoice(
            options: [PageOption(id: "canary", label: "Canary", description: null, image: null, recommended: false)],
          ),
          isRequired: true,
        ),
      ],
    ),
  ],
);

void main() {
  setUpAll(() async {
    registerFallbackValue(_page);
    registerFallbackValue(PageDraft.empty);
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
      tester.view.physicalSize = const Size(375 * 3, 812 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final cubit = _MockPendingPageCubit();
      when(() => cubit.requiresAnswers).thenReturn(true);
      when(() => cubit.canReject).thenReturn(true);
      when(() => cubit.takesRejectNote).thenReturn(false);
      when(
        () => cubit.unanswered(
          page: any(named: "page"),
          draft: any(named: "draft"),
        ),
      ).thenReturn(const []);
      whenListen(
        cubit,
        const Stream<PendingPageState>.empty(),
        initialState: PageEditing(page: _page, draft: PageDraft.empty, feedback: feedback),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: buildPregoThemeData(brightness: Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: SessionDetailPresentationScope(
            returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
            openHarnessSettings: () {},
            openBridgeSettings: () {},
            openSideChat: null,
            messageImageRepository: () => throw UnimplementedError(),
            imageSaver: () => throw UnimplementedError(),
            imageClipboard: () => throw UnimplementedError(),
            imageSharer: () => throw UnimplementedError(),
            sessionRepository: () => throw UnimplementedError(),
            createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
            createPendingFormCubit: ({required requestId, required sessionId}) => throw UnimplementedError(),
            createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
            createExternalActionCubit: ({required requestId, required sessionId}) => throw UnimplementedError(),
            canShareImages: false,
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
}
