/// A session Sesori or an agent started for one job, whose answer it still
/// waits for.
final class const OneOffTask({
  required final String sessionId,

  /// The orchestrator or agent that asked.
  required final String agentId,
  required final String name,
  required final DateTime createdAt,
});
