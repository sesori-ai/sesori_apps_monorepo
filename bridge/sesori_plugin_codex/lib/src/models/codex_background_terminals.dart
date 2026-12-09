/// What `thread/backgroundTerminals/list` says about a thread's background
/// commands.
enum CodexBackgroundTerminals() {
  /// None runs, so unloading the thread kills nothing.
  none,

  /// At least one still runs.
  running,

  /// The app-server predates the method (added in Codex 0.140.0).
  unsupported,
}
