/// A separate Sesori on this computer, with its own orchestrator and agents.
final class const SesoriProfile({
  required final String id,
  required final String name,

  /// The harness its orchestrator runs on.
  required final String orchestratorPluginId,

  /// The account of that harness its orchestrator runs on; null for the
  /// computer's own login.
  required final String? orchestratorAccountId,
  required final DateTime createdAt,

  /// When it was archived; null while it is in use.
  required final DateTime? archivedAt,
});
