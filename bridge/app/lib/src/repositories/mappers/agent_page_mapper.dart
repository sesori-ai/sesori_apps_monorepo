import "package:sesori_shared/sesori_shared.dart"
    show
        PageImage,
        PageMultipleChoice,
        PageOption,
        PageQuestion,
        PageQuestionKind,
        PageQuestionKindUnknown,
        PageSection,
        PageSingleChoice,
        PageTextInput,
        PendingPage,
        PendingQuestion,
        QuestionInfo,
        QuestionInteractionKind,
        QuestionOption;

extension AgentPageMapper on PendingPage {
  /// The marker that carries the page through the pending-question pipeline.
  /// Apps that know pages open the page itself; older apps show its title
  /// and can only cancel it.
  PendingQuestion toPendingQuestion() {
    return PendingQuestion(
      id: id,
      sessionID: sessionId,
      displaySessionId: displaySessionId,
      questions: [
        QuestionInfo(
          question: title,
          header: title,
          options: const [
            // COMPATIBILITY 2026-11-18 (v1.14.2): apps before v1.10.1 render this
            // marker as a plain question, so it offers one Cancel option. Remove the
            // option once no supported app predates v1.10.1.
            QuestionOption(
              label: "Cancel",
              description:
                  "Answering this page needs an updated Sesori app. Cancelling tells the agent you didn't answer.",
            ),
          ],
          multiple: false,
          custom: false,
        ),
      ],
      interactionKind: QuestionInteractionKind.page,
    );
  }

  /// This page with the session ids it names inside moved from [from] to [to],
  /// and each image path as [movedImagePath] maps it.
  PendingPage movedSession({
    required String from,
    required String to,
    required String Function({required String path}) movedImagePath,
  }) {
    String moved({required String sessionId}) => sessionId == from ? to : sessionId;
    PageImage image({required PageImage image}) => PageImage(
      path: movedImagePath(path: image.path),
      width: image.width,
      height: image.height,
      caption: image.caption,
    );
    List<PageOption> options({required List<PageOption> options}) => [
      for (final option in options)
        PageOption(
          id: option.id,
          label: option.label,
          description: option.description,
          image: switch (option.image) {
            final optionImage? => image(image: optionImage),
            null => null,
          },
          recommended: option.recommended,
        ),
    ];
    PageQuestionKind kind({required PageQuestionKind kind}) => switch (kind) {
      PageSingleChoice(options: final choices) => PageSingleChoice(options: options(options: choices)),
      PageMultipleChoice(options: final choices) => PageMultipleChoice(options: options(options: choices)),
      PageTextInput() || PageQuestionKindUnknown() => kind,
    };
    final displaySessionId = this.displaySessionId;
    return PendingPage(
      id: id,
      sessionId: moved(sessionId: sessionId),
      displaySessionId: displaySessionId == null ? null : moved(sessionId: displaySessionId),
      title: title,
      intro: intro,
      sections: [
        for (final section in sections)
          PageSection(
            heading: section.heading,
            body: section.body,
            images: [for (final sectionImage in section.images) image(image: sectionImage)],
            questions: [
              for (final question in section.questions)
                PageQuestion(
                  id: question.id,
                  title: question.title,
                  body: question.body,
                  images: [for (final questionImage in question.images) image(image: questionImage)],
                  kind: kind(kind: question.kind),
                  isRequired: question.isRequired,
                ),
            ],
          ),
      ],
    );
  }
}
