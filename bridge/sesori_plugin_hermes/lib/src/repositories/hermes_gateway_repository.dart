import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/hermes_acp_api.dart";
import "../api/hermes_gateway_api.dart";
import "../models/hermes_gateway_dto.dart";

/// What the gateway showed about a session no turn runs in any more.
enum HermesTurnStop() {
  /// No gateway runs, so no turn does either.
  noGateway,
  unknownSession,
  notRunning,
}

/// Reads, follows and stops single sessions' turns on the shared gateway.
class HermesGatewayRepository({
  required final HermesAcpApi _acpApi,
  required final HermesGatewayApi _gatewayApi,

  /// Prefix of its log lines, from the plugin's composer.
  required final String _pluginId,
}) {
  static const Duration _attachTimeout = Duration(seconds: 30);
  static const Duration _listTimeout = Duration(seconds: 5);
  static const Duration _stopTimeout = Duration(seconds: 15);
  static const Duration _recheckInterval = Duration(milliseconds: 200);

  /// Completes once no turn runs in [sessionId]; throws when that can't be shown.
  Future<HermesTurnStop> stopTurn({required String sessionId}) async {
    final connection = await _connect();
    if (connection == null) return HermesTurnStop.noGateway;
    try {
      return await _stopTurn(connection: connection, sessionId: sessionId).timeout(_stopTimeout);
    } finally {
      await connection.close();
    }
  }

  /// The sessions a turn may run in now, other clients' sessions included.
  Future<List<String>> runningSessionIds() async {
    final connection = await _connect();
    if (connection == null) return const [];
    try {
      final active = await connection.listActiveSessions().timeout(_listTimeout);
      return [
        for (final session in active.sessions)
          if (_mayRunTurn(status: session.status)) session.id,
      ];
    } finally {
      await connection.close();
    }
  }

  bool _mayRunTurn({required HermesActiveSessionStatus status}) {
    switch (status) {
      case HermesActiveSessionStatus.idle:
        return false;
      case HermesActiveSessionStatus.starting || HermesActiveSessionStatus.working || HermesActiveSessionStatus.waiting:
        return true;
      case HermesActiveSessionStatus.unrecognized:
        // Following the session asks the gateway whether a turn runs in it.
        Log.w("[$_pluginId] the gateway listed a session status Sesori does not know");
        return true;
    }
  }

  /// Completes once the turn that runs in [sessionId] is over; throws when it
  /// can't be followed.
  Future<void> turnEnded({required String sessionId}) async {
    while (true) {
      final connection = await _connect();
      if (connection == null) return;
      try {
        final session = await connection.resumeSession(sessionId: sessionId).timeout(_listTimeout);
        if (!session.running) return;
        // A closed connection alone does not show that the turn is over.
        if (await connection.turnEnded(executionGeneration: session.executionGeneration)) return;
      } finally {
        await connection.close();
      }
    }
  }

  /// Null when no gateway runs.
  Future<HermesGatewayConnection?> _connect() async {
    final attach = await _acpApi.attachGateway(timeout: _attachTimeout);
    switch (attach.state) {
      case HermesGatewayState.absent:
        return null;
      case HermesGatewayState.ready:
        break;
      case HermesGatewayState.incompatible ||
          HermesGatewayState.draining ||
          HermesGatewayState.inaccessible ||
          HermesGatewayState.conflict ||
          HermesGatewayState.starting ||
          HermesGatewayState.unrecognized:
        throw HermesGatewayException(message: "the gateway can't be used (${attach.state.name})", cause: null);
    }
    final HermesGatewayAttachDto(:url, :protocols) = attach;
    if (url == null || protocols == null) {
      throw const HermesGatewayException(message: "the attach reply has no address or protocols", cause: null);
    }
    return await _gatewayApi.connect(url: url, protocols: protocols);
  }

  Future<HermesTurnStop> _stopTurn({required HermesGatewayConnection connection, required String sessionId}) async {
    while (true) {
      final HermesGatewaySessionDto session;
      try {
        session = await connection.resumeSession(sessionId: sessionId);
      } on HermesGatewayRefusal catch (refusal) {
        switch (refusal.reason) {
          case HermesRefusalReason.notFound:
            return HermesTurnStop.unknownSession;
          case HermesRefusalReason.staleGeneration || HermesRefusalReason.unrecognized:
            rethrow;
        }
      }
      if (session.sessionId != sessionId) {
        throw const HermesGatewayException(
          message: "the gateway answered with another session; nothing was stopped",
          cause: null,
        );
      }
      if (!await _interrupt(connection: connection, session: session)) continue;
      try {
        await connection.detachSession(sessionId: sessionId, subscriptionId: session.subscriptionId);
      } on HermesGatewayException catch (error, stackTrace) {
        // The turn is over, and closing the connection detaches it as well.
        Log.w("[$_pluginId] could not detach from session $sessionId", error, stackTrace);
      }
      return HermesTurnStop.notRunning;
    }
  }

  /// False when another turn took the place of the one [session] shows.
  Future<bool> _interrupt({
    required HermesGatewayConnection connection,
    required HermesGatewaySessionDto session,
  }) async {
    while (true) {
      final HermesGatewayInterruptDto interrupted;
      try {
        interrupted = await connection.interruptTurn(
          sessionId: session.sessionId,
          executionGeneration: session.executionGeneration,
          holdQueue: session.queueHeld != null,
        );
      } on HermesGatewayRefusal catch (refusal) {
        switch (refusal.reason) {
          case HermesRefusalReason.staleGeneration:
            return false;
          case HermesRefusalReason.notFound:
            return true;
          case HermesRefusalReason.unrecognized:
            rethrow;
        }
      }
      switch (interrupted.executionState) {
        case HermesExecutionState.idle || HermesExecutionState.terminal:
          return true;
        case HermesExecutionState.running:
          // The stop is accepted; asking again shows when the turn has ended.
          await Future<void>.delayed(_recheckInterval);
        case HermesExecutionState.waiting || HermesExecutionState.unknown || HermesExecutionState.unrecognized:
          throw HermesGatewayException(
            message: "the session's state after the stop is ${interrupted.executionState.name}",
            cause: null,
          );
      }
    }
  }
}
