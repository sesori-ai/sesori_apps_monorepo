import "package:freezed_annotation/freezed_annotation.dart";

part "agent_outage.freezed.dart";
part "agent_outage.g.dart";

/// Why an agent can't work, from the failed turn that showed it until a turn
/// ends well again or the agent is moved off the login it failed on: the added
/// account [accountId] of the harness [pluginId], or the computer's own login
/// when null. [told] says whether Sesori knows.
@Freezed(fromJson: true, toJson: true)
sealed class AgentOutage with _$AgentOutage {
  /// The harness said that the login's allowance is used up, until [resetAt]
  /// when it gave a time.
  const factory usedUp({
    required String pluginId,
    required String? accountId,
    required DateTime? resetAt,
    required bool told,
  }) = AgentOutageUsedUp;

  /// The last turn failed for another reason.
  const factory failed({
    required String pluginId,
    required String? accountId,
    required bool told,
  }) = AgentOutageFailed;

  factory fromJson(Map<String, dynamic> json) => _$AgentOutageFromJson(json);
}
