import "dart:typed_data";

import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/attachment_thumbnail_builder.dart";
import "../repositories/filesystem_repository.dart";
import "../repositories/prompt_upload_repository.dart";
import "secret_label.dart";
import "secret_service.dart";

/// Turns a page an agent composed into the page the user sees: it enforces
/// the page limits and copies the page's images, so the page keeps them
/// however the originals change. Agents' pages and Sesori's question pages
/// both go through it.
class PageDraftService({
  required final FilesystemRepository _filesystem,
  required final PromptUploadRepository _images,
  required final AttachmentThumbnailBuilder _imageReader,
  required final SecretService _secrets,
}) {
  static const int maxTitleLength = 200;
  static const int maxImages = 20;
  static const int maxQuestions = 50;
  static const int maxOptions = 12;

  /// Each image is also capped at [maxTranscriptImageBytes].
  static const int maxPageImageBytes = 50 * 1024 * 1024;

  /// [draft]'s sections, with their images copied under [sessionId].
  Future<PageComposeResult> compose({required String sessionId, required PageDraft draft}) async {
    if (draft.title.length > maxTitleLength) return const PageOverLimit(limit: PageLimit.titleLength);
    return await _compose(sessionId: sessionId, sections: draft.sections, existing: const []);
  }

  /// [sections] to add to a page that already has [existing], with their
  /// images copied under [sessionId]. The limits count the whole page.
  Future<PageComposeResult> composeMore({
    required String sessionId,
    required List<PageSectionDraft> sections,
    required List<PageSection> existing,
  }) => _compose(sessionId: sessionId, sections: sections, existing: existing);

  /// Deletes the image copies of [composed], for a page that was not stored.
  Future<void> discard({required PageComposed composed}) async {
    await Future.wait([for (final copy in composed.copies) _images.deleteSaved(path: copy)]);
  }

  /// Deletes the image copies the stored [sections] show, for content that
  /// was replaced.
  Future<void> discardStored({required List<PageSection> sections}) async {
    await Future.wait([
      for (final path in {for (final image in _storedImagesOf(sections: sections)) image.path})
        _images.deleteSaved(path: path),
    ]);
  }

  Future<PageComposeResult> _compose({
    required String sessionId,
    required List<PageSectionDraft> sections,
    required List<PageSection> existing,
  }) async {
    if (_limitProblem(sections: sections, existing: existing) case final problem?) return problem;
    if (await _secretProblem(sessionId: sessionId, sections: sections) case final problem?) return problem;

    final images = <String, _ReadImage>{};
    // The limit counts the whole page, so the stored copies are read again to size them.
    var pageBytes = 0;
    for (final path in {for (final stored in _storedImagesOf(sections: existing)) stored.path}) {
      if (_filesystem.readImageFile(absolutePath: path) case ImageFileContent(:final bytes)) {
        pageBytes += bytes.length;
      }
    }
    for (final image in _imagesOf(sections: sections)) {
      if (images.containsKey(image.path)) continue;
      switch (await _readImage(path: image.path)) {
        case _RejectedImage(:final problem):
          return problem;
        case final _ReadImage read:
          pageBytes += read.bytes.length;
          if (pageBytes > maxPageImageBytes) return const PageOverLimit(limit: PageLimit.imageBytes);
          images[read.path] = read;
      }
    }

    final copies = <String, String>{};
    try {
      for (final image in images.values) {
        copies[image.path] = await _images.save(
          sessionId: sessionId,
          bytes: image.bytes,
          filename: p.basename(image.path),
        );
      }
    } on Object {
      await Future.wait([for (final copy in copies.values) _images.deleteSaved(path: copy)]);
      rethrow;
    }
    PageImage copied(PageImageDraft draft) {
      final image = images[draft.path];
      final copy = copies[draft.path];
      if (image == null || copy == null) throw StateError("image ${draft.path} was not copied");
      return PageImage(path: copy, width: image.width, height: image.height, caption: draft.caption);
    }

    return PageComposed(
      copies: [...copies.values],
      sections: [
        for (final section in sections)
          PageSection(
            heading: section.heading,
            body: section.body,
            images: [for (final image in section.images) copied(image)],
            questions: [
              for (final question in section.questions)
                PageQuestion(
                  id: question.id,
                  title: question.title,
                  body: question.body,
                  images: [for (final image in question.images) copied(image)],
                  kind: switch (question.kind) {
                    PageSingleChoiceDraft(:final options) => PageQuestionKind.single(
                      options: _options(options: options, copied: copied),
                    ),
                    PageMultipleChoiceDraft(:final options) => PageQuestionKind.multiple(
                      options: _options(options: options, copied: copied),
                    ),
                    PageTextDraft() => const PageQuestionKind.text(),
                    PageSecretDraft(:final form, :final retention, :final name, :final note) => PageQuestionKind.secret(
                      form: form,
                      retention: retention,
                      name: name,
                      note: note,
                    ),
                  },
                  // An app that can't show a secret question skips it, so
                  // requiring one would leave the page unanswerable there.
                  isRequired: question.isRequired && question.kind is! PageSecretDraft,
                ),
            ],
          ),
      ],
    );
  }

  /// A secret question whose name or note is refused; one asking [sessionId]
  /// again for a persistent secret it already has but that is locked on this
  /// start, so the user never enters one twice; or a persistent secret
  /// question on a computer that keeps secrets only in memory, so the agent
  /// asks for an ephemeral one instead and never gets a silent downgrade.
  Future<PageDraftProblem?> _secretProblem({
    required String sessionId,
    required List<PageSectionDraft> sections,
  }) async {
    for (final section in sections) {
      for (final question in section.questions) {
        if (question.kind case PageSecretDraft(:final retention, :final name, :final note)) {
          if (_secrets.findLockedTitled(title: name, sessionId: sessionId) case final locked?) {
            return PageSecretSavedButLocked(questionId: question.id, secretTitle: locked.title);
          }
          if (await _secrets.labelProblem(id: null, title: name, note: note, sessionId: sessionId)
              case final problem?) {
            return PageSecretLabelRejected(questionId: question.id, problem: problem);
          }
          if (retention == PageSecretRetention.persistent && !_secrets.canPersist) {
            return PagePersistentSecretUnavailable(questionId: question.id);
          }
        }
      }
    }
    return null;
  }

  PageDraftProblem? _limitProblem({required List<PageSectionDraft> sections, required List<PageSection> existing}) {
    final existingQuestions = [for (final section in existing) ...section.questions];
    if (_storedImagesOf(sections: existing).length + _imagesOf(sections: sections).length > maxImages) {
      return const PageOverLimit(limit: PageLimit.images);
    }
    final questions = [for (final section in sections) ...section.questions];
    if (existingQuestions.length + questions.length > maxQuestions) {
      return const PageOverLimit(limit: PageLimit.questions);
    }
    final questionIds = {for (final question in existingQuestions) question.id};
    for (final question in questions) {
      if (!questionIds.add(question.id)) return PageDuplicateQuestionId(questionId: question.id);
      final options = switch (question.kind) {
        PageSingleChoiceDraft(:final options) || PageMultipleChoiceDraft(:final options) => options,
        PageTextDraft() || PageSecretDraft() => const <PageOptionDraft>[],
      };
      if (options.length > maxOptions) return PageTooManyOptions(questionId: question.id);
      final optionIds = <String>{};
      for (final option in options) {
        if (!optionIds.add(option.id)) {
          return PageDuplicateOptionId(questionId: question.id, optionId: option.id);
        }
      }
    }
    return null;
  }

  /// Every image [sections] declare, in page order.
  List<PageImageDraft> _imagesOf({required List<PageSectionDraft> sections}) {
    return [
      for (final section in sections) ...[
        ...section.images,
        for (final question in section.questions) ...[
          ...question.images,
          ...switch (question.kind) {
            PageSingleChoiceDraft(:final options) || PageMultipleChoiceDraft(:final options) => [
              for (final option in options) ?option.image,
            ],
            PageTextDraft() || PageSecretDraft() => const <PageImageDraft>[],
          },
        ],
      ],
    ];
  }

  /// Every image the stored [sections] show.
  List<PageImage> _storedImagesOf({required List<PageSection> sections}) {
    return [
      for (final section in sections) ...[
        ...section.images,
        for (final question in section.questions) ...[
          ...question.images,
          ...switch (question.kind) {
            PageSingleChoice(:final options) || PageMultipleChoice(:final options) => [
              for (final option in options) ?option.image,
            ],
            PageTextInput() || PageSecretInput() || PageQuestionKindUnknown() => const <PageImage>[],
          },
        ],
      ],
    ];
  }

  /// The image at [path] with its size, or why it cannot be shown. Its
  /// content must be the image its extension names.
  Future<_ImageRead> _readImage({required String path}) async {
    _RejectedImage rejected(PageImageProblem problem) => _RejectedImage(
      problem: PageImageRejected(path: path, problem: problem),
    );
    if (!p.isAbsolute(path)) return rejected(PageImageProblem.notAbsolute);
    switch (_filesystem.readImageFile(absolutePath: path)) {
      case ImageFileContent(:final bytes, :final mime):
        if (_imageReader.detectSupportedMime(bytes: bytes) != mime) return rejected(PageImageProblem.notImage);
        final dimensions = await _imageReader.readDimensions(bytes: bytes);
        if (dimensions == null) return rejected(PageImageProblem.notImage);
        return _ReadImage(path: path, bytes: bytes, width: dimensions.width, height: dimensions.height);
      case ImageFileMissing():
        return rejected(PageImageProblem.missing);
      case ImageFileDenied():
        return rejected(PageImageProblem.denied);
      case ImageFileTooLarge():
        return rejected(PageImageProblem.tooLarge);
      case ImageFileUnsupported():
        return rejected(PageImageProblem.notImage);
    }
  }

  List<PageOption> _options({
    required List<PageOptionDraft> options,
    required PageImage Function(PageImageDraft draft) copied,
  }) {
    return [
      for (final option in options)
        PageOption(
          id: option.id,
          label: option.label,
          description: option.description,
          image: switch (option.image) {
            final image? => copied(image),
            null => null,
          },
          recommended: option.recommended,
        ),
    ];
  }
}

