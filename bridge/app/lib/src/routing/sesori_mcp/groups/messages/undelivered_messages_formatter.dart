import "../../../../repositories/models/undelivered_messages.dart";

/// The sentence that tells a sender its earlier messages still wait, for
/// every tool that shows it.
class const UndeliveredMessagesFormatter() {
  String format({required UndeliveredMessages undelivered, required String recipientName}) {
    // To the second, as in 2026-12-22T12:07:00Z.
    final oldest = "${undelivered.oldestAt.toUtc().toIso8601String().split(".").first}Z";
    return undelivered.count == 1
        ? "1 earlier message to $recipientName is not delivered yet, from $oldest."
        : "${undelivered.count} earlier messages to $recipientName are not delivered yet, the oldest from $oldest.";
  }
}
