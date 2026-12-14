import "dart:async";
import "dart:convert";
import "dart:io";
import "dart:math";
import "dart:typed_data";

import "package:cryptography/cryptography.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/src/utils/bounded_json_encoder.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";
import "package:web_socket_channel/web_socket_channel.dart";

class MockRoomKeyRecordStorage() extends Mock implements RoomKeyRecordStorage;

Uint8List _currentFrame({required StreamIterator<Object?> outgoing}) => switch (outgoing.current) {
  final List<int> bytes => Uint8List.fromList(bytes),
  final other => fail("expected a binary frame, got ${other.runtimeType.toString()}"),
};

const _bridgeId = "br_test1234";

RoomKeyRecord _record({required List<int> roomKey}) =>
    RoomKeyRecord(bridgeId: _bridgeId, identityKey: "fixture-identity-key", roomKey: base64Url.encode(roomKey));

void main() {
  setUpAll(() => registerFallbackValue(_record(roomKey: List<int>.filled(32, 0))));

  test("disconnect closes an active SSE stream without encryption errors", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });
    final resumeReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await resumeReady.timeout(const Duration(seconds: 1)), isTrue);
    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    socket.serverSink.add(
      await frame(utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())), encryptor: encryptor),
    );
    await connectFuture.timeout(const Duration(seconds: 1));
    final sseClosed = client.subscribeSse("/event").drain<void>();
    expect(await outgoing.moveNext().timeout(const Duration(seconds: 1)), isTrue);

    final socketClosed = outgoing.moveNext();
    final logs = <String>[];
    await runZoned(
      client.disconnect,
      zoneSpecification: ZoneSpecification(print: (_, _, _, line) => logs.add(line)),
    );
    await sseClosed.timeout(const Duration(seconds: 1));
    expect(await socketClosed.timeout(const Duration(seconds: 1)), isFalse);
    expect(client.connectionState, RelayClientConnectionState.disconnected);
    expect(logs, isEmpty);
  });

  test("replays resume when the bridge reconnects during handshake", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });

    final firstFrameReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await firstFrameReady.timeout(const Duration(seconds: 1)), isTrue);
    final firstFrame = _currentFrame(outgoing: outgoing);

    // An older relay names no bridge; a newer relay adds the bridge id.
    socket.serverSink.add('{"type":"bridge_connected"}');
    await Future<void>.delayed(Duration.zero);

    final replayReady = outgoing.moveNext();
    socket.serverSink.add('{"type":"bridge_connected","bridgeId":"br_test1234"}');
    expect(await replayReady.timeout(const Duration(seconds: 1)), isTrue);
    final replayedFrame = _currentFrame(outgoing: outgoing);
    expect(replayedFrame, firstFrame);

    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    final resumeAck = await frame(
      utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())),
      encryptor: encryptor,
    );
    socket.serverSink.add(resumeAck);

    await connectFuture.timeout(const Duration(seconds: 1));
    expect(client.isConnected, isTrue);
    expect(client.didResume, isTrue);
    verifyNever(() => roomKeyStorage.write(record: any(named: "record")));
  });

  test("surfaces presence notices for any of the account's bridges", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });
    final resumeReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await resumeReady.timeout(const Duration(seconds: 1)), isTrue);
    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    socket.serverSink.add(
      await frame(utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())), encryptor: encryptor),
    );
    await connectFuture.timeout(const Duration(seconds: 1));

    final presence = client.bridgePresence.first;
    socket.serverSink.add('{"type":"bridge_presence","bridgeId":"br_other5678","online":false}');

    expect(
      await presence.timeout(const Duration(seconds: 1)),
      const BridgePresenceMessage(bridgeId: "br_other5678", online: false),
    );
  });

  test("request envelope bounded encoding preserves exact bytes and yields", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    var yields = 0;
    final serializationStarted = Completer<void>();
    final serializationGate = Completer<void>();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: BoundedJsonEncoder(
        chunkSize: 16,
        yieldTurn: () async {
          yields++;
          if (!serializationStarted.isCompleted) {
            serializationStarted.complete();
            await serializationGate.future;
          }
        },
      ),
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });
    final resumeReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await resumeReady.timeout(const Duration(seconds: 1)), isTrue);
    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    socket.serverSink.add(
      await frame(utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())), encryptor: encryptor),
    );
    await connectFuture.timeout(const Duration(seconds: 1));
    const request = RelayRequest(
      id: "request-1",
      method: "POST",
      path: "/session/create",
      headers: {"content-type": "application/json"},
      body: '{"parts":[{"base64":"AQIDBAUGBwg="}]}',
    );
    final expected = utf8.encode(jsonEncode(request.toJson()));

    final frameReady = outgoing.moveNext();
    final responseFuture = client.sendRequest(request: request, timeout: const Duration(seconds: 1));
    await serializationStarted.future;
    expect(client.pendingRequestCount, 0);
    serializationGate.complete();
    expect(await frameReady.timeout(const Duration(seconds: 1)), isTrue);
    final plaintext = await unframe(_currentFrame(outgoing: outgoing), encryptor: encryptor);
    expect(plaintext, expected);
    expect(yields, (expected.length - 1) ~/ 16);
    socket.serverSink.add(
      await frame(
        utf8.encode(
          jsonEncode(
            const RelayMessage.response(
              id: "request-1",
              status: 200,
              headers: <String, String>{},
              body: "{}",
            ).toJson(),
          ),
        ),
        encryptor: encryptor,
      ),
    );
    await responseFuture;
  });

  test("decodes deflated and plain responses, small inline and large in the background", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });
    final resumeReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await resumeReady.timeout(const Duration(seconds: 1)), isTrue);
    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    socket.serverSink.add(
      await frame(utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())), encryptor: encryptor),
    );
    await connectFuture.timeout(const Duration(seconds: 1));

    final random = Random(7);
    for (final (:text, :large) in [
      (text: "repeated transcript text " * 50, large: false),
      // Random letters barely compress.
      (text: String.fromCharCodes(List<int>.generate(300 * 1024, (_) => 0x61 + random.nextInt(26))), large: true),
      // 2 MB of one repeated phrase deflates to a few KB.
      (text: "repeated transcript text " * 80000, large: true),
    ]) {
      for (final deflated in [true, false]) {
        final request = RelayRequest(
          id: "request-$deflated-${text.length}",
          method: "GET",
          path: "/sessions",
          headers: const {},
          body: null,
          acceptsDeflatedResponse: deflated,
        );
        final response = RelayResponse(
          id: request.id,
          status: 200,
          headers: const {},
          body: '{"messages":["$text"]}',
        );
        final json = utf8.encode(jsonEncode(response.toJson()));
        final plaintext = deflated
            ? [RelayProtocol.deflatedPlaintextMarker, ...ZLibEncoder(raw: true).convert(json)]
            : json;
        final reason = "deflated=$deflated plaintext=${plaintext.length} bytes";
        expect(relayPlaintextDecodesInBackground(plaintext: plaintext), large, reason: reason);

        final requestSent = outgoing.moveNext();
        final responseFuture = client.sendRequest(request: request, timeout: const Duration(seconds: 1));
        expect(await requestSent.timeout(const Duration(seconds: 1)), isTrue);
        socket.serverSink.add(await frame(plaintext, encryptor: encryptor));

        expect(await responseFuture, response, reason: reason);
      }
    }
  });

  test("request prepared before socket disconnect is not dispatched", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    final serializationStarted = Completer<void>();
    final serializationGate = Completer<void>();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: BoundedJsonEncoder(
        chunkSize: 8,
        yieldTurn: () async {
          if (!serializationStarted.isCompleted) {
            serializationStarted.complete();
            await serializationGate.future;
          }
        },
      ),
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      if (!serializationGate.isCompleted) serializationGate.complete();
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });
    final resumeReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await resumeReady.timeout(const Duration(seconds: 1)), isTrue);
    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    socket.serverSink.add(
      await frame(utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())), encryptor: encryptor),
    );
    await connectFuture.timeout(const Duration(seconds: 1));
    const request = RelayRequest(
      id: "disconnected-request",
      method: "POST",
      path: "/session/create",
      headers: {"content-type": "application/json"},
      body: "abcdefghijklmnopqrstuvwxyz",
    );

    final responseFuture = client.sendRequest(request: request, timeout: const Duration(seconds: 1));
    await serializationStarted.future;
    await socket.closeServer();
    serializationGate.complete();

    await expectLater(
      responseFuture,
      throwsA(isA<StateError>()),
    );
    expect(client.pendingRequestCount, 0);
    expect(await outgoing.moveNext(), isFalse);
  });

  test("request envelope reports exact bytes through reduced max seam", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    const request = RelayRequest(
      id: "max-request",
      method: "POST",
      path: "/session/create",
      headers: {"content-type": "application/json"},
      body: "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz",
    );
    final expectedBytes = utf8.encode(jsonEncode(request.toJson()));
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: BoundedJsonEncoder(chunkSize: 8, yieldTurn: () async {}),
      maxPlaintextMessageBytes: expectedBytes.length - 1,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });
    final resumeReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await resumeReady.timeout(const Duration(seconds: 1)), isTrue);
    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    socket.serverSink.add(
      await frame(utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())), encryptor: encryptor),
    );
    await connectFuture.timeout(const Duration(seconds: 1));

    await expectLater(
      client.sendRequest(request: request, timeout: const Duration(seconds: 1)),
      throwsA(
        isA<RelayMessageTooLargeException>()
            .having((error) => error.plaintextBytes, "plaintextBytes", expectedBytes.length)
            .having((error) => error.maxPlaintextBytes, "maxPlaintextBytes", expectedBytes.length - 1),
      ),
    );
  });

  test("SSE subscription asks for stored attachment references and deflated events", () async {
    final roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
    final roomKeyStorage = MockRoomKeyRecordStorage();
    when(() => roomKeyStorage.read(bridgeId: _bridgeId)).thenAnswer((_) async => _record(roomKey: roomKey));
    final socket = _FakeWebSocket();
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: RelayCryptoService(),
      roomKeyStorage: roomKeyStorage,
      deviceSigner: MockRelayDeviceSigner(),
      bridgeKeyLookup: MockBridgeKeyLookup(),
      authToken: null,
      channelConnector: (_) => socket.channel,
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
      bridgeId: _bridgeId,
    );
    final outgoing = StreamIterator<Object?>(socket.outgoing);
    addTearDown(() async {
      await outgoing.cancel();
      await client.disconnect();
      await socket.close();
    });

    final resumeReady = outgoing.moveNext();
    final connectFuture = client.connect();
    expect(await resumeReady.timeout(const Duration(seconds: 1)), isTrue);
    final encryptor = RelayCryptoService().createSessionEncryptor(SecretKey(roomKey));
    socket.serverSink.add(
      await frame(utf8.encode(jsonEncode(const RelayMessage.resumeAck().toJson())), encryptor: encryptor),
    );
    await connectFuture.timeout(const Duration(seconds: 1));

    final events = StreamIterator<RelaySseEvent>(client.subscribeSse("/event"));
    addTearDown(events.cancel);
    expect(await outgoing.moveNext().timeout(const Duration(seconds: 1)), isTrue);
    final payload = await unframe(_currentFrame(outgoing: outgoing), encryptor: encryptor);
    final message = RelayMessage.fromJson(jsonDecode(utf8.decode(payload)) as Map<String, dynamic>);

    expect(
      message,
      const RelayMessage.sseSubscribe(
        path: "/event",
        attachmentDelivery: MessageAttachmentDelivery.storedReference,
        acceptsDeflatedEvents: true,
      ),
    );

    const event = RelaySseEvent(data: '{"payload":{"type":"server.heartbeat","properties":{}}}');
    final eventJson = utf8.encode(jsonEncode(event.toJson()));
    socket.serverSink.add(
      await frame([
        RelayProtocol.deflatedPlaintextMarker,
        ...ZLibEncoder(raw: true).convert(eventJson),
      ], encryptor: encryptor),
    );
    expect(await events.moveNext().timeout(const Duration(seconds: 1)), isTrue);
    expect(events.current, event);

    final uncaughtErrors = <Object>[];
    await runZonedGuarded(
      () async {
        socket.failSends();
        client.subscribeSse("/replacement");
        await Future<void>.delayed(const Duration(milliseconds: 50));
      },
      (error, _) => uncaughtErrors.add(error),
    );
    expect(uncaughtErrors, isEmpty);
  });
}