sealed class const _ImageRead();

final class const _ReadImage({
  required final String path,
  required final Uint8List bytes,
  required final int width,
  required final int height,
}) extends _ImageRead;

final class const _RejectedImage({required final PageImageRejected problem}) extends _ImageRead;

/// A page as an agent composed it. Image paths point at the agent's files.
final class const PageDraft({
  required final String title,
  required final String? intro,
  required final List<PageSectionDraft> sections,
});

final class const PageSectionDraft({
  required final String? heading,
  required final String? body,
  required final List<PageImageDraft> images,
  required final List<PageQuestionDraft> questions,
});

final class const PageImageDraft({required final String path, required final String? caption});

final class const PageQuestionDraft({
  required final String id,
  required final String title,
  required final String? body,
  required final List<PageImageDraft> images,
  required final PageQuestionKindDraft kind,
  required final bool isRequired,
});

sealed class const PageQuestionKindDraft();

final class const PageSingleChoiceDraft({required final List<PageOptionDraft> options}) extends PageQuestionKindDraft;

final class const PageMultipleChoiceDraft({required final List<PageOptionDraft> options}) extends PageQuestionKindDraft;

final class const PageTextDraft() extends PageQuestionKindDraft;

final class const PageSecretDraft({
  required final PageSecretForm form,
  required final PageSecretRetention retention,

  /// The name the secret is kept under.
  required final String name,
  required final String? note,
}) extends PageQuestionKindDraft;

