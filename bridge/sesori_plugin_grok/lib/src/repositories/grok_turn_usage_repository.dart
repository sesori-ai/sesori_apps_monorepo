import "package:acp_plugin/acp_plugin.dart" show AcpStdioClient;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginTurnUsage;

import "../api/grok_acp_api.dart";
import "../trackers/grok_turn_usage_tracker.dart";

/// Reads a session's running token total and keeps what is already counted.
class const GrokTurnUsageRepository({
  required final GrokAcpApi _api,
  required final GrokTurnUsageTracker _tracker,
}) {
  List<String> takeEndedTurns() => _tracker.takeEndedTurns();

  Future<PluginTurnUsage?> countSession({required AcpStdioClient client, required String sessionId}) async =>
      _tracker.count(
        sessionId: sessionId,
        total: await _api.sessionUsage(client: client, sessionId: sessionId),
      );

  void recordUnreadTurn({required String sessionId}) => _tracker.recordUnreadTurn(sessionId: sessionId);

  void reset() => _tracker.reset();
}
