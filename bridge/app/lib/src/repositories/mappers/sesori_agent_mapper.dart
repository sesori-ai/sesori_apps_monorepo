import "package:sesori_shared/sesori_shared.dart" show SesoriAgentPauseSummary, SesoriAgentPausedBy, SesoriAgentSummary;

import "../models/sesori_agent.dart";

extension SesoriAgentMapper on SesoriAgent {
  /// The agent as `GET /agents` lists it; times in UTC milliseconds.
  SesoriAgentSummary toSummary() => SesoriAgentSummary(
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
  );
}
