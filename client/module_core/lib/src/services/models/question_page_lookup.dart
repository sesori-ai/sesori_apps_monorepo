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
  }) = QuestionPageLookupAnswered;

  /// The user rejected the page, with the [note] they left. An agent's page
  /// carries no note.
  const factory rejected({required PendingPage page, required String? note}) = QuestionPageLookupRejected;

  /// Sesori took the page back, for [reason], before the user answered it.
  const factory withdrawn({required PendingPage page, required String reason}) = QuestionPageLookupWithdrawn;

  /// The bridge no longer has the page.
  const factory missing() = QuestionPageLookupMissing;

  /// The bridge answered in a shape this app doesn't know.
  const factory unknown() = QuestionPageLookupUnknown;
}
