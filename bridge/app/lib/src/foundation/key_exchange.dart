import "dart:convert";
import "dart:typed_data";

import "package:cryptography/cryptography.dart";
import "package:sesori_shared/sesori_shared.dart";

/// What an incoming `key_exchange` claims, after its own signature is checked.
sealed class KeyExchangeClaim({required final SimplePublicKey phoneEphemeralKey});

/// Neither `deviceKey` nor `signature`: a v1.16 app that cannot sign.
// COMPATIBILITY 2026-12-14 (v2.0.0): v1.16 apps send an unsigned key_exchange. Remove once the bridge refuses legacy
// clients for good (sesori-1x-removal).
final class LegacyKeyExchangeClaim({required super.phoneEphemeralKey}) extends KeyExchangeClaim;

/// A v2 exchange whose signature verifies against [deviceKey]. Whether the
/// account enrolled that key is still for the directory to say.
final class SignedKeyExchangeClaim({
  required super.phoneEphemeralKey,
  required final SimplePublicKey deviceKey,
  required final String encodedDeviceKey,
}) extends KeyExchangeClaim;

/// A v2 exchange (it carries `deviceKey` or `signature`) that does not verify:
/// a field is missing, the device key is malformed or the signature is wrong.
/// It is never served as legacy.
final class InvalidKeyExchangeClaim({required super.phoneEphemeralKey}) extends KeyExchangeClaim;

/// The orchestrator's verdict on a claim, resolved from the device-key
/// directory.
sealed class const KeyExchangeDecision();

final class const AcceptSignedKeyExchange({required final SignedKeyExchangeClaim claim}) extends KeyExchangeDecision;

// COMPATIBILITY 2026-12-14 (v2.0.0): serves v1.16 apps while the account does not refuse legacy clients. Remove with
// LegacyKeyExchangeClaim (sesori-1x-removal).
final class const AcceptLegacyKeyExchange({required final LegacyKeyExchangeClaim claim}) extends KeyExchangeDecision;

final class const RejectKeyExchange({required final KeyExchangeRejectedReason reason}) extends KeyExchangeDecision;

/// The frame to send back to the phone.
sealed class KeyExchangeReply({required final Uint8List payload});

/// `E_b ‖ enc(ready)`: the room key, encrypted to the phone's ephemeral key.
final class KeyExchangeReadyReply({required super.payload}) extends KeyExchangeReply;

/// Plaintext `key_exchange_rejected`; no room key leaves the bridge.
final class KeyExchangeRejectedReply({required super.payload, required final KeyExchangeRejectedReason reason})
    extends KeyExchangeReply;

