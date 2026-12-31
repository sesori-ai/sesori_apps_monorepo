import "dart:async";

import "package:bloc_test/bloc_test.dart";
import "package:flutter/gestures.dart" show PointerDeviceKind;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/file_preview/file_preview_screen.dart";
import "package:sesori_app_ui/src/features/session_detail/question_page/question_page_question.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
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

class _MockSessionDetailCubit() extends MockCubit<SessionDetailState> implements SessionDetailCubit;

class _MockFilePreviewRepository() extends Mock implements FilePreviewRepository;

class _MockLargeFileLoadService() extends Mock implements LargeFileLoadService;

class _MockVideoStreamService() extends Mock implements VideoStreamService;

/// Stubs an agent's page cubit: answers [PendingPageCubit.unanswered] with
/// the draft's real rule, and requires answers and allows dismissing as an
/// agent's page does.
void _stubUnanswered(_MockPendingPageCubit cubit) {
  when(() => cubit.requiresAnswers).thenReturn(true);
  when(() => cubit.canReject).thenReturn(true);
  when(() => cubit.takesRejectNote).thenReturn(false);
  when(
    () => cubit.unanswered(
      replies: any(named: "replies"),
      page: any(named: "page"),
      draft: any(named: "draft"),
    ),
  ).thenAnswer(
    (invocation) => (invocation.namedArguments[#draft] as PageDraft).unansweredIn(
      noteAnswers: true,
      page: invocation.namedArguments[#page] as PendingPage,
    ),
  );
}

const _plan = PageQuestion(
  id: "plan",
  title: "Rollout plan",
  // The image in the Markdown renders nothing, so nothing loads from the network.
  body: "Pick **one**. ![remote](https://example.invalid/fixture.png)",
  images: [],
  kind: PageSingleChoice(
    options: [
      PageOption(id: "canary", label: "Canary", description: "5% first", image: null, recommended: true),
      PageOption(id: "all", label: "All at once", description: null, image: null, recommended: false),
    ],
  ),
  isRequired: true,
);
const _checks = PageQuestion(
  id: "checks",
  title: "Checks to run",
  body: null,
  images: [],
  kind: PageMultipleChoice(
    options: [
      PageOption(id: "unit", label: "Unit tests", description: null, image: null, recommended: false),
      PageOption(id: "e2e", label: "End-to-end tests", description: null, image: null, recommended: false),
    ],
  ),
  isRequired: false,
);
const _why = PageQuestion(
  id: "why",
  title: "Anything to watch?",
  body: null,
  images: [],
  kind: PageTextInput(),
  isRequired: false,
);
const _future = PageQuestion(
  id: "future",
  title: "A newer question",
  body: null,
  images: [],
  kind: PageQuestionKindUnknown(),
  isRequired: true,
);

PendingPage _page({required List<PageSection> sections}) => PendingPage(
  id: "page-1",
  sessionId: "session-1",
  displaySessionId: null,
  title: "Release plan",
  intro: "Fixture intro",
  sections: sections,
);

final _questionsPage = _page(
  sections: const [
    PageSection(heading: "Rollout", body: "Fixture section", images: [], questions: [_plan, _checks, _why, _future]),
  ],
);

PageImage _image({required int width, required int height}) =>
    PageImage(path: "/fixture/page-images/$width-$height.png", width: width, height: height, caption: null);

Widget _scoped({
  required PendingPageCubitFactory createPendingPageCubit,
  required Widget child,
  ImageSaver? imageSaver,
}) => MaterialApp(
  builder: (context, child) => imageActionsScope(saver: imageSaver ?? RecordingImageSaver(), child: child),
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: SessionDetailPresentationScope(
    returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
    openHarnessSettings: () {},
    openBridgeSettings: () {},
    openSideChat: null,
    messageImageRepository: () => throw UnimplementedError(),
    sessionRepository: () => throw UnimplementedError(),
    createPendingPageCubit: createPendingPageCubit,
    createPendingFormCubit: ({required computer, required requestId, required sessionId}) => throw UnimplementedError(),
    createFilePreviewCubit: ({required reference}) => throw UnimplementedError(),
    createExternalActionCubit: ({required computer, required requestId, required sessionId}) =>
        throw UnimplementedError(),
    openExternalLink: ({required url, required mode}) async => false,
    openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
    child: child,
  ),
);

void main() {
  late _MockPendingPageCubit cubit;
  late StreamController<PendingPageState> states;
  late int settledHere;

  setUpAll(() {
    registerFallbackValue(const OnlyComputer(bridgeId: null));
    registerFallbackValue(_questionsPage);
    registerFallbackValue(PageDraft.empty);
    registerFallbackValue(QuestionPageReplies.whole);
  });

  setUp(() {
    settledHere = 0;
    cubit = _MockPendingPageCubit();
    states = StreamController<PendingPageState>.broadcast();
    addTearDown(states.close);
    when(() => cubit.submit()).thenAnswer((_) async {});
    when(() => cubit.reject(note: any(named: "note"))).thenAnswer((_) async {});
    when(() => cubit.retry()).thenAnswer((_) async {});
    _stubUnanswered(cubit);
  });

  // Shimmers and spinners never settle, so those states pump frames instead.
  Future<void> settle(WidgetTester tester, {required bool animating}) async {
    if (!animating) {
      await tester.pumpAndSettle();
      return;
    }
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    required PendingPageState state,
    String? source,
    String? title,
    bool animating = false,
    ImageSaver? imageSaver,
  }) async {
    whenListen(cubit, states.stream, initialState: state);
    await tester.pumpWidget(
      _scoped(
        imageSaver: imageSaver,
        createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
        child: BlocProvider<PendingPageCubit>.value(
          value: cubit,
          child: QuestionPageScreen(title: title, source: source, onClose: () {}, onSettledHere: () => settledHere++),
        ),
      ),
    );
    await settle(tester, animating: animating);
  }

  Future<void> emit(WidgetTester tester, PendingPageState state, {bool animating = false}) async {
    states.add(state);
    await settle(tester, animating: animating);
  }

  IconData? optionIcon(WidgetTester tester, String optionId) => tester
      .widget<Icon>(
        find.descendant(of: find.byKey(Key("question-page-option-$optionId")), matching: find.byType(Icon)).first,
      )
      .icon;

  PageEditing editing({required PageDraft draft, PageFeedback feedback = const PageFeedbackNone()}) =>
      PageEditing(round: QuestionPageRound.whole, page: _questionsPage, draft: draft, feedback: feedback);

  testWidgets(
    "under a pointer, a drag selects an option's text and a click still picks it",
    (tester) async {
      whenListen(cubit, states.stream, initialState: editing(draft: PageDraft.empty));
      await tester.pumpWidget(
        PregoInteractionScope(
          mode: PregoInteractionMode.pointer,
          child: _scoped(
            createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
            child: BlocProvider<PendingPageCubit>.value(
              value: cubit,
              child: QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {}),
            ),
          ),
        ),
      );
      await settle(tester, animating: false);

      final option = find.text("Canary");
      final rect = tester.getRect(option);
      final gesture = await tester.startGesture(rect.centerLeft + const Offset(1, 0), kind: PointerDeviceKind.mouse);
      await tester.pump();
      await gesture.moveTo(rect.centerRight - const Offset(1, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      final selected = tester
          .stateList<PregoReadableSelectionAreaState>(
            find.ancestor(of: option, matching: find.byType(PregoReadableSelectionArea)),
          )
          .map((area) => area.selectedText)
          .firstWhere((text) => text != null, orElse: () => null);
      expect(selected, isNotEmpty);
      verifyNever(() => cubit.setChoice(questionId: "plan", optionId: "canary"));

      await tester.tap(option, kind: PointerDeviceKind.mouse);
      verify(() => cubit.setChoice(questionId: "plan", optionId: "canary")).called(1);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );

  testWidgets("names its source and sends picks, text and notes to the cubit", (tester) async {
    await pumpScreen(
      tester,
      state: editing(draft: PageDraft.empty),
      source: "Claude Code · Fix the login",
    );

    expect(find.text("Release plan"), findsWidgets);
    expect(find.text("From Claude Code · Fix the login"), findsOneWidget);
    expect(find.text("3 left"), findsOneWidget);
    expect(find.text("Required"), findsNWidgets(2));
    // Recommended is a label, never a pick.
    expect(find.text("Recommended"), findsOneWidget);
    expect(optionIcon(tester, "canary"), TablerRegular.circle);
    // The newer kind reads as needing an update and never blocks Submit.
    expect(find.text("This question needs an updated Sesori app. You can submit without it."), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.text("Canary"));
    verify(() => cubit.setChoice(questionId: "plan", optionId: "canary")).called(1);

    await emit(
      tester,
      editing(
        draft: PageDraft.empty.withChoice(questionId: "plan", optionId: "canary"),
      ),
    );
    expect(optionIcon(tester, "canary"), TablerRegular.circle_dot);
    expect(find.text("2 left"), findsOneWidget);
    // Tapping the pick again clears it.
    await tester.tap(find.text("Canary"));
    verify(() => cubit.setChoice(questionId: "plan", optionId: null)).called(1);

    // The page's sliver viewport places its content again only in the next
    // frame, so each scroll pumps one before tapping.
    await tester.ensureVisible(find.text("End-to-end tests"));
    await tester.pump();
    await tester.tap(find.text("End-to-end tests"));
    verify(() => cubit.setChoices(questionId: "checks", optionIds: ["e2e"])).called(1);
    await emit(
      tester,
      editing(
        draft: PageDraft.empty.withChoices(questionId: "checks", optionIds: ["e2e"]),
      ),
    );
    await tester.ensureVisible(find.text("Unit tests"));
    await tester.pump();
    await tester.tap(find.text("Unit tests"));
    // Kept in the options' order.
    verify(() => cubit.setChoices(questionId: "checks", optionIds: ["unit", "e2e"])).called(1);

    await tester.enterText(
      find.descendant(of: find.byKey(const Key("question-page-answer-why")), matching: find.byType(TextField)),
      "Error rate",
    );
    verify(() => cubit.setText(questionId: "why", text: "Error rate")).called(1);
    await tester.enterText(
      find.descendant(of: find.byKey(const Key("question-page-note-plan")), matching: find.byType(TextField)),
      "Watch EU",
    );
    verify(() => cubit.setQuestionNote(questionId: "plan", note: "Watch EU")).called(1);
    // A text question has no separate note; its box already is free text.
    expect(find.byKey(const Key("question-page-note-why")), findsNothing);
    await tester.ensureVisible(find.byKey(const Key("question-page-closing-note")));
    await tester.pump();
    expect(find.text("Anything else?"), findsOneWidget);
    await tester.enterText(
      find.descendant(of: find.byKey(const Key("question-page-closing-note")), matching: find.byType(TextField)),
      "Thanks",
    );
    verify(() => cubit.setNote(note: "Thanks")).called(1);

    await tester.tap(find.byKey(const Key("question-page-submit")));
    verify(() => cubit.submit()).called(1);
  });

  testWidgets("the page's text selects as one, while options, links and fields keep their taps", (tester) async {
    const page = PendingPage(
      id: "page-1",
      sessionId: "session-1",
      displaySessionId: null,
      title: "Release plan",
      intro: "Fixture intro",
      sections: [
        PageSection(
          heading: "Rollout",
          body: "Fixture section",
          images: [],
          questions: [
            PageQuestion(
              id: "plan",
              title: "Rollout plan",
              body: "See [the notes](https://example.invalid/notes)",
              images: [],
              kind: PageSingleChoice(
                options: [
                  PageOption(id: "canary", label: "Canary", description: "5% first", image: null, recommended: false),
                ],
              ),
              isRequired: true,
            ),
            _why,
          ],
        ),
      ],
    );
    final tappedLinks = <String?>[];
    whenListen(
      cubit,
      states.stream,
      initialState: PageEditing(
        round: QuestionPageRound.whole,
        page: page,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );
    await tester.pumpWidget(
      _scoped(
        createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
        child: BlocProvider<PendingPageCubit>.value(
          value: cubit,
          child: QuestionPageLinks(
            onTapLink: (text, href, title) => tappedLinks.add(href),
            child: QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The page has one area around its scroll view, and its text sits in
    // areas nested in it: the title with the intro, a heading with its body,
    // and a question's number and title with its body.
    Finder areas(Finder text) => find.ancestor(of: text, matching: find.byType(PregoReadableSelectionArea));
    PregoReadableSelectionArea nestedAreaOf(Finder text) => tester.widget(areas(text).first);
    final title = find.byKey(const Key("question-page-title"));
    final intro = find.textContaining("Fixture intro", findRichText: true);
    final heading = find.byKey(const Key("question-page-section-heading-0"));
    final sectionBody = find.textContaining("Fixture section", findRichText: true);
    final number = find.byKey(const Key("question-page-number-plan"));
    final questionTitle = find.byKey(const Key("question-page-question-title-plan"));
    final questionBody = find.textContaining("the notes", findRichText: true);
    for (final text in [title, intro, heading, sectionBody, number, questionTitle, questionBody]) {
      expect(areas(text), findsNWidgets(2), reason: "selectable text sits in an area nested in the page's one");
    }
    expect(nestedAreaOf(title), same(nestedAreaOf(intro)));
    expect(nestedAreaOf(heading), same(nestedAreaOf(sectionBody)));
    expect(nestedAreaOf(number), same(nestedAreaOf(questionBody)));
    expect(nestedAreaOf(questionTitle), same(nestedAreaOf(questionBody)));
    expect(
      areas(find.textContaining("5% first", findRichText: true)),
      findsOneWidget,
      reason: "an option is a tap target, outside every nested area",
    );

    await tester.tapOnText(find.textRange.ofSubstring("the notes"));
    expect(tappedLinks, ["https://example.invalid/notes"], reason: "a link in a nested body opens on tap");
    await tester.tap(find.text("Canary"));
    verify(() => cubit.setChoice(questionId: "plan", optionId: "canary")).called(1);

    final pageArea = tester.state<PregoReadableSelectionAreaState>(find.byType(PregoReadableSelectionArea).first);
    await tester.longPress(intro);
    await tester.pumpAndSettle();
    expect(pageArea.selectedText, isNotEmpty, reason: "a long press selects the page's text");
    expect(find.text("Copy"), findsOneWidget);

    final answer = find.descendant(
      of: find.byKey(const Key("question-page-answer-why")),
      matching: find.byType(TextField),
    );
    await tester.ensureVisible(answer);
    await tester.pump();
    await tester.tap(answer);
    await tester.enterText(answer, "Error rate");
    await tester.pumpAndSettle();
    verify(() => cubit.setText(questionId: "why", text: "Error rate")).called(1);
    expect(pageArea.selectedText, isNull, reason: "typing in a field clears the page's selection");
    expect(find.text("Copy"), findsNothing);
  });

  testWidgets("inside a desktop page's selection area the page keeps its own selection, links, options and fields", (
    tester,
  ) async {
    const page = PendingPage(
      id: "page-1",
      sessionId: "session-1",
      displaySessionId: null,
      title: "Release plan",
      intro: "Fixture intro",
      sections: [
        PageSection(
          heading: "Rollout",
          body: "Fixture section",
          images: [],
          questions: [
            PageQuestion(
              id: "plan",
              title: "Rollout plan",
              body: "See [the notes](https://example.invalid/notes)",
              images: [],
              kind: PageSingleChoice(
                options: [
                  PageOption(id: "canary", label: "Canary", description: "5% first", image: null, recommended: false),
                ],
              ),
              isRequired: true,
            ),
            _why,
          ],
        ),
      ],
    );
    final tappedLinks = <String?>[];
    whenListen(
      cubit,
      states.stream,
      initialState: PageEditing(
        round: QuestionPageRound.whole,
        page: page,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );
    await tester.pumpWidget(
      _scoped(
        createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
        // As the desktop shell shows every page.
        child: PregoReadableSelectionArea(
          key: const Key("desktop-page"),
          page: true,
          child: BlocProvider<PendingPageCubit>.value(
            value: cubit,
            child: QuestionPageLinks(
              onTapLink: (text, href, title) => tappedLinks.add(href),
              child: QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tapOnText(find.textRange.ofSubstring("the notes"));
    expect(tappedLinks, ["https://example.invalid/notes"], reason: "a link still opens on a click");
    await tester.tap(find.text("Canary"), kind: PointerDeviceKind.mouse);
    verify(() => cubit.setChoice(questionId: "plan", optionId: "canary")).called(1);

    // A mouse drag over the intro selects in the question page's own area,
    // an island in the desktop page's.
    final intro = find.textContaining("Fixture intro", findRichText: true);
    final from = tester.getTopLeft(intro) + const Offset(2, 8);
    final drag = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
    await tester.pump();
    for (var step = 1; step <= 4; step++) {
      await drag.moveTo(from + Offset(20.0 * step, 0));
      await tester.pump();
    }
    await drag.up();
    await tester.pumpAndSettle();
    final questionPageArea = tester.state<PregoReadableSelectionAreaState>(
      find
          .descendant(of: find.byKey(const Key("desktop-page")), matching: find.byType(PregoReadableSelectionArea))
          .first,
    );
    expect(questionPageArea.selectedText, isNotEmpty);
    final desktopPage = tester.state<PregoReadableSelectionAreaState>(find.byKey(const Key("desktop-page")));
    expect(desktopPage.selectedText, isNull, reason: "the question page's text is not the desktop page's");

    final answer = find.descendant(
      of: find.byKey(const Key("question-page-answer-why")),
      matching: find.byType(TextField),
    );
    await tester.ensureVisible(answer);
    await tester.pump();
    await tester.tap(answer, kind: PointerDeviceKind.mouse);
    await tester.enterText(answer, "Error rate");
    await tester.pumpAndSettle();
    verify(() => cubit.setText(questionId: "why", text: "Error rate")).called(1);
    expect(questionPageArea.selectedText, isNull, reason: "typing in a field clears the selection");
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  for (final (scale, designSystem) in [
    ("phone", PregoDesignSystem.light),
    ("desktop", PregoDesignSystem.desktopLight),
  ]) {
    testWidgets("on the $scale scale the title leads, questions anchor, and the rest is muted", (tester) async {
      whenListen(cubit, states.stream, initialState: editing(draft: PageDraft.empty));
      await tester.pumpWidget(
        _scoped(
          createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
          child: Theme(
            data: ThemeData(extensions: [designSystem]),
            child: BlocProvider<PendingPageCubit>.value(
              value: cubit,
              child: QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final colors = designSystem.colors;
      final title = tester.widget<Text>(find.byKey(const Key("question-page-title"))).style;
      final question = tester.widget<Text>(find.byKey(const Key("question-page-question-title-plan"))).style;
      final heading = tester.widget<Text>(find.byKey(const Key("question-page-section-heading-0"))).style;
      final intro = _styleOfText(tester, scope: find.byKey(const Key("question-page-intro")), text: "Fixture intro");
      final body = _styleOfText(tester, scope: find.byKey(const Key("question-page-body-plan")), text: "Pick ");
      double sizeOf({required TextStyle? style}) => style?.fontSize ?? 0;

      expect(title?.fontWeight, designSystem.textTheme.textXl.bold.fontWeight);
      expect(
        sizeOf(style: title),
        greaterThan(sizeOf(style: question)),
        reason: "the title is the largest text",
      );
      expect(heading?.color, colors.textTertiary);
      expect(
        sizeOf(style: heading),
        lessThan(sizeOf(style: question)),
        reason: "a section heading is a small label",
      );
      for (final (name, style) in [("intro", intro), ("question body", body)]) {
        expect(style?.color, colors.textSecondary, reason: "the $name is muted");
        expect(
          sizeOf(style: style),
          lessThan(sizeOf(style: question)),
          reason: "the $name never outranks a question title",
        );
      }
    });
  }

  testWidgets("an option's description renders Markdown; its link opens and any other tap picks", (tester) async {
    const page = PendingPage(
      id: "page-1",
      sessionId: "session-1",
      displaySessionId: null,
      title: "Agent page",
      intro: null,
      sections: [
        PageSection(
          heading: null,
          body: null,
          images: [],
          questions: [
            PageQuestion(
              id: "talk",
              title: "What should Talk show?",
              body: null,
              images: [],
              kind: PageSingleChoice(
                options: [
                  PageOption(
                    id: "rename",
                    label: "Rename it",
                    description:
                        "Rename Talk to **Messages** in `tabs.dart`, as in [the plan](https://example.invalid/plan).",
                    image: null,
                    recommended: false,
                  ),
                ],
              ),
              isRequired: true,
            ),
          ],
        ),
      ],
    );
    final tappedLinks = <String?>[];
    whenListen(
      cubit,
      states.stream,
      initialState: PageEditing(
        round: QuestionPageRound.whole,
        page: page,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );
    await tester.pumpWidget(
      _scoped(
        createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
        child: BlocProvider<PendingPageCubit>.value(
          value: cubit,
          child: QuestionPageLinks(
            onTapLink: (text, href, title) => tappedLinks.add(href),
            child: QuestionPageScreen(title: null, source: null, onClose: () {}, onSettledHere: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final option = find.byKey(const Key("question-page-option-rename"));
    final spans = <TextSpan>[
      for (final text in tester.widgetList<RichText>(find.descendant(of: option, matching: find.byType(RichText))))
        ..._textSpans(text.text),
    ];
    expect(spans.where((span) => span.text?.contains("**") ?? false), isEmpty, reason: "no raw asterisks");
    final bold = spans.where((span) => span.text == "Messages").single;
    expect(bold.style?.fontWeight, PregoDesignSystem.light.textTheme.chat.bold.fontWeight);
    // Inline code keeps the chat's ratio to the description's size, not the
    // chat's own code size.
    final textSize = PregoDesignSystem.light.textTheme.textXs.regular.fontSize ?? 0;
    final code = spans.where((span) => span.text == "tabs.dart").single;
    expect(code.style?.fontSize, lessThan(textSize));

    await tester.tapOnText(find.textRange.ofSubstring("the plan"));
    expect(tappedLinks, ["https://example.invalid/plan"]);
    verifyNever(
      () => cubit.setChoice(
        questionId: any(named: "questionId"),
        optionId: any(named: "optionId"),
      ),
    );

    await tester.tapOnText(find.textRange.ofSubstring("Rename Talk"));
    verify(() => cubit.setChoice(questionId: "talk", optionId: "rename")).called(1);
    expect(tappedLinks, hasLength(1));
  });

  testWidgets("Submit with a required question unanswered scrolls to it with the reason", (tester) async {
    final long = _page(
      sections: [
        for (var index = 0; index < 6; index++)
          PageSection(
            heading: "Background $index",
            body: "Fixture text\n\n" * 6,
            images: const [],
            questions: const [],
          ),
        const PageSection(heading: null, body: null, images: [], questions: [_plan]),
      ],
    );
    await pumpScreen(
      tester,
      state: PageEditing(
        round: QuestionPageRound.whole,
        page: long,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );
    final viewport = tester.getRect(find.byType(CustomScrollView));
    expect(tester.getRect(find.text("Rollout plan")).top, greaterThan(viewport.bottom));

    await tester.tap(find.byKey(const Key("question-page-submit")));
    verify(() => cubit.submit()).called(1);
    await emit(
      tester,
      PageSubmitting(round: QuestionPageRound.whole, page: long, draft: PageDraft.empty, action: PageAction.submit),
      animating: true,
    );
    await emit(
      tester,
      PageEditing(
        round: QuestionPageRound.whole,
        page: long,
        draft: PageDraft.empty,
        feedback: PageFeedbackInvalid(questionIds: const ["plan"]),
      ),
    );

    final title = tester.getRect(find.text("Rollout plan"));
    expect(title.top, greaterThanOrEqualTo(viewport.top));
    expect(title.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(find.byKey(const Key("question-page-issue-plan")), findsOneWidget);
    expect(find.text("Answer this question to submit."), findsOneWidget);
    expect(find.text("1 question needs your attention"), findsOneWidget);
  });

  testWidgets(
    "a trackpad overscroll stretches steadily while fields slide under a resting cursor",
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    (tester) async {
      final long = _page(
        sections: [
          for (var index = 0; index < 6; index++)
            PageSection(
              heading: "Background $index",
              body: "Fixture text\n\n" * 4,
              images: const [],
              questions: [
                PageQuestion(
                  id: "plan-$index",
                  title: "Plan $index",
                  body: null,
                  images: const [],
                  kind: _plan.kind,
                  isRequired: false,
                ),
              ],
            ),
        ],
      );
      await pumpScreen(
        tester,
        state: PageEditing(
          round: QuestionPageRound.whole,
          page: long,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final center = tester.getCenter(find.byType(CustomScrollView));
      // Hovering a field rebuilds it, so the page lays out again as fields
      // slide under the cursor.
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: center);
      await tester.pump();

      final trackpad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
      await trackpad.panZoomStart(center);
      var previous = position.pixels;
      for (var step = 1; step <= 40; step++) {
        await trackpad.panZoomUpdate(center, pan: Offset(0, -12.0 * step));
        await tester.pump(const Duration(milliseconds: 16));
        expect(position.pixels, greaterThanOrEqualTo(previous), reason: "step $step snapped back");
        previous = position.pixels;
      }
      expect(position.pixels, greaterThan(position.maxScrollExtent));
      await trackpad.panZoomEnd();
      await tester.pumpAndSettle();
      expect(position.pixels, position.maxScrollExtent);
    },
  );

  for (final (reason, label) in [
    (const PageAnsweredBefore(followUp: null), "Answered"),
    (const PageAnsweredBefore(followUp: QuestionPageFollowUp.withSesori()), "With Sesori · You sent 2 answers"),
    (const PageAnsweredBefore(followUp: QuestionPageFollowUp.actedOn(result: "Rolled out")), "Answered"),
    (
      const PageAnsweredElsewhere(
        followUp: null,
      ),
      "Answered on another device",
    ),
    (const PageRejected(note: null, followUp: null), "Rejected"),
  ]) {
    testWidgets("read-only $reason fills in the answers and disables the controls", (tester) async {
      final draft = PageDraft(
        answers: const {
          "plan": PageAnswer(
            questionId: "plan",
            value: PageChoiceAnswer(optionId: "all"),
            note: "Watch EU",
          ),
          "why": PageAnswer(
            questionId: "why",
            value: PageTextAnswer(text: "Error rate"),
            note: null,
          ),
        },
        note: "Thanks",
      );
      await pumpScreen(
        tester,
        state: PageReadOnly(sentEarlier: const [], page: _questionsPage, draft: draft, reason: reason),
      );

      expect(find.text(label), findsOneWidget);
      expect(find.byKey(const Key("question-page-submit")), findsNothing);
      // Hidden, keeping its room.
      expect(find.byKey(const Key("question-page-menu")).hitTestable(), findsNothing);
      expect(optionIcon(tester, "all"), TablerRegular.circle_dot);
      expect(find.text("Watch EU"), findsOneWidget);
      expect(find.byKey(const Key("question-page-note-plan")), findsOneWidget);
      expect(find.byKey(const Key("question-page-note-checks")), findsNothing);
      expect(find.text("Error rate"), findsOneWidget);
      expect(find.text("Thanks"), findsOneWidget);
      for (final field in tester.widgetList<TextField>(find.byType(TextField))) {
        expect(field.readOnly, isTrue, reason: "a read-only note stays selectable, never disabled");
      }
      await tester.tap(find.text("Canary"));
      verifyNever(
        () => cubit.setChoice(
          questionId: any(named: "questionId"),
          optionId: any(named: "optionId"),
        ),
      );
    });
  }

  for (final wasMissing in [false, true]) {
    testWidgets("a page answered on another device swaps the unsent texts here for the ones sent"
        "${wasMissing ? ", also after it was missing" : ""}", (tester) async {
      PageDraft written({required String text, required String note, required String closing}) => PageDraft(
        answers: {
          "plan": PageAnswer(
            questionId: "plan",
            value: const PageChoiceAnswer(optionId: "all"),
            note: note,
          ),
          "why": PageAnswer(
            questionId: "why",
            value: PageTextAnswer(text: text),
            note: null,
          ),
        },
        note: closing,
      );
      PageReadOnly readOnly({required PageDraft draft}) => PageReadOnly(
        sentEarlier: const [],
        page: _questionsPage,
        draft: draft,
        reason: const PageAnsweredElsewhere(followUp: null),
      );
      await pumpScreen(
        tester,
        state: editing(
          draft: PageDraft.empty.withChoices(questionId: "plan", optionIds: ["all"]),
        ),
      );
      final fields = {
        for (final key in ["question-page-answer-why", "question-page-note-plan", "question-page-closing-note"])
          key: find.descendant(of: find.byKey(Key(key)), matching: find.byType(TextField)),
      };
      for (final field in fields.values) {
        await tester.ensureVisible(field);
        await tester.pump();
        await tester.enterText(field, "Mine");
      }
      final mine = written(text: "Mine", note: "Mine", closing: "Mine");
      await emit(tester, editing(draft: mine));
      // The page closes on this device's draft first, or the app was on another
      // computer meanwhile; the answers sent follow.
      await emit(tester, wasMissing ? const PageMissing() : readOnly(draft: mine));
      await emit(
        tester,
        readOnly(
          draft: written(text: "Sent text", note: "Sent note", closing: "Sent closing note"),
        ),
      );

      expect(
        [for (final field in fields.values) tester.widget<TextField>(field).controller?.text],
        ["Sent text", "Sent note", "Sent closing note"],
      );
    });
  }

  testWidgets("a page Sesori acted on says what it did, above what the user sent", (tester) async {
    const heading = "What Sesori did";
    for (final (followUp, shown) in [
      (const QuestionPageFollowUp.actedOn(result: "Rolled out to **everyone**"), findsOneWidget),
      (const QuestionPageFollowUp.withSesori(), findsNothing),
    ]) {
      for (final reason in [
        PageAnsweredBefore(followUp: followUp),
        PageRejected(note: null, followUp: followUp),
      ]) {
        await pumpScreen(
          tester,
          state: PageReadOnly(sentEarlier: const [], page: _questionsPage, draft: PageDraft.empty, reason: reason),
        );
        expect(find.text(heading), shown);
        expect(find.textContaining("Rolled out to everyone", findRichText: true), shown);
      }
    }
  });

  testWidgets("a note the bridge refused without a pick is kept and asks for one", (tester) async {
    PageEditing editing({required PageFeedback feedback}) => PageEditing(
      round: QuestionPageRound.whole,
      page: _questionsPage,
      draft: PageDraft.empty.withQuestionNote(questionId: "plan", note: "Yes, go ahead"),
      feedback: feedback,
    );
    await pumpScreen(tester, state: editing(feedback: const PageFeedbackNone()));
    await emit(tester, editing(feedback: PageFeedbackInvalid(questionIds: const ["plan"])));

    expect(find.text("Pick an option to submit. Your note is kept."), findsOneWidget);
    expect(find.text("Yes, go ahead"), findsOneWidget);
  });

  testWidgets("a drag selects a read-only page's note", (tester) async {
    await pumpScreen(
      tester,
      state: PageReadOnly(
        sentEarlier: const [],
        page: _questionsPage,
        draft: PageDraft.empty
            .withChoice(questionId: "plan", optionId: "all")
            .withQuestionNote(
              questionId: "plan",
              note: "Watch EU",
            ),
        reason: const PageAnsweredElsewhere(
          followUp: null,
        ),
      ),
    );
    final note = find.text("Watch EU");
    final rect = tester.getRect(note);
    final gesture = await tester.startGesture(rect.centerLeft + const Offset(1, 0), kind: PointerDeviceKind.mouse);
    await tester.pump();
    await gesture.moveTo(rect.centerRight - const Offset(1, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.descendant(of: find.byKey(const Key("question-page-note-plan")), matching: find.byType(TextField)),
    );
    final controller = field.controller;
    if (controller == null) fail("the note field has no controller");
    expect(controller.selection.textInside(controller.text), isNotEmpty);
  });

  testWidgets("a page settling elsewhere while open turns read-only in place", (tester) async {
    final draft = PageDraft.empty.withChoice(questionId: "plan", optionId: "canary");
    await pumpScreen(tester, state: editing(draft: draft));
    final before = tester.getRect(find.text("Rollout plan"));

    states.add(
      PageReadOnly(
        sentEarlier: const [],
        page: _questionsPage,
        draft: draft,
        reason: const PageAnsweredElsewhere(
          followUp: null,
        ),
      ),
    );
    // The fold starts on the frame after the state arrives.
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // Empty notes fade as they fold, rather than vanishing in one frame.
    for (final key in ["question-page-note-plan", "question-page-closing-note"]) {
      final fade = tester.widget<FadeTransition>(
        find.ancestor(of: find.byKey(Key(key)), matching: find.byType(FadeTransition)).first,
      );
      expect(fade.opacity.value, inExclusiveRange(0, 1));
    }
    await tester.pumpAndSettle();

    expect(tester.getRect(find.text("Rollout plan")), before);
    expect(find.text("Answered on another device"), findsOneWidget);
    expect(optionIcon(tester, "canary"), TablerRegular.circle_dot);
    // Empty notes fold away once the page is read-only.
    expect(find.byKey(const Key("question-page-note-plan")), findsNothing);
    expect(find.byKey(const Key("question-page-closing-note")), findsNothing);
  });

  testWidgets("a dismiss refused because the page settled elsewhere turns read-only without an error", (tester) async {
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));
    final before = tester.getRect(find.text("Rollout plan"));

    await tester.tap(find.byKey(const Key("question-page-menu")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Reject page"));
    await emit(
      tester,
      PageSubmitting(
        round: QuestionPageRound.whole,
        page: _questionsPage,
        draft: PageDraft.empty,
        action: PageAction.reject,
      ),
      animating: true,
    );
    // Empty notes stay while the request is in flight, so nothing moves.
    expect(find.byKey(const Key("question-page-note-plan")), findsOneWidget);
    expect(find.byKey(const Key("question-page-closing-note")), findsOneWidget);
    // The cubit looks the page up before it would show the failure.
    await emit(
      tester,
      PageReadOnly(
        sentEarlier: const [],
        page: _questionsPage,
        draft: PageDraft.empty,
        reason: const PageRejected(note: null, followUp: null),
      ),
    );

    expect(find.text("Rejected"), findsOneWidget);
    expect(find.textContaining("Couldn't"), findsNothing);
    expect(settledHere, 0);
    expect(tester.getRect(find.text("Rollout plan")), before);
  });

  testWidgets("a missing page says it is no longer available", (tester) async {
    await pumpScreen(tester, state: const PageMissing());

    expect(find.text("This page is no longer available."), findsOneWidget);
    expect(find.byKey(const Key("question-page-submit")), findsNothing);
  });

  group("the header", () {
    // Long enough to be cut, so a change in the header's room would show.
    const source = "Claude Code · Required and dismiss questions before the agent ships the checkout release";
    Rect sourceRect(WidgetTester tester) => tester.getRect(find.text("From $source"));

    testWidgets("keeps the page's title when the page goes missing, and nothing in it moves", (tester) async {
      await pumpScreen(
        tester,
        state: editing(draft: PageDraft.empty),
        source: source,
      );
      // The header's title comes first; the body repeats it.
      final title = tester.getRect(find.text("Release plan").first);
      final from = sourceRect(tester);

      await emit(tester, const PageMissing());

      expect(find.text("This page is no longer available."), findsOneWidget);
      expect(tester.getRect(find.text("Release plan")), title);
      expect(sourceRect(tester), from);
    });

    testWidgets("shows the opener's title before the lookup and keeps it when the page is missing", (tester) async {
      await pumpScreen(tester, state: const PageLoading(), source: source, title: "Release plan", animating: true);
      expect(find.text("Release plan"), findsOneWidget);

      await emit(tester, const PageMissing());
      expect(find.text("Release plan"), findsOneWidget);
    });

    for (final (name, next) in [
      ("goes missing", const PageMissing() as PendingPageState),
      (
        "loads",
        PageEditing(
          round: QuestionPageRound.whole,
          page: _questionsPage,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      ),
    ]) {
      testWidgets("without a known title holds its height while the page $name", (tester) async {
        await pumpScreen(tester, state: const PageLoading(), source: source, animating: true);
        final from = sourceRect(tester);

        await emit(tester, next);
        expect(sourceRect(tester), from);
      });
    }
  });

  testWidgets("a failed open offers a retry", (tester) async {
    await pumpScreen(tester, state: PageLoadFailed(cause: ApiError.generic()));

    await tester.tap(find.text("Try again"));
    verify(() => cubit.retry()).called(1);
  });

  testWidgets("a page with no questions offers Done", (tester) async {
    await pumpScreen(
      tester,
      state: PageEditing(
        round: QuestionPageRound.whole,
        page: _page(
          sections: const [PageSection(heading: "Heads up", body: "Fixture", images: [], questions: [])],
        ),
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );

    expect(find.text("Done"), findsOneWidget);
    expect(find.byKey(const Key("question-page-left")), findsNothing);
  });

  testWidgets("an accepted Submit closes the page once, as it looked while sending", (tester) async {
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));
    await emit(
      tester,
      PageSubmitting(
        round: QuestionPageRound.whole,
        page: _questionsPage,
        draft: PageDraft.empty,
        action: PageAction.submit,
      ),
      animating: true,
    );
    final before = tester.getRect(find.byKey(const Key("question-page-closing-note")));

    await emit(
      tester,
      PageSettledHere(
        round: QuestionPageRound.whole,
        page: _questionsPage,
        draft: PageDraft.empty,
        action: PageAction.submit,
      ),
      animating: true,
    );

    expect(settledHere, 1);
    // Nothing folds or changes while the page leaves.
    expect(tester.getRect(find.byKey(const Key("question-page-closing-note"))), before);
    expect(find.byKey(const Key("question-page-settled")), findsNothing);
  });

  for (final (action, message) in [
    (PageAction.submit, "Couldn't send, and the page was updated. Check your answers."),
    (PageAction.reject, "Couldn't reject, and the page was updated. Check it first."),
  ]) {
    testWidgets("a failed ${action.name} on a page Sesori changed meanwhile says both", (tester) async {
      await pumpScreen(
        tester,
        state: editing(
          draft: PageDraft.empty,
          feedback: PageFeedbackFailed(action: action, cause: ApiError.generic(), pageChanged: true),
        ),
      );
      expect(find.text(message), findsOneWidget);
    });
  }

  for (final (name, feedback, message) in [
    (
      "a refused write",
      const PageFeedbackSecretNotKept(),
      "Couldn't save the secret. Restart Sesori on your computer.",
    ),
    (
      "a value over the limit",
      const PageFeedbackSecretTooLong(),
      "Too long to save on this computer.",
    ),
    (
      "a page Sesori updated meanwhile",
      const PageFeedbackChanged(),
      "This page was updated. Your answers are kept; check them.",
    ),
    (
      "a reply this app can't read",
      const PageFeedbackUnknownResult(),
      "Couldn't read the reply. Update the app and try again.",
    ),
  ]) {
    testWidgets("the bottom bar says what happened after $name in plain words", (tester) async {
      await pumpScreen(
        tester,
        state: editing(draft: PageDraft.empty, feedback: feedback),
      );
      expect(find.text(message), findsOneWidget);
    });
  }

  testWidgets("a page closed elsewhere without a known outcome says so neutrally", (tester) async {
    await pumpScreen(
      tester,
      state: PageReadOnly(
        sentEarlier: const [],
        page: _questionsPage,
        draft: PageDraft.empty,
        reason: const PageClosedElsewhere(),
      ),
    );
    expect(find.text("Closed on another device"), findsOneWidget);
  });

  for (final (name, outcome) in [
    (
      "fails",
      editing(
        draft: PageDraft.empty,
        feedback: PageFeedbackFailed(action: PageAction.submit, cause: ApiError.generic(), pageChanged: false),
      ),
    ),
    (
      "is refused as invalid",
      editing(
        draft: PageDraft.empty,
        feedback: PageFeedbackInvalid(questionIds: const ["plan"]),
      ),
    ),
    (
      "finds the page answered elsewhere",
      PageReadOnly(
        sentEarlier: const [],
        page: _questionsPage,
        draft: PageDraft.empty,
        reason: const PageAnsweredElsewhere(
          followUp: null,
        ),
      ),
    ),
    ("finds the page archived", const PageMissing() as PendingPageState),
  ]) {
    testWidgets("a Submit that $name keeps the page open", (tester) async {
      await pumpScreen(tester, state: editing(draft: PageDraft.empty));
      await emit(
        tester,
        PageSubmitting(
          round: QuestionPageRound.whole,
          page: _questionsPage,
          draft: PageDraft.empty,
          action: PageAction.submit,
        ),
        animating: true,
      );
      await emit(tester, outcome);
      expect(settledHere, 0);
    });
  }

  testWidgets("an accepted dismiss closes the page once", (tester) async {
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));
    await emit(
      tester,
      PageSubmitting(
        round: QuestionPageRound.whole,
        page: _questionsPage,
        draft: PageDraft.empty,
        action: PageAction.reject,
      ),
    );
    await emit(
      tester,
      PageSettledHere(
        round: QuestionPageRound.whole,
        page: _questionsPage,
        draft: PageDraft.empty,
        action: PageAction.reject,
      ),
    );

    expect(settledHere, 1);
    expect(find.byKey(const Key("question-page-settled")), findsNothing);
  });

  Future<void> tapDismiss(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key("question-page-menu")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Reject page"));
    await tester.pumpAndSettle();
  }

  testWidgets("the dismiss question wraps on a phone rather than being cut", (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpScreen(
      tester,
      state: editing(
        draft: PageDraft.empty.withChoice(questionId: "plan", optionId: "canary"),
      ),
    );

    await tapDismiss(tester);
    final title = tester.widget<Text>(find.text("Reject without sending your answers?"));
    expect(title.maxLines, isNull);
    expect(title.overflow, isNot(TextOverflow.ellipsis));
    expect(tester.takeException(), isNull);
  });

  testWidgets("Reject page on an untouched page rejects at once", (tester) async {
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));

    await tapDismiss(tester);
    expect(find.text("Reject without sending your answers?"), findsNothing);
    verify(() => cubit.reject(note: null)).called(1);
  });

  for (final (name, draft) in [
    ("a pick", PageDraft.empty.withChoice(questionId: "plan", optionId: "canary")),
    ("a closing note", PageDraft.empty.withNote(note: "Fixture note")),
  ]) {
    testWidgets("Reject page with $name asks first, and Cancel keeps it all", (tester) async {
      await pumpScreen(tester, state: editing(draft: draft));

      await tapDismiss(tester);
      expect(find.text("Reject without sending your answers?"), findsOneWidget);
      verifyNever(() => cubit.reject(note: null));

      await tester.tap(find.byKey(const Key("question-page-reject-cancel")));
      await tester.pumpAndSettle();
      expect(find.text("Reject without sending your answers?"), findsNothing);
      verifyNever(() => cubit.reject(note: null));
      verifyNever(() => cubit.setNote(note: any(named: "note")));
      verifyNever(
        () => cubit.setChoice(
          questionId: any(named: "questionId"),
          optionId: any(named: "optionId"),
        ),
      );

      await tapDismiss(tester);
      await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
      await tester.pumpAndSettle();
      verify(() => cubit.reject(note: null)).called(1);
    });
  }

  testWidgets("Reject page on one of Sesori's pages asks for an optional note and sends it", (tester) async {
    when(() => cubit.takesRejectNote).thenReturn(true);
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));

    await tapDismiss(tester);
    expect(find.text("Reject this page?"), findsOneWidget);
    verifyNever(() => cubit.reject(note: any(named: "note")));

    await tester.enterText(find.byKey(const Key("question-page-reject-note")), "  Not this week  ");
    await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
    await tester.pumpAndSettle();
    verify(() => cubit.reject(note: "Not this week")).called(1);
  });

  testWidgets("Reject page refuses a note longer than the bridge accepts and says why", (tester) async {
    when(() => cubit.takesRejectNote).thenReturn(true);
    await pumpScreen(tester, state: editing(draft: PageDraft.empty));

    await tapDismiss(tester);
    await tester.enterText(find.byKey(const Key("question-page-reject-note")), "x" * (maxRejectNoteLength + 1));
    await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
    await tester.pumpAndSettle();
    expect(find.text("Keep the note to 4000 characters or fewer (4001 now)"), findsOneWidget);
    verifyNever(() => cubit.reject(note: any(named: "note")));
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key("question-page-reject-note")),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text,
      "x" * (maxRejectNoteLength + 1),
    );

    await tester.enterText(find.byKey(const Key("question-page-reject-note")), "x" * maxRejectNoteLength);
    await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
    await tester.pumpAndSettle();
    verify(() => cubit.reject(note: "x" * maxRejectNoteLength)).called(1);
  });

  testWidgets("Reject page on one of Sesori's pages sends no note when it is left empty", (tester) async {
    when(() => cubit.takesRejectNote).thenReturn(true);
    await pumpScreen(
      tester,
      state: editing(
        draft: PageDraft.empty.withChoice(questionId: "plan", optionId: "canary"),
      ),
    );

    await tapDismiss(tester);
    expect(find.text("Reject without sending your answers?"), findsOneWidget);
    await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
    await tester.pumpAndSettle();
    verify(() => cubit.reject(note: null)).called(1);
  });

  for (final (reason, label, full) in [
    (const PageRejected(note: "Not now", followUp: null), "Rejected · Not now", "Not now"),
    (
      const PageRejected(note: "Not now", followUp: QuestionPageFollowUp.withSesori()),
      "With Sesori · Rejected · Not now",
      "Not now",
    ),
    (const PageWithdrawn(reason: "Answered in chat"), "Withdrawn by Sesori · Answered in chat", "Answered in chat"),
  ]) {
    testWidgets("a page settled as ${reason.runtimeType} says so, and a tap shows the note or reason in full", (
      tester,
    ) async {
      await pumpScreen(
        tester,
        state: PageReadOnly(sentEarlier: const [], page: _questionsPage, draft: PageDraft.empty, reason: reason),
      );
      expect(find.text(label), findsOneWidget);

      await tester.tap(find.byKey(const Key("question-page-settled")));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SelectableText>(find.byKey(const Key("question-page-outcome-text"))).data,
        full,
      );
      await tester.tap(find.byKey(const Key("question-page-outcome-close")));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key("question-page-outcome-text")), findsNothing);
    });
  }

  testWidgets("numbers questions by section once the page has more than one", (tester) async {
    String? number(String questionId) => tester.widget<Text>(find.byKey(Key("question-page-number-$questionId"))).data;

    await pumpScreen(tester, state: editing(draft: PageDraft.empty));
    expect(
      [
        for (final id in ["plan", "checks", "why", "future"]) number(id),
      ],
      ["1", "2", "3", "4"],
    );

    final sectioned = _page(
      sections: const [
        PageSection(heading: "Rollout", body: null, images: [], questions: [_plan, _checks]),
        PageSection(heading: "Follow-up", body: null, images: [], questions: [_why]),
      ],
    );
    await emit(
      tester,
      PageEditing(
        round: QuestionPageRound.whole,
        page: sectioned,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );
    expect(
      [
        for (final id in ["plan", "checks", "why"]) number(id),
      ],
      ["1.1", "1.2", "2.1"],
    );
  });

  testWidgets("a one-question section shows its context under the title; a shared section keeps it on top", (
    tester,
  ) async {
    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final page = _page(
      sections: const [
        PageSection(heading: "Rollout", body: "Shared context", images: [], questions: [_checks, _why]),
        PageSection(heading: "Wording", body: "- Only context", images: [], questions: [_plan]),
      ],
    );
    await pumpScreen(
      tester,
      state: PageEditing(
        round: QuestionPageRound.whole,
        page: page,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );

    // Shared: heading, body, then each question's title.
    final sharedHeading = top(find.byKey(const Key("question-page-section-heading-0")));
    final sharedBody = top(find.byKey(const Key("question-page-section-body-0")));
    expect(sharedHeading, lessThan(sharedBody));
    expect(sharedBody, lessThan(top(find.byKey(const Key("question-page-question-title-checks")))));

    // One question: its title, then the context, then its body and options.
    final title = top(find.byKey(const Key("question-page-question-title-plan")));
    final heading = top(find.byKey(const Key("question-page-section-heading-1")));
    final body = top(find.byKey(const Key("question-page-section-body-1")));
    expect(title, lessThan(heading));
    expect(heading, lessThan(body));
    expect(body, lessThan(top(find.byKey(const Key("question-page-body-plan")))));
    expect(body, lessThan(top(find.byKey(const Key("question-page-option-canary")))));

    // The inline context joins the question's selection, so one drag runs from
    // the title through the context; the shared context keeps its own.
    Finder areas(Finder text) => find.ancestor(of: text, matching: find.byType(PregoReadableSelectionArea));
    PregoReadableSelectionArea nestedAreaOf(Finder text) => tester.widget(areas(text).first);
    final questionTitle = find.byKey(const Key("question-page-question-title-plan"));
    for (final text in [
      find.byKey(const Key("question-page-section-heading-1")),
      find.byKey(const Key("question-page-section-body-1")),
    ]) {
      expect(areas(text), findsNWidgets(2), reason: "no area of its own between the page's and the question's");
      expect(nestedAreaOf(text), same(nestedAreaOf(questionTitle)));
    }
    expect(
      nestedAreaOf(find.byKey(const Key("question-page-section-heading-0"))),
      isNot(same(nestedAreaOf(find.byKey(const Key("question-page-question-title-checks"))))),
    );
  });

  testWidgets("the left pill turns into a check mark once all is answered, and Submit stays put", (tester) async {
    final answered = PageDraft.empty
        .withChoice(questionId: "plan", optionId: "canary")
        .withChoices(questionId: "checks", optionIds: ["unit"])
        .withText(questionId: "why", text: "Fixture");
    await pumpScreen(
      tester,
      state: editing(draft: answered.withText(questionId: "why", text: null)),
    );
    expect(find.text("1 left"), findsOneWidget);
    final submit = tester.getRect(find.byKey(const Key("question-page-submit")));

    await emit(tester, editing(draft: answered));
    expect(find.byKey(const Key("question-page-left")), findsNothing);
    expect(find.byKey(const Key("question-page-all-answered")), findsOneWidget);
    expect(tester.widget<Icon>(find.byKey(const Key("question-page-all-answered"))).semanticLabel, "All answered");
    expect(tester.getRect(find.byKey(const Key("question-page-submit"))), submit);
  });

  group("Submit", () {
    Future<void> tapSubmit(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key("question-page-submit")));
      await tester.pumpAndSettle();
    }

    for (final (name, draft) in [
      ("a required question unanswered", PageDraft.empty.withChoices(questionId: "checks", optionIds: ["unit"])),
      (
        "everything answered",
        PageDraft.empty
            .withChoice(questionId: "plan", optionId: "canary")
            .withChoices(questionId: "checks", optionIds: ["unit"])
            .withText(questionId: "why", text: "Fixture"),
      ),
    ]) {
      testWidgets("with $name submits without asking", (tester) async {
        await pumpScreen(tester, state: editing(draft: draft));

        await tapSubmit(tester);
        expect(find.byKey(const Key("question-page-gaps-submit")), findsNothing);
        verify(() => cubit.submit()).called(1);
      });
    }

    testWidgets("with only optional questions unanswered asks first, and Submit anyway sends", (tester) async {
      await pumpScreen(
        tester,
        state: editing(
          draft: PageDraft.empty.withChoice(questionId: "plan", optionId: "canary"),
        ),
      );

      await tapSubmit(tester);
      expect(find.text("Submit with 2 unanswered questions?"), findsOneWidget);
      expect(find.text('The agent sees them as skipped and may ask again.'), findsOneWidget);
      verifyNever(() => cubit.submit());

      await tester.tap(find.byKey(const Key("question-page-gaps-submit")));
      await tester.pumpAndSettle();
      expect(find.text("Submit with 2 unanswered questions?"), findsNothing);
      verify(() => cubit.submit()).called(1);
    });

    testWidgets("Go to first closes the question and scrolls to the first unanswered question", (tester) async {
      final long = _page(
        sections: [
          const PageSection(heading: "Rollout", body: null, images: [], questions: [_plan]),
          for (var index = 0; index < 6; index++)
            PageSection(
              heading: "Background $index",
              body: "Fixture text\n\n" * 6,
              images: const [],
              questions: const [],
            ),
          const PageSection(heading: "Follow-up", body: null, images: [], questions: [_why]),
        ],
      );
      await pumpScreen(
        tester,
        state: PageEditing(
          round: QuestionPageRound.whole,
          page: long,
          draft: PageDraft.empty.withChoice(questionId: "plan", optionId: "canary"),
          feedback: const PageFeedbackNone(),
        ),
      );
      final viewport = tester.getRect(find.byType(CustomScrollView));
      expect(tester.getRect(find.text("Anything to watch?")).top, greaterThan(viewport.bottom));

      await tapSubmit(tester);
      expect(find.text("Submit with 1 unanswered question?"), findsOneWidget);
      expect(find.text('The agent sees it as skipped and may ask again.'), findsOneWidget);
      await tester.tap(find.byKey(const Key("question-page-gaps-go-to-first")));
      await tester.pumpAndSettle();

      expect(find.text("Submit with 1 unanswered question?"), findsNothing);
      final title = tester.getRect(find.text("Anything to watch?"));
      expect(title.top, greaterThanOrEqualTo(viewport.top));
      expect(title.bottom, lessThanOrEqualTo(viewport.bottom));
      verifyNever(() => cubit.submit());
    });
  });

  group("images", () {
    PendingPageState imagePage({required PageImage image}) => PageEditing(
      round: QuestionPageRound.whole,
      page: _page(
        sections: [
          PageSection(heading: null, body: null, images: [image], questions: const []),
        ],
      ),
      draft: PageDraft.empty,
      feedback: const PageFeedbackNone(),
    );

    testWidgets("hold their declared aspect ratio while loading and after a failed load", (tester) async {
      final image = _image(width: 800, height: 400);
      final load = Completer<FilePreviewImageContent?>();
      when(() => cubit.loadImage(image: image)).thenAnswer((_) => load.future);
      await pumpScreen(tester, state: imagePage(image: image), animating: true);

      final loading = tester.getSize(find.byKey(const Key("question-page-image-box")));
      expect(loading.width / loading.height, closeTo(2, 0.01));

      load.complete(null);
      await settle(tester, animating: true);
      expect(find.byKey(const Key("question-page-image-unavailable")), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key("question-page-image-box"))), loading);
    });

    testWidgets("a tall image narrows to the height cap", (tester) async {
      final image = _image(width: 400, height: 1600);
      when(() => cubit.loadImage(image: image))
          .thenAnswer((_) async => FilePreviewImageContent(bytes: onePixelPng, mime: "image/png"));
      await pumpScreen(tester, state: imagePage(image: image), animating: true);

      final size = tester.getSize(find.byKey(const Key("question-page-image-box")));
      expect(size.height, 420);
      expect(size.width, 105);
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets("opened from the page can be saved, copied and shared", (tester) async {
      final image = _image(width: 400, height: 400);
      final saver = RecordingImageSaver();
      when(
        () => cubit.loadImage(image: image),
      ).thenAnswer((_) async => FilePreviewImageContent(bytes: onePixelPng, mime: "image/png"));
      await pumpScreen(
        tester,
        state: imagePage(image: image),
        animating: true,
        imageSaver: saver,
      );
      await tester.runAsync(
        () => precacheImage(tester.widget<Image>(find.byType(Image)).image, tester.element(find.byType(Image))),
      );
      await settle(tester, animating: true);

      await tester.tap(find.byKey(const Key("question-page-image-box")));
      await settle(tester, animating: true);
      expect(find.byTooltip("Copy image"), findsOneWidget);
      expect(find.byTooltip("Share image"), findsOneWidget);
      await tester.tap(find.byTooltip("Save image"));
      await settle(tester, animating: true);

      expect(saver.saved, [(bytes: onePixelPng, mime: "image/png", filename: "400-400.png")]);
    });
  });

  testWidgets("the scope's opener slides the page up and down over the session", (tester) async {
    final session = _MockSessionDetailCubit();
    whenListen(
      session,
      const Stream<SessionDetailState>.empty(),
      initialState: const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
    );
    whenListen(cubit, states.stream, initialState: const PageLoading());
    final opened = <(String, String)>[];
    await tester.pumpWidget(
      _scoped(
        createPendingPageCubit: ({required requestId, required sessionId}) {
          opened.add((requestId, sessionId));
          return cubit;
        },
        child: BlocProvider<SessionDetailCubit>.value(
          value: session,
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => SessionDetailPresentationScope.read(
                    context,
                  ).openPage(context: context, requestId: "page-1", sessionId: "session-1", title: null),
                  child: const Text("Open"),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("Open"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    final screenHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final midway = tester.getRect(find.byType(QuestionPageScreen)).top;
    expect(midway, greaterThan(0));
    expect(midway, lessThan(screenHeight));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(QuestionPageScreen)).top, 0);
    expect(opened, [("page-1", "session-1")]);
    // File links in the page's Markdown open through the session's cubit.
    expect(tester.element(find.byType(QuestionPageScreen)).read<SessionDetailCubit>(), session);

    await emit(
      tester,
      PageEditing(
        round: QuestionPageRound.whole,
        page: _questionsPage,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
    );
    expect(find.text("3 left"), findsOneWidget);

    await tester.tap(find.byKey(const Key("question-page-close")));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionPageScreen), findsNothing);
    verifyNever(() => session.acknowledgeQuestionSettlement(requestId: any(named: "requestId")));
  });

  group("an accepted Submit through the scope's opener", () {
    late _MockSessionDetailCubit session;

    Future<void> open(WidgetTester tester) async {
      session = _MockSessionDetailCubit();
      whenListen(
        session,
        const Stream<SessionDetailState>.empty(),
        initialState: const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
      );
      whenListen(
        cubit,
        states.stream,
        initialState: PageEditing(
          round: QuestionPageRound.whole,
          page: _questionsPage,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      await tester.pumpWidget(
        _scoped(
          createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
          child: BlocProvider<SessionDetailCubit>.value(
            value: session,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => SessionDetailPresentationScope.read(
                      context,
                    ).openPage(context: context, requestId: "page-1", sessionId: "session-1", title: null),
                    child: const Text("Open"),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();
    }

    testWidgets("settles the request on the session and slides the page down", (tester) async {
      await open(tester);

      states.add(
        PageSettledHere(
          round: QuestionPageRound.whole,
          page: _questionsPage,
          draft: PageDraft.empty,
          action: PageAction.submit,
        ),
      );
      await tester.pump();
      verify(() => session.acknowledgeQuestionSettlement(requestId: "page-1")).called(1);
      // The pop starts the slide on the next frame.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final screenHeight = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final midway = tester.getRect(find.byType(QuestionPageScreen)).top;
      expect(midway, greaterThan(0));
      expect(midway, lessThan(screenHeight));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionPageScreen), findsNothing);
      expect(find.text("Open"), findsOneWidget);
    });

    testWidgets("while the page is already sliding down leaves the session in place", (tester) async {
      await open(tester);

      await tester.tap(find.byKey(const Key("question-page-close")));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      states.add(
        PageSettledHere(
          round: QuestionPageRound.whole,
          page: _questionsPage,
          draft: PageDraft.empty,
          action: PageAction.submit,
        ),
      );
      await tester.pumpAndSettle();

      verify(() => session.acknowledgeQuestionSettlement(requestId: "page-1")).called(1);
      expect(find.byType(QuestionPageScreen), findsNothing);
      expect(find.text("Open"), findsOneWidget);
    });

    testWidgets("under a route the page opened removes only the page", (tester) async {
      await open(tester);
      Navigator.of(
        tester.element(find.byType(QuestionPageScreen)),
      ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text("Fixture preview"))));
      await tester.pumpAndSettle();

      states.add(
        PageSettledHere(
          round: QuestionPageRound.whole,
          page: _questionsPage,
          draft: PageDraft.empty,
          action: PageAction.submit,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text("Fixture preview"), findsOneWidget);
      expect(find.byType(QuestionPageScreen, skipOffstage: false), findsNothing);

      Navigator.of(tester.element(find.text("Fixture preview"))).pop();
      await tester.pumpAndSettle();
      expect(find.text("Open"), findsOneWidget);
    });
  });

  testWidgets("a wide window shows the page as a wide overlay over the dimmed session", (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = _MockSessionDetailCubit();
    whenListen(
      session,
      const Stream<SessionDetailState>.empty(),
      initialState: const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
    );
    whenListen(cubit, states.stream, initialState: const PageMissing());
    await tester.pumpWidget(
      _scoped(
        createPendingPageCubit: ({required requestId, required sessionId}) => cubit,
        child: BlocProvider<SessionDetailCubit>.value(
          value: session,
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => SessionDetailPresentationScope.read(
                    context,
                  ).openPage(context: context, requestId: "page-1", sessionId: "session-1", title: null),
                  child: const Text("Open"),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text("Open"));
    await tester.pumpAndSettle();

    final panel = tester.getRect(find.byType(QuestionPageScreen));
    expect(panel.width, PregoModalWidth.code.pixels);
    expect(panel.center.dx, 700);
    expect(panel.bottom, 900);

    await tester.tapAt(const Offset(40, 450));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionPageScreen), findsNothing);
  });

  testWidgets("three pages open in one session each count, ask and scroll on their own", (tester) async {
    final session = _MockSessionDetailCubit();
    whenListen(
      session,
      const Stream<SessionDetailState>.empty(),
      initialState: const SessionDetailState.loading(launchHandoff: null, seededComposer: null),
    );
    PendingPage page({required String id, required List<PageSection> sections}) => PendingPage(
      id: id,
      sessionId: "session-1",
      displaySessionId: null,
      title: "Fixture $id",
      intro: null,
      sections: sections,
    );
    final picked = PageDraft.empty.withChoice(questionId: "plan", optionId: "canary");
    final page2 = page(
      id: "page-2",
      sections: const [
        PageSection(heading: "Rollout", body: null, images: [], questions: [_plan]),
        PageSection(heading: "Follow-up", body: null, images: [], questions: [_why]),
      ],
    );
    final pages = {
      // Untouched: three left.
      "page-1": PageEditing(
        round: QuestionPageRound.whole,
        page: _questionsPage,
        draft: PageDraft.empty,
        feedback: const PageFeedbackNone(),
      ),
      // One optional question left, in its second section.
      "page-2": PageEditing(
        round: QuestionPageRound.whole,
        page: page2,
        draft: picked,
        feedback: const PageFeedbackNone(),
      ),
      // Two optional questions left, the first far down the page.
      "page-3": PageEditing(
        round: QuestionPageRound.whole,
        page: page(
          id: "page-3",
          sections: [
            const PageSection(heading: null, body: null, images: [], questions: [_plan]),
            for (var index = 0; index < 6; index++)
              PageSection(heading: null, body: "Fixture text\n\n" * 6, images: const [], questions: const []),
            const PageSection(heading: null, body: null, images: [], questions: [_checks, _why]),
          ],
        ),
        draft: picked,
        feedback: const PageFeedbackNone(),
      ),
    };
    final cubits = <String, _MockPendingPageCubit>{};
    final page2States = StreamController<PendingPageState>.broadcast();
    addTearDown(page2States.close);
    for (final MapEntry(key: id, value: state) in pages.entries) {
      final pageCubit = cubits[id] = _MockPendingPageCubit();
      whenListen(
        pageCubit,
        id == "page-2" ? page2States.stream : const Stream<PendingPageState>.empty(),
        initialState: state,
      );
      when(pageCubit.submit).thenAnswer((_) async {});
      _stubUnanswered(pageCubit);
    }
    _MockPendingPageCubit pageCubit(String id) => cubits[id] ?? (throw StateError("no fixture page $id"));
    late BuildContext sessionContext;
    await tester.pumpWidget(
      _scoped(
        createPendingPageCubit: ({required requestId, required sessionId}) => pageCubit(requestId),
        child: BlocProvider<SessionDetailCubit>.value(
          value: session,
          child: Builder(
            builder: (context) {
              sessionContext = context;
              return const Scaffold(body: Text("Session"));
            },
          ),
        ),
      ),
    );
    // Page 2 opens last, so it sits on top of the other two.
    for (final id in ["page-1", "page-3", "page-2"]) {
      unawaited(
        SessionDetailPresentationScope.read(
          sessionContext,
        ).openPage(context: sessionContext, requestId: id, sessionId: "session-1", title: "Fixture $id"),
      );
      await tester.pumpAndSettle();
    }
    Finder screen(String id) =>
        find.byWidgetPredicate((widget) => widget is QuestionPageScreen && widget.title == "Fixture $id");
    Finder inPage(String id, Finder finder) => find.descendant(of: screen(id), matching: finder);
    double scrolled(String id) =>
        tester.state<ScrollableState>(inPage(id, find.byType(Scrollable)).first).position.pixels;

    expect(tester.widget<Text>(inPage("page-1", find.byKey(const Key("question-page-left")))).data, "3 left");
    expect(tester.widget<Text>(inPage("page-2", find.byKey(const Key("question-page-left")))).data, "1 left");
    expect(tester.widget<Text>(inPage("page-3", find.byKey(const Key("question-page-left")))).data, "2 left");
    expect(tester.widget<Text>(inPage("page-2", find.byKey(const Key("question-page-number-why")))).data, "2.1");
    expect(tester.widget<Text>(inPage("page-1", find.byKey(const Key("question-page-number-why")))).data, "3");

    // Page 2 asks about its own gap only and sends only itself.
    await tester.tap(inPage("page-2", find.byKey(const Key("question-page-submit"))));
    await tester.pumpAndSettle();
    expect(find.text("Submit with 1 unanswered question?"), findsOneWidget);
    await tester.tap(find.byKey(const Key("question-page-gaps-submit")));
    await tester.pumpAndSettle();
    verify(pageCubit("page-2").submit).called(1);
    verifyNever(pageCubit("page-1").submit);
    verifyNever(pageCubit("page-3").submit);

    // Settling page 2 closes only page 2.
    page2States.add(
      PageSettledHere(round: QuestionPageRound.whole, page: page2, draft: picked, action: PageAction.submit),
    );
    await tester.pumpAndSettle();
    verify(() => session.acknowledgeQuestionSettlement(requestId: "page-2")).called(1);
    verifyNever(
      () => session.acknowledgeQuestionSettlement(
        requestId: any(named: "requestId", that: isNot("page-2")),
      ),
    );
    expect(screen("page-2"), findsNothing);
    expect(screen("page-1"), findsOneWidget);
    expect(screen("page-3"), findsOneWidget);
    expect(tester.widget<Text>(inPage("page-1", find.byKey(const Key("question-page-left")))).data, "3 left");
    expect(tester.widget<Text>(inPage("page-3", find.byKey(const Key("question-page-left")))).data, "2 left");
    expect(scrolled("page-1"), 0);
    expect(scrolled("page-3"), 0);

    // Go to first on page 3, now on top, scrolls page 3 alone.
    await tester.tap(inPage("page-3", find.byKey(const Key("question-page-submit"))));
    await tester.pumpAndSettle();
    expect(find.text("Submit with 2 unanswered questions?"), findsOneWidget);
    await tester.tap(find.byKey(const Key("question-page-gaps-go-to-first")));
    await tester.pumpAndSettle();
    expect(scrolled("page-3"), greaterThan(0));
    expect(scrolled("page-1"), 0);
    verifyNever(pageCubit("page-1").submit);
    verifyNever(pageCubit("page-3").submit);
  });

  group("file links on a page Sesori filed", () {
    const video = "/Users/me/prototypes/calm.mp4";
    final linkPage = _page(
      sections: const [
        PageSection(
          heading: "Prototypes",
          body: "Watch [calm.mp4]($video) and [plan.md](notes/plan.md).",
          images: [],
          questions: [_why],
        ),
      ],
    );
    late _MockFilePreviewRepository previews;
    late List<FileReference> previewed;
    late RecordingImageSaver saver;

    /// Opens [linkPage] as the Sesori home does, outside any session.
    Future<void> openInboxPage(WidgetTester tester) async {
      previews = _MockFilePreviewRepository();
      previewed = [];
      saver = RecordingImageSaver();
      whenListen(
        cubit,
        states.stream,
        initialState: PageEditing(
          round: QuestionPageRound.whole,
          page: linkPage,
          draft: PageDraft.empty,
          feedback: const PageFeedbackNone(),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => imageActionsScope(saver: saver, child: child),
          theme: ThemeData(extensions: [PregoDesignSystem.light]),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showInboxQuestionPage(
                    context: context,
                    createCubit: () => cubit,
                    createFilePreviewCubit: ({required reference, required computer}) {
                      previewed.add(reference);
                      return FilePreviewCubit(
                        repository: previews,
                        largeFiles: _MockLargeFileLoadService(),
                        videos: _MockVideoStreamService(),
                        reference: reference,
                        computer: computer,
                      );
                    },
                    pageId: "p1",
                    title: "Release plan",
                    source: null,
                    openExternalLink: ({required url, required mode}) async => false,
                  ),
                  child: const Text("Open"),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text("Open"));
      await tester.pumpAndSettle();
    }

    testWidgets("a link to a file on this computer opens it through the page's cubit, with no alert", (tester) async {
      when(() => cubit.openFileReference(raw: video)).thenAnswer((_) async => const FileReferenceOpenedLocally());
      await openInboxPage(tester);

      await tester.tapOnText(find.textRange.ofSubstring("calm.mp4"));
      await tester.pumpAndSettle();

      verify(() => cubit.openFileReference(raw: video)).called(1);
      expect(find.text("This link can't be opened"), findsNothing);
      expect(find.byType(FilePreviewScreen), findsNothing);
    });

    testWidgets("a link to a file on the bridge's computer previews it from the bridge", (tester) async {
      const reference = FileReference(absolutePath: video, line: null);
      when(
        () => cubit.openFileReference(raw: video),
      ).thenAnswer(
        (_) async => const FileReferenceNeedsPreview(
          computer: OnlyComputer(bridgeId: "bridge-a"),
          reference: reference,
        ),
      );
      await openInboxPage(tester);
      when(
        () => previews.load(
          path: video,
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => const FilePreviewContentUnavailable(reason: FilePreviewUnavailableReason.tooLarge));

      await tester.tapOnText(find.textRange.ofSubstring("calm.mp4"));
      await tester.pumpAndSettle();

      expect(previewed, [reference]);
      verify(
        () => previews.load(
          path: video,
          computer: any(named: "computer"),
        ),
      ).called(1);
      expect(find.byType(FilePreviewScreen), findsOneWidget);
      expect(find.text("calm.mp4"), findsOneWidget);
    });

    testWidgets("an image from a file link can be saved, copied and shared", (tester) async {
      when(() => cubit.openFileReference(raw: video)).thenAnswer(
        (_) async => const FileReferenceNeedsPreview(
          computer: OnlyComputer(bridgeId: "bridge-a"),
          reference: FileReference(absolutePath: "/Users/me/poster.png", line: null),
        ),
      );
      await openInboxPage(tester);
      when(
        () => previews.load(
          path: "/Users/me/poster.png",
          computer: any(named: "computer"),
        ),
      ).thenAnswer((_) async => FilePreviewImageContent(bytes: onePixelPng, mime: "image/png"));

      await tester.tapOnText(find.textRange.ofSubstring("calm.mp4"));
      await tester.pumpAndSettle();
      expect(find.byTooltip("Copy image"), findsOneWidget);
      expect(find.byTooltip("Share image"), findsOneWidget);
      await tester.tap(find.byTooltip("Save image"));
      await tester.pumpAndSettle();

      expect(saver.saved, [(bytes: onePixelPng, mime: "image/png", filename: "poster.png")]);
    });

    testWidgets("a relative file link says it needs the file's full path", (tester) async {
      when(() => cubit.openFileReference(raw: "notes/plan.md")).thenAnswer((_) async => null);
      await openInboxPage(tester);

      await tester.tapOnText(find.textRange.ofSubstring("plan.md"));
      await tester.pump();

      expect(find.text("This link can't be opened"), findsOneWidget);
      expect(find.text("A file link here needs the file's full path."), findsOneWidget);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    });
  });
}

/// Every text span in [span], depth first.
List<TextSpan> _textSpans(InlineSpan span) {
  final spans = <TextSpan>[];
  span.visitChildren((child) {
    if (child is TextSpan) spans.add(child);
    return true;
  });
  return spans;
}

/// The style the span starting with [text] inside [scope] is drawn in, with
/// what it inherits from its parent spans.
TextStyle? _styleOfText(WidgetTester tester, {required Finder scope, required String text}) {
  TextStyle? find_(InlineSpan span, TextStyle? inherited) {
    final style = inherited?.merge(span.style) ?? span.style;
    if (span is! TextSpan) return null;
    if (span.text?.startsWith(text) ?? false) return style;
    for (final child in span.children ?? const <InlineSpan>[]) {
      final found = find_(child, style);
      if (found != null) return found;
    }
    return null;
  }

  for (final richText in tester.widgetList<RichText>(find.descendant(of: scope, matching: find.byType(RichText)))) {
    final found = find_(richText.text, null);
    if (found != null) return found;
  }
  return null;
}
