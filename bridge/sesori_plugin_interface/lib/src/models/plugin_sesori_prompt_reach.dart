/// How a Sesori prompt a plugin accepted ended for its agent; see
/// `BridgePlugin.sesoriPromptReachesAgent`.
enum PluginSesoriPromptReach() {
  /// The agent read it, or it ended in a way that must not send it again,
  /// such as the user cancelling it from the queue.
  read,

  /// A Stop dropped it before the agent read it: the bridge sends it again at
  /// the idle the Stop ends with.
  dropped,

  /// It never reached the agent because the harness failed: its process did
  /// not start or resume, or exited first. The bridge sends it again only
  /// after a turn ends without an error, so a harness that stays broken is
  /// not retried in a loop.
  failed,
}
