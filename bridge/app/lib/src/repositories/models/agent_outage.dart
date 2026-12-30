import "package:freezed_annotation/freezed_annotation.dart";

part "agent_outage.freezed.dart";
part "agent_outage.g.dart";

/// Why an agent can't work, from the failed turn that showed it until a turn
/// ends well again or the agent is moved to another login.
@Freezed(fromJson: true, toJson: true)
sealed class AgentOutage with _$AgentOutage {
  /// The harness said that the login's allowance is used up, until [resetAt]
  /// when it gave a time.
  const factory usedUp({required DateTime? resetAt}) = AgentOutageUsedUp;

  /// The last turn failed for another reason.
  const factory failed() = AgentOutageFailed;

  factory fromJson(Map<String, dynamic> json) => _$AgentOutageFromJson(json);
}
