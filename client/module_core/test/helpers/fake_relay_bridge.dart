import "dart:async";
import "dart:convert";
import "dart:typed_data";

import "package:cryptography/cryptography.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/capabilities/relay/bridge_key_lookup.dart";
import "package:sesori_dart_core/src/capabilities/relay/in_memory_room_key_record_storage.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_client.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_device_signer.dart";
import "package:sesori_dart_core/src/capabilities/relay/room_key_record_storage.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/api_paths.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/connection_service.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";
import "package:web_socket_channel/web_socket_channel.dart";

final RelayCryptoService _crypto = RelayCryptoService();

/// A bridge on the far side of a fake relay socket, so that a real
/// [RelayClient] and [ConnectionService] carry requests to it. It answers the
/// v2 key exchange with a `ready` signed by its identity, resumes its room
/// key, and answers the health probe itself; [_answer] answers every other
/// request, and a request it returns null for waits, unanswered, until the
/// socket closes.
final class FakeRelayBridge({required final RelayResponse? Function(RelayRequest request) _answer}) {
  final Uint8List _roomKey = Uint8List.fromList(List<int>.generate(32, (index) => index));
  final StreamController<Object?> _fromPhone = StreamController<Object?>.broadcast();
  final StreamController<Object?> _toPhone = StreamController<Object?>.broadcast();
  final StreamController<RelayRequest> _unanswered = StreamController<RelayRequest>.broadcast();

  this {
    _fromPhone.stream.listen((frame) => unawaited(_onFrame(frame)));
  }

  late final SessionEncryptor _encryptor = _crypto.createSessionEncryptor(SecretKey(_roomKey));
  late final Future<FakeBridgeIdentity> _identity = FakeBridgeIdentity.generate(bridgeId: "br_fake");

  /// The requests the bridge leaves unanswered, as they arrive.
  Stream<RelayRequest> get unansweredRequests => _unanswered.stream;

  /// Closes the socket from the relay's side, as a network drop would.
  Future<void> closeSocket() async {
    if (!_toPhone.isClosed) await _toPhone.close();
  }

  /// A [ConnectionService] connected to this bridge through a verified v2
  /// handshake. Its token refresh answers only the first connect, so after a
  /// drop it stays reconnecting.
  Future<ConnectionService> connect() async {
    final identity = await _identity;
    final bridgeKeyLookup = FakeBridgeKeyLookup()..entries[identity.bridgeId] = await identity.directoryEntry();
    final roomKeyStorage = InMemoryRoomKeyRecordStorage();
    final deviceSigner = FakeRelayDeviceSigner();
    final relayClient = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: _crypto,
      roomKeyStorage: roomKeyStorage,
      deviceSigner: deviceSigner,
      bridgeKeyLookup: bridgeKeyLookup,
      authToken: null,
      bridgeId: null,
      channelConnector: (_) => FakeRelayChannel(
        stream: _toPhone.stream,
        sink: FakeRelaySink(controller: _fromPhone),
      ),
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
    );
    final authTokenProvider = MockAuthTokenProvider();
    var tokenRequests = 0;
    when(
      () => authTokenProvider.getFreshAccessToken(minTtl: any(named: "minTtl")),
    ).thenAnswer((_) => tokenRequests++ == 0 ? Future.value("token") : Completer<String?>().future);
    final lifecycleSource = FakeLifecycleSource();
    final authSession = FakeAuthSession(initialState: const AuthState.initial());
    final service = ConnectionService(
      _crypto,
      roomKeyStorage,
      deviceSigner,
      bridgeKeyLookup,
      FakeTargetBridgeStorage(),
      authTokenProvider,
      authSession,
      lifecycleSource,
      MockFailureReporter(),
      relayClientFactory: _SingleRelayClientFactory(client: relayClient),
    );
    addTearDown(() async {
      service.dispose();
      await closeSocket();
      await _unanswered.close();
      await lifecycleSource.close();
      await authSession.dispose();
    });
    expect(await service.connectWithFreshAuthToken(), isTrue);
    return service;
  }

  Future<void> _onFrame(Object? frameBytes) async {
    if (frameBytes is! List<int>) return;
    if (frameBytes.first == RelayProtocol.jsonStartByte) {
      final identity = await _identity;
      final reply = await identity.answer(
        keyExchangeFrame: frameBytes,
        roomKey: _roomKey,
        tamper: null,
        bridgeEphemeral: null,
      );
      if (!_toPhone.isClosed) _toPhone.add(reply);
      return;
    }
    final message = RelayMessage.fromJson(
      jsonDecodeMap(utf8.decode(await unframe(frameBytes, encryptor: _encryptor))),
    );
    final reply = switch (message) {
      RelayResume() => const RelayMessage.resumeAck(),
      RelayRequest(:final id, path: ApiPaths.health) => RelayMessage.response(
        id: id,
        status: 200,
        headers: const {},
        body: jsonEncode(testHealthResponse().toJson()),
      ),
      final RelayRequest request => _answer(request),
      _ => null,
    };
    if (reply == null) {
      if (message is RelayRequest) _unanswered.add(message);
      return;
    }
    final replyFrame = await frame(utf8.encode(jsonEncode(reply.toJson())), encryptor: _encryptor);
    if (!_toPhone.isClosed) _toPhone.add(replyFrame);
  }
}

