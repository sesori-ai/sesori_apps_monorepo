import "package:freezed_annotation/freezed_annotation.dart";

part "sesori_agent_list.freezed.dart";
part "sesori_agent_list.g.dart";

/// `GET /agents?profile=`: the agents of one Sesori profile, without its
/// orchestrator, its retired agents included.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentList with _$SesoriAgentList {
  const factory({
    /// Oldest first.
    required List<SesoriAgentSummary> agents,
  }) = _SesoriAgentList;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentListFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentSummary with _$SesoriAgentSummary {
  const factory({
    required String id,
    required String name,

    /// A short tag the orchestrator gave the agent, if any.
    required String? label,

    /// The harness its session runs on.
    required String pluginId,
    required String sessionId,

    /// Null while it runs.
    required SesoriAgentPauseSummary? pause,

    /// When Sesori retired it, in UTC milliseconds; null while it is on the
    /// roster. A retired agent takes no more work; its history stays readable.
    required int? retiredAt,
  }) = _SesoriAgentSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentSummaryFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriAgentPauseSummary with _$SesoriAgentPauseSummary {
  const factory({
    /// UTC milliseconds.
    required int pausedAt,
    required String reason,
  }) = _SesoriAgentPauseSummary;

  factory fromJson(Map<String, dynamic> json) => _$SesoriAgentPauseSummaryFromJson(json);
}
