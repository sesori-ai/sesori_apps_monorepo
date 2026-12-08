/// The session is Sesori's own (an orchestrator's or an agent's), which the
/// user cannot archive or delete: Sesori owns its lifetime.
class const SesoriSessionProtectedException({required final String sessionId}) implements Exception {
  /// Written for the user, for apps that show a failure's message as is.
  static const userMessage = "This session belongs to Sesori, so it can't be archived or deleted.";

  @override
  String toString() => "SesoriSessionProtectedException: $sessionId";
}
