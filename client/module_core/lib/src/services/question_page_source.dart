import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/page_draft.dart";
import "models/question_page_lookup.dart";

/// Where one question page loads from and submits to: an agent's page in its
/// session, or a page Sesori filed in the profile's Questions. The bridge's
/// answer to each call is the authority; a source holds no page state.
abstract interface class QuestionPageSource() {
  /// The page's id, which keys its draft.
  String get pageId;

  /// The computer the page was found on, which its answers and images are for.
  /// The connected one until a lookup found it.
  OnlyComputer get computer;

  /// Whether a submit must answer every required question. When false, the
  /// user may send any subset of answers.
  bool get requiresAnswers;

  /// Another surface settled the page while it was open here.
  Stream<PageSettledElsewhere> get settledElsewhere;

  /// Something about the page may have changed, so it is worth looking up
  /// again.
  Stream<void> get changes;

  /// Throws the [ApiError] when the lookup fails.
  Future<QuestionPageLookup> lookup();

  /// Throws the [ApiError] when the request fails.
  Future<PageSubmitResult> submit({required PendingPage page, required PageDraft draft});
}

/// A page the user may reject without answering.
abstract interface class RejectableQuestionPageSource() implements QuestionPageSource {
  /// Whether a reject carries the user's note to whoever asked.
  bool get takesRejectNote;

  /// [note] is null unless [takesRejectNote], and at most
  /// [maxRejectNoteLength] characters once trimmed. Throws the [ApiError] when
  /// the request fails.
  Future<PageSubmitResult> reject({required PendingPage page, required String? note});
}

/// A page the user may send back to whoever asked without ending it, while its
/// lookup says it takes parts.
abstract interface class RefinableQuestionPageSource() implements QuestionPageSource {
  /// Asks for changes to the whole [page] with [note], at most
  /// [maxRejectNoteLength] characters once trimmed. No answer goes along.
  /// Throws the [ApiError] when the request fails.
  Future<PageSubmitResult> refine({required PendingPage page, required String note});

  /// Sends the answers [draft] has, with its note, and leaves the rest of
  /// [page] to come back. Throws the [ApiError] when the request fails.
  Future<PageSubmitResult> sendAnswers({required PendingPage page, required PageDraft draft});
}

/// The longest reject or refine note the bridge accepts, once trimmed.
const int maxRejectNoteLength = 4000;

/// How another surface settled a page.
enum PageSettledElsewhere() {
  answered,
  dismissed,
}
