import "dart:async";
import "dart:convert";

import "package:cryptography/cryptography.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_relay_bridge.dart";

final RelayCryptoService _crypto = RelayCryptoService();
const String _target = "br_target";
final List<int> _roomKey = List<int>.generate(32, (index) => index);
final List<int> _oldRoomKey = List<int>.generate(32, (index) => 100 + index);

/// Answers each binary frame the phone sends; null sends nothing back.
typedef _Responder = Future<List<int>?> Function(List<int> frame);

/// A relay socket whose far side is [_Responder], with the app's key stores.
final class _Relay() {
  final StreamController<Object?> _toPhone = StreamController<Object?>.broadcast();
  final StreamController<Object?> _fromPhone = StreamController<Object?>.broadcast();
  final InMemoryRoomKeyRecordStorage storage = InMemoryRoomKeyRecordStorage();
  final FakeBridgeKeyLookup directory = FakeBridgeKeyLookup();
  final FakeRelayDeviceSigner signer = FakeRelayDeviceSigner();
  final List<List<int>> framesFromPhone = [];

  RelayClient client({required String? bridgeId, required _Responder respond}) {
    _fromPhone.stream.listen((frame) async {
      if (frame is! List<int>) return;
      framesFromPhone.add(frame);
      final reply = await respond(frame);
      if (reply != null && !_toPhone.isClosed) _toPhone.add(reply);
    });
    final client = RelayClient.withChannelConnector(
      relayUrl: "relay.example.com",
      cryptoService: _crypto,
      roomKeyStorage: storage,
      deviceSigner: signer,
      bridgeKeyLookup: directory,
      authToken: null,
      bridgeId: bridgeId,
      channelConnector: (_) => FakeRelayChannel(
        stream: _toPhone.stream,
        sink: FakeRelaySink(controller: _fromPhone),
      ),
      boundedJsonEncoder: null,
      maxPlaintextMessageBytes: RelayProtocol.maxPlaintextMessageBytes,
    );
    addTearDown(() async {
      await client.disconnect();
      await _toPhone.close();
    });
    return client;
  }
}

bool _isKeyExchange(List<int> frame) => frame.first == RelayProtocol.jsonStartByte;

List<int> _plaintext(RelayMessage message) => utf8.encode(jsonEncode(message.toJson()));

Future<List<int>> _resumeAck({required List<int> roomKey}) =>
    frame(_plaintext(const RelayMessage.resumeAck()), encryptor: _crypto.createSessionEncryptor(SecretKey(roomKey)));

/// A bridge that signs its `ready` with [identity]; [onResume] answers a resume.
_Responder _signingBridge({
  required FakeBridgeIdentity identity,
  required Future<List<int>?> Function()? onResume,
  required RelayReady Function(RelayReady signed)? tamper,
}) => (frame) async {
  if (_isKeyExchange(frame)) {
    return await identity.answer(keyExchangeFrame: frame, roomKey: _roomKey, tamper: tamper, bridgeEphemeral: null);
  }
  return onResume == null ? null : await onResume();
};

/// A v1.16 bridge: it answers a resume with rekey_required and a key exchange
/// with an unsigned `ready`.
Future<List<int>?> _legacyBridge(List<int> frame) async => _isKeyExchange(frame)
    ? await legacyReadyAnswer(keyExchangeFrame: frame, roomKey: _roomKey)
    : _plaintext(const RelayMessage.rekeyRequired());

Matcher _refused(RelayHandshakeRefusal refusal) =>
    throwsA(isA<RelayHandshakeRefusedException>().having((error) => error.refusal, "refusal", refusal));

