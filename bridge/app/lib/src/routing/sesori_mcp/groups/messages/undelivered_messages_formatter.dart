import "../../../../repositories/models/undelivered_messages.dart";

/// The sentence that tells a sender its earlier messages still wait, for
/// every tool that shows it. The harness may have taken such a message without
/// confirming that the recipient read it, so the sentence promises no more than
/// that and keeps the sender from repeating it.
class const UndeliveredMessagesFormatter() {
  String format({required UndeliveredMessages undelivered, required String recipientName}) {
    // To the second, as in 2026-12-22T12:07:00Z.
    final oldest = "${undelivered.oldestAt.toUtc().toIso8601String().split(".").first}Z";
    return undelivered.count == 1
        ? "1 earlier message to $recipientName is not confirmed as read yet, from $oldest. "
              "Don't send it again: it stays in line until it is read."
        : "${undelivered.count} earlier messages to $recipientName are not confirmed as read yet, "
              "the oldest from $oldest. Don't send them again: they stay in line until they are read.";
  }
}
