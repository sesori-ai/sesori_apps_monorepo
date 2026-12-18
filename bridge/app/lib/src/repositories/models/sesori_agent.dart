/// Whether a roster member is its profile's orchestrator or one of its agents.
enum SesoriAgentRole() {
  orchestrator,
  agent,
}

/// The opening notice that tells a new agent who it is.
enum SesoriOpeningNotice() {
  /// For an agent Sesori started in a new session.
  started,

  /// For an agent Sesori made of a session started outside it.
  takenOver,

  /// For an agent moved to a new session on another harness.
  harnessChanged,
}

/// Who paused an agent.
enum SesoriAgentPauser() {
  /// The user, from the app.
  user,

  /// Its orchestrator, through `pause_agent`.
  sesori,

  /// The agent itself, through `pause_self`.
  self,
}

/// Why, since when and by whom an agent is paused.
final class const SesoriAgentPause({
  required final DateTime pausedAt,
  required final String reason,
  required final SesoriAgentPauser pausedBy,
});

/// A profile's orchestrator or one of its agents, each with exactly one
/// session.
final class const SesoriAgent({
  required final String id,
  required final String profileId,
  required final SesoriAgentRole role,
  required final String name,

  /// A short tag the orchestrator gives the agent, if any.
  required final String? label,
  required final String sessionId,

  /// Which of its sessions [sessionId] is: 1 for its first, one more on each
  /// move.
  required final int sessionNumber,

  /// The harness its session runs on.
  required final String pluginId,

  /// Null while it runs.
  required final SesoriAgentPause? pause,
  required final DateTime createdAt,

  /// Null while it is on the roster; only history reads return a retired
  /// agent.
  required final DateTime? retiredAt,
});