void main() {
  late _Relay relay;
  late FakeBridgeIdentity identity;

  setUp(() async {
    relay = _Relay();
    identity = await FakeBridgeIdentity.generate(bridgeId: _target);
    relay.directory.entries[_target] = await identity.directoryEntry();
  });

  Future<RoomKeyRecord> storeRecord({required String bridgeId, required List<int> roomKey}) async {
    final record = RoomKeyRecord(
      bridgeId: bridgeId,
      identityKey: await identity.identityKey(),
      roomKey: base64Url.encode(roomKey),
    );
    await relay.storage.write(record: record);
    return record;
  }

  group("a signed ready", () {
    test("is verified against the fresh directory and stored for its bridge", () async {
      final client = relay.client(
        bridgeId: null,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      await client.connect();

      expect(client.isConnected, isTrue);
      expect(client.verifiedBridgeId, _target);
      expect(relay.directory.lookups, 1);
      final record = await relay.storage.read(bridgeId: _target);
      expect(record?.identityKey, await identity.identityKey());
      expect(record?.roomKey, base64Url.encode(_roomKey));
      // The key exchange is signed by the device key it names.
      final exchange = parseKeyExchange(frame: relay.framesFromPhone.single);
      final deviceKey = exchange.deviceKey;
      final signature = exchange.signature;
      if (deviceKey == null || signature == null) fail("unsigned key exchange");
      expect(
        await _crypto.verifyPhoneKeyExchange(
          deviceKey: _crypto.decodeIdentityPublicKey(encoded: deviceKey),
          phoneEphemeralKey: decodeEphemeralKey(encoded: exchange.publicKey),
          signature: signature,
        ),
        isTrue,
      );
    });

    test("keeps the malformed identity key's parsing error as the refusal's inner error", () async {
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(
          identity: identity,
          onResume: null,
          tamper: (signed) => signed.copyWith(identityKey: "not base64"),
        ),
      );

      await expectLater(
        client.connect(),
        throwsA(
          isA<RelayHandshakeRefusedException>().having(
            (error) => error.innerError,
            "innerError",
            isA<FormatException>(),
          ),
        ),
      );
    });

    test("stores no record when the client is disconnected while the directory answers", () async {
      final gate = Completer<void>();
      relay.directory.answerGate = gate;
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      final connecting = client.connect();
      while (relay.directory.lookups == 0) {
        await Future<void>.delayed(Duration.zero);
      }
      await client.disconnect();
      gate.complete();
      await connecting.catchError((Object _) {});

      expect(client.isConnected, isFalse);
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("is refused when its signature does not verify", () async {
      final other = await FakeBridgeIdentity.generate(bridgeId: _target);
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(
          identity: other,
          onResume: null,
          // Signed by another key, but claiming the listed identity key.
          tamper: (signed) => signed.copyWith(identityKey: relay.directory.entries[_target]?.identityKey),
        ),
      );

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.secureConnectionRefused));
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("is refused when it names another bridge than the pinned target", () async {
      final other = await FakeBridgeIdentity.generate(bridgeId: "br_other");
      relay.directory.entries["br_other"] = await other.directoryEntry();
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(identity: other, onResume: null, tamper: null),
      );

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.secureConnectionRefused));
      expect(await relay.storage.read(bridgeId: "br_other"), isNull);
      expect(relay.directory.lookups, 0);
    });

    test("is refused when it names another E_b than the one used", () async {
      final otherEphemeral = await _crypto.encodePublicKey(await (await _crypto.generateKeyPair()).extractPublicKey());
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(
          identity: identity,
          onResume: null,
          tamper: (signed) => signed.copyWith(publicKey: otherEphemeral),
        ),
      );

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.secureConnectionRefused));
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("is refused when the relay swaps the ephemeral keys in the middle", () async {
      // The relay runs its own key exchange with the bridge, then re-encrypts
      // the bridge's signed ready to the phone under its own E_b.
      final client = relay.client(
        bridgeId: _target,
        respond: (frame) async {
          if (!_isKeyExchange(frame)) return null;
          final exchange = parseKeyExchange(frame: frame);
          final relayEphemeral = await _crypto.generateKeyPair();
          final towardsBridge = exchange.copyWith(
            publicKey: await _crypto.encodePublicKey(await relayEphemeral.extractPublicKey()),
          );
          final bridgeReply = await identity.answer(
            keyExchangeFrame: _plaintext(towardsBridge),
            roomKey: _roomKey,
            tamper: null,
            bridgeEphemeral: null,
          );
          final bridgeEphemeralKey = _crypto.decodePublicKeyFromBytes(bridgeReply.sublist(0, 32));
          final secret = await _crypto.deriveSharedSecret(relayEphemeral, peerPublicKey: bridgeEphemeralKey);
          final towardsRelay = _crypto.createSessionEncryptor(await _crypto.deriveEncryptionKey(secret));
          final ready = RelayMessage.fromJson(
            jsonDecodeMap(utf8.decode(await unframe(bridgeReply.sublist(32), encryptor: towardsRelay))),
          );
          final relayToPhone = await _crypto.generateKeyPair();
          return await encryptReady(
            phoneEphemeralKey: decodeEphemeralKey(encoded: exchange.publicKey),
            bridgeEphemeral: relayToPhone,
            ready: switch (ready) {
              final RelayReady signed => signed.copyWith(
                publicKey: await _crypto.encodePublicKey(await relayToPhone.extractPublicKey()),
              ),
              _ => fail("expected ready"),
            },
          );
        },
      );

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.secureConnectionRefused));
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("is refused when the directory lists another identity key", () async {
      final other = await FakeBridgeIdentity.generate(bridgeId: _target);
      relay.directory.entries[_target] = await other.directoryEntry();
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.secureConnectionRefused));
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("from a changed key the directory lists is accepted silently after rekey_required", () async {
      await storeRecord(bridgeId: _target, roomKey: _oldRoomKey);
      final reinstalled = await FakeBridgeIdentity.generate(bridgeId: _target);
      relay.directory.entries[_target] = await reinstalled.directoryEntry();
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(
          identity: reinstalled,
          onResume: () async => _plaintext(const RelayMessage.rekeyRequired()),
          tamper: null,
        ),
      );

      await client.connect();

      expect(client.isConnected, isTrue);
      final record = await relay.storage.read(bridgeId: _target);
      expect(record?.identityKey, await reinstalled.identityKey());
      expect(record?.roomKey, base64Url.encode(_roomKey));
    });

    test("whose bridge the directory does not list yet is used for a pinned legacy-allowed session only", () async {
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: true);
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      await client.connect();

      expect(client.isConnected, isTrue);
      expect(client.verifiedBridgeId, isNull);
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("whose key the directory does not list yet stays retryable when the app holds a record for it", () async {
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: true);
      final record = await storeRecord(bridgeId: _target, roomKey: _oldRoomKey);
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(
          identity: identity,
          onResume: () async => _plaintext(const RelayMessage.rekeyRequired()),
          tamper: null,
        ),
      );

      await expectLater(client.connect(), throwsA(isA<BridgeKeyLookupException>()));
      expect(client.isConnected, isFalse);
      expect(await relay.storage.read(bridgeId: _target), record);
    });

    test("whose bridge the directory lists keyless without legacy stays retryable and unused", () async {
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: false);
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      await expectLater(client.connect(), throwsA(isA<BridgeKeyLookupException>()));
      expect(client.isConnected, isFalse);
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("whose key the directory does not list yet stays retryable and unused on an unpinned connection", () async {
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: true);
      final client = relay.client(
        bridgeId: null,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      await expectLater(client.connect(), throwsA(isA<BridgeKeyLookupException>()));
      expect(client.isConnected, isFalse);
      expect(client.verifiedBridgeId, isNull);
    });

    test("is not trusted when the directory lookup fails, and the error stays retryable", () async {
      relay.directory.unavailable = true;
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      await expectLater(client.connect(), throwsA(isA<BridgeKeyLookupException>()));
      expect(client.isConnected, isFalse);
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("whose E_b starts with '{' is read as E_b, not as a rejection", () async {
      var ephemeral = await _crypto.generateKeyPair();
      while ((await ephemeral.extractPublicKey()).bytes.first != RelayProtocol.jsonStartByte) {
        ephemeral = await _crypto.generateKeyPair();
      }
      final client = relay.client(
        bridgeId: _target,
        respond: (frame) async => await identity.answer(
          keyExchangeFrame: frame,
          roomKey: _roomKey,
          tamper: null,
          bridgeEphemeral: ephemeral,
        ),
      );

      await client.connect();

      expect(client.verifiedBridgeId, _target);
    });
  });

  group("an unsigned ready", () {
    test("from a pinned keyless legacy-allowed bridge is used for this session only", () async {
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: true);
      final client = relay.client(bridgeId: _target, respond: _legacyBridge);

      await client.connect();

      expect(client.isConnected, isTrue);
      expect(client.verifiedBridgeId, isNull);
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("is refused for a bridge with a key in the fresh directory", () async {
      // Whatever an earlier bridge list said, the handshake asks the directory again.
      final client = relay.client(bridgeId: _target, respond: _legacyBridge);

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.computerNeedsUpdate));
      expect(relay.directory.lookups, 1);
      expect(await relay.storage.read(bridgeId: _target), isNull);
    });

    test("is refused for a bridge with a local record, even after a forged rekey_required", () async {
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: true);
      final record = await storeRecord(bridgeId: _target, roomKey: _oldRoomKey);
      final client = relay.client(bridgeId: _target, respond: _legacyBridge);

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.computerNeedsUpdate));
      expect(await relay.storage.read(bridgeId: _target), record);
    });

    test("is refused for a re-created bridge the directory no longer allows legacy for", () async {
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: false);
      final client = relay.client(bridgeId: _target, respond: _legacyBridge);

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.computerNeedsUpdate));
    });

    test("fails the handshake for a revoked bridge the directory no longer lists", () async {
      relay.directory.entries.remove(_target);
      final client = relay.client(bridgeId: _target, respond: _legacyBridge);

      await expectLater(client.connect(), throwsA(isA<BridgeKeyLookupException>()));
      expect(client.isConnected, isFalse);
    });

    test("is refused on an unpinned connection without asking the directory", () async {
      // The relay may report any keyless bridge id; it never counts.
      relay.directory.entries[_target] = (identityKey: null, legacyHandshakeAllowed: true);
      final client = relay.client(bridgeId: null, respond: _legacyBridge);

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.computerNeedsUpdate));
      expect(relay.directory.lookups, 0);
    });
  });

  group("resume", () {
    test("is not tried without a record for the pinned target, such as the pre-upgrade room key", () async {
      await storeRecord(bridgeId: "br_other", roomKey: _oldRoomKey);
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(identity: identity, onResume: null, tamper: null),
      );

      await client.connect();

      expect(relay.framesFromPhone, hasLength(1));
      expect(_isKeyExchange(relay.framesFromPhone.single), isTrue);
    });

    test("with the target's record skips the key exchange", () async {
      await storeRecord(bridgeId: _target, roomKey: _roomKey);
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(
          identity: identity,
          onResume: () => _resumeAck(roomKey: _roomKey),
          tamper: null,
        ),
      );

      await client.connect();

      expect(client.isConnected, isTrue);
      expect(relay.framesFromPhone.where(_isKeyExchange), isEmpty);
    });

    test("acknowledged under another key falls back to a verified key exchange", () async {
      // A forged resume_ack under another bridge's room key does not decrypt.
      final record = await storeRecord(bridgeId: _target, roomKey: _oldRoomKey);
      final client = relay.client(
        bridgeId: _target,
        respond: _signingBridge(
          identity: identity,
          onResume: () => _resumeAck(roomKey: _roomKey),
          tamper: null,
        ),
      );

      await client.connect();

      expect(relay.framesFromPhone.where(_isKeyExchange), hasLength(1));
      expect(client.verifiedBridgeId, _target);
      expect(await relay.storage.read(bridgeId: _target), record.copyWith(roomKey: base64Url.encode(_roomKey)));
    });
  });

  group("key_exchange_rejected", () {
    _Responder rejecting({required KeyExchangeRejectedReason reason}) =>
        (_) async => _plaintext(RelayMessage.keyExchangeRejected(reason: reason));

    test("refuses the connection when the bridge rejects the device signature", () async {
      final client = relay.client(
        bridgeId: _target,
        respond: rejecting(reason: KeyExchangeRejectedReason.invalidSignature),
      );

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.secureConnectionRefused));
    });

    test("for an unknown device key enrolls the key again and retries once on the same socket", () async {
      var rejected = false;
      final client = relay.client(
        bridgeId: _target,
        respond: (frame) async {
          if (!rejected) {
            rejected = true;
            return _plaintext(
              const RelayMessage.keyExchangeRejected(reason: KeyExchangeRejectedReason.unknownDeviceKey),
            );
          }
          return await identity.answer(keyExchangeFrame: frame, roomKey: _roomKey, tamper: null, bridgeEphemeral: null);
        },
      );

      await client.connect();

      expect(relay.signer.forcedEnrollments, [false, true]);
      expect(client.verifiedBridgeId, _target);
    });

    test("for an unknown device key after enrolling again refuses the connection", () async {
      final client = relay.client(
        bridgeId: _target,
        respond: rejecting(reason: KeyExchangeRejectedReason.unknownDeviceKey),
      );

      await expectLater(client.connect(), _refused(RelayHandshakeRefusal.secureConnectionRefused));
      expect(relay.signer.forcedEnrollments, [false, true]);
    });

    test("stays retryable when the bridge cannot reach its directory", () async {
      final client = relay.client(
        bridgeId: _target,
        respond: rejecting(reason: KeyExchangeRejectedReason.directoryUnavailable),
      );

      await expectLater(client.connect(), throwsA(isA<StateError>()));
    });
  });

  test("a failed device key enrollment fails the connect retryably before any key exchange", () async {
    relay.signer.enrollmentFailure = StateError("auth server unreachable");
    final client = relay.client(
      bridgeId: _target,
      respond: _signingBridge(identity: identity, onResume: null, tamper: null),
    );

    await expectLater(client.connect(), throwsA(isA<StateError>()));
    expect(relay.framesFromPhone, isEmpty);
  });
}
