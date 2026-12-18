/// How a move of an agent or the orchestrator to another harness went.
enum AgentHarnessSwitchOutcome() {
  done,

  /// The bridge knows no such agent, or the harness no longer has the account.
  notFound,

  /// Its running turn did not stop, or it is moving already.
  refused,

  /// The harness cannot run it now, or does not offer the model or effort.
  unavailable,
  failed,
}
