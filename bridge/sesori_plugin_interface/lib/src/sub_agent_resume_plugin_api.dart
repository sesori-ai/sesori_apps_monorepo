/// Optional support for a plugin whose agent can go on with a sub-agent that a
/// restart stopped. The sub-agents of any other plugin are started again.
abstract interface class SubAgentResumePluginApi() {
  /// The sub-agent's own id in the harness and how its agent resumes it, as an
  /// instruction to that agent, or null when [sessionId] is no sub-agent whose
  /// id is known.
  String? subAgentResumeStep({required String sessionId});
}
