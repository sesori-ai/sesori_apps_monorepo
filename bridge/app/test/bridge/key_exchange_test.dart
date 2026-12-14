import "dart:convert";

import "package:cryptography/cryptography.dart";
import "package:sesori_bridge/src/foundation/key_exchange.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

const _bridgeId = "br_test";

void main() {
  final crypto = RelayCryptoService();

  late SimpleKeyPair identityKeyPair;
  late List<int> roomKey;
  late KeyExchangeManager manager;

  setUp(() async {
    identityKeyPair = await crypto.generateIdentityKeyPair();
    roomKey = makeRoomKey();
    manager = KeyExchangeManager(roomKey: roomKey, identityKeyPair: identityKeyPair, cryptoService: crypto);
  });

  group("KeyExchangeManager.inspect", () {
    test("a key exchange without device key and signature is a legacy claim", () async {
      final phone = await _Phone.create(crypto: crypto);
      final claim = await manager.inspect(message: phone.legacyKeyExchange());
      expect(claim, isA<LegacyKeyExchangeClaim>());
    });

    test("a correctly signed key exchange is a signed claim for that device key", () async {
      final phone = await _Phone.create(crypto: crypto);
      final claim = await manager.inspect(message: await phone.signedKeyExchange());
      expect(
        claim,
        isA<SignedKeyExchangeClaim>().having((c) => c.encodedDeviceKey, "device key", phone.encodedDeviceKey),
      );
    });

    test("a v2 exchange missing either field is invalid, never legacy", () async {
      final phone = await _Phone.create(crypto: crypto);
      final signed = await phone.signedKeyExchange();
      final onlyDeviceKey = RelayKeyExchange(publicKey: signed.publicKey, deviceKey: signed.deviceKey, signature: null);
      final onlySignature = RelayKeyExchange(publicKey: signed.publicKey, deviceKey: null, signature: signed.signature);

      expect(await manager.inspect(message: onlyDeviceKey), isA<InvalidKeyExchangeClaim>());
      expect(await manager.inspect(message: onlySignature), isA<InvalidKeyExchangeClaim>());
    });

    test("a signature by another device key is invalid", () async {
      final phone = await _Phone.create(crypto: crypto);
      final other = await _Phone.create(crypto: crypto);
      final signed = await phone.signedKeyExchange();
      final claimsOtherDevice = RelayKeyExchange(
        publicKey: signed.publicKey,
        deviceKey: other.encodedDeviceKey,
        signature: signed.signature,
      );

      expect(await manager.inspect(message: claimsOtherDevice), isA<InvalidKeyExchangeClaim>());
    });

    test("a non-canonical device key is invalid", () async {
      final phone = await _Phone.create(crypto: crypto);
      final signed = await phone.signedKeyExchange();
      final unpadded = RelayKeyExchange(
        publicKey: signed.publicKey,
        deviceKey: phone.encodedDeviceKey.replaceAll("=", ""),
        signature: signed.signature,
      );

      expect(await manager.inspect(message: unpadded), isA<InvalidKeyExchangeClaim>());
    });

    test("MITM key swap: a relay replacing the phone's ephemeral key breaks the signature", () async {
      final phone = await _Phone.create(crypto: crypto);
      final relay = await _Phone.create(crypto: crypto);
      final signed = await phone.signedKeyExchange();
      final swapped = RelayKeyExchange(
        publicKey: relay.encodedEphemeralKey,
        deviceKey: signed.deviceKey,
        signature: signed.signature,
      );

      expect(await manager.inspect(message: swapped), isA<InvalidKeyExchangeClaim>());
    });
  });

  group("KeyExchangeManager.respond", () {
    test("an accepted signed exchange gets a ready the phone can verify", () async {
      final phone = await _Phone.create(crypto: crypto);
      final claim = await manager.inspect(message: await phone.signedKeyExchange());
      final reply = await manager.respond(
        decision: AcceptSignedKeyExchange(claim: claim as SignedKeyExchangeClaim),
        bridgeId: _bridgeId,
      );

      final opened = await phone.openReady(reply: reply);
      final ready = opened.ready;
      expect(ready.bridgeId, _bridgeId);
      expect(ready.identityKey, crypto.encodeIdentityPublicKey(key: await identityKeyPair.extractPublicKey()));
      expect(base64Url.decode(base64Url.normalize(ready.roomKey)), roomKey);

      final verified = await crypto.verifyBridgeReady(
        identityKey: await identityKeyPair.extractPublicKey(),
        phoneEphemeralKey: await phone.ephemeralKeyPair.extractPublicKey(),
        bridgeEphemeralKey: opened.bridgeEphemeralKey,
        deviceKey: await phone.deviceKeyPair.extractPublicKey(),
        bridgeId: _bridgeId,
        signature: ready.signature ?? "",
      );
      expect(verified, isTrue);
    });

    test("MITM replay: a replayed signed exchange yields a ready only the original phone can open", () async {
      final phone = await _Phone.create(crypto: crypto);
      final attacker = await _Phone.create(crypto: crypto);
      final claim = await manager.inspect(message: await phone.signedKeyExchange());
      final reply = await manager.respond(
        decision: AcceptSignedKeyExchange(claim: claim as SignedKeyExchangeClaim),
        bridgeId: _bridgeId,
      );

      await expectLater(attacker.openReady(reply: reply), throwsA(anything));
    });

    test("a rejection is plaintext, carries the reason, and contains no room key", () async {
      final reply = await manager.respond(
        decision: const RejectKeyExchange(reason: KeyExchangeRejectedReason.unknownDeviceKey),
        bridgeId: _bridgeId,
      );

      expect(reply, isA<KeyExchangeRejectedReply>());
      final decoded = RelayMessage.fromJson(jsonDecode(utf8.decode(reply.payload)) as Map<String, dynamic>);
      expect(decoded, const RelayMessage.keyExchangeRejected(reason: KeyExchangeRejectedReason.unknownDeviceKey));
      expect(utf8.decode(reply.payload), isNot(contains(base64Url.encode(roomKey).replaceAll("=", ""))));
    });

    test("an accepted legacy exchange gets an unsigned ready with the room key", () async {
      final phone = await _Phone.create(crypto: crypto);
      final claim = await manager.inspect(message: phone.legacyKeyExchange());
      final reply = await manager.respond(
        decision: AcceptLegacyKeyExchange(claim: claim as LegacyKeyExchangeClaim),
        bridgeId: _bridgeId,
      );

      final ready = (await phone.openReady(reply: reply)).ready;
      expect(ready.bridgeId, isNull);
      expect(ready.identityKey, isNull);
      expect(ready.signature, isNull);
      expect(base64Url.decode(base64Url.normalize(ready.roomKey)), roomKey);
    });

    test("the room key is copied and not affected by external mutation", () async {
      final original = List<int>.from(roomKey);
      roomKey[0] ^= 0xFF;
      final phone = await _Phone.create(crypto: crypto);
      final claim = await manager.inspect(message: phone.legacyKeyExchange());
      final reply = await manager.respond(
        decision: AcceptLegacyKeyExchange(claim: claim as LegacyKeyExchangeClaim),
        bridgeId: _bridgeId,
      );

      final ready = (await phone.openReady(reply: reply)).ready;
      expect(base64Url.decode(base64Url.normalize(ready.roomKey)), original);
    });
  });
}

