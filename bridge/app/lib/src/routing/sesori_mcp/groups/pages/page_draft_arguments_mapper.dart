import "package:sesori_shared/sesori_shared.dart" show PageSecretForm, PageSecretRetention, maxTranscriptImageBytes;
import "package:sesori_tool_interface/sesori_tool_interface.dart"
    show InvalidToolArguments, optionalToolText, requiredToolText;

import "../../../../services/page_draft_service.dart";
import "../../../../services/secret_run_text_builder.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../secrets/secret_label_texts.dart";

/// Page tool arguments as [PageDraftService] takes them, and its problems
/// as tool results, for every tool that takes a page.
class const PageDraftArgumentsMapper() {
  static const int _mebibyte = 1024 * 1024;

  /// Where each nested page argument sits, keyed by the class checked
  /// decoding reports: Freezed's generated `_<Model>` for each model, so a
  /// renamed model fails to compile here instead of losing its place.
  static final Map<String, String> nestedPlaces = {
    "_$PageSectionArgument": "sections[].",
    "_$PageQuestionArgument": "sections[].questions[].",
    "_$PageOptionArgument": "sections[].questions[].options[].",
    "_$PageImageArgument": "images[].",
  };

  /// Strict-schema providers fill fields they leave out with "", so an empty
  /// optional text reads as absent, an empty required one as missing, and an
  /// image with neither a path nor a caption as no image. Only question
  /// pages take [secrets] questions.
  PageDraft draft({
    required String title,
    required String? intro,
    required List<PageSectionArgument> sections,
    required bool secrets,
  }) {
    return PageDraft(
      title: requiredToolText(value: title, field: "title"),
      intro: optionalToolText(value: intro),
      sections: this.sections(sections: sections, secrets: secrets),
    );
  }

  List<PageSectionDraft> sections({required List<PageSectionArgument> sections, required bool secrets}) {
    return [
      for (final (sectionIndex, section) in sections.indexed)
        PageSectionDraft(
          heading: optionalToolText(value: section.heading),
          body: optionalToolText(value: section.body),
          images: _pageImages(images: section.images ?? const [], field: "sections[$sectionIndex].images"),
          questions: [
            for (final (questionIndex, question) in (section.questions ?? const <PageQuestionArgument>[]).indexed)
              _pageQuestion(
                question: question,
                field: "sections[$sectionIndex].questions[$questionIndex]",
                secrets: secrets,
              ),
          ],
        ),
    ];
  }

  String problemText({required PageDraftProblem problem}) {
    return switch (problem) {
      PageOverLimit(limit: PageLimit.titleLength) =>
        "title is longer than ${PageDraftService.maxTitleLength} characters.",
      PageOverLimit(limit: PageLimit.images) => "The page has more than ${PageDraftService.maxImages} images.",
      PageOverLimit(limit: PageLimit.questions) => "The page has more than ${PageDraftService.maxQuestions} questions.",
      PageOverLimit(limit: PageLimit.imageBytes) =>
        "The page's images are over ${PageDraftService.maxPageImageBytes ~/ _mebibyte} MiB together.",
      PageTooManyOptions(:final questionId) =>
        "Question $questionId has more than ${PageDraftService.maxOptions} options.",
      PageDuplicateQuestionId(:final questionId) => "Two questions have the id $questionId.",
      PageSecretLabelRejected(:final questionId, :final problem) =>
        "Question $questionId: ${secretLabelProblemText(problem: problem, nameField: "secret_name", noteField: "secret_note")}",
      PagePersistentSecretUnavailable(:final questionId) =>
        "Question $questionId asks for a persistent secret, but this computer can't keep secrets past a day. "
            "Ask with retention ephemeral (kept 1 day in memory, lost when the bridge restarts) and store the secret "
            "yourself if you need it longer.",
      PageSecretSavedButLocked(:final questionId, :final secretTitle) =>
        "Question $questionId asks again for a saved secret: "
            "${const SecretRunTextBuilder().locked(secretTitle: secretTitle)}",
      PageDuplicateOptionId(:final questionId, :final optionId) =>
        "Question $questionId has two options with the id $optionId.",
      PageImageRejected(:final path, :final problem) => switch (problem) {
        PageImageProblem.notAbsolute => "Image path $path is not absolute.",
        PageImageProblem.missing => "No file at image path $path.",
        PageImageProblem.denied => "The bridge may not read image path $path.",
        PageImageProblem.tooLarge => "The image at $path is over ${maxTranscriptImageBytes ~/ _mebibyte} MiB.",
        PageImageProblem.notImage => "The file at $path is not a png, jpg, gif or webp image.",
      },
    };
  }

