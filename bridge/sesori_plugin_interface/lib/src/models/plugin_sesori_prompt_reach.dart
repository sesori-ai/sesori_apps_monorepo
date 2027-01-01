/// How a prompt a plugin accepted ended for its agent; see
/// `BridgePlugin.sesoriPromptReachesAgent`.
enum PluginSesoriPromptReach() {
  /// The agent read it, or it ended in a way that must not send it again,
  /// such as the user cancelling it from the queue.
  read,

  /// A Stop dropped it before the agent read it: the bridge sends its own again
  /// at the idle the Stop ends with, and a user's only after a bridge restart.
  dropped,

  /// It never reached the agent because the harness failed: its process did
  /// not start or resume, or exited first. The bridge sends its own again once
  /// a turn ends without an error or a later notice joins it, so a harness
  /// that stays broken is not retried in a loop; what waits for Sesori itself
  /// it also sends again by the clock. A user's stays listed as not sent until
  /// they send it again; while the bridge stops, the next one sends it.
  failed,

  /// The harness failed or stopped while it was being given the prompt, so
  /// nobody knows whether it has it. Only for a prompt whose
  /// `PluginPromptHold` the plugin took.
  uncertain,
}
