import "dart:async";
import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/client/relay_http_client.dart";
import "../capabilities/relay/relay_client.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../capabilities/server_connection/server_connection_config.dart";
import "test_helpers.dart";

class _MockRelayClient() extends Mock implements RelayClient;

/// Two computers behind one connection, first on "a". It answers what
/// [answers] holds, by method and path, on both, and records what each got.
class TwoComputers() {
  final MockConnectionService connection = MockConnectionService();
  final BehaviorSubject<ConnectionStatus> _status = BehaviorSubject.seeded(_connectedTo(bridgeId: "a"));
  final StreamController<SseEvent> _events = StreamController<SseEvent>.broadcast();
  final Map<String, FutureOr<({int status, Map<String, dynamic> body})> Function()> answers = {};

  /// "METHOD path" of every change each computer received.
  final Map<String, List<String>> changes = {"a": [], "b": []};
  late final RelayHttpApiClient client = RelayHttpApiClient(connection);

  this {
    registerFallbackValue(const RelayRequest(id: "", method: "GET", path: "/", headers: {}, body: null));
    registerFallbackValue(Duration.zero);
    final clients = {for (final id in changes.keys) id: _clientOf(bridgeId: id)};
    when(() => connection.status).thenAnswer((_) => _status.stream);
    when(() => connection.currentStatus).thenAnswer((_) => _status.value);
    when(() => connection.events).thenAnswer((_) => _events.stream);
    when(() => connection.relayClient).thenAnswer((_) => clients[_status.value.targetBridgeId]);
  }

  static ConnectionStatus _connectedTo({required String bridgeId}) => ConnectionStatus.connected(
    config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: bridgeId),
    health: const HealthResponse(healthy: true, version: "2.0.1", filesystemAccessDegraded: false),
  );

  void switchToA() => _status.add(_connectedTo(bridgeId: "a"));
  void switchToB() => _status.add(_connectedTo(bridgeId: "b"));

  RelayClient _clientOf({required String bridgeId}) {
    final client = _MockRelayClient();
    when(() => client.isConnected).thenReturn(true);
    when(
      () => client.sendRequest(
        request: any(named: "request"),
        timeout: any(named: "timeout"),
      ),
    ).thenAnswer((call) async {
      final request = call.namedArguments[#request];
      if (request is! RelayRequest) throw StateError("not a request: $request");
      final key = "${request.method} ${Uri.parse(request.path).path}";
      if (request.method != "GET") changes[bridgeId]?.add(key);
      final answer = answers[key];
      final (:status, :body) = answer == null ? (status: 200, body: const <String, dynamic>{}) : await answer();
      return RelayResponse(id: request.id, status: status, headers: const {}, body: jsonEncode(body));
    });
    return client;
  }

  /// Waits for nothing: a widget test's listeners end only in its own zone.
  void dispose() {
    unawaited(_status.close());
    unawaited(_events.close());
  }
}
