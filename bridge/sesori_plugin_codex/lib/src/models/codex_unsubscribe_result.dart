/// How Codex answered `thread/unsubscribe`.
enum CodexUnsubscribeResult() {
  /// The connection no longer gets the thread's events.
  unsubscribed,

  /// Codex answered with an error, so the connection is still subscribed.
  refused,
}
