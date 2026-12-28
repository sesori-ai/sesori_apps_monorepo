import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "question_page_lookup.freezed.dart";

/// What a [QuestionPageSource] found when it looked its page up.
@Freezed()
sealed class QuestionPageLookup with _$QuestionPageLookup {
  /// The page waits for answers.
  const factory pending({required PendingPage page, required QuestionPageRound round}) = QuestionPageLookupPending;

  /// The user sent the page back without ending it, and Sesori has not given
  /// it back yet: [answers] and [note] went last, [sentEarlier] before that.
  const factory withSesori({
    required PendingPage page,
    required List<PageAnswer> answers,
    required String? note,
    required List<SesoriInboxSentPart> sentEarlier,
  }) = QuestionPageLookupWithSesori;

  const factory answered({
    required PendingPage page,
    required List<PageAnswer> answers,
    required String? note,
    required List<SesoriInboxSentPart> sentEarlier,
    required QuestionPageFollowUp? followUp,
  }) = QuestionPageLookupAnswered;

  /// The user rejected the page, with the [note] they left. An agent's page
  /// carries no note.
  const factory rejected({
    required PendingPage page,
    required String? note,
    required List<SesoriInboxSentPart> sentEarlier,
    required QuestionPageFollowUp? followUp,
  }) = QuestionPageLookupRejected;

  /// Sesori took the page back, for [reason], before the user answered it.
  const factory withdrawn({required PendingPage page, required String reason}) = QuestionPageLookupWithdrawn;

  /// The bridge no longer has the page.
  const factory missing() = QuestionPageLookupMissing;

  /// The bridge answered in a shape this app doesn't know.
  const factory unknown() = QuestionPageLookupUnknown;
}

/// What a page takes from the user.
enum QuestionPageReplies() {
  /// One reply that ends it: an agent's own page, or any page of a bridge that
  /// takes no parts.
  whole,

  /// Also a message to refine it, or some of its answers.
  parts,

  /// Only one decision, which a note alone does not make.
  decision,
}

/// Where a waiting page stands between the user and Sesori.
@Freezed()
sealed class QuestionPageRound with _$QuestionPageRound {
  /// The only round of a page that takes one reply.
  static const whole = QuestionPageRound(
    replies: QuestionPageReplies.whole,
    whatChanged: null,
    sentEarlier: [],
    updatedQuestionIds: {},
  );

  const factory({
    required QuestionPageReplies replies,

    /// What Sesori says it changed; null when it did not say or change it.
    required String? whatChanged,

    /// What the user answered in earlier rounds, oldest first. Those questions
    /// are no longer on the page.
    required List<SesoriInboxSentPart> sentEarlier,

    /// The questions that are new or changed since the user last saw the page
    /// on this surface. A lookup names none: only the cubit knows which
    /// versions it showed.
    required Set<String> updatedQuestionIds,
  }) = _QuestionPageRound;
}

/// What follows on the user answering or rejecting a page of Sesori's inbox.
/// An agent's own page has none, nor does one from a bridge that keeps none.
@Freezed()
sealed class QuestionPageFollowUp with _$QuestionPageFollowUp {
  /// Sesori, or the agent the page is for, still acts on it.
  const factory withSesori() = QuestionPageWithSesori;

  /// They acted on it, and [result] says what they did.
  const factory actedOn({required String result}) = QuestionPageActedOn;
}
