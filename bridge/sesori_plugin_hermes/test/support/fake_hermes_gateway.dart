import "dart:async";
import "dart:convert";
import "dart:io";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:test/test.dart";

/// One session on the [FakeHermesGateway].
class FakeGatewaySession({required var int generation, required var String state}) {
  /// How many stops the turn takes before it ends.
  int stopsUntilIdle = 1;

  /// A turn that starts just before the first stop arrives.
  bool nextTurnStarts = false;
}

/// A local WebSocket server that speaks Hermes 1.0.8's gateway protocol, and
/// the `hermes gateway attach --json` that leads to it.
class FakeHermesGateway._({required final HttpServer _server}) implements CommandExecutor {
  static const String ticket = "SECRET-TICKET";
  static const String _ticketProtocol = "hermes-gateway-ticket.$ticket";

  static Future<FakeHermesGateway> start() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final gateway = FakeHermesGateway._(server: server);
    server.listen(gateway._accept);
    return gateway;
  }

  final Map<String, FakeGatewaySession> sessions = {};
  final List<Map<String, dynamic>> requests = [];
  final List<Future<void>> closedConnections = [];
  final List<WebSocket> _sockets = [];

  /// Ends the turn of [id] on its own, as a finished answer does.
  void endTurn(String id) {
    sessions[id]?.state = "idle";
    _publishInfo(id);
  }

  void _publishInfo(String id) {
    final session = sessions[id];
    _publish(
      type: "session.info",
      payload: {"running": session?.state == "running", "execution_generation": session?.generation},
    );
  }

  /// Ends the events of every open connection, which stays open, as Hermes does
  /// for a client that fell behind.
  void endEvents() => _publish(type: "session.replay_gap", payload: const {"latest_seq": 9});

  void _publish({required String type, required Map<String, Object?> payload}) {
    for (final socket in _sockets) {
      socket.add(
        jsonEncode({
          "jsonrpc": "2.0",
          "method": "event",
          "params": {"type": type, "payload": payload},
        }),
      );
    }
  }

  /// Drops every open connection; the turns go on.
  Future<void> dropConnections() => Future.wait([for (final socket in _sockets.toList()) socket.close()]);

  /// Null as on a gateway older than 1.0, which has no `hold_queue`.
  bool? queueHeld = false;
  String state = "ready";
  String protocol = "hermes-gateway-v1";
  String? refusal;
  String? resumedSessionId;

  /// Printed instead of the real attach reply.
  String? attachOutput;

  /// Sent instead of the answer to `session.resume`.
  String? resumeFrame;
  int attaches = 0;

  /// How many connections stay open but read nothing more, pings included,
  /// once their `session.resume` was answered.
  int silentResumes = 0;

  /// What no log or error may contain.
  List<String> get secrets => [ticket, "127.0.0.1", "${_server.port}", "/api/ws", "PRIVATE"];

  Iterable<Map<String, dynamic>> sent(String method) => requests.where((request) => request["method"] == method);

  Future<void> close() => _server.close(force: true);

  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) async {
    attaches++;
    expect(executable, "/fixture/hermes");
    expect(arguments, ["gateway", "attach", "--json"]);
    final ready = state == "ready";
    return CommandResult(
      exitCode: ready ? 0 : 5,
      stderr: "",
      stdout:
          attachOutput ??
          jsonEncode({
            "state": state,
            "reason_code": null,
            "detail": "PRIVATE detail",
            if (ready) ...{
              "url": "ws://127.0.0.1:${_server.port}/api/ws",
              "protocol": "hermes-gateway-v1",
              "protocols": ["hermes-gateway-v1", _ticketProtocol],
              "ticket": ticket,
            },
          }),
    );
  }

  Future<void> _accept(HttpRequest request) async {
    final socket = await WebSocketTransformer.upgrade(request, protocolSelector: (_) => protocol);
    closedConnections.add(socket.done);
    _sockets.add(socket);
    unawaited(socket.done.whenComplete(() => _sockets.remove(socket)));
    // An event the client did not ask for, as the real gateway sends.
    socket.add(jsonEncode({"jsonrpc": "2.0", "method": "event", "params": <String, Object>{}}));
    await for (final Object? frame in socket) {
      if (frame is! String) throw StateError("the client sent a binary frame");
      final message = jsonDecode(frame) as Map<String, dynamic>;
      requests.add(message);
      if (message["method"] == "session.resume" && resumeFrame != null) {
        socket.add(resumeFrame);
        continue;
      }
      socket.add(jsonEncode({"jsonrpc": "2.0", "id": message["id"], ..._answer(message: message)}));
      if (message["method"] == "session.resume" && silentResumes > 0) {
        silentResumes--;
        await Completer<void>().future;
      }
      if (message["method"] == "session.interrupt") {
        final params = message["params"] as Map<String, dynamic>;
        if (params["session_id"] case final String id when sessions[id]?.state == "idle") _publishInfo(id);
      }
    }
  }

  Map<String, Object?> _answer({required Map<String, dynamic> message}) {
    if (refusal case final reason?) return _refuse(reason: reason);
    final params = message["params"] as Map<String, dynamic>;
    if (message["method"] == "session.active_list") {
      return {
        "result": {
          "sessions": [
            for (final MapEntry(:key, :value) in sessions.entries)
              {"id": key, "source": "acp", "status": value.state == "running" ? "working" : "idle"},
          ],
        },
      };
    }
    final session = sessions[params["session_id"]];
    if (session == null) return _refuse(reason: "not_found");
    switch (message["method"]) {
      case "session.resume":
        return {
          "result": {
            "session_id": resumedSessionId ?? params["session_id"],
            "subscription_id": "sub-1",
            "running": session.state == "running",
            "execution_generation": session.generation,
            "queue_held": ?queueHeld,
            "messages": [
              {"text": "PRIVATE transcript"},
            ],
          },
        };
      case "session.interrupt":
        if (session.nextTurnStarts) {
          session
            ..nextTurnStarts = false
            ..generation += 1;
        }
        if (params["execution_generation"] != session.generation) return _refuse(reason: "stale_generation");
        final state = session.state;
        if (state == "running" && --session.stopsUntilIdle <= 0) session.state = "idle";
        return {
          "result": {"execution_generation": session.generation, "execution_state": state},
        };
      case "session.detach":
        return {"result": <String, Object>{}};
      case final method:
        throw StateError("unexpected $method");
    }
  }

  static Map<String, Object?> _refuse({required String reason}) => {
    "error": {
      "code": 4001,
      "message": reason,
      "data": {"reason": reason},
    },
  };
}
