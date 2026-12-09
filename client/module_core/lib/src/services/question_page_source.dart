import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/page_draft.dart";
import "models/question_page_lookup.dart";

/// Where one question page loads from and submits to: an agent's page in its
/// session, or a page Sesori filed in the profile's Questions. The bridge's
/// answer to each call is the authority; a source holds no page state.
abstract interface class QuestionPageSource() {
  /// The page's id, which keys its draft.
  String get pageId;

  /// Whether a submit must answer every required question. When false, the
  /// user may send any subset of answers.
  bool get requiresAnswers;

  /// Another surface settled the page while it was open here.
  Stream<PageSettledElsewhere> get settledElsewhere;

  /// Throws the [ApiError] when the lookup fails.
  Future<QuestionPageLookup> lookup();

  /// Throws the [ApiError] when the request fails.
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft});
}

/// A page the user may reject without answering.
abstract interface class DismissibleQuestionPageSource() implements QuestionPageSource {
  /// Whether a reject carries the user's note to whoever asked.
  bool get takesRejectNote;

  /// [note] is null unless [takesRejectNote]. Throws the [ApiError] when the
  /// request fails.
  Future<PageDismissOutcome> dismiss({required PendingPage page, required String? note});
}

/// What a reject from this surface did.
enum PageDismissOutcome() {
  /// The page settled as rejected here.
  dismissed,

  /// The page had already settled, so the reject changed nothing; a lookup
  /// shows how it settled.
  alreadySettled,
}

/// How another surface settled a page.
enum PageSettledElsewhere() {
  answered,
  dismissed,
}
