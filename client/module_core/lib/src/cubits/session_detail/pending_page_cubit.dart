import "dart:async";

import "package:bloc/bloc.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../foundation/models/file_preview/file_preview_result.dart";
import "../../foundation/models/file_reference/file_reference.dart";
import "../../foundation/models/page_draft.dart";
import "../../logging/logging.dart";
import "../../repositories/file_preview_repository.dart";
import "../../repositories/page_draft_repository.dart";
import "../../services/file_reference_open_service.dart";
import "../../services/models/file_reference_open_outcome.dart";
import "../../services/models/question_page_lookup.dart";
import "../../services/question_page_source.dart";
import "pending_page_state.dart";

/// One open question page, from its [QuestionPageSource]. The lookup decides
/// whether it opens for editing or read-only; unsent picks live in
/// [PageDraftRepository] until the page settles, so closing and reopening
/// keeps them. Secrets the user typed stay only in this cubit's state while
/// the page is open, and leave it once the page settles.
class PendingPageCubit({
  required final QuestionPageSource _source,
  required final PageDraftRepository _drafts,
  required final FilePreviewRepository _filePreviews,
  required final ConnectionService _connectionService,
  required final FileReferenceOpenService _fileReferenceOpener,
}) extends Cubit<PendingPageState> {
  this : super(const PageLoading()) {
    _settlements = _source.settledElsewhere.listen(_onSettledElsewhere);
    _reconnects = MergeStream<void>([
      _connectionService.status
          .map((status) => status is ConnectionConnected)
          .distinct()
          // The first value is the current status, not a reconnect.
          .skip(1)
          .where((isConnected) => isConnected),
      _connectionService.dataMayBeStale,
    ]).listen((_) => unawaited(_lookAgain()));
    unawaited(_lookup());
  }
  late final StreamSubscription<PageSettledElsewhere> _settlements;
  late final StreamSubscription<void> _reconnects;
  final Map<String, Future<FilePreviewImageContent?>> _images = {};

  /// Looks the page up again after a failed open.
  Future<void> retry() async {
    if (state is! PageLoadFailed) return;
    emit(const PageLoading());
    await _lookup();
  }

  /// A null [optionId] clears a single-choice question.
  void setChoice({required String questionId, required String? optionId}) => _edit(
    questionId: questionId,
    change: (draft) => draft.withChoice(questionId: questionId, optionId: optionId),
  );

  /// [optionIds] replaces a multiple-choice question's picks; an empty list
  /// clears them.
  void setChoices({required String questionId, required List<String> optionIds}) => _edit(
    questionId: questionId,
    change: (draft) => draft.withChoices(questionId: questionId, optionIds: optionIds),
  );

  void setText({required String questionId, required String? text}) => _edit(
    questionId: questionId,
    change: (draft) => draft.withText(questionId: questionId, text: text),
  );

  void setSecretKey({required String questionId, required String key}) => _edit(
    questionId: questionId,
    change: (draft) => draft.withSecretKey(questionId: questionId, key: key),
  );

  void setSecretLogin({required String questionId, required String username, required String password}) => _edit(
    questionId: questionId,
    change: (draft) => draft.withSecretLogin(questionId: questionId, username: username, password: password),
  );

  void setQuestionNote({required String questionId, required String? note}) => _edit(
    questionId: questionId,
    change: (draft) => draft.withQuestionNote(questionId: questionId, note: note),
  );

  /// The page's closing "Anything else?" note.
  void setNote({required String? note}) => _edit(questionId: null, change: (draft) => draft.withNote(note: note));

  /// Whether a submit must answer every required question.
  bool get requiresAnswers => _source.requiresAnswers;

  /// Whether the user may reject the page without answering.
  bool get canReject => _source is RejectableQuestionPageSource;

  /// Whether a reject carries a note from the user.
  bool get takesRejectNote => switch (_source) {
    final RejectableQuestionPageSource source => source.takesRejectNote,
    _ => false,
  };

  /// The questions [draft] leaves unanswered, required or optional, in page order.
  List<PageQuestion> unanswered({required PendingPage page, required PageDraft draft}) =>
      draft.unansweredIn(page: page);

  Future<void> submit() async {
    final current = state;
    if (current is! PageEditing) return;
    emit(PageSubmitting(page: current.page, draft: current.draft, action: PageAction.submit));
    try {
      final result = await _source.submit(page: current.page, draft: current.draft);
      if (isClosed) return;
      switch (result) {
        case PageSubmitAccepted():
          _settleHere(from: current, action: PageAction.submit);
        case PageSubmitAlreadySettled():
          await _settledElsewhere(from: current);
        case PageSubmitInvalid(:final questionIds):
          emit(
            _editing(
              from: current,
              feedback: PageFeedbackInvalid(questionIds: questionIds),
            ),
          );
        // A submit is never answered with the last two.
        case PageSubmitUnknown() || PageSubmitWithSesori() || PageSubmitDecisionOnly():
          emit(_editing(from: current, feedback: const PageFeedbackUnknownResult()));
        case PageSubmitSecretNotKept():
          emit(_editing(from: current, feedback: const PageFeedbackSecretNotKept()));
        case PageSubmitSecretTooLong():
          emit(_editing(from: current, feedback: const PageFeedbackSecretTooLong()));
        // The page changed under the user: show the new one, keeping their answers.
        case PageSubmitChanged():
          await _recover(from: current, feedback: const PageFeedbackChanged());
      }
      // ApiError is an expected transport failure despite extending Error.
      // ignore: avoid_catching_errors
    } on ApiError catch (error) {
      if (isClosed) return;
      await _recover(
        from: current,
        feedback: PageFeedbackFailed(action: PageAction.submit, cause: error, pageChanged: false),
      );
    }
  }

  /// Rejects the page with the user's [note], which is dropped unless
  /// [takesRejectNote].
  Future<void> reject({required String? note}) async {
    final current = state;
    final source = _source;
    if (current is! PageEditing || source is! RejectableQuestionPageSource) return;
    emit(PageSubmitting(page: current.page, draft: current.draft, action: PageAction.reject));
    try {
      final result = await source.reject(page: current.page, note: source.takesRejectNote ? note : null);
      if (isClosed) return;
      switch (result) {
        case PageSubmitAccepted():
          _settleHere(from: current, action: PageAction.reject);
        case PageSubmitAlreadySettled():
          await _settledElsewhere(from: current);
        // A reject names no questions, so none is an answer the reject
        // route gives: the app is older than the bridge, as with an unknown
        // reply. The page stays editable with its draft.
        case PageSubmitInvalid() ||
            PageSubmitUnknown() ||
            PageSubmitSecretNotKept() ||
            PageSubmitSecretTooLong() ||
            PageSubmitWithSesori() ||
            PageSubmitDecisionOnly():
          emit(_editing(from: current, feedback: const PageFeedbackUnknownResult()));
        // The page changed under the user: show the new one, keeping their answers.
        case PageSubmitChanged():
          await _recover(from: current, feedback: const PageFeedbackChanged());
      }
      // ApiError is an expected transport failure despite extending Error.
      // ignore: avoid_catching_errors
    } on ApiError catch (error) {
      if (isClosed) return;
      await _recover(
        from: current,
        feedback: PageFeedbackFailed(action: PageAction.reject, cause: error, pageChanged: false),
      );
    }
  }

  /// The image, or null when the bridge can't serve it. Each image
  /// loads once while the page is open, so scrolling back never reloads it.
  Future<FilePreviewImageContent?> loadImage({required PageImage image}) =>
      _images[image.path] ??= _loadImage(path: image.path);

  Future<FilePreviewImageContent?> _loadImage({required String path}) async {
    final preview = await _filePreviews.load(path: path);
    switch (preview) {
      case final FilePreviewImageContent image:
        return image;
      case FilePreviewFailed(:final innerError, :final stackTrace):
        logw("Failed to load image $path of page ${_source.pageId}", innerError, stackTrace);
        // A failed read may succeed later; an unavailable image will not.
        unawaited(_images.remove(path));
        return null;
      case FilePreviewTextContent() ||
          FilePreviewPdfContent() ||
          FilePreviewVideoContent() ||
          FilePreviewContentUnavailable() ||
          FilePreviewBridgeTooOld():
        logw("Image $path of page ${_source.pageId} is unavailable: ${preview.runtimeType.toString()}");
        return null;
    }
  }

  /// Opens the file [raw] names, which must be an absolute path: a page has no
  /// directory to resolve a relative one against. Returns how it opened, or
  /// `null` when [raw] is not an absolute file path.
  Future<FileReferenceOpenOutcome?> openFileReference({required String raw}) async {
    final reference = parseAbsoluteFileReference(raw: raw);
    if (reference == null) return null;
    return await _fileReferenceOpener.open(reference: reference);
  }

  Future<void> _lookup() async {
    try {
      final response = await _source.lookup();
      if (isClosed) return;
      final next = _afterLookup(response: response, current: state);
      if (next != null) emit(next);
      // ApiError is an expected transport failure despite extending Error.
      // ignore: avoid_catching_errors
    } on ApiError catch (error) {
      if (isClosed) return;
      switch (state) {
        case PageLoading() || PageLoadFailed():
          emit(PageLoadFailed(cause: error));
        case PageEditing():
          // The page stays editable; the next reconnect looks again.
          logw("Failed to look page ${_source.pageId} up again", error);
        case PageSubmitting() || PageSettledHere() || PageReadOnly() || PageMissing() || PageUnsupported():
          break;
      }
    }
  }

  /// Looks the page up again, showing [feedback] on what it finds. After a
  /// failed submit or reject the page may have settled meanwhile (the bridge
  /// refuses a settled page), and a reconnect during the request was not
  /// acted on. The page stays submitting until then, so a page settled
  /// elsewhere turns read-only without flashing the feedback first.
  Future<void> _recover({required PageEditing from, required PageFeedback feedback}) async {
    final failed = _editing(from: from, feedback: feedback);
    try {
      final response = await _source.lookup();
      if (isClosed) return;
      emit(_afterLookup(response: response, current: failed) ?? failed);
      // ApiError is an expected transport failure despite extending Error.
      // ignore: avoid_catching_errors
    } on ApiError catch (error) {
      if (isClosed) return;
      logw("Failed to look page ${_source.pageId} up again", error);
      emit(failed);
    }
  }

  /// The bridge refused the submit or reject because the page settled
  /// elsewhere: look it up to show how, since it may have been answered,
  /// rejected or withdrawn. Without a settled lookup it reads as closed
  /// elsewhere, since any of those may be true, until a reconnect finds out.
  Future<void> _settledElsewhere({required PageEditing from}) async {
    try {
      final response = await _source.lookup();
      if (isClosed) return;
      switch (response) {
        case QuestionPageLookupAnswered() ||
            QuestionPageLookupWithdrawn() ||
            QuestionPageLookupRejected() ||
            QuestionPageLookupMissing():
          if (_afterLookup(response: response, current: from) case final next?) {
            emit(next);
            return;
          }
        // The lookup has not caught up with the settle the bridge reported.
        case QuestionPageLookupPending() || QuestionPageLookupUnknown():
          break;
      }
      // ApiError is an expected transport failure despite extending Error.
      // ignore: avoid_catching_errors
    } on ApiError catch (error) {
      if (isClosed) return;
      logw("Failed to look page ${_source.pageId} up after it settled elsewhere", error);
    }
    _settle(page: from.page, draft: from.draft, reason: const PageClosedElsewhere());
  }

  /// A reconnect may have missed the page settling, so an open page asks
  /// again, as does one closed elsewhere without a known outcome.
  Future<void> _lookAgain() async {
    switch (state) {
      case PageEditing() || PageLoadFailed() || PageReadOnly(reason: PageClosedElsewhere()):
        await _lookup();
      case PageLoading() ||
          PageSubmitting() ||
          PageSettledHere() ||
          PageReadOnly() ||
          PageMissing() ||
          PageUnsupported():
        break;
    }
  }

  /// The state [response] leads to from [current], or null to keep [current].
  PendingPageState? _afterLookup({required QuestionPageLookup response, required PendingPageState current}) {
    // A submit in flight or a settled page knows more than this lookup.
    if (current is PageSubmitting || current is PageSettledHere) return null;
    if (current is PageReadOnly) {
      return current.reason is PageClosedElsewhere ? _closedOutcome(response: response, current: current) : null;
    }
    final editing = current is PageEditing ? current : null;
    switch (response) {
      case QuestionPageLookupPending(:final page):
        return PageEditing(
          page: page,
          draft: editing?.draft ?? _drafts.get(requestId: _source.pageId) ?? PageDraft.empty,
          feedback: switch (editing) {
            null => const PageFeedbackNone(),
            // A failed submit or reject still says so, and also that the page
            // changed when it did.
            PageEditing(
              page: final shown,
              feedback: PageFeedbackFailed(:final action, :final cause, :final pageChanged),
            ) =>
              PageFeedbackFailed(action: action, cause: cause, pageChanged: pageChanged || shown != page),
            // Sesori changed the page while it was open: show the new one,
            // keeping the user's answers, and say so.
            PageEditing(page: final shown) when shown != page => const PageFeedbackChanged(),
            PageEditing(:final feedback) => feedback,
          },
        );
      case QuestionPageLookupAnswered(:final page, :final answers, :final note, :final followUp):
        _drafts.remove(requestId: _source.pageId);
        if (editing != null) {
          return PageReadOnly(
            page: page,
            draft: editing.draft.withoutSecretValues(),
            reason: const PageAnsweredElsewhere(),
          );
        }
        return PageReadOnly(
          page: page,
          draft: PageDraft(answers: {for (final answer in answers) answer.questionId: answer}, note: note),
          reason: PageAnsweredBefore(followUp: followUp),
        );
      case QuestionPageLookupRejected(:final page, :final note, :final followUp):
        return _closed(
          page: page,
          editing: editing,
          reason: PageRejected(note: note, followUp: followUp),
        );
      case QuestionPageLookupWithdrawn(:final page, :final reason):
        return _closed(
          page: page,
          editing: editing,
          reason: PageWithdrawn(reason: reason),
        );
      case QuestionPageLookupMissing():
        _drafts.remove(requestId: _source.pageId);
        return const PageMissing();
      case QuestionPageLookupUnknown():
        return editing == null ? const PageUnsupported() : null;
    }
  }

  /// How a page closed elsewhere without a known outcome actually settled, or
  /// null while the lookup still has not caught up. The draft was removed
  /// when it closed; the picks shown stay.
  PendingPageState? _closedOutcome({required QuestionPageLookup response, required PageReadOnly current}) =>
      switch (response) {
        QuestionPageLookupAnswered(:final page) => PageReadOnly(
          page: page,
          draft: current.draft,
          reason: const PageAnsweredElsewhere(),
        ),
        QuestionPageLookupRejected(:final page, :final note, :final followUp) => PageReadOnly(
          page: page,
          draft: current.draft,
          reason: PageRejected(note: note, followUp: followUp),
        ),
        QuestionPageLookupWithdrawn(:final page, :final reason) => PageReadOnly(
          page: page,
          draft: current.draft,
          reason: PageWithdrawn(reason: reason),
        ),
        QuestionPageLookupMissing() => const PageMissing(),
        QuestionPageLookupPending() || QuestionPageLookupUnknown() => null,
      };

  /// A page settled without answers, keeping what the user had picked here.
  PageReadOnly _closed({
    required PendingPage page,
    required PageEditing? editing,
    required PageReadOnlyReason reason,
  }) {
    _drafts.remove(requestId: _source.pageId);
    return PageReadOnly(page: page, draft: editing?.draft.withoutSecretValues() ?? PageDraft.empty, reason: reason);
  }

  void _onSettledElsewhere(PageSettledElsewhere settlement) {
    _drafts.remove(requestId: _source.pageId);
    // A submit in flight learns its own outcome from the bridge's answer.
    if (state
        case PageEditing(:final page, :final draft) ||
            PageReadOnly(
              reason: PageClosedElsewhere(),
              :final page,
              :final draft,
            )) {
      final reason = switch (settlement) {
        PageSettledElsewhere.answered => const PageAnsweredElsewhere(),
        PageSettledElsewhere.dismissed => const PageRejected(note: null, followUp: null),
      };
      emit(PageReadOnly(page: page, draft: draft.withoutSecretValues(), reason: reason));
    }
  }

  void _edit({required String? questionId, required PageDraft Function(PageDraft draft) change}) {
    final current = state;
    if (current is! PageEditing) return;
    final draft = change(current.draft);
    _drafts.save(requestId: _source.pageId, draft: draft.withoutSecretValues());
    final feedback = switch (current.feedback) {
      PageFeedbackInvalid(:final questionIds) when questionIds.any((id) => id != questionId) => PageFeedbackInvalid(
        questionIds: [
          for (final id in questionIds)
            if (id != questionId) id,
        ],
      ),
      final PageFeedbackInvalid invalid when questionId == null => invalid,
      PageFeedbackNone() ||
      PageFeedbackInvalid() ||
      PageFeedbackFailed() ||
      PageFeedbackUnknownResult() ||
      PageFeedbackSecretNotKept() ||
      PageFeedbackSecretTooLong() ||
      PageFeedbackChanged() => const PageFeedbackNone(),
    };
    emit(PageEditing(page: current.page, draft: draft, feedback: feedback));
  }

  PageEditing _editing({required PageEditing from, required PageFeedback feedback}) =>
      PageEditing(page: from.page, draft: from.draft, feedback: feedback);

  void _settleHere({required PageEditing from, required PageAction action}) {
    _drafts.remove(requestId: _source.pageId);
    emit(PageSettledHere(page: from.page, draft: from.draft.withoutSecretValues(), action: action));
  }

  void _settle({required PendingPage page, required PageDraft draft, required PageReadOnlyReason reason}) {
    _drafts.remove(requestId: _source.pageId);
    emit(PageReadOnly(page: page, draft: draft.withoutSecretValues(), reason: reason));
  }

  @override
  Future<void> close() async {
    await _settlements.cancel();
    await _reconnects.cancel();
    await super.close();
  }
}