final class const PageOptionDraft({
  required final String id,
  required final String label,
  required final String? description,
  required final PageImageDraft? image,
  required final bool recommended,
});

sealed class const PageComposeResult();

/// The sections to store, and the image copies made for them.
final class const PageComposed({required final List<PageSection> sections, required final List<String> copies})
    extends PageComposeResult;

/// Why a draft cannot become a page.
sealed class const PageDraftProblem() extends PageComposeResult;

final class const PageOverLimit({required final PageLimit limit}) extends PageDraftProblem;

final class const PageTooManyOptions({required final String questionId}) extends PageDraftProblem;

/// The name or note of the secret question [questionId] asks for was refused.
final class const PageSecretLabelRejected({required final String questionId, required final SecretLabelProblem problem})
    extends PageDraftProblem;

/// Question [questionId] asks for a persistent secret, but this computer can
/// keep secrets only in memory, for a day.
final class const PagePersistentSecretUnavailable({required final String questionId}) extends PageDraftProblem;

/// Question [questionId] asks again for [secretTitle], a persistent secret
/// that is saved but whose secret store is locked on this start.
final class const PageSecretSavedButLocked({required final String questionId, required final String secretTitle})
    extends PageDraftProblem;

/// Question ids are unique within a page.
final class const PageDuplicateQuestionId({required final String questionId}) extends PageDraftProblem;

/// Option ids are unique within their question.
final class const PageDuplicateOptionId({required final String questionId, required final String optionId})
    extends PageDraftProblem;

final class const PageImageRejected({required final String path, required final PageImageProblem problem})
    extends PageDraftProblem;

/// The page-wide limits [PageDraftService] enforces.
enum PageLimit() {
  titleLength,
  images,
  questions,

  /// All images together.
  imageBytes,
}

enum PageImageProblem() {
  notAbsolute,
  missing,
  denied,
  tooLarge,

  /// Not a png, jpg, gif or webp image, by extension or by content.
  notImage,
}
