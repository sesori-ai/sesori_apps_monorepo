import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_agent_messages.freezed.dart";
part "sesori_agent_messages.g.dart";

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

/// `GET /agents/:id/messages`: what an agent and its orchestrator said to each
/// other, the newest 200 messages.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentMessageList with _$SesoriAgentMessageList {
  const factory({
    /// Oldest first.
    required List<SesoriAgentMessage> messages,
  }) = _SesoriAgentMessageList;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentMessageListFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentMessage with _$SesoriAgentMessage {
  const factory({
    required String id,
    required SesoriMessageDirection direction,
    required String text,

    /// UTC milliseconds.
    required int createdAt,

    /// When it reached its recipient's conversation, in UTC milliseconds.
    /// Null while it waits, for example while the agent is paused.
    required int? sentAt,
  }) = _SesoriAgentMessage;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentMessageFromJson(json);
}