/// Computes the key exchange from its inputs only: the run's room key, the
/// bridge identity key, the bridge id and the orchestrator's decision. It never
/// reads the directory itself.
class KeyExchangeManager({
  required List<int> roomKey,
  required final SimpleKeyPair _identityKeyPair,
  required RelayCryptoService cryptoService,
}) {
  final List<int> _roomKey = List<int>.from(roomKey);
  final RelayCryptoService _cryptoService = cryptoService;

  /// Parses the phone's ephemeral key and checks a v2 signature. Throws
  /// [FormatException] when the ephemeral key itself is malformed.
  ///
  /// The key-exchange frame is the initiation signal. The relay does not send
  /// `phone_connected` snapshots when a bridge joins phones already online.
  Future<KeyExchangeClaim> inspect({required RelayKeyExchange message}) async {
    final phoneEphemeralKey = _cryptoService.decodePublicKeyFromBytes(
      base64Url.decode(base64Url.normalize(message.publicKey)),
    );
    final encodedDeviceKey = message.deviceKey;
    final signature = message.signature;
    if (encodedDeviceKey == null && signature == null) {
      return LegacyKeyExchangeClaim(phoneEphemeralKey: phoneEphemeralKey);
    }
    if (encodedDeviceKey == null || signature == null) {
      return InvalidKeyExchangeClaim(phoneEphemeralKey: phoneEphemeralKey);
    }

    final SimplePublicKey deviceKey;
    try {
      deviceKey = _cryptoService.decodeIdentityPublicKey(encoded: encodedDeviceKey);
    } on FormatException {
      return InvalidKeyExchangeClaim(phoneEphemeralKey: phoneEphemeralKey);
    }
    final verified = await _cryptoService.verifyPhoneKeyExchange(
      deviceKey: deviceKey,
      phoneEphemeralKey: phoneEphemeralKey,
      signature: signature,
    );
    if (!verified) {
      return InvalidKeyExchangeClaim(phoneEphemeralKey: phoneEphemeralKey);
    }
    return SignedKeyExchangeClaim(
      phoneEphemeralKey: phoneEphemeralKey,
      deviceKey: deviceKey,
      encodedDeviceKey: encodedDeviceKey,
    );
  }

  /// Builds the reply for [decision]. An accepted v2 exchange gets a `ready`
  /// signed over `E_p ‖ E_b ‖ I_p ‖ bridgeId`.
  Future<KeyExchangeReply> respond({required KeyExchangeDecision decision, required String bridgeId}) async {
    switch (decision) {
      case RejectKeyExchange(:final reason):
        return KeyExchangeRejectedReply(
          payload: utf8.encode(jsonEncode(RelayMessage.keyExchangeRejected(reason: reason).toJson())),
          reason: reason,
        );
      case AcceptLegacyKeyExchange(:final claim):
        final bridgeKeyPair = await _cryptoService.generateKeyPair();
        return await _sealReady(
          bridgeKeyPair: bridgeKeyPair,
          phoneEphemeralKey: claim.phoneEphemeralKey,
          ready: RelayMessage.ready(
            publicKey: _encodeEphemeralKey(key: await bridgeKeyPair.extractPublicKey()),
            roomKey: _encodedRoomKey,
            bridgeId: null,
            identityKey: null,
            signature: null,
          ),
        );
      case AcceptSignedKeyExchange(:final claim):
        final bridgeKeyPair = await _cryptoService.generateKeyPair();
        final bridgeEphemeralKey = await bridgeKeyPair.extractPublicKey();
        return await _sealReady(
          bridgeKeyPair: bridgeKeyPair,
          phoneEphemeralKey: claim.phoneEphemeralKey,
          ready: RelayMessage.ready(
            publicKey: _encodeEphemeralKey(key: bridgeEphemeralKey),
            roomKey: _encodedRoomKey,
            bridgeId: bridgeId,
            identityKey: _cryptoService.encodeIdentityPublicKey(key: await _identityKeyPair.extractPublicKey()),
            signature: await _cryptoService.signBridgeReady(
              identityKeyPair: _identityKeyPair,
              phoneEphemeralKey: claim.phoneEphemeralKey,
              bridgeEphemeralKey: bridgeEphemeralKey,
              deviceKey: claim.deviceKey,
              bridgeId: bridgeId,
            ),
          ),
        );
    }
  }

  String get _encodedRoomKey => base64Url.encode(_roomKey).replaceAll("=", "");

  String _encodeEphemeralKey({required SimplePublicKey key}) => base64Url.encode(key.bytes).replaceAll("=", "");

  /// `E_b ‖ enc_{HKDF(DH(E_b, E_p))}(ready)`.
  Future<KeyExchangeReadyReply> _sealReady({
    required SimpleKeyPair bridgeKeyPair,
    required SimplePublicKey phoneEphemeralKey,
    required RelayMessage ready,
  }) async {
    final bridgePublicKeyBytes = (await bridgeKeyPair.extractPublicKey()).bytes;
    final sharedSecret = await _cryptoService.deriveSharedSecret(
      bridgeKeyPair,
      peerPublicKey: phoneEphemeralKey,
    );
    final ephemeralKey = await _cryptoService.deriveEncryptionKey(sharedSecret);

    final encryptor = _cryptoService.createSessionEncryptor(ephemeralKey);
    final encryptedFrame = await frame(utf8.encode(jsonEncode(ready.toJson())), encryptor: encryptor);
    final response = Uint8List(bridgePublicKeyBytes.length + encryptedFrame.length);
    response.setRange(0, bridgePublicKeyBytes.length, bridgePublicKeyBytes);
    response.setRange(bridgePublicKeyBytes.length, response.length, encryptedFrame);
    return KeyExchangeReadyReply(payload: response);
  }
}