class _FakeWebSocket() {
  this
    : _clientToServer = StreamController<Object?>.broadcast(), _serverToClient = StreamController<Object?>.broadcast() {
    channel = _StubChannel(
      stream: _serverToClient.stream,
      sink: _SinkAdapter(_clientToServer, shouldFail: () => _failSends),
    );
  }

  final StreamController<Object?> _clientToServer;
  final StreamController<Object?> _serverToClient;
  bool _failSends = false;
  late final WebSocketChannel channel;

  Stream<Object?> get outgoing => _clientToServer.stream;
  Sink<Object?> get serverSink => _serverToClient.sink;

  void failSends() {
    _failSends = true;
  }

  Future<void> closeServer() async {
    if (!_serverToClient.isClosed) await _serverToClient.close();
  }

  Future<void> close() async {
    await closeServer();
    if (!_clientToServer.isClosed) await _clientToServer.close();
  }
}

class _StubChannel({@override required final Stream<dynamic> stream, @override required final WebSocketSink sink})
    implements WebSocketChannel {
  @override
  int? get closeCode => null;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SinkAdapter(
  final StreamController<Object?> _controller, {
  required final bool Function() shouldFail,
}) implements WebSocketSink {
  @override
  void add(Object? data) {
    if (shouldFail()) throw StateError("socket disconnected");
    _controller.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) => _controller.addError(error, stackTrace);

  @override
  Future<void> addStream(Stream<Object?> stream) => _controller.addStream(stream);

  @override
  Future<void> close([int? closeCode, String? closeReason]) async {
    if (!_controller.isClosed) await _controller.close();
  }

  @override
  Future<void> get done => _controller.done;
}
