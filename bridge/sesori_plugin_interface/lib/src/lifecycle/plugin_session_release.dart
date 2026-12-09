/// How a plugin's `releaseSession` ended.
enum PluginSessionRelease() {
  /// The process or connection that held the session is gone, or going, so
  /// the next prompt starts a fresh one.
  released,

  /// Nothing held the session: the plugin keeps no process for it, or none
  /// was running.
  notHeld,

  /// A process holds the session and stays, because it holds work a release
  /// would end, such as a background command or a scheduled wake-up, or
  /// because the harness cannot let go of it.
  kept,
}
