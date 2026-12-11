import "package:freezed_annotation/freezed_annotation.dart";

/// Which way a message between Sesori's orchestrator and one of its agents
/// went.
enum SesoriMessageDirection() {
  /// From the orchestrator to the agent, with `message_agent`.
  @JsonValue("toAgent")
  toAgent,

  /// From the agent to the orchestrator, with `message_sesori`.
  @JsonValue("toSesori")
  toSesori,
}
