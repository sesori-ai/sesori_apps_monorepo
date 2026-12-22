import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../models/hermes_gateway_dto.dart";

/// A failed gateway exchange. [message] never carries the gateway's address,
/// its ticket or a raw reply; [cause] may, so it is never printed.
class const HermesGatewayException({required final String message, required final Object? cause}) implements Exception {
  @override
  String toString() => "HermesGatewayException: $message";
}

/// The gateway refused a request. The message names its reason, known or not.
class const HermesGatewayRefusal({
  required String method,
  required String wireReason,
  required final HermesRefusalReason reason,
}) extends HermesGatewayException {
  this : super(message: "$method refused: $wireReason", cause: null);
}

/// The Hermes gateway: one process per profile that runs the turns of every
/// Hermes client on this computer, the user's own included.
class HermesGatewayApi({
  /// How often an open connection is pinged. It closes when a ping stays
  /// unanswered for as long, as on a gateway that froze.
  required final Duration _pingInterval,
}) {
  static const String _protocol = "hermes-gateway-v1";
  static const Duration _connectTimeout = Duration(seconds: 5);

  /// Dials the gateway once with the single-use ticket in [protocols].
  Future<HermesGatewayConnection> connect({required String url, required List<String> protocols}) async {
    // A proxy from the environment would receive the ticket.
    final httpClient = io.HttpClient()..findProxy = ((_) => "DIRECT");
    try {
      final socket = await io.WebSocket.connect(
        url,
        protocols: protocols,
        customClient: httpClient,
      ).timeout(_connectTimeout);
      socket.pingInterval = _pingInterval;
      final connection = HermesGatewayConnection(socket: socket);
      if (socket.protocol == _protocol) return connection;
      await connection.close();
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        HermesGatewayException(message: "could not connect (${error.runtimeType})", cause: error),
        stackTrace,
      );
    } finally {
      // Forced, so a gateway that never answers the upgrade is not kept dialled.
      httpClient.close(force: true);
    }
    throw const HermesGatewayException(message: "the gateway did not select protocol $_protocol", cause: null);
  }
}

/// One open gateway connection. Requests run one at a time.
class HermesGatewayConnection({required final io.WebSocket _socket}) {
  late final StreamIterator<Object?> _frames = StreamIterator(_socket);
  int _requests = 0;

  /// The latest turn an event showed as over.
  int? _endedGeneration;
  bool _eventsEnded = false;

  Future<HermesActiveSessionsDto> listActiveSessions() => _request(
    method: "session.active_list",
    params: const {},
    parse: HermesActiveSessionsDto.fromJson,
  );

  Future<HermesGatewaySessionDto> resumeSession({required String sessionId}) => _request(
    method: "session.resume",
    params: {"session_id": sessionId},
    parse: HermesGatewaySessionDto.fromJson,
  );

  /// Stops the turn [executionGeneration] names; a turn that started since is
  /// refused as [HermesRefusalReason.staleGeneration]. [holdQueue] also keeps
  /// queued input from starting the next turn.
  Future<HermesGatewayInterruptDto> interruptTurn({
    required String sessionId,
    required int executionGeneration,
    required bool holdQueue,
  }) => _request(
    method: "session.interrupt",
    params: {
      "session_id": sessionId,
      "execution_generation": executionGeneration,
      if (holdQueue) "hold_queue": true,
    },
    parse: HermesGatewayInterruptDto.fromJson,
  );

  Future<void> detachSession({required String sessionId, required String subscriptionId}) => _request(
    method: "session.detach",
    params: {"session_id": sessionId, "subscription_id": subscriptionId},
    parse: (_) {},
  );

  /// Completes with true once turn [executionGeneration] of the resumed session
  /// is over, and with false when the connection closes or its events end first.
  Future<bool> turnEnded({required int executionGeneration}) async {
    try {
      while (true) {
        // The event may have come ahead of the answer to `session.resume`.
        if (_endedGeneration case final ended? when ended >= executionGeneration) return true;
        if (_eventsEnded || await _nextFrame() == null) return false;
      }
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        HermesGatewayException(message: "unreadable event (${error.runtimeType})", cause: error),
        stackTrace,
      );
    }
  }

  Future<void> close() => _socket.close();

  /// The next text frame, or null once the connection is closed.
  Future<HermesGatewayFrameDto?> _nextFrame() async {
    while (await _frames.moveNext()) {
      final text = _frames.current;
      if (text is! String) continue;
      final frame = HermesGatewayFrameDto.fromJson(jsonDecodeMap(text));
      if (frame.params?.type == HermesGatewayEventType.sessionReplayGap) _eventsEnded = true;
      if (frame.params case HermesGatewayEventDto(
        type: HermesGatewayEventType.sessionInfo,
        :final Map<String, dynamic> payload,
      )) {
        final info = HermesSessionInfoDto.fromJson(payload);
        if (info.running == false) _endedGeneration = info.executionGeneration ?? _endedGeneration;
      }
      return frame;
    }
    return null;
  }

  Future<T> _request<T>({
    required String method,
    required Map<String, Object> params,
    required T Function(Map<String, dynamic> result) parse,
  }) async {
    final id = "sesori-${++_requests}";
    try {
      _socket.add(jsonEncode({"jsonrpc": "2.0", "id": id, "method": method, "params": params}));
      while (true) {
        final frame = await _nextFrame();
        if (frame == null) break;
        if (frame.id != id) continue;
        if (frame.error case final error?) {
          final reason = error.data?.reason;
          throw HermesGatewayRefusal(
            method: method,
            wireReason: reason ?? "code ${error.code}",
            reason: HermesRefusalReason.parse(reason: reason),
          );
        }
        if (frame.result case final result?) return parse(result);
        throw HermesGatewayException(message: "$method got an empty answer", cause: null);
      }
    } on HermesGatewayException {
      rethrow;
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        HermesGatewayException(message: "$method got an unreadable answer (${error.runtimeType})", cause: error),
        stackTrace,
      );
    }
    throw HermesGatewayException(message: "the gateway closed the connection during $method", cause: null);
  }
}
