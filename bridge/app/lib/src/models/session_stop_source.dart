/// What stopped a session's running turn. Every harness reports any stop to
/// its agent as the user's, so the bridge logs the real source with each one.
enum SessionStopSource() {
  /// Stop from a connected app (a chat's or an agent's Stop).
  clientRequest,

  /// Sesori paused the agent that runs the session.
  agentPause,

  /// Sesori moved the agent to another harness or model.
  agentMove,

  /// Sesori switched the agent to another harness account.
  agentAccountSwitch,

  /// Sesori retired the agent.
  agentRetire,

  /// The session was archived.
  archive,

  /// A forced stop or restart of the harness plugin.
  forcedPluginStop,

  /// The bridge shut down.
  bridgeShutdown,
}
