import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "question_page_lookup.freezed.dart";

/// What a [QuestionPageSource] found when it looked its page up.
@Freezed()
sealed class QuestionPageLookup with _$QuestionPageLookup {
  /// The page waits for answers.
  const factory pending({required PendingPage page}) = QuestionPageLookupPending;

  const factory answered({
    required PendingPage page,
    required List<PageAnswer> answers,
    required String? note,
    required QuestionPageFollowUp? followUp,
  }) = QuestionPageLookupAnswered;

  /// The user rejected the page, with the [note] they left. An agent's page
  /// carries no note.
  const factory rejected({
    required PendingPage page,
    required String? note,
    required QuestionPageFollowUp? followUp,
  }) = QuestionPageLookupRejected;

  /// Sesori took the page back, for [reason], before the user answered it.
  const factory withdrawn({required PendingPage page, required String reason}) = QuestionPageLookupWithdrawn;

  /// The bridge no longer has the page.
  const factory missing() = QuestionPageLookupMissing;

  /// The bridge answered in a shape this app doesn't know.
  const factory unknown() = QuestionPageLookupUnknown;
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
