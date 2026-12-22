import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show CommandExecutor;
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../models/hermes_gateway_dto.dart";

/// A failed gateway exchange. [message] never carries the gateway's address,
/// its ticket or a raw reply; the failures it stands for would.
class const HermesGatewayException({required final String message}) implements Exception {
  @override
  String toString() => "HermesGatewayException: $message";
}

/// The gateway refused a request with a machine-readable [reason].
class const HermesGatewayRefusal({required final String method, required final String reason})
    extends HermesGatewayException {
  static const String notFound = "not_found";
  static const String staleGeneration = "stale_generation";

  this : super(message: "$method refused: $reason");
}

/// The Hermes gateway: one process per profile that runs the turns of every
/// Hermes client on this computer, the user's own included.
class HermesGatewayApi({
  required final String _binaryPath,
  required final CommandExecutor _commandExecutor,
  required final Map<String, String> _environment,
}) {
  static const String _protocol = "hermes-gateway-v1";
  static const Duration _attachTimeout = Duration(seconds: 30);
  static const Duration _connectTimeout = Duration(seconds: 5);

  /// Finds the running gateway; without `--start` it never starts one. A
  /// refusal is part of the reply, so the exit code adds nothing.
  Future<HermesGatewayAttachDto> attach() async {
    final result = await _commandExecutor.run(
      executable: _binaryPath,
      arguments: const ["gateway", "attach", "--json"],
      workingDirectory: null,
      environment: _environment,
      timeout: _attachTimeout,
    );
    try {
      return HermesGatewayAttachDto.fromJson(jsonDecodeMap(result.stdout));
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        HermesGatewayException(
          message: "unreadable attach reply (exit code ${result.exitCode}, ${error.runtimeType})",
        ),
        stackTrace,
      );
    }
  }

  /// Dials the gateway once with the single-use ticket in [protocols].
  Future<HermesGatewayConnection> connect({required String url, required List<String> protocols}) async {
    // A proxy from the environment would receive the ticket.
    final httpClient = io.HttpClient()
      ..findProxy = ((_) => "DIRECT")
      ..connectionTimeout = _connectTimeout;
    try {
      final socket = await io.WebSocket.connect(url, protocols: protocols, customClient: httpClient);
      final connection = HermesGatewayConnection(socket: socket);
      if (socket.protocol == _protocol) return connection;
      await connection.close();
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        HermesGatewayException(message: "could not connect (${error.runtimeType})"),
        stackTrace,
      );
    } finally {
      httpClient.close();
    }
    throw const HermesGatewayException(message: "the gateway did not select protocol $_protocol");
  }
}

/// One open gateway connection. Requests run one at a time.
class HermesGatewayConnection({required final io.WebSocket _socket}) {
  late final StreamIterator<Object?> _frames = StreamIterator(_socket);
  int _requests = 0;

  Future<HermesGatewaySessionDto> resumeSession({required String sessionId}) => _request(
    method: "session.resume",
    params: {"session_id": sessionId},
    parse: HermesGatewaySessionDto.fromJson,
  );

  /// Stops the turn [executionGeneration] names; a turn that started since is
  /// refused as [HermesGatewayRefusal.staleGeneration]. [holdQueue] also keeps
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

  Future<void> close() => _socket.close();

  Future<T> _request<T>({
    required String method,
    required Map<String, Object> params,
    required T Function(Map<String, dynamic> result) parse,
  }) async {
    final id = "sesori-${++_requests}";
    try {
      _socket.add(jsonEncode({"jsonrpc": "2.0", "id": id, "method": method, "params": params}));
      while (await _frames.moveNext()) {
        final text = _frames.current;
        if (text is! String) continue;
        final frame = HermesGatewayFrameDto.fromJson(jsonDecodeMap(text));
        if (frame.id != id) continue;
        if (frame.error case final error?) {
          throw HermesGatewayRefusal(method: method, reason: error.data?.reason ?? "code ${error.code}");
        }
        if (frame.result case final result?) return parse(result);
        throw HermesGatewayException(message: "$method got an empty answer");
      }
    } on HermesGatewayException {
      rethrow;
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        HermesGatewayException(message: "$method got an unreadable answer (${error.runtimeType})"),
        stackTrace,
      );
    }
    throw HermesGatewayException(message: "the gateway closed the connection during $method");
  }
}
