import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart" show PageAnswer, PendingPage, SesoriInboxPriority;

part "question_page.freezed.dart";
part "question_page.g.dart";

/// A question page Sesori filed for the user in one profile.
final class const QuestionPage({
  required final String profileId,

  /// Its id is the page's id.
  required final PendingPage page,
  required final SesoriInboxPriority priority,

  /// The agent the page is for, as a display tag. Null for none, or once the
  /// agent is gone.
  required final String? forAgentId,
  required final DateTime createdAt,

  /// When the user first opened it; Sesori adds questions only before then.
  required final DateTime? openedAt,
  required final QuestionPageState state,
});

sealed class const QuestionPageState();

final class const QuestionPagePending() extends QuestionPageState;

/// Submitted, possibly with only some questions answered.
final class const QuestionPageAnswered({
  required final QuestionPageAnswers answers,
  required final DateTime settledAt,
}) extends QuestionPageState;

/// What the user submitted for a question page, stored as JSON.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class QuestionPageAnswers with _$QuestionPageAnswers {
  const factory({required List<PageAnswer> answers, required String? note}) = _QuestionPageAnswers;

  factory fromJson(Map<String, dynamic> json) => _$QuestionPageAnswersFromJson(json);
}

/// What adding questions to a page did.
enum QuestionPageExtension() {
  added,

  /// The user has opened the page, so it takes no more questions.
  opened,
  settled,
  missing,
}
