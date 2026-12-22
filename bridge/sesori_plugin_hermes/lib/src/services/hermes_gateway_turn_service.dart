import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/hermes_gateway_repository.dart";
import "../repositories/hermes_started_session_repository.dart";

/// Follows and stops the turns that Sesori's sessions run on the shared gateway,
/// which outlives Sesori's own Hermes process. Only for sessions Sesori started:
/// any other one may be running the user's own work.
class HermesGatewayTurnService({
  required final HermesGatewayRepository _gateway,
  required final HermesStartedSessionRepository _startedSessions,

  /// Prefix of its log lines, from the plugin's composer.
  required final String _pluginId,

  /// False when this Hermes has no `hermes gateway attach`.
  required final bool _canAttach,
}) {
  /// How long a start of Sesori's Hermes process may wait for the gateway.
  static const Duration _readTimeout = Duration(seconds: 10);
  static const int _followAttempts = 30;
  static const Duration _followRetryDelay = Duration(seconds: 2);

  /// Never throws: the session exists either way, and without its record it
  /// only gets no targeted stop later.
  Future<void> recordStarted({required String sessionId}) async {
    try {
      await _startedSessions.add(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("[$_pluginId] could not record $sessionId as started by Sesori", error, stackTrace);
    }
  }

  /// The turns of Sesori's sessions the gateway runs now. Each future completes
  /// once that turn is over, or can't be followed any longer. Never throws.
  Future<Map<String, Future<void>>> followRunningTurns() async {
    if (!_canAttach) return const {};
    try {
      return {
        for (final sessionId in await _gateway.runningSessionIds().timeout(_readTimeout))
          if (await _startedSessions.contains(sessionId: sessionId)) sessionId: _turnEnded(sessionId: sessionId),
      };
    } on Object catch (error, stackTrace) {
      Log.w("[$_pluginId] could not read the turns the shared gateway runs", error, stackTrace);
      return const {};
    }
  }

  Future<void> _turnEnded({required String sessionId}) async {
    Log.i("[$_pluginId] session $sessionId still runs a turn on the shared gateway");
    // A busy gateway may miss an answer. Taking the turn for over then would
    // send the next message into it, where Hermes refuses the message.
    for (var attempt = 1; attempt <= _followAttempts; attempt++) {
      try {
        return await _gateway.turnEnded(sessionId: sessionId);
      } on Object catch (error, stackTrace) {
        Log.w("[$_pluginId] could not follow the gateway turn of session $sessionId", error, stackTrace);
        await Future<void>.delayed(_followRetryDelay);
      }
    }
  }

  /// Whether [sessionId] is shown to run no turn any more. Never throws.
  Future<bool> stopTurn({required String sessionId}) async {
    if (!_canAttach) {
      Log.w(
        "[$_pluginId] a turn session $sessionId may still run on the shared gateway goes on: "
        "this Hermes is not known to have gateway attach",
      );
      return false;
    }
    try {
      if (!await _startedSessions.contains(sessionId: sessionId)) {
        Log.w(
          "[$_pluginId] a turn session $sessionId may still run on the shared gateway goes on: "
          "there is no record that Sesori started the session",
        );
        return false;
      }
      final stop = await _gateway.stopTurn(sessionId: sessionId);
      Log.i("[$_pluginId] session $sessionId runs no gateway turn (${stop.name})");
      return true;
    } on Object catch (error, stackTrace) {
      Log.e("[$_pluginId] could not stop session $sessionId on the gateway", error, stackTrace);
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
