import "package:meta/meta.dart";

import "queued_session_submission.dart";

/// A message sent before the app was closed, which its computer had not
/// accepted by then.
@immutable
class const RestoredSubmission({
  /// Without its attachments, which are not stored.
  required final QueuedSessionSubmission submission,
  required final int missingAttachmentCount,
  required final DateTime queuedAt,

  /// When it first left the app; null while it never did.
  required final DateTime? firstSentAt,
}) {
  /// A message waiting longer than this asks the user before it goes out.
  static const _sendsByItselfFor = Duration(days: 1);

  /// How long the bridge remembers the prompt ids it accepted, so how long the
  /// same message sent again cannot run twice.
  static const _retryIsSafeFor = Duration(days: 30);

  /// Whether it can still go out without asking: nothing of it was ever sent,
  /// it is recent, and it is complete.
  bool sendsByItself({required DateTime now}) =>
      firstSentAt == null && missingAttachmentCount == 0 && now.difference(queuedAt) <= _sendsByItselfFor;

  bool canRetry({required DateTime now}) {
    final firstSentAt = this.firstSentAt;
    return missingAttachmentCount == 0 && (firstSentAt == null || now.difference(firstSentAt) < _retryIsSafeFor);
  }
}
