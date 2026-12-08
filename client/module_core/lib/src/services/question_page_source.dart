import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/page_draft.dart";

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
  Future<PageLookupResponse> lookup();

  /// Throws the [ApiError] when the request fails.
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft});
}

/// A page the user may dismiss without answering.
abstract interface class DismissibleQuestionPageSource() implements QuestionPageSource {
  /// Throws the [ApiError] when the request fails.
  Future<void> dismiss({required PendingPage page});
}

/// How another surface settled a page.
enum PageSettledElsewhere() {
  answered,
  dismissed,
}
