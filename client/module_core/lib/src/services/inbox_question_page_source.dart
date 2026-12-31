import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/page_draft.dart";
import "../foundation/models/product_analytics/product_analytics_event.dart";
import "../logging/logging.dart";
import "../repositories/inbox_repository.dart";
import "../repositories/models/analytics_delivery_result.dart";
import "models/question_page_lookup.dart";
import "product_analytics_service.dart";
import "question_page_source.dart";

/// Page [pageId] in profile [profileId]'s Questions. Opening it stops Sesori
/// adding questions to it, any subset of its answers may be sent, and the user
/// may reject it with a note for Sesori, or send it back to refine or with
/// some of its answers. [changes] says when to look it up again: another
/// surface or Sesori may have changed or settled it.
@injectable
class InboxQuestionPageSource({
  required final InboxRepository _repository,
  required final ProductAnalyticsService _productAnalyticsService,
  required final ConnectionService _connectionService,
  @factoryParam required final String profileId,
  @factoryParam @override required final String pageId,
}) implements RejectableQuestionPageSource, RefinableQuestionPageSource {
  OnlyComputer? _foundOn;

  @override
  OnlyComputer get computer => _foundOn ?? _connectionService.currentComputer;

  /// The revision of each version of the page a lookup returned, by its
  /// content. A submit sends the revision of the version it answers, which
  /// need not be the newest: a lookup may land while the user still sees an
  /// older one. Older versions are then refused as changed.
  final Map<PendingPage, int> _revisions = {};

  @override
  bool get requiresAnswers => false;

  @override
  Stream<PageSettledElsewhere> get settledElsewhere => const Stream.empty();

  /// The bridge sends the counts again whenever something in the inbox changed.
  @override
  Stream<void> get changes => _repository.countChanges.where((counts) => counts.profileId == profileId);

  @override
  Future<QuestionPageLookup> lookup() async {
    final found = await _found();
    switch (found) {
      case (
        page: SesoriInboxPage(
          state: SesoriInboxPagePending(),
          handedOverAt: null,
          openedAt: null,
          page: final unopened,
        ),
        tracksRead: _,
      ):
        if (await _repository.openPage(computer: computer, pageId: pageId) case ErrorResponse(:final error)) {
          throw error;
        }
        // Opening freezes the page, so load it again: an agent may have added
        // questions since the load above.
        final SesoriInboxPage? opened;
        try {
          opened = (await _found())?.page;
        } on Object {
          // The bridge opened it, so a later lookup won't open it again.
          _reportOpened(page: unopened);
          rethrow;
        }
        _reportOpened(page: opened?.page ?? unopened);
        return _respond(entry: opened);
      // An opened page that is unread again: Sesori changed it, or the user
      // marked it unread. Opening it again reads it on every surface; the
      // lock stays as it was. The page shows either way. One marked unread
      // elsewhere while this version is open here stays unread.
      case (
            page: SesoriInboxPage(
              state: SesoriInboxPagePending(),
              handedOverAt: null,
              readAt: null,
              page: final unread,
            ),
            tracksRead: true,
          )
          when !_revisions.containsKey(unread):
        if (await _repository.openPage(computer: computer, pageId: pageId) case ErrorResponse(:final error)) {
          logw("Could not mark question page $pageId read", error);
        }
      case _:
        break;
    }
    return _respond(entry: found?.page);
  }

  Future<InboxPageFound?> _found() async {
    final askedOn = _connectionService.currentComputer;
    final found = switch (await _repository.findPage(profileId: profileId, pageId: pageId)) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
    if (found != null) _foundOn = askedOn;
    return found;
  }

  QuestionPageLookup _respond({required SesoriInboxPage? entry}) {
    if (entry != null) _revisions[entry.page] = entry.revision;
    return _response(entry: entry);
  }

  QuestionPageLookup _response({required SesoriInboxPage? entry}) => switch (entry) {
    null => const QuestionPageLookupMissing(),
    SesoriInboxPage(state: SesoriInboxPagePending(), handedOverAt: _?, :final page, :final refineNote) =>
      QuestionPageLookupWithSesori(
        page: page,
        answers: _sentNow(entry: entry),
        note: refineNote,
        sentEarlier: _sentEarlier(entry: entry),
      ),
    SesoriInboxPage(state: SesoriInboxPagePending(), :final page) => QuestionPageLookupPending(
      page: page,
      round: _round(entry: entry),
    ),
    SesoriInboxPage(state: SesoriInboxPageAnswered(:final answers, :final note), :final page) =>
      QuestionPageLookupAnswered(
        page: page,
        answers: answers,
        note: note,
        sentEarlier: _sentEarlier(entry: entry),
        followUp: _followUp(entry: entry),
      ),
    SesoriInboxPage(state: SesoriInboxPageWithdrawn(:final reason), :final page) => QuestionPageLookupWithdrawn(
      page: page,
      reason: reason,
    ),
    SesoriInboxPage(state: SesoriInboxPageRejected(:final note), :final page) => QuestionPageLookupRejected(
      page: page,
      note: note,
      sentEarlier: _sentEarlier(entry: entry),
      followUp: _followUp(entry: entry),
    ),
    SesoriInboxPage(state: SesoriInboxPageUnknown()) => const QuestionPageLookupUnknown(),
  };

  QuestionPageRound _round({required SesoriInboxPage entry}) {
    final replies = switch (entry.replyMode) {
      SesoriInboxPageReplyMode.parts => QuestionPageReplies.parts,
      SesoriInboxPageReplyMode.decision => QuestionPageReplies.decision,
      // A bridge that takes no parts, or a page this app doesn't know how to
      // send back: it takes one reply.
      SesoriInboxPageReplyMode.unknown || null => QuestionPageReplies.whole,
    };
    if (replies == QuestionPageReplies.whole) return QuestionPageRound.whole;
    return QuestionPageRound(
      replies: replies,
      whatChanged: entry.result,
      sentEarlier: _sentEarlier(entry: entry),
      updatedQuestionIds: const {},
    );
  }

  /// What the user sent last on a page Sesori has: its questions are still on
  /// the page, while those of earlier rounds are gone from it.
  static List<PageAnswer> _sentNow({required SesoriInboxPage entry}) {
    final onPage = _questionIds(page: entry.page);
    return [
      for (final part in entry.sentParts ?? const <SesoriInboxSentPart>[])
        if (onPage.contains(part.question.id)) part.answer,
    ];
  }

  static List<SesoriInboxSentPart> _sentEarlier({required SesoriInboxPage entry}) {
    final onPage = _questionIds(page: entry.page);
    return [
      for (final part in entry.sentParts ?? const <SesoriInboxSentPart>[])
        if (!onPage.contains(part.question.id)) part,
    ];
  }

  static Set<String> _questionIds({required PendingPage page}) => {
    for (final section in page.sections)
      for (final question in section.questions) question.id,
  };

  static QuestionPageFollowUp? _followUp({required SesoriInboxPage entry}) =>
      switch ((entry.handedOverAt, entry.result)) {
        (_?, _) => const QuestionPageFollowUp.withSesori(),
        (null, final result?) => QuestionPageFollowUp.actedOn(result: result),
        (null, null) => null,
      };

  @override
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft}) async {
    final revision = _revisions[page];
    // No lookup returned this version, so there is no revision the answers
    // could apply to; the caller looks the page up again.
    if (revision == null) return const PageSubmitChanged();
    final result = switch (await _repository.submitPage(
      pageId: pageId,
      revision: revision,
      answers: draft.answersIn(page: page),
      note: draft.note,
      computer: computer,
    )) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
    if (result is PageSubmitAccepted) _reportFinished(outcome: AnalyticsQuestionPageOutcome.answered, page: page);
    return result;
  }

  @override
  Future<PageSubmitResult> refine({required PendingPage page, required String note}) =>
      _return(page: page, answers: const [], note: note);

  @override
  Future<PageSubmitResult> sendAnswers({required PendingPage page, required PageDraft draft}) => _return(
    page: page,
    answers: draft.answersIn(page: page),
    note: draft.note,
  );

  Future<PageSubmitResult> _return({
    required PendingPage page,
    required List<PageAnswer> answers,
    required String? note,
  }) async {
    final revision = _revisions[page];
    if (revision == null) return const PageSubmitChanged();
    return switch (await _repository.returnPage(
      pageId: pageId,
      revision: revision,
      answers: answers,
      note: note,
      computer: computer,
    )) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
  }

  @override
  bool get takesRejectNote => true;

  @override
  Future<PageSubmitResult> reject({required PendingPage page, required String? note}) async {
    final result = switch (await _repository.rejectPage(pageId: pageId, note: note, computer: computer)) {
      SuccessResponse(:final data) => data,
      ErrorResponse(:final error) => throw error,
    };
    if (result is PageSubmitAccepted) _reportFinished(outcome: AnalyticsQuestionPageOutcome.dismissed, page: page);
    return result;
  }

  void _reportOpened({required PendingPage page}) => _report(
    event: ProductAnalyticsEvent.inboxQuestionPageOpened(
      questionCount: AnalyticsQuestionCountBucket.ofPage(page: page),
    ),
  );

  void _reportFinished({required AnalyticsQuestionPageOutcome outcome, required PendingPage page}) => _report(
    event: ProductAnalyticsEvent.inboxQuestionPageFinished(
      outcome: outcome,
      surface: AnalyticsInboxPageSurface.page,
      questionCount: AnalyticsQuestionCountBucket.ofPage(page: page),
    ),
  );

  /// Best effort: a failed report never changes the page's outcome.
  void _report({required ProductAnalyticsEvent event}) {
    unawaited(
      _productAnalyticsService
          .logEvent(event: event, occurredAtUtc: DateTime.now().toUtc())
          .then<void>((delivery) {
            if (delivery == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver ${event.wireName} analytics event");
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to report ${event.wireName} analytics event", error, stackTrace);
          }),
    );
  }
}
