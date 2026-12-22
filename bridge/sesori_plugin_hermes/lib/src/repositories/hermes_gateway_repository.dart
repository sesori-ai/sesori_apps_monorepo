import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/hermes_gateway_api.dart";
import "../models/hermes_gateway_dto.dart";

/// What the gateway showed about a session no turn runs in any more.
enum HermesTurnStop() {
  /// No gateway runs, so no turn does either.
  noGateway,
  unknownSession,
  notRunning,
}

/// Stops one session's turn on the shared gateway and nothing else in it.
class HermesGatewayRepository({required final HermesGatewayApi _api}) {
  static const Duration _stopTimeout = Duration(seconds: 15);
  static const Duration _recheckInterval = Duration(milliseconds: 200);

  /// Completes once no turn runs in [sessionId]; throws when that can't be shown.
  Future<HermesTurnStop> stopTurn({required String sessionId}) async {
    final attach = await _api.attach();
    switch (attach.state) {
      case HermesGatewayState.absent:
        return HermesTurnStop.noGateway;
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
    final connection = await _api.connect(url: url, protocols: protocols);
    try {
      return await _stopTurn(connection: connection, sessionId: sessionId).timeout(_stopTimeout);
    } finally {
      await connection.close();
    }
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
        Log.w("[hermes] could not detach from deleted session $sessionId", error, stackTrace);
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
