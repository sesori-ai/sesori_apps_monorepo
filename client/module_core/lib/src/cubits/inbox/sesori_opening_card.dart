import "package:sesori_shared/sesori_shared.dart";

import "inbox_state.dart";

/// What the chat's opening makes of a question page.
sealed class const SesoriOpeningCardMatch();

/// An ordinary page: it stays in the Inbox.
final class const SesoriOpeningCardNone() extends SesoriOpeningCardMatch;

/// One of Sesori's first-run questions, which the opening shows as a one-tap
/// card, with its [question] as listed in the Inbox.
final class const SesoriOpeningCard({
  required final SesoriInboxPage page,
  required final SesoriOpeningQuestion question,
}) extends SesoriOpeningCardMatch;

/// A page marked for the opening that the app can't show as a card: a marker
/// from a newer bridge, or a page that isn't one single-choice question. It
/// stays in the Inbox, and the mismatch is reported.
final class const SesoriOpeningCardInvalid({required final String reason}) extends SesoriOpeningCardMatch;

/// A card's one single-choice [question], with the [suggested] answer first
/// and the [others] after it.
final class const SesoriOpeningQuestion({
  required final PageQuestion question,
  required final PageOption suggested,
  required final List<PageOption> others,
});

/// [page]'s one single-choice question with at least one option, or null for
/// any other page.
SesoriOpeningQuestion? sesoriOpeningQuestionOf({required PendingPage page}) {
  final questions = [for (final section in page.sections) ...section.questions];
  if (questions case [final question]) {
    switch (question.kind) {
      case PageSingleChoice(options: [final suggested, ...final others]):
        return SesoriOpeningQuestion(question: question, suggested: suggested, others: others);
      case PageSingleChoice() ||
          PageMultipleChoice() ||
          PageTextInput() ||
          PageSecretInput() ||
          PageQuestionKindUnknown():
        return null;
    }
  }
  return null;
}

SesoriOpeningCardMatch sesoriOpeningCardOf({required SesoriInboxPage page}) {
  switch (page.opening) {
    case null:
      return const SesoriOpeningCardNone();
    case SesoriOpeningPage.unknown:
      return const SesoriOpeningCardInvalid(reason: "an opening marker this app doesn't know");
    case SesoriOpeningPage.pastSessions || SesoriOpeningPage.offer:
      return switch (sesoriOpeningQuestionOf(page: page.page)) {
        final question? => SesoriOpeningCard(page: page, question: question),
        null => const SesoriOpeningCardInvalid(reason: "not one single-choice question with options"),
      };
  }
}

/// The card the opening of chat [sessionId] shows from [inbox]: the first of
/// Sesori's waiting first-run questions filed in that chat, if any. A snoozed
/// one waits, as in the Inbox, until it comes back.
SesoriOpeningCard? sesoriOpeningCardIn({required InboxState inbox, required String sessionId}) => switch (inbox) {
  InboxLoaded(:final waitingPages) => [
    for (final page in waitingPages)
      if (page.page.sessionId == sessionId && page.snoozedUntil == null)
        if (sesoriOpeningCardOf(page: page) case final SesoriOpeningCard card) card,
  ].firstOrNull,
  InboxLoading() || InboxLoadFailed() => null,
};
