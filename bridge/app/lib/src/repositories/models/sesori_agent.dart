/// Whether a roster member is its profile's orchestrator or one of its agents.
enum SesoriAgentRole() {
  orchestrator,
  agent,
}

/// Why and since when an agent is paused.
final class const SesoriAgentPause({required final DateTime pausedAt, required final String reason});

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

  /// The harness its session runs on.
  required final String pluginId,

  /// Null while it runs.
  required final SesoriAgentPause? pause,
  required final DateTime createdAt,
});
