import "package:meta/meta.dart";

import "prompt_send_failure.dart";
import "queued_session_submission.dart";

/// A message its computer does not have: sent before the app was closed and not
/// accepted by then, or accepted and dropped by a harness that stopped working.
@immutable
class const RestoredSubmission({
  /// Without its attachments once read back, as they are not stored.
  required final QueuedSessionSubmission submission,
  required final DateTime queuedAt,

  /// When it first left the app; null while it never did.
  required final DateTime? firstSentAt,

  /// Whether the bridge had accepted it.
  required final bool accepted,
}) {
  /// A message waiting longer than this asks the user before it goes out.
  static const _sendsByItselfFor = Duration(days: 1);

  /// How long the bridge remembers the prompt ids it accepted, so how long the
  /// same message sent again cannot run twice.
  static const _retryIsSafeFor = Duration(days: 30);

  /// Whether it can still go out without asking: nothing of it was ever sent,
  /// it is recent, and it is complete.
  bool sendsByItself({required DateTime now}) =>
      firstSentAt == null && submission.missingAttachmentCount == 0 && now.difference(queuedAt) <= _sendsByItselfFor;

  /// What to hold it with once neither the chat nor the bridge has it. An
  /// accepted one goes out under another id, so the bridge need not remember
  /// this one.
  PromptSendFailure notFound({required DateTime now}) {
    final firstSentAt = this.firstSentAt;
    return PromptSendFailure.notFound(
      canRetry:
          submission.missingAttachmentCount == 0 &&
          (accepted || firstSentAt == null || now.difference(firstSentAt) < _retryIsSafeFor),
      accepted: accepted,
    );
  }
}
