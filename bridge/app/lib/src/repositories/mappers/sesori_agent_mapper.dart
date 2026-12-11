import "package:sesori_shared/sesori_shared.dart" show SesoriAgentPauseSummary, SesoriAgentSummary;

import "../models/sesori_agent.dart";

extension SesoriAgentMapper on SesoriAgent {
  /// The agent as `GET /agents` lists it; times in UTC milliseconds.
  SesoriAgentSummary toSummary() => SesoriAgentSummary(
    id: id,
    name: name,
    label: label,
    pluginId: pluginId,
    sessionId: sessionId,
    pause: switch (pause) {
      null => null,
      SesoriAgentPause(:final pausedAt, :final reason) => SesoriAgentPauseSummary(
        pausedAt: pausedAt.millisecondsSinceEpoch,
        reason: reason,
      ),
    },
    retiredAt: retiredAt?.millisecondsSinceEpoch,
  );
}