  PageQuestionDraft _pageQuestion({
    required PageQuestionArgument question,
    required String field,
    required bool secrets,
  }) {
    final options = [
      for (final (index, option) in (question.options ?? const <PageOptionArgument>[]).indexed)
        PageOptionDraft(
          id: requiredToolText(value: option.id, field: "$field.options[$index].id"),
          label: requiredToolText(value: option.label, field: "$field.options[$index].label"),
          description: optionalToolText(value: option.description),
          image: switch (option.image) {
            final image? => _pageImage(image: image, field: "$field.options[$index].image"),
            null => null,
          },
          recommended: option.recommended,
        ),
    ];
    return PageQuestionDraft(
      id: requiredToolText(value: question.id, field: "$field.id"),
      title: requiredToolText(value: question.title, field: "$field.title"),
      body: optionalToolText(value: question.body),
      images: _pageImages(images: question.images ?? const [], field: "$field.images"),
      kind: switch (question.kind) {
        PageQuestionKindArgument.secret when !secrets => throw InvalidToolArguments(
          reason: "$field.kind secret is only for file_question_page, not this tool.",
        ),
        PageQuestionKindArgument.secret when options.isNotEmpty => throw InvalidToolArguments(
          reason: "$field.options are only for single and multiple questions.",
        ),
        PageQuestionKindArgument.secret => PageSecretDraft(
          form: switch (question.secretForm) {
            PageSecretFormArgument.key => PageSecretForm.key,
            PageSecretFormArgument.usernamePassword => PageSecretForm.usernamePassword,
            null => throw InvalidToolArguments(reason: "$field.secret_form is required when its kind is secret."),
          },
          retention: switch (question.secretRetention) {
            PageSecretRetentionArgument.ephemeral => PageSecretRetention.ephemeral,
            PageSecretRetentionArgument.persistent => PageSecretRetention.persistent,
            null => throw InvalidToolArguments(reason: "$field.secret_retention is required when its kind is secret."),
          },
          name:
              optionalToolText(value: question.secretName) ??
              (throw InvalidToolArguments(
                reason: "$field.secret_name is required when its kind is secret. $secretNameAdvice",
              )),
          note: optionalToolText(value: question.secretNote),
        ),
        PageQuestionKindArgument.single || PageQuestionKindArgument.multiple when options.isEmpty =>
          throw InvalidToolArguments(reason: "$field.options is required when its kind is ${question.kind.name}."),
        PageQuestionKindArgument.single => PageSingleChoiceDraft(options: options),
        PageQuestionKindArgument.multiple => PageMultipleChoiceDraft(options: options),
        PageQuestionKindArgument.text when options.isEmpty => const PageTextDraft(),
        PageQuestionKindArgument.text => throw InvalidToolArguments(
          reason: "$field.options are only for single and multiple questions.",
        ),
      },
      isRequired: question.required,
    );
  }

  List<PageImageDraft> _pageImages({required List<PageImageArgument> images, required String field}) => [
    for (final (index, image) in images.indexed) ?_pageImage(image: image, field: "$field[$index]"),
  ];

  /// [image] as the page draft service takes it, or null for an image with an empty
  /// path and no caption, which is how strict-schema providers fill in one
  /// they leave out.
  PageImageDraft? _pageImage({required PageImageArgument image, required String field}) {
    final caption = optionalToolText(value: image.caption);
    if (caption == null && image.path.trim().isEmpty) return null;
    return PageImageDraft(
      path: requiredToolText(value: image.path, field: "$field.path"),
      caption: caption,
    );
  }
}
