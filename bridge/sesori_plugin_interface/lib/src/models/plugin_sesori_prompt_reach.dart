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
  /// not start or resume, or exited first. The bridge sends its own again only
  /// after a turn ends without an error, so a harness that stays broken is
  /// not retried in a loop.
  failed,

  /// The harness failed or stopped while it was being given the prompt, so
  /// nobody knows whether it has it. Only for a prompt whose
  /// `PluginPromptHold` the plugin took.
  uncertain,
}
