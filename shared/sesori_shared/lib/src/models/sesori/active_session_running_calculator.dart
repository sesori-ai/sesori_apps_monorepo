import "active_session.dart";

/// Whether an active root session counts as running: its main agent works, it
/// waits to retry, or one of its direct child tasks is active. The bridge and
/// the apps apply this one rule, so a "running" filter agrees on both sides.
class const ActiveSessionRunningCalculator() {
  bool isRunning({required ActiveSession session}) {
    return session.mainAgentRunning || session.isRetrying || session.childSessionIds.isNotEmpty;
  }

  /// Whether anything still runs for the session: it is running, or a command
  /// it left running in the background still does. Actions that need the
  /// session at rest, such as an edit or a restart, wait for this.
  bool hasWork({required ActiveSession session}) {
    return isRunning(session: session) || session.backgroundCommands.isNotEmpty;
  }
}
