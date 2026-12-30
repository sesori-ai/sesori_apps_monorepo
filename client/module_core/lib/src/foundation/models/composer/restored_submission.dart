import "package:meta/meta.dart";

import "prompt_send_failure.dart";
import "queued_session_submission.dart";

/// A message neither its computer nor the chat has shown yet: not accepted, or
/// accepted by a harness that may still lose it.
@immutable
class const RestoredSubmission({
  /// Without its attachments once read back, as they are not stored.
  required final QueuedSessionSubmission submission,
  required final DateTime queuedAt,

  required final SubmissionDelivery delivery,
}) {
  /// A message waiting longer than this asks the user before it goes out.
  static const _sendsByItselfFor = Duration(days: 1);

  /// How long the bridge remembers the prompt ids it accepted, so how long the
  /// same message sent again cannot run twice.
  static const _retryIsSafeFor = Duration(days: 30);

  /// Whether it can still go out without asking: nothing of it was ever sent,
  /// it is recent, and it is complete.
  bool sendsByItself({required DateTime now}) =>
      delivery is NeverSentDelivery &&
      submission.missingAttachmentCount == 0 &&
      now.difference(queuedAt) <= _sendsByItselfFor;

  /// What to hold it with once neither the chat nor the bridge has it. An
  /// accepted one goes out under another id, so the bridge need not remember
  /// this one.
  PromptSendFailure notFound({required DateTime now}) => PromptSendFailure.notFound(
    canRetry:
        submission.missingAttachmentCount == 0 &&
        switch (delivery) {
          NeverSentDelivery() || AcceptedDelivery() => true,
          UnconfirmedDelivery(:final sentAt) => now.difference(sentAt) < _retryIsSafeFor,
        },
    accepted: delivery is AcceptedDelivery,
  );

  /// When it first left the app; null while it never did.
  DateTime? get firstSentAt => switch (delivery) {
    NeverSentDelivery() => null,
    UnconfirmedDelivery(:final sentAt) || AcceptedDelivery(:final sentAt) => sentAt,
  };
}

/// How far a message got, as this app knows it.
@immutable
sealed class const SubmissionDelivery();

final class const NeverSentDelivery() extends SubmissionDelivery;

/// It first left the app at [sentAt], and the bridge has not accepted it.
final class const UnconfirmedDelivery({required final DateTime sentAt}) extends SubmissionDelivery;

/// It first left the app at [sentAt], and the bridge accepted it.
///
/// With [removalUnclear], the app asked the bridge to drop it and got no clear
/// answer, so a bridge queue that lists it says nothing lasting.
final class const AcceptedDelivery({
  required final DateTime sentAt,
  required final bool removalUnclear,
}) extends SubmissionDelivery;
