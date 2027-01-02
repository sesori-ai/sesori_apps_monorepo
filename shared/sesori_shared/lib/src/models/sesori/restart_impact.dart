import "package:freezed_annotation/freezed_annotation.dart";

part "restart_impact.freezed.dart";
part "restart_impact.g.dart";

/// What a restart of the bridge would stop right now (`GET /restart-impact`),
/// for the user to read before they restart. Bridges older than it answer 404.
///
/// Work that goes on after the restart is not in it, apart from
/// [agentTurnRunning].
@Freezed(fromJson: true, toJson: true)
sealed class RestartImpact with _$RestartImpact {
  const factory({
    /// The shell commands running in the background, which nobody starts again.
    required int commandCount,

    /// The short names of at most two of them. Never a command's own text,
    /// which can hold a key: one without a safe name is only counted.
    required List<String> commandNames,
    required int subAgentCount,

    /// Whether the agents of all [subAgentCount] sub-agents may be able to
    /// resume them; otherwise some may have to be started again.
    required bool subAgentsResumable,

    /// The approvals and questions waiting for the user, which the agent has
    /// to ask again.
    required int requestCount,

    /// The secrets kept only until a restart.
    required int secretCount,

    /// The duty scripts running now.
    required int scheduledJobCount,

    /// The names of at most two of them.
    required List<String> scheduledJobNames,

    /// The harnesses at work whose commands the bridge can't see.
    required List<String> unseenPluginIds,

    /// Whether Sesori or one of its agents is in the middle of a turn, which
    /// goes on after the restart and repeats the step it was in.
    required bool agentTurnRunning,

    /// The chats in the middle of a turn that aren't Sesori's, an agent's or a
    /// one-off task's, so nobody goes on with them after the restart.
    // COMPATIBILITY 2027-01-02 (v2.0.4): Older bridges don't count them. Make
    // it required once v2.0.3 bridges are unsupported.
    @Default(0) int cutOffChatCount,
  }) = _RestartImpact;

  factory fromJson(Map<String, dynamic> json) => _$RestartImpactFromJson(json);
}

extension RestartImpactStopsNothing on RestartImpact {
  /// Whether a restart loses nothing, so it needs no warning. A running agent
  /// turn goes on afterwards, so it doesn't count.
  bool get stopsNothing =>
      commandCount == 0 &&
      subAgentCount == 0 &&
      requestCount == 0 &&
      secretCount == 0 &&
      scheduledJobCount == 0 &&
      cutOffChatCount == 0 &&
      unseenPluginIds.isEmpty;
}
