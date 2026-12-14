import "dart:convert";
import "dart:typed_data";

import "package:cryptography/cryptography.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  final crypto = RelayCryptoService();

  Future<SimplePublicKey> ephemeral() async => await (await crypto.generateKeyPair()).extractPublicKey();

  group("identity keys", () {
    test("a key pair restored from its exported seed signs for the same public key", () async {
      final keyPair = await crypto.generateIdentityKeyPair();
      final seed = await crypto.exportIdentitySeed(keyPair: keyPair);
      final restored = await crypto.importIdentityKeyPair(seed: seed);
      final phoneEphemeralKey = await ephemeral();

      expect(seed, hasLength(32));
      expect((await restored.extractPublicKey()).bytes, equals((await keyPair.extractPublicKey()).bytes));

      final signature = await crypto.signPhoneKeyExchange(
        deviceKeyPair: restored,
        phoneEphemeralKey: phoneEphemeralKey,
      );
      expect(
        await crypto.verifyPhoneKeyExchange(
          deviceKey: await keyPair.extractPublicKey(),
          phoneEphemeralKey: phoneEphemeralKey,
          signature: signature,
        ),
        isTrue,
      );
    });

    test("rejects a seed of the wrong length", () async {
      await expectLater(crypto.importIdentityKeyPair(seed: Uint8List(31)), throwsA(isA<FormatException>()));
    });

    test("encodes the public key as standard base64 of its 32 raw bytes and decodes it back", () async {
      final publicKey = await (await crypto.generateIdentityKeyPair()).extractPublicKey();
      final encoded = crypto.encodeIdentityPublicKey(key: publicKey);
      final decoded = crypto.decodeIdentityPublicKey(encoded: encoded);

      expect(encoded, equals(base64.encode(publicKey.bytes)));
      expect(decoded.bytes, equals(publicKey.bytes));
      expect(decoded.type, equals(KeyPairType.ed25519));
    });

    test("decoding rejects a key that is not canonical padded standard base64", () {
      final bytes = List.filled(32, 0xFF);

      expect(crypto.decodeIdentityPublicKey(encoded: base64.encode(bytes)).bytes, equals(bytes));
      expect(() => crypto.decodeIdentityPublicKey(encoded: base64Url.encode(bytes)), throwsA(isA<FormatException>()));
      expect(
        () => crypto.decodeIdentityPublicKey(encoded: base64.encode(bytes).replaceAll("=", "")),
        throwsA(isA<FormatException>()),
      );
    });

    test("decoding rejects a key that is not base64 or not 32 bytes", () {
      expect(() => crypto.decodeIdentityPublicKey(encoded: "not base64!"), throwsA(isA<FormatException>()));
      expect(
        () => crypto.decodeIdentityPublicKey(encoded: base64.encode(Uint8List(31))),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group("transcripts", () {
    final phoneKey = SimplePublicKey(List.filled(32, 1), type: KeyPairType.x25519);
    final bridgeKey = SimplePublicKey(List.filled(32, 2), type: KeyPairType.x25519);
    final deviceKey = SimplePublicKey(List.filled(32, 3), type: KeyPairType.ed25519);

    test("phone transcript is the domain string, E_p and I_p", () {
      expect(
        crypto.phoneKeyExchangeTranscript(phoneEphemeralKey: phoneKey, deviceKey: deviceKey),
        equals([...utf8.encode("sesori-kx-v2/phone"), ...List.filled(32, 1), ...List.filled(32, 3)]),
      );
    });

    test("bridge transcript is the domain string, E_p, E_b, I_p and the bridge id last", () {
      expect(
        crypto.bridgeReadyTranscript(
          phoneEphemeralKey: phoneKey,
          bridgeEphemeralKey: bridgeKey,
          deviceKey: deviceKey,
          bridgeId: "br_abc",
        ),
        equals([
          ...utf8.encode("sesori-kx-v2/bridge"),
          ...List.filled(32, 1),
          ...List.filled(32, 2),
          ...List.filled(32, 3),
          ...utf8.encode("br_abc"),
        ]),
      );
    });

    test("rejects keys of the wrong type or length", () {
      expect(
        () => crypto.phoneKeyExchangeTranscript(phoneEphemeralKey: deviceKey, deviceKey: deviceKey),
        throwsArgumentError,
      );
      expect(
        () => crypto.phoneKeyExchangeTranscript(
          phoneEphemeralKey: SimplePublicKey(List.filled(31, 1), type: KeyPairType.x25519),
          deviceKey: deviceKey,
        ),
        throwsArgumentError,
      );
      expect(
        () => crypto.bridgeReadyTranscript(
          phoneEphemeralKey: phoneKey,
          bridgeEphemeralKey: bridgeKey,
          deviceKey: bridgeKey,
          bridgeId: "br_abc",
        ),
        throwsArgumentError,
      );
    });
  });

  group("phone key exchange signature", () {
    late SimpleKeyPair deviceKeyPair;
    late SimplePublicKey deviceKey;
    late SimplePublicKey phoneEphemeralKey;
    late String signature;

    setUp(() async {
      deviceKeyPair = await crypto.generateIdentityKeyPair();
      deviceKey = await deviceKeyPair.extractPublicKey();
      phoneEphemeralKey = await ephemeral();
      signature = await crypto.signPhoneKeyExchange(deviceKeyPair: deviceKeyPair, phoneEphemeralKey: phoneEphemeralKey);
    });

    Future<bool> verify({SimplePublicKey? withDeviceKey, SimplePublicKey? withEphemeral, String? withSignature}) {
      return crypto.verifyPhoneKeyExchange(
        deviceKey: withDeviceKey ?? deviceKey,
        phoneEphemeralKey: withEphemeral ?? phoneEphemeralKey,
        signature: withSignature ?? signature,
      );
    }

    test("verifies", () async {
      expect(base64.decode(signature), hasLength(64));
      expect(await verify(), isTrue);
    });

    test("fails for another E_p", () async {
      expect(await verify(withEphemeral: await ephemeral()), isFalse);
    });

    test("fails for another device key", () async {
      final otherKey = await (await crypto.generateIdentityKeyPair()).extractPublicKey();

      expect(await verify(withDeviceKey: otherKey), isFalse);
    });

    test("fails for a tampered, truncated or malformed signature", () async {
      final tampered = base64.decode(signature)..[0] ^= 0x01;

      expect(await verify(withSignature: base64.encode(tampered)), isFalse);
      expect(await verify(withSignature: base64.encode(tampered.sublist(0, 63))), isFalse);
      expect(await verify(withSignature: "not base64!"), isFalse);
    });
  });

  group("bridge ready signature", () {
    const bridgeId = "br_abc12345";
    late SimpleKeyPair identityKeyPair;
    late SimplePublicKey identityKey;
    late SimplePublicKey phoneEphemeralKey;
    late SimplePublicKey bridgeEphemeralKey;
    late SimplePublicKey deviceKey;
    late String signature;

    setUp(() async {
      identityKeyPair = await crypto.generateIdentityKeyPair();
      identityKey = await identityKeyPair.extractPublicKey();
      phoneEphemeralKey = await ephemeral();
      bridgeEphemeralKey = await ephemeral();
      deviceKey = await (await crypto.generateIdentityKeyPair()).extractPublicKey();
      signature = await crypto.signBridgeReady(
        identityKeyPair: identityKeyPair,
        phoneEphemeralKey: phoneEphemeralKey,
        bridgeEphemeralKey: bridgeEphemeralKey,
        deviceKey: deviceKey,
        bridgeId: bridgeId,
      );
    });

    Future<bool> verify({
      SimplePublicKey? withIdentityKey,
      SimplePublicKey? withPhoneEphemeral,
      SimplePublicKey? withBridgeEphemeral,
      SimplePublicKey? withDeviceKey,
      String? withBridgeId,
      String? withSignature,
    }) {
      return crypto.verifyBridgeReady(
        identityKey: withIdentityKey ?? identityKey,
        phoneEphemeralKey: withPhoneEphemeral ?? phoneEphemeralKey,
        bridgeEphemeralKey: withBridgeEphemeral ?? bridgeEphemeralKey,
        deviceKey: withDeviceKey ?? deviceKey,
        bridgeId: withBridgeId ?? bridgeId,
        signature: withSignature ?? signature,
      );
    }

    test("verifies", () async {
      expect(await verify(), isTrue);
    });

    test("fails for another E_p", () async {
      expect(await verify(withPhoneEphemeral: await ephemeral()), isFalse);
    });

    test("fails for another E_b", () async {
      expect(await verify(withBridgeEphemeral: await ephemeral()), isFalse);
    });

    test("fails for another I_p", () async {
      final otherDevice = await (await crypto.generateIdentityKeyPair()).extractPublicKey();

      expect(await verify(withDeviceKey: otherDevice), isFalse);
    });

    test("fails for another bridge id", () async {
      expect(await verify(withBridgeId: "br_abc12346"), isFalse);
      expect(await verify(withBridgeId: "br_abc1234"), isFalse);
    });

    test("fails for another identity key", () async {
      final otherIdentity = await (await crypto.generateIdentityKeyPair()).extractPublicKey();

      expect(await verify(withIdentityKey: otherIdentity), isFalse);
    });

    test("fails for a tampered signature", () async {
      final tampered = base64.decode(signature)..[63] ^= 0x80;

      expect(await verify(withSignature: base64.encode(tampered)), isFalse);
    });

    test("a phone transcript signature never verifies as a bridge signature", () async {
      final phoneSignature = await crypto.signPhoneKeyExchange(
        deviceKeyPair: identityKeyPair,
        phoneEphemeralKey: phoneEphemeralKey,
      );

      expect(await verify(withSignature: phoneSignature), isFalse);
    });
  });
}