/// A bridge's Ed25519 identity I_b, answering a phone's v2 `key_exchange`
/// the way the real bridge does.
final class FakeBridgeIdentity({required final String bridgeId, required final SimpleKeyPair keyPair}) {
  static Future<FakeBridgeIdentity> generate({required String bridgeId}) async =>
      FakeBridgeIdentity(bridgeId: bridgeId, keyPair: await _crypto.generateIdentityKeyPair());

  /// I_b in its wire and directory form.
  Future<String> identityKey() async => _crypto.encodeIdentityPublicKey(key: await keyPair.extractPublicKey());

  /// The key directory's entry for this bridge once its key is registered.
  Future<BridgeDirectoryKey> directoryEntry() async =>
      (identityKey: await identityKey(), legacyHandshakeAllowed: false);

  /// The reply to the phone's [keyExchangeFrame]: `E_b ‖ enc(ready)`, the
  /// ready carrying [roomKey] and signed for [bridgeId]. [tamper] changes the
  /// signed ready before it is encrypted; [bridgeEphemeral] is E_b, fresh when
  /// null.
  Future<Uint8List> answer({
    required List<int> keyExchangeFrame,
    required List<int> roomKey,
    required RelayReady Function(RelayReady signed)? tamper,
    required SimpleKeyPair? bridgeEphemeral,
  }) async {
    final exchange = parseKeyExchange(frame: keyExchangeFrame);
    final deviceKey = exchange.deviceKey;
    if (deviceKey == null) throw StateError("The phone sent an unsigned key exchange");
    final phoneEphemeralKey = decodeEphemeralKey(encoded: exchange.publicKey);
    final ephemeral = bridgeEphemeral ?? await _crypto.generateKeyPair();
    final bridgeEphemeralKey = await ephemeral.extractPublicKey();
    final signed = RelayReady(
      publicKey: await _crypto.encodePublicKey(bridgeEphemeralKey),
      roomKey: base64Url.encode(roomKey),
      bridgeId: bridgeId,
      identityKey: await identityKey(),
      signature: await _crypto.signBridgeReady(
        identityKeyPair: keyPair,
        phoneEphemeralKey: phoneEphemeralKey,
        bridgeEphemeralKey: bridgeEphemeralKey,
        deviceKey: _crypto.decodeIdentityPublicKey(encoded: deviceKey),
        bridgeId: bridgeId,
      ),
    );
    return await encryptReady(
      phoneEphemeralKey: phoneEphemeralKey,
      bridgeEphemeral: ephemeral,
      ready: tamper == null ? signed : tamper(signed),
    );
  }
}

/// A v1.16 bridge's reply to [keyExchangeFrame]: an unsigned `ready`.
Future<Uint8List> legacyReadyAnswer({required List<int> keyExchangeFrame, required List<int> roomKey}) async {
  final exchange = parseKeyExchange(frame: keyExchangeFrame);
  final bridgeEphemeral = await _crypto.generateKeyPair();
  return await encryptReady(
    phoneEphemeralKey: decodeEphemeralKey(encoded: exchange.publicKey),
    bridgeEphemeral: bridgeEphemeral,
    ready: RelayReady(
      publicKey: await _crypto.encodePublicKey(await bridgeEphemeral.extractPublicKey()),
      roomKey: base64Url.encode(roomKey),
      bridgeId: null,
      identityKey: null,
      signature: null,
    ),
  );
}

