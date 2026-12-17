import "dart:async";
import "dart:io";

import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";
import "package:web_socket_channel/web_socket_channel.dart";

import "../../helpers/fake_relay_bridge.dart";

/// Holds every room key read until [gate] completes.
class _GatedRoomKeyStorage() extends InMemoryRoomKeyRecordStorage {
  final Completer<void> gate = Completer<void>();
  final Completer<void> readStarted = Completer<void>();

  @override
  Future<RoomKeyRecord?> read({required String bridgeId}) async {
    readStarted.complete();
    await gate.future;
    return await super.read(bridgeId: bridgeId);
  }
}

void main() {
  test("failed WebSocket handshake does not escape as an uncaught async error", () async {
    final client = RelayClient(
      relayUrl: "wss://127.0.0.1:0",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: InMemoryRoomKeyRecordStorage(),
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      bridgeId: null,
    );
    final uncaughtErrors = <Object>[];

    await runZonedGuarded(
      () async {
        await expectLater(client.connect(), throwsA(isA<WebSocketChannelException>()));
        await client.disconnect();
        await Future<void>.delayed(Duration.zero);
      },
      (error, stackTrace) => uncaughtErrors.add(error),
    );

    expect(uncaughtErrors, isEmpty);
  });

  test("a socket closing while connect reads the room key fails connect without an uncaught error", () async {
    final toPhone = StreamController<Object?>();
    final fromPhone = StreamController<Object?>.broadcast();
    final storage = _GatedRoomKeyStorage();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: storage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      bridgeId: "br_target",
      channelConnector: (_) => FakeRelayChannel(
        stream: toPhone.stream,
        sink: FakeRelaySink(controller: fromPhone),
      ),
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
    );
    final uncaughtErrors = <Object>[];

    await runZonedGuarded(
      () async {
        final connecting = client.connect();
        await storage.readStarted.future;
        // The socket closes before the key exchange, failing the handshake
        // completer while nothing awaits it yet.
        await toPhone.close();
        await Future<void>.delayed(Duration.zero);
        storage.gate.complete();
        await expectLater(connecting, throwsA(isA<StateError>()));
        await client.disconnect();
        await Future<void>.delayed(Duration.zero);
      },
      (error, stackTrace) => uncaughtErrors.add(error),
    );

    expect(uncaughtErrors, isEmpty);
    expect(client.isConnected, isFalse);
  });

  test("disconnect during a stalled WebSocket upgrade does not leave connect pending", () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final acceptedSocket = Completer<Socket>();
    final serverSubscription = server.listen((socket) {
      if (acceptedSocket.isCompleted) {
        socket.destroy();
      } else {
        acceptedSocket.complete(socket);
      }
    });
    final client = RelayClient(
      relayUrl: "wss://127.0.0.1:${server.port}",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: InMemoryRoomKeyRecordStorage(),
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      bridgeId: null,
    );
    final connectFuture = client.connect();
    final socket = await acceptedSocket.future.timeout(const Duration(seconds: 2));

    try {
      await client.disconnect().timeout(const Duration(seconds: 4));
      socket.destroy();
      await connectFuture.timeout(const Duration(seconds: 2));
    } finally {
      socket.destroy();
      await serverSubscription.cancel();
      await server.close();
      await connectFuture.catchError((Object _) {}).timeout(const Duration(seconds: 2), onTimeout: () {});
    }
  });
}
