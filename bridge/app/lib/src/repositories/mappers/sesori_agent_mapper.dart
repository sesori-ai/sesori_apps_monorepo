import "package:sesori_shared/sesori_shared.dart"
    show SesoriAgentOutage, SesoriAgentPauseSummary, SesoriAgentPausedBy, SesoriAgentSummary;

import "../models/agent_outage.dart";
import "../models/sesori_agent.dart";

extension SesoriAgentMapper on SesoriAgent {
  /// The agent, in [outage] if any, as `GET /agents` lists it; times in UTC
  /// milliseconds.
  SesoriAgentSummary toSummary({required AgentOutage? outage}) => SesoriAgentSummary(
    id: id,
    name: name,
    label: label,
    pluginId: pluginId,
    sessionId: sessionId,
    sessionNumber: sessionNumber,
    pause: switch (pause) {
      null => null,
      SesoriAgentPause(:final pausedAt, :final reason, :final pausedBy) => SesoriAgentPauseSummary(
        pausedAt: pausedAt.millisecondsSinceEpoch,
        reason: reason,
        pausedBy: switch (pausedBy) {
          SesoriAgentPauser.user => SesoriAgentPausedBy.user,
          SesoriAgentPauser.sesori => SesoriAgentPausedBy.sesori,
          SesoriAgentPauser.self => SesoriAgentPausedBy.self,
        },
      ),
    },
    retiredAt: retiredAt?.millisecondsSinceEpoch,
    outage: outage?.toShared(),
  );
}

extension AgentOutageMapper on AgentOutage {
  SesoriAgentOutage toShared() => switch (this) {
    AgentOutageUsedUp(:final resetAt, :final limitedModel) => SesoriAgentOutage.usedUp(
      resetAt: resetAt?.millisecondsSinceEpoch,
      limitedModel: limitedModel,
    ),
    AgentOutageFailed() => const SesoriAgentOutage.failed(),
  };
}
