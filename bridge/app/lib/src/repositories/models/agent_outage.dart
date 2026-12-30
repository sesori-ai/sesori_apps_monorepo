import "package:freezed_annotation/freezed_annotation.dart";

part "agent_outage.freezed.dart";
part "agent_outage.g.dart";

/// Why an agent can't work, from the failed turn that showed it until a turn
/// ends well again or the agent is moved to another login.
@Freezed(fromJson: true, toJson: true)
sealed class AgentOutage with _$AgentOutage {
  /// The harness said that the login's allowance is used up, until [resetAt]
  /// when it gave a time. With [limitedModel] only that model's, as the
  /// harness names it: the login's other models still work.
  const factory usedUp({required DateTime? resetAt, required String? limitedModel}) = AgentOutageUsedUp;

  /// The last turn failed for another reason.
  const factory failed() = AgentOutageFailed;

  factory fromJson(Map<String, dynamic> json) => _$AgentOutageFromJson(json);
}
