import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/models/page_draft.dart";
import "../../services/models/question_page_lookup.dart";

/// Why a page shows read-only.
sealed class const PageReadOnlyReason();

/// The page was answered before it was opened, here or on another surface,
/// with its [followUp], if any.
final class const PageAnsweredBefore({required final QuestionPageFollowUp? followUp}) extends PageReadOnlyReason;

/// The user sent the page back without ending it: to refine, or with some of
/// its answers. Sesori has it until it gives the page back or closes it.
/// [refineNote] is what they asked for; null when they sent answers instead.
/// [sendRefused] says that another surface did so first, so what the user just
/// tried to send from here did not go.
final class const PageWithSesori({required final String? refineNote, required final bool sendRefused})
    extends PageReadOnlyReason;

/// Another surface answered the page while it was open here, with its
/// [followUp], if any.
final class const PageAnsweredElsewhere({required final QuestionPageFollowUp? followUp}) extends PageReadOnlyReason;

/// The user rejected the page, before it was opened or on another surface
/// while it was open here, with the [note] they left and its [followUp], if
/// any. An agent's page carries neither.
final class const PageRejected({
  required final String? note,
  required final QuestionPageFollowUp? followUp,
}) extends PageReadOnlyReason;

/// Sesori took the page back, for [reason], before the user answered it.
final class const PageWithdrawn({required final String reason}) extends PageReadOnlyReason;

/// The bridge refused a submit or reject here because the page had settled,
/// but no lookup has said how yet. The next reconnect looks again.
final class const PageClosedElsewhere() extends PageReadOnlyReason;

enum PageAction() {
  /// Ends the page with the answers it has.
  submit,
  reject,

  /// Sends the page back with a message about it.
  refine,

  /// Sends the answers given so far; the rest of the page comes back.
  sendAnswers,
}

sealed class const PendingPageState();

final class const PageLoading() extends PendingPageState;

/// The bridge no longer has the page, for example because its session was
/// deleted.
final class const PageMissing() extends PendingPageState;

/// The bridge answered the lookup in a shape this app doesn't know.
final class const PageUnsupported() extends PendingPageState;

final class const PageLoadFailed({required final ApiError cause}) extends PendingPageState;

final class const PageEditing({
  required final PendingPage page,
  required final QuestionPageRound round,
  required final PageDraft draft,
  required final PageFeedback feedback,
}) extends PendingPageState;

final class const PageSubmitting({
  required final PendingPage page,
  required final QuestionPageRound round,
  required final PageDraft draft,
  required final PageAction action,
}) extends PendingPageState;

/// The bridge accepted this surface's submit or reject, or took the page back.
/// The page leaves as it was, so nothing on it moves while it goes.
final class const PageSettledHere({
  required final PendingPage page,
  required final QuestionPageRound round,
  required final PageDraft draft,
  required final PageAction action,
}) extends PendingPageState;

/// [draft] holds the answers the page settled with, or this surface's own
/// picks when the page settled elsewhere while open. [sentEarlier] holds what
/// went in rounds before, for questions no longer on [page].
final class const PageReadOnly({
  required final PendingPage page,
  required final List<SesoriInboxSentPart> sentEarlier,
  required final PageDraft draft,
  required final PageReadOnlyReason reason,
}) extends PendingPageState;

/// What the last submit or reject left to tell the user.
sealed class const PageFeedback();

final class const PageFeedbackNone() extends PageFeedback;

/// These questions still need an answer, or the bridge refused their answers.
final class PageFeedbackInvalid({required List<String> questionIds}) extends PageFeedback {
  final List<String> questionIds = List.unmodifiable(questionIds);
}

/// The [action] failed. When [pageChanged], the lookup after it also found
/// Sesori had changed the page, so the answers need checking before a retry.
final class const PageFeedbackFailed({
  required final PageAction action,
  required final ApiError cause,
  required final bool pageChanged,
}) extends PageFeedback;

/// Nothing is answered yet, so there was nothing to send. [firstQuestionId] is
/// the first question to answer.
final class const PageFeedbackNothingAnswered({required final String firstQuestionId}) extends PageFeedback;

/// The page is back with Sesori already, so nothing was sent.
final class const PageFeedbackWithSesori() extends PageFeedback;

/// The page takes only a decision, so nothing was sent.
final class const PageFeedbackDecisionOnly() extends PageFeedback;

/// The bridge answered the submit in a shape this app doesn't know.
final class const PageFeedbackUnknownResult() extends PageFeedback;

/// This computer's secret store couldn't keep a persistent secret answer,
/// so nothing was sent; the page stays editable with the answers.
final class const PageFeedbackSecretNotKept() extends PageFeedback;

/// A persistent secret answer is longer than this computer's secret store
/// keeps, so nothing was sent; the page stays editable with the answers. The
/// limit is in bytes with a separator for logins, so the message names no
/// number.
final class const PageFeedbackSecretTooLong() extends PageFeedback;

/// Sesori changed the page after it was shown, so the answers were not
/// sent; the page now shows the new version.
final class const PageFeedbackChanged() extends PageFeedback;
