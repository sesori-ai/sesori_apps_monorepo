import "package:sesori_shared/sesori_shared.dart" show SesoriMessageDirection;

/// One message between a profile's orchestrator and one of its agents, kept
/// with the agent's session.
final class const SesoriMessage({
  required final String id,
  required final SesoriMessageDirection direction,
  required final String text,
  required final DateTime createdAt,

  /// When its notice reached the recipient; null while it waits in the
  /// outbox.
  required final DateTime? sentAt,
});