class _Phone._({
  required final RelayCryptoService crypto,
  required final SimpleKeyPair ephemeralKeyPair,
  required final SimpleKeyPair deviceKeyPair,
  required final String encodedEphemeralKey,
  required final String encodedDeviceKey,
}) {
  static Future<_Phone> create({required RelayCryptoService crypto}) async {
    final ephemeralKeyPair = await crypto.generateKeyPair();
    final deviceKeyPair = await crypto.generateIdentityKeyPair();
    return _Phone._(
      crypto: crypto,
      ephemeralKeyPair: ephemeralKeyPair,
      deviceKeyPair: deviceKeyPair,
      encodedEphemeralKey: base64Url.encode((await ephemeralKeyPair.extractPublicKey()).bytes).replaceAll("=", ""),
      encodedDeviceKey: crypto.encodeIdentityPublicKey(key: await deviceKeyPair.extractPublicKey()),
    );
  }

  RelayKeyExchange legacyKeyExchange() {
    return RelayKeyExchange(publicKey: encodedEphemeralKey, deviceKey: null, signature: null);
  }

  Future<RelayKeyExchange> signedKeyExchange() async {
    return RelayKeyExchange(
      publicKey: encodedEphemeralKey,
      deviceKey: encodedDeviceKey,
      signature: await crypto.signPhoneKeyExchange(
        deviceKeyPair: deviceKeyPair,
        phoneEphemeralKey: await ephemeralKeyPair.extractPublicKey(),
      ),
    );
  }

  /// Decrypts `E_b ‖ framed ready` with this phone's ephemeral key.
  Future<({RelayReady ready, SimplePublicKey bridgeEphemeralKey})> openReady({required KeyExchangeReply reply}) async {
    final payload = reply.payload;
    final bridgeEphemeralKey = SimplePublicKey(payload.sublist(0, 32), type: KeyPairType.x25519);
    final secret = await crypto.deriveSharedSecret(ephemeralKeyPair, peerPublicKey: bridgeEphemeralKey);
    final encryptor = crypto.createSessionEncryptor(await crypto.deriveEncryptionKey(secret));
    final decrypted = await unframe(payload.sublist(32), encryptor: encryptor);
    final message = RelayMessage.fromJson(jsonDecode(utf8.decode(decrypted)) as Map<String, dynamic>);
    return (ready: message as RelayReady, bridgeEphemeralKey: bridgeEphemeralKey);
  }
}
