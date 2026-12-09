import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/page_draft.dart";
import "../repositories/inbox_repository.dart";
import "models/question_page_lookup.dart";
import "question_page_source.dart";

/// Page [pageId] in profile [profileId]'s Questions. Opening it stops Sesori
/// adding questions to it, any subset of its answers may be sent, and the user
/// may reject it with a note for Sesori. A page changed or settled elsewhere
/// (answered, rejected, or withdrawn by Sesori) shows once a submit here is
/// refused or the page is looked up again.
@injectable
class InboxQuestionPageSource({
  required final InboxRepository _repository,
  @factoryParam required final String profileId,
  @factoryParam @override required final String pageId,
}) implements DismissibleQuestionPageSource {
  /// The revision of each version of the page a lookup returned, by its
  /// content. A submit sends the revision of the version it answers, which
  /// need not be the newest: a lookup may land while the user still sees an
  /// older one. Older versions are then refused as changed.
  final Map<PendingPage, int> _revisions = {};

  @override
  bool get requiresAnswers => false;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => const Stream.empty();

  @override
  Future<QuestionPageLookup> lookup() async {
    final entry = await _entry();
    if (entry case SesoriInboxPage(state: SesoriInboxPagePending(), openedAt: null)) {
      if (await _repository.openPage(pageId: pageId) case ErrorResponse(:final error)) throw error;
      // Opening freezes the page, so load it again: an agent may have added
      // questions since the load above.
      return _respond(entry: await _entry());
    }
    return _respond(entry: entry);
  }

  Future<SesoriInboxPage?> _entry() async {
    final inbox = switch (await _repository.loadInbox(profileId: profileId)) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
    return inbox.pages.where((page) => page.page.id == pageId).firstOrNull;
  }

  QuestionPageLookup _respond({required SesoriInboxPage? entry}) {
    if (entry != null) _revisions[entry.page] = entry.revision;
    return _response(entry: entry);
  }

  QuestionPageLookup _response({required SesoriInboxPage? entry}) => switch (entry) {
    null => const QuestionPageLookupMissing(),
    SesoriInboxPage(state: SesoriInboxPagePending(), :final page) => QuestionPageLookupPending(page: page),
    SesoriInboxPage(state: SesoriInboxPageAnswered(:final answers, :final note), :final page) =>
      QuestionPageLookupAnswered(
        page: page,
        answers: answers,
        note: note,
      ),
    SesoriInboxPage(state: SesoriInboxPageWithdrawn(:final reason), :final page) => QuestionPageLookupWithdrawn(
      page: page,
      reason: reason,
    ),
    SesoriInboxPage(state: SesoriInboxPageRejected(:final note), :final page) => QuestionPageLookupRejected(
      page: page,
      note: note,
    ),
    SesoriInboxPage(state: SesoriInboxPageUnknown()) => const QuestionPageLookupUnknown(),
  };

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) async {
    final revision = _revisions[page];
    // No lookup returned this version, so there is no revision the answers
    // could apply to; the caller looks the page up again.
    if (revision == null) return const PageSubmitChanged();
    return switch (await _repository.submitPage(
      pageId: pageId,
      revision: revision,
      answers: draft.answersIn(page: page),
      note: draft.note,
    )) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
  }

  @override
  bool get takesRejectNote => true;

  @override
  Future<PageDismissOutcome> dismiss({required PendingPage page, required String? note}) async {
    return switch (await _repository.rejectPage(pageId: pageId, note: note)) {
      SuccessResponse(data: PageSubmitAccepted()) => PageDismissOutcome.dismissed,
      // The reject route answers only accepted or already settled; anything
      // else also leaves the page to a lookup.
      SuccessResponse() => PageDismissOutcome.alreadySettled,
      ErrorResponse(:final error) => throw error,
    };
  }
}
