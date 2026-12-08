import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/page_draft.dart";
import "../repositories/inbox_repository.dart";
import "question_page_source.dart";

/// Page [pageId] in profile [profileId]'s Questions. Opening it stops Sesori
/// adding questions to it, and any subset of its answers may be sent. Nothing
/// dismisses it, and a page answered on another surface shows once a submit
/// here is refused or the page is looked up again.
@injectable
class InboxQuestionPageSource({
  required final InboxRepository _repository,
  @factoryParam required final String profileId,
  @factoryParam @override required final String pageId,
}) implements QuestionPageSource {
  @override
  bool get requiresAnswers => false;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => const Stream.empty();

  @override
  Future<PageLookupResponse> lookup() async {
    final inbox = switch (await _repository.loadInbox(profileId: profileId)) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
    final entry = inbox.pages.where((page) => page.page.id == pageId).firstOrNull;
    if (entry == null) return const PageLookupMissing();
    switch (entry.state) {
      case SesoriInboxPagePending():
        if (entry.openedAt == null) {
          if (await _repository.openPage(pageId: pageId) case ErrorResponse(:final error)) throw error;
        }
        return PageLookupPending(page: entry.page);
      case SesoriInboxPageAnswered(:final answers, :final note):
        return PageLookupAnswered(page: entry.page, answers: answers, note: note);
      case SesoriInboxPageUnknown():
        return const PageLookupUnknown();
    }
  }

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) async {
    return switch (await _repository.submitPage(
      pageId: pageId,
      answers: draft.answersIn(page: page),
      note: draft.note,
    )) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
  }
}
