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
import "../voice_fields/voice_field_id.dart";
import "../voice_fields/voice_round.dart";
import "pending_page_state.dart";

/// One open question page, from its [QuestionPageSource]. The lookup decides
/// whether it opens for editing or read-only; unsent picks live in
/// [PageDraftRepository] until the page settles, so closing and reopening
/// keeps them. Secrets the user typed stay only in this cubit's state while
/// the page is open, and leave it once the page settles or closes.
///
/// While the app is on another computer than the page's, the page shows as
/// missing. It comes back as it was on its own computer.
class PendingPageCubit({
  required final QuestionPageSource _source,
  required final PageDraftRepository _drafts,
  required final FilePreviewRepository _filePreviews,
  required final ConnectionService _connectionService,
  required final FileReferenceOpenService _fileReferenceOpener,
}) extends Cubit<PendingPageState> {
  this : super(const PageLoading()) {
    _drafts.hold(requestId: _source.pageId);
    _settlements = _source.settledElsewhere.listen(_onSettledElsewhere);
    // Before [_changes], which looks the page up on the same status.
    _computers = _connectionService.status.listen((_) => _hideElsewhere());
    _changes = MergeStream<void>([
      _connectionService.status
          .map((status) => status is ConnectionConnected)
          .distinct()
          // The first value is the current status, not a reconnect.
          .skip(1)
          .where((isConnected) => isConnected),
      _connectionService.dataMayBeStale,
      _source.changes,
    ]).listen((_) => unawaited(_lookAgain()));
    unawaited(_lookup());
  }
  late final StreamSubscription<PageSettledElsewhere> _settlements;
  late final StreamSubscription<ConnectionStatus> _computers;
  late final StreamSubscription<void> _changes;

  /// The lookup started last. One started before it, or before the page
  /// settled elsewhere, says nothing newer, so it is dropped when it lands.
  int _latestLookup = 0;
  final Map<String, Future<FilePreviewImageContent?>> _images = {};
  Future<void>? _wordsIn;
  VoiceSurface? _voiceSurface;

  SpokenWordsInserter? _insertAtCursor;

  /// Takes the words spoken for the page, until its round ends.
  VoiceSurface get voiceSurface => _voiceSurface ??= VoiceSurface(
    item: _source.pageId,
    take: _takeWords,
    round: _voiceRound,
  );

  VoiceRound? _voiceRound() {
    final current = state;
    if (current is! PageEditing) return null;
    final PageEditing(:page, :round) = current;
    return VoiceRound.page(page: page, whatChanged: round.whatChanged, partsSent: round.sentEarlier.length);
  }

  /// The page's screen shows its texts in boxes, until it closes.
  void attachBoxes({required SpokenWordsInserter insertAtCursor}) => _insertAtCursor = insertAtCursor;

  void detachBoxes({required SpokenWordsInserter insertAtCursor}) {
    if (_insertAtCursor == insertAtCursor) _insertAtCursor = null;
  }

  /// Whatever the page says after it settled is a new round, also when it
  /// comes back here.
  @override
  void onChange(Change<PendingPageState> change) {
    super.onChange(change);
    final state = change.nextState;
    if (state is! PageReadOnly && state is! PageSettledHere && state is! PageMissing) return;
    _voiceSurface?.close();
    _voiceSurface = null;
  }

  /// Puts [words] spoken for [field] in, or into "Anything else?" once an update
  /// took its box off the page. After the screen closed they go to the end of
  /// the unsent text.
  bool _takeWords({required VoiceFieldId field, required String words}) {
    final current = state;
    if (current is! PageEditing) return false;
    final PageEditing(:page, :draft) = current;
    final id = field.id;
    final question = page.sections.expand((section) => section.questions).where((q) => q.id == id).firstOrNull;
    final (kind, text, save) = switch ((field.kind, question?.kind)) {
      (VoiceFieldKind.answer, PageTextInput()) => (
        VoiceFieldKind.answer,
        draft.textOf(questionId: id),
        (String text) => setText(questionId: id, text: text),
      ),
      (VoiceFieldKind.questionNote, PageSingleChoice() || PageMultipleChoice()) => (
        VoiceFieldKind.questionNote,
        draft.answers[id]?.note,
        (String text) => setQuestionNote(questionId: id, note: text),
      ),
      (VoiceFieldKind.refineNote, _) => (
        VoiceFieldKind.refineNote,
        refineNote,
        (String text) => setRefineNote(note: text),
      ),
      (VoiceFieldKind.rejectNote, _) => (
        VoiceFieldKind.rejectNote,
        rejectNote,
        (String text) => setRejectNote(note: text),
      ),
      (VoiceFieldKind.answer || VoiceFieldKind.questionNote || VoiceFieldKind.note, _) => (
        VoiceFieldKind.note,
        draft.note,
        (String text) => setNote(note: text),
      ),
    };
    // Text set in a box from there never reaches its own onChanged.
    save(_insertAtCursor?.call(kind: kind, id: id, words: words) ?? appendSpokenWords(text: text, words: words));
    return true;
  }

  /// What the page showed when the app left its computer, until a lookup finds
  /// it there again.
  PendingPageState? _left;

  bool get _isElsewhere {
    final selected = _connectionService.currentStatus.targetBridgeId;
    return selected != null && selected != _source.computer.bridgeId;
  }

  void _hideElsewhere() {
    if (!_isElsewhere) return;
    switch (state) {
      case PageEditing() || PageReadOnly():
        _left = state;
      case PageLoading() || PageLoadFailed():
        break;
      // A send in flight hides the page once it has its outcome.
      case PageSubmitting() || PageSettledHere() || PageMissing() || PageUnsupported():
        return;
    }
    _latestLookup++;
    emit(const PageMissing());
  }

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

  /// A note's sheet can still be open over a page hidden on another computer.
  bool get _takesNotes => state is PageEditing || _left is PageEditing;

  /// The Refine sheet's message, as last written and not yet sent.
  String? get refineNote => _drafts.refineNote(requestId: _source.pageId);

  void setRefineNote({required String note}) {
    if (_takesNotes) _drafts.saveRefineNote(requestId: _source.pageId, note: note);
  }

  /// The Reject sheet's note, as last written and not yet sent.
  String? get rejectNote => _drafts.rejectNote(requestId: _source.pageId);

  void setRejectNote({required String note}) {
    if (_takesNotes) _drafts.saveRejectNote(requestId: _source.pageId, note: note);
  }

  /// Whether a submit must answer every required question.
  bool get requiresAnswers => _source.requiresAnswers;

  /// Whether the user may reject the page without answering.
  bool get canReject => _source is RejectableQuestionPageSource;

  /// Whether a reject carries a note from the user.
  bool get takesRejectNote => switch (_source) {
    final RejectableQuestionPageSource source => source.takesRejectNote,
    _ => false,
  };

  /// The questions [draft] leaves unanswered, required or optional, in page
  /// order, on a page that takes [replies].
  List<PageQuestion> unanswered({
    required PendingPage page,
    required PageDraft draft,
    required QuestionPageReplies replies,
  }) => draft.unansweredIn(page: page, noteAnswers: replies != QuestionPageReplies.decision);

  /// Says that the page changed, after the user acted on a version it no longer
  /// is, so nothing was sent.
  void showPageChanged() {
    if (state case final PageEditing current) {
      emit(_editing(from: current, feedback: const PageFeedbackChanged()));
    }
  }

  /// Ends the page with the answers it has.
  Future<void> submit() => _send(
    action: PageAction.submit,
    request: (current) => _source.submit(page: current.page, draft: current.draft),
  );

  /// Rejects the page with the user's [note], which is dropped unless
  /// [takesRejectNote].
  Future<void> reject({required String? note}) async {
    if (_source case final RejectableQuestionPageSource source) {
      await _send(
        action: PageAction.reject,
        request: (current) => source.reject(page: current.page, note: source.takesRejectNote ? note : null),
      );
    }
  }

  /// Sends the page back for changes to all of it, as [note] asks. The answers
  /// given so far stay here, unsent, for the page's return.
  Future<void> refine({required String note}) async {
    if (_source case final RefinableQuestionPageSource source) {
      await _send(
        action: PageAction.refine,
        request: (current) => source.refine(page: current.page, note: note),
      );
    }
  }

  /// Sends the answers given so far and leaves the rest of the page to come
  /// back. With none given it sends nothing and says so.
  Future<void> sendAnswers() async {
    final current = state;
    if (current is! PageEditing) return;
    final PageEditing(:page, :draft, :round) = current;
    final left = unanswered(page: page, draft: draft, replies: round.replies);
    if (left case [final first, ...] when left.length == PageDraft.answerableIn(page: page)) {
      emit(
        _editing(
          from: current,
          feedback: PageFeedbackNothingAnswered(firstQuestionId: first.id),
        ),
      );
      return;
    }
    if (_source case final RefinableQuestionPageSource source) {
      await _send(
        action: PageAction.sendAnswers,
        request: (current) => source.sendAnswers(page: current.page, draft: current.draft),
      );
    }
  }

  Future<void> _send({
    required PageAction action,
    // ignore: no_slop_linter/prefer_required_named_parameters, one obvious argument
    required Future<PageSubmitResult> Function(PageEditing current) request,
  }) async {
    final current = state;
    if (current is! PageEditing) return;
    emit(PageSubmitting(page: current.page, round: current.round, draft: current.draft, action: action));
    final pageId = _source.pageId;
    final sentDraft = _drafts.get(requestId: pageId);
    final sentRefineNote = _drafts.refineNote(requestId: pageId);
    final sentRejectNote = _drafts.rejectNote(requestId: pageId);
    // Only what is still as it was: the page can have come back, with the user
    // writing on it, before the answer arrives.
    void dropDraft() {
      if (identical(_drafts.get(requestId: pageId), sentDraft)) _drafts.removeDraft(requestId: pageId);
    }

    void dropRefineNote() {
      if (_drafts.refineNote(requestId: pageId) == sentRefineNote) _drafts.removeRefineNote(requestId: pageId);
    }

    void dropAll() {
      dropDraft();
      dropRefineNote();
      if (_drafts.rejectNote(requestId: pageId) == sentRejectNote) _drafts.removeRejectNote(requestId: pageId);
    }

    _drafts.sendStarted(requestId: pageId);
    try {
      final result = await request(current);
      _drafts.sendAnswered(requestId: pageId);
      // What was sent is no draft anymore, even if the page was closed since.
      // A page sent back returns, so what did not go with it stays for that.
      if (result is PageSubmitAlreadySettled) dropAll();
      if (result is PageSubmitAccepted) {
        switch (action) {
          case PageAction.refine:
            dropRefineNote();
          case PageAction.sendAnswers:
            dropDraft();
          case PageAction.submit || PageAction.reject:
            dropAll();
        }
      }
      if (isClosed) return;
      switch (result) {
        case PageSubmitAccepted():
          _settleHere(from: current, action: action);
        case PageSubmitAlreadySettled():
          await _settledElsewhere(from: current);
        case PageSubmitInvalid(:final questionIds):
          emit(
            _editing(
              from: current,
              feedback: switch (action) {
                PageAction.submit || PageAction.sendAnswers => PageFeedbackInvalid(questionIds: questionIds),
                // Neither names a question, so this is an answer their routes
                // never give, as an unknown reply is.
                PageAction.reject || PageAction.refine => const PageFeedbackUnknownResult(),
              },
            ),
          );
        case PageSubmitUnknown():
          emit(_editing(from: current, feedback: const PageFeedbackUnknownResult()));
        case PageSubmitSecretNotKept():
          emit(_editing(from: current, feedback: const PageFeedbackSecretNotKept()));
        case PageSubmitSecretTooLong():
          emit(_editing(from: current, feedback: const PageFeedbackSecretTooLong()));
        // Another surface sent the page back first: show it as it is now.
        case PageSubmitWithSesori():
          await _recover(from: current, feedback: const PageFeedbackWithSesori());
        case PageSubmitDecisionOnly():
          await _recover(from: current, feedback: const PageFeedbackDecisionOnly());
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
        feedback: PageFeedbackFailed(action: action, cause: error, pageChanged: false),
      );
    } finally {
      if (!isClosed) _hideElsewhere();
    }
  }

  /// The image, or null when the bridge can't serve it. Each image
  /// loads once while the page is open, so scrolling back never reloads it.
  Future<FilePreviewImageContent?> loadImage({required PageImage image}) =>
      _images[image.path] ??= _loadImage(path: image.path);

  Future<FilePreviewImageContent?> _loadImage({required String path}) async {
    final preview = await _filePreviews.load(path: path, computer: _source.computer);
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
          FilePreviewOverLimitContent() ||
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
    return await _fileReferenceOpener.open(reference: reference, computer: _source.computer);
  }

  Future<void> _lookup() async {
    final lookup = ++_latestLookup;
    try {
      final response = await _source.lookup();
      if (isClosed || lookup != _latestLookup) return;
      final left = _left;
      _left = null;
      final next = _afterLookup(response: response, current: left ?? state) ?? left;
      if (next != null) emit(next);
      // ApiError is an expected transport failure despite extending Error.
      // ignore: avoid_catching_errors
    } on ApiError catch (error) {
      if (isClosed || lookup != _latestLookup) return;
      switch (state) {
        case PageLoading() || PageLoadFailed():
          emit(PageLoadFailed(cause: error));
        case PageEditing() || PageReadOnly() || PageMissing():
          // The page stays as it is; the next reconnect looks again.
          logw("Failed to look page ${_source.pageId} up again", error);
        case PageSubmitting() || PageSettledHere() || PageUnsupported():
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
    if (_isElsewhere) return emit(failed);
    _latestLookup++;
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
    _latestLookup++;
    try {
      final response = await _source.lookup();
      if (isClosed) return;
      switch (response) {
        case QuestionPageLookupAnswered() ||
            QuestionPageLookupWithdrawn() ||
            QuestionPageLookupRejected() ||
            QuestionPageLookupWithSesori() ||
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
    emit(
      PageReadOnly(
        page: from.page,
        draft: from.draft.withoutSecretValues(),
        sentEarlier: from.round.sentEarlier,
        reason: const PageClosedElsewhere(),
      ),
    );
  }

  /// The page may have changed or settled, also during a reconnect, and the app
  /// may be back on the page's computer.
  Future<void> _lookAgain() async {
    if (_isElsewhere) return;
    if (_left != null && state is PageMissing) emit(const PageLoading());
    switch (state) {
      case PageLoading() || PageEditing() || PageLoadFailed() || PageMissing() || PageReadOnly():
        await _lookup();
      case PageSubmitting() || PageSettledHere() || PageUnsupported():
        break;
    }
  }

  /// The state [response] leads to from [current], or null to keep [current].
  PendingPageState? _afterLookup({required QuestionPageLookup response, required PendingPageState current}) {
    // A submit in flight or a settled page knows more than this lookup.
    if (current is PageSubmitting || current is PageSettledHere) return null;
    final editing = current is PageEditing ? current : null;
    final readOnly = current is PageReadOnly ? current : null;
    switch (response) {
      case QuestionPageLookupPending(:final page, :final round):
        // The lookup has not caught up with the settle the bridge reported.
        if (readOnly?.reason is PageClosedElsewhere) return null;
        // Only a version that is about to show counts as shown, never one a
        // dropped lookup brought.
        final changedQuestionIds = _drafts.showVersion(requestId: _source.pageId, page: page);
        final updatedQuestionIds = switch (round.replies) {
          QuestionPageReplies.whole => const <String>{},
          QuestionPageReplies.parts || QuestionPageReplies.decision => changedQuestionIds,
        };
        // The draft kept here is already the new version's; the one on screen
        // also holds the secrets typed.
        final draft = switch (editing) {
          PageEditing(page: final shown, :final draft) when shown != page => draft.fitting(
            page: page,
            updatedQuestionIds: updatedQuestionIds,
          ),
          PageEditing(:final draft) => draft,
          null => _drafts.get(requestId: _source.pageId) ?? PageDraft.empty,
        };
        // Reopening the page brings back what is on screen now.
        if (editing != null && editing.page != page) {
          _drafts.save(requestId: _source.pageId, draft: draft.withoutSecretValues());
        }
        return PageEditing(
          page: page,
          round: round.copyWith(updatedQuestionIds: updatedQuestionIds),
          draft: draft,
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
      // The draft stays for the page's return.
      case QuestionPageLookupWithSesori(:final page, :final answers, :final note, :final sentEarlier):
        final shownReason = readOnly?.reason;
        return PageReadOnly(
          page: page,
          draft: PageDraft(
            answers: {for (final answer in answers) answer.questionId: answer},
            note: answers.isEmpty ? null : note,
          ),
          sentEarlier: sentEarlier,
          reason: PageWithSesori(
            refineNote: answers.isEmpty ? note : null,
            sendRefused:
                editing?.feedback is PageFeedbackWithSesori ||
                (shownReason is PageWithSesori && shownReason.sendRefused),
          ),
        );
      case QuestionPageLookupAnswered(
        :final page,
        :final answers,
        :final note,
        :final sentEarlier,
        :final followUp,
      ):
        _drafts.remove(requestId: _source.pageId);
        final wasOpenHere = switch (current) {
          PageEditing() || PageReadOnly(reason: PageClosedElsewhere() || PageAnsweredElsewhere()) => true,
          PageLoading() ||
          PageMissing() ||
          PageUnsupported() ||
          PageLoadFailed() ||
          PageSubmitting() ||
          PageSettledHere() ||
          PageReadOnly() => false,
        };
        // The answers sent, never the unsent picks made here.
        return PageReadOnly(
          page: page,
          draft: PageDraft(answers: {for (final answer in answers) answer.questionId: answer}, note: note),
          sentEarlier: sentEarlier,
          reason: wasOpenHere ? PageAnsweredElsewhere(followUp: followUp) : PageAnsweredBefore(followUp: followUp),
        );
      case QuestionPageLookupRejected(:final page, :final note, :final sentEarlier, :final followUp):
        return _closed(
          page: page,
          current: current,
          sentEarlier: sentEarlier,
          reason: PageRejected(note: note, followUp: followUp),
        );
      case QuestionPageLookupWithdrawn(:final page, :final reason):
        return _closed(
          page: page,
          current: current,
          sentEarlier: const [],
          reason: PageWithdrawn(reason: reason),
        );
      case QuestionPageLookupMissing():
        return const PageMissing();
      case QuestionPageLookupUnknown():
        return editing == null && readOnly == null ? const PageUnsupported() : null;
    }
  }

  /// A page settled without answers, keeping what it showed here.
  PageReadOnly _closed({
    required PendingPage page,
    required PendingPageState current,
    required List<SesoriInboxSentPart> sentEarlier,
    required PageReadOnlyReason reason,
  }) {
    _drafts.remove(requestId: _source.pageId);
    final shown = switch (current) {
      PageEditing(:final draft) || PageReadOnly(:final draft) => draft.withoutSecretValues(),
      PageLoading() ||
      PageMissing() ||
      PageUnsupported() ||
      PageLoadFailed() ||
      PageSubmitting() ||
      PageSettledHere() => PageDraft.empty,
    };
    return PageReadOnly(page: page, draft: shown, sentEarlier: sentEarlier, reason: reason);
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
        // The event carries no answers, so the page reads as closed until the
        // lookup below brings them.
        PageSettledElsewhere.answered => const PageClosedElsewhere(),
        PageSettledElsewhere.dismissed => const PageRejected(note: null, followUp: null),
      };
      _latestLookup++;
      emit(PageReadOnly(page: page, draft: draft.withoutSecretValues(), sentEarlier: const [], reason: reason));
      if (settlement == PageSettledElsewhere.answered) unawaited(_lookup());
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
      PageFeedbackNothingAnswered() ||
      PageFeedbackWithSesori() ||
      PageFeedbackDecisionOnly() ||
      PageFeedbackSecretNotKept() ||
      PageFeedbackSecretTooLong() ||
      PageFeedbackChanged() => const PageFeedbackNone(),
    };
    emit(PageEditing(page: current.page, round: current.round, draft: draft, feedback: feedback));
  }

  PageEditing _editing({required PageEditing from, required PageFeedback feedback}) =>
      PageEditing(page: from.page, round: from.round, draft: from.draft, feedback: feedback);

  void _settleHere({required PageEditing from, required PageAction action}) {
    emit(
      PageSettledHere(
        page: from.page,
        round: from.round,
        draft: from.draft.withoutSecretValues(),
        action: action,
      ),
    );
  }

  /// Follows the page also after it closed, until [wordsIn]: words spoken on it
  /// go into its draft only if it still waits then.
  void outliveUntil({required Future<void> wordsIn}) => _wordsIn = wordsIn;

  @override
  Future<void> close() async {
    if (_wordsIn case final wordsIn?) {
      if (state case final PageEditing current) {
        emit(
          PageEditing(
            page: current.page,
            round: current.round,
            draft: current.draft.withoutSecretValues(),
            feedback: current.feedback,
          ),
        );
      }
      await wordsIn;
    }
    await _settlements.cancel();
    await _computers.cancel();
    await _changes.cancel();
    _drafts.release(requestId: _source.pageId);
    await super.close();
  }
}