/// `E_b ‖ enc_{HKDF(DH(E_b, E_p))}(ready)`, framed as a bridge frames it.
Future<Uint8List> encryptReady({
  required SimplePublicKey phoneEphemeralKey,
  required SimpleKeyPair bridgeEphemeral,
  required RelayMessage ready,
}) async {
  final sharedSecret = await _crypto.deriveSharedSecret(bridgeEphemeral, peerPublicKey: phoneEphemeralKey);
  final encryptor = _crypto.createSessionEncryptor(await _crypto.deriveEncryptionKey(sharedSecret));
  final encrypted = await frame(utf8.encode(jsonEncode(ready.toJson())), encryptor: encryptor);
  return Uint8List.fromList([...(await bridgeEphemeral.extractPublicKey()).bytes, ...encrypted]);
}

/// The phone's plaintext `key_exchange` frame.
RelayKeyExchange parseKeyExchange({required List<int> frame}) => switch (RelayMessage.fromJson(
  jsonDecodeMap(utf8.decode(frame)),
)) {
  final RelayKeyExchange exchange => exchange,
  final other => throw StateError("Expected key_exchange, got ${other.runtimeType.toString()}"),
};

/// An X25519 key as `key_exchange` and `ready` carry it (base64url).
SimplePublicKey decodeEphemeralKey({required String encoded}) =>
    _crypto.decodePublicKeyFromBytes(Uint8List.fromList(base64Url.decode(base64Url.normalize(encoded))));

/// Signs with a real Ed25519 device key, like an enrolled app install.
/// [forcedEnrollments] records each call's `forceEnrollment`; while
/// [enrollmentFailure] is set, signing throws it as a failed enrollment does.
final class FakeRelayDeviceSigner() implements RelayDeviceSigner {
  late final Future<SimpleKeyPair> _keyPair = _crypto.generateIdentityKeyPair();
  final List<bool> forcedEnrollments = [];
  Object? enrollmentFailure;

  @override
  Future<void> forgetDeviceKey() async {}

  @override
  Future<({SimplePublicKey deviceKey, String signature})> signKeyExchange({
    required SimplePublicKey phoneEphemeralKey,
    required bool forceEnrollment,
  }) async {
    forcedEnrollments.add(forceEnrollment);
    if (enrollmentFailure case final failure?) throw failure;
    final keyPair = await _keyPair;
    return (
      deviceKey: await keyPair.extractPublicKey(),
      signature: await _crypto.signPhoneKeyExchange(deviceKeyPair: keyPair, phoneEphemeralKey: phoneEphemeralKey),
    );
  }
}

/// A key directory held in [entries]. A bridge it does not list, or any
/// bridge while [unavailable], fails the lookup like the real one.
final class FakeBridgeKeyLookup() implements BridgeKeyLookup {
  final Map<String, BridgeDirectoryKey> entries = {};
  bool unavailable = false;
  int lookups = 0;

  /// When set, lookups answer only once it completes.
  Completer<void>? answerGate;

  @override
  Future<BridgeDirectoryKey> lookup({required String bridgeId}) async {
    lookups++;
    await answerGate?.future;
    final entry = entries[bridgeId];
    if (unavailable || entry == null) {
      throw BridgeKeyLookupException(message: "No directory entry for $bridgeId", innerError: null);
    }
    return entry;
  }
}

class _SingleRelayClientFactory({required final RelayClient _client}) extends RelayClientFactory {
  @override
  RelayClient call({
    required String relayUrl,
    required RelayCryptoService cryptoService,
    required RoomKeyRecordStorage roomKeyStorage,
    required RelayDeviceSigner deviceSigner,
    required BridgeKeyLookup bridgeKeyLookup,
    required String? authToken,
    required String? bridgeId,
  }) => _client;
}

/// A relay socket whose two directions are streams the test controls.
class FakeRelayChannel({@override required final Stream<dynamic> stream, @override required final WebSocketSink sink})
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

class FakeRelaySink({required final StreamController<Object?> _controller}) implements WebSocketSink {
  @override
  void add(Object? data) => _controller.add(data);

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
