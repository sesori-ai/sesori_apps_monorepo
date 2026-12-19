import "../log.dart";

/// Why a plugin stops a running turn on its own, outside the bridge's Stop
/// paths (which log their own source). Every harness shows the agent any stop
/// as the user's, so the plugin logs this source with each one.
enum PluginStopSource() {
  /// A prompt queued behind the running turn, sent by stopping it first.
  queuedPrompt,

  /// The session is being deleted.
  sessionDeleted;

  /// Logs a stop attempt on [sessionId] by plugin [pluginId]. Logged before
  /// the cancel goes out, so a stop that fails or times out still names it.
  void logAttempt({required String pluginId, required String sessionId}) =>
      Log.i("[$pluginId] Stopping session $sessionId (source: $name)");
}
