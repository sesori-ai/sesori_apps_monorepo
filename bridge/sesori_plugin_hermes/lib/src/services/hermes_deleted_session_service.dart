import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/hermes_gateway_repository.dart";
import "../repositories/hermes_started_session_repository.dart";

/// Ends the turn a deleted session may still run on the shared gateway, which
/// outlives Sesori's own Hermes process. Only for sessions Sesori started: any
/// other one may be running the user's own work.
class HermesDeletedSessionService({
  required final HermesGatewayRepository _gateway,
  required final HermesStartedSessionRepository _startedSessions,

  /// Prefix of its log lines, from the plugin's composer.
  required final String _pluginId,

  /// False when this Hermes has no `hermes gateway attach`.
  required final bool _canAttach,
}) {
  /// Never throws: the session exists either way, and without its record it
  /// only gets no targeted stop later.
  Future<void> recordStarted({required String sessionId}) async {
    try {
      await _startedSessions.add(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("[$_pluginId] could not record $sessionId as started by Sesori", error, stackTrace);
    }
  }

  /// Whether [sessionId] is shown to run no turn any more. Never throws.
  Future<bool> stopTurn({required String sessionId}) async {
    if (!_canAttach) {
      Log.w(
        "[$_pluginId] a turn deleted session $sessionId may still run on the shared gateway goes on: "
        "this Hermes is not known to have gateway attach",
      );
      return false;
    }
    try {
      if (!await _startedSessions.contains(sessionId: sessionId)) {
        Log.w(
          "[$_pluginId] a turn deleted session $sessionId may still run on the shared gateway goes on: "
          "there is no record that Sesori started the session",
        );
        return false;
      }
      final stop = await _gateway.stopTurn(sessionId: sessionId);
      Log.i("[$_pluginId] deleted session $sessionId runs no gateway turn (${stop.name})");
      return true;
    } on Object catch (error, stackTrace) {
      Log.e("[$_pluginId] could not stop deleted session $sessionId on the gateway", error, stackTrace);
      return false;
    }
  }

  /// Never throws.
  Future<void> forget({required String sessionId}) async {
    try {
      await _startedSessions.remove(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("[$_pluginId] could not drop the record of deleted session $sessionId", error, stackTrace);
    }
  }
}
