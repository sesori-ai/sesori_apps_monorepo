import "dart:convert";
import "dart:typed_data";

import "package:cryptography/cryptography.dart";

import "session_encryptor.dart";

/// E2E encryption service for the relay protocol.
/// Uses X25519 for key exchange, HKDF-SHA256 for key derivation,
/// and XChaCha20-Poly1305 for symmetric encryption.
class RelayCryptoService() {
  final _x25519 = X25519();
  final _cipher = Xchacha20.poly1305Aead();
  final _ed25519 = Ed25519();

  /// Generates an X25519 keypair for key exchange.
  Future<SimpleKeyPair> generateKeyPair() async {
    final keyPair = await _x25519.newKeyPair();
    return keyPair;
  }

  /// Derives a shared secret from own private key and peer's public key.
  /// Both sides derive the same shared secret via X25519 DH.
  Future<SecretKey> deriveSharedSecret(
    SimpleKeyPair ownKeyPair, {
    required SimplePublicKey peerPublicKey,
  }) async {
    return await _x25519.sharedSecretKey(
      keyPair: ownKeyPair,
      remotePublicKey: peerPublicKey,
    );
  }

  /// Derives a 32-byte encryption key from the shared secret using HKDF-SHA256.
  /// NEVER use the raw DH output directly as a cipher key.
  Future<SecretKey> deriveEncryptionKey(SecretKey sharedSecret) async {
    final hkdf = Hkdf(hmac: Hmac(Sha256()), outputLength: 32);
    final sharedSecretBytes = await sharedSecret.extractBytes();

    return await hkdf.deriveKey(
      secretKey: SecretKey(sharedSecretBytes),
      info: utf8.encode("sesori-relay-v1"),
      nonce: Uint8List(
        32,
      ), // No salt — HKDF spec: use HashLen zeros (matches Go's hkdf.New with nil salt)
    );
  }

  /// Encrypts plaintext using XChaCha20-Poly1305.
  /// Returns: [24 bytes nonce][ciphertext + 16 byte auth tag]
  Future<Uint8List> encrypt(List<int> plaintext, {required SecretKey key}) async {
    final secretBox = await _cipher.encrypt(plaintext, secretKey: key);
    final encrypted = Uint8List(secretBox.nonce.length + secretBox.cipherText.length + secretBox.mac.bytes.length);
    encrypted.setRange(0, secretBox.nonce.length, secretBox.nonce);
    encrypted.setRange(
      secretBox.nonce.length,
      secretBox.nonce.length + secretBox.cipherText.length,
      secretBox.cipherText,
    );
    encrypted.setRange(secretBox.nonce.length + secretBox.cipherText.length, encrypted.length, secretBox.mac.bytes);
    return encrypted;
  }

  /// Decrypts ciphertext produced by [encrypt].
  /// Expects: [24 bytes nonce][ciphertext + 16 byte auth tag]
  /// Throws if authentication fails (tampered or wrong key).
  Future<List<int>> decrypt(List<int> data, {required SecretKey key}) async {
    if (data.length < 24 + 16) {
      throw ArgumentError(
        "Ciphertext too short: must be at least 40 bytes (24 nonce + 16 tag)",
      );
    }

    final bytes = data is Uint8List ? data : Uint8List.fromList(data);
    final nonce = Uint8List.sublistView(bytes, 0, 24);
    final cipherText = Uint8List.sublistView(bytes, 24, bytes.length - 16);
    final mac = Mac(Uint8List.sublistView(bytes, bytes.length - 16));

    final secretBox = SecretBox(cipherText, nonce: nonce, mac: mac);

    return await _cipher.decrypt(secretBox, secretKey: key);
  }

  /// Encodes a public key as base64url (no padding) for WebSocket transmission.
  Future<String> encodePublicKey(SimplePublicKey key) async {
    final bytes = key.bytes;
    return await Future.value(base64Url.encode(bytes).replaceAll("=", ""));
  }

  /// Decodes a raw X25519 public key from bytes.
  SimplePublicKey decodePublicKeyFromBytes(Uint8List bytes) {
    if (bytes.length != 32) {
      throw FormatException(
        "Invalid X25519 public key: expected 32 bytes, got ${bytes.length}",
      );
    }
    return SimplePublicKey(bytes, type: KeyPairType.x25519);
  }

  /// Creates a [SessionEncryptor] from a derived encryption key.
  /// Use this after key exchange is complete for all subsequent
  /// encrypt/decrypt operations.
  SessionEncryptor createSessionEncryptor(SecretKey encryptionKey) {
    return SessionEncryptor(cryptoService: this, encryptionKey: encryptionKey);
  }

  // ---------------------------------------------------------------------------
  // Ed25519 identity keys and the handshake v2 transcripts.
  //
  // A bridge identity key (I_b) and an app device key (I_p) are Ed25519 key
  // pairs. They are persisted as their 32-byte private seed and travel as
  // standard, padded base64 of the raw 32-byte public key: on the relay wire
  // (`deviceKey`, `identityKey`) and in the auth server's key directory alike.
  // Signatures travel as standard, padded base64 of the raw 64 bytes.
  // ---------------------------------------------------------------------------

  /// Generates a fresh Ed25519 identity key pair.
  Future<SimpleKeyPair> generateIdentityKeyPair() async {
    return await _ed25519.newKeyPair();
  }

  /// Returns the 32-byte private seed of an Ed25519 [keyPair], the only part
  /// that needs persisting; [importIdentityKeyPair] restores the pair from it.
  Future<Uint8List> exportIdentitySeed({required SimpleKeyPair keyPair}) async {
    return Uint8List.fromList(await keyPair.extractPrivateKeyBytes());
  }

  /// Restores an Ed25519 key pair from the 32-byte [seed] written by
  /// [exportIdentitySeed]. Throws [FormatException] on a seed of another length.
  Future<SimpleKeyPair> importIdentityKeyPair({required List<int> seed}) async {
    if (seed.length != _identityKeyLength) {
      throw FormatException("Invalid Ed25519 seed: expected $_identityKeyLength bytes, got ${seed.length}");
    }
    return await _ed25519.newKeyPairFromSeed(seed);
  }

  /// Encodes an Ed25519 public key as standard base64 of its raw 32 bytes.
  String encodeIdentityPublicKey({required SimplePublicKey key}) {
    return base64.encode(key.bytes);
  }

  /// Decodes an Ed25519 public key encoded by [encodeIdentityPublicKey].
  /// Throws [FormatException] when [encoded] is not 32 bytes in canonical,
  /// padded standard base64, so one key has exactly one string form.
  SimplePublicKey decodeIdentityPublicKey({required String encoded}) {
    final bytes = base64.decode(encoded);
    if (bytes.length != _identityKeyLength) {
      throw FormatException("Invalid Ed25519 public key: expected $_identityKeyLength bytes, got ${bytes.length}");
    }
    if (base64.encode(bytes) != encoded) {
      throw const FormatException("Invalid Ed25519 public key: not canonical padded standard base64");
    }
    return SimplePublicKey(bytes, type: KeyPairType.ed25519);
  }

  /// The bytes the phone signs with its device key I_p in a v2 `key_exchange`:
  ///
  /// `utf8("sesori-kx-v2/phone") ‖ E_p ‖ I_p`
  ///
  /// [phoneEphemeralKey] (E_p) is the phone's raw 32-byte X25519 key and
  /// [deviceKey] (I_p) its raw 32-byte Ed25519 device key, which binds the
  /// signature to the key it claims. The domain string differs from the
  /// bridge's at its 14th byte, so neither transcript can be read as the other.
  Uint8List phoneKeyExchangeTranscript({
    required SimplePublicKey phoneEphemeralKey,
    required SimplePublicKey deviceKey,
  }) {
    return _concat(
      parts: [
        utf8.encode(_phoneTranscriptDomain),
        _rawX25519(key: phoneEphemeralKey, name: "phoneEphemeralKey"),
        _rawEd25519(key: deviceKey, name: "deviceKey"),
      ],
    );
  }

  /// The bytes the bridge signs with its identity key I_b in a v2 `ready`:
  ///
  /// `utf8("sesori-kx-v2/bridge") ‖ E_p ‖ E_b ‖ I_p ‖ utf8(bridgeId)`
  ///
  /// E_p and E_b are the raw 32-byte X25519 ephemeral keys of the phone and
  /// the bridge, and I_p is the phone's raw 32-byte Ed25519 device key. Every
  /// field before [bridgeId] has a fixed length, so the variable-length
  /// [bridgeId] goes last and needs no length prefix.
  Uint8List bridgeReadyTranscript({
    required SimplePublicKey phoneEphemeralKey,
    required SimplePublicKey bridgeEphemeralKey,
    required SimplePublicKey deviceKey,
    required String bridgeId,
  }) {
    return _concat(
      parts: [
        utf8.encode(_bridgeTranscriptDomain),
        _rawX25519(key: phoneEphemeralKey, name: "phoneEphemeralKey"),
        _rawX25519(key: bridgeEphemeralKey, name: "bridgeEphemeralKey"),
        _rawEd25519(key: deviceKey, name: "deviceKey"),
        utf8.encode(bridgeId),
      ],
    );
  }

  /// Signs the phone transcript ([phoneKeyExchangeTranscript]) with the
  /// device key pair. Returns the base64 signature for `key_exchange.signature`.
  Future<String> signPhoneKeyExchange({
    required SimpleKeyPair deviceKeyPair,
    required SimplePublicKey phoneEphemeralKey,
  }) async {
    return await _sign(
      message: phoneKeyExchangeTranscript(
        phoneEphemeralKey: phoneEphemeralKey,
        deviceKey: await deviceKeyPair.extractPublicKey(),
      ),
      keyPair: deviceKeyPair,
    );
  }

  /// Verifies a `key_exchange.signature` against the phone transcript and the
  /// device key [deviceKey]. A signature that is not base64 of 64 bytes is
  /// invalid and returns false.
  Future<bool> verifyPhoneKeyExchange({
    required SimplePublicKey deviceKey,
    required SimplePublicKey phoneEphemeralKey,
    required String signature,
  }) async {
    return await _verify(
      message: phoneKeyExchangeTranscript(phoneEphemeralKey: phoneEphemeralKey, deviceKey: deviceKey),
      publicKey: deviceKey,
      signature: signature,
    );
  }

  /// Signs the bridge transcript ([bridgeReadyTranscript]) with the bridge
  /// identity key pair. Returns the base64 signature for `ready.signature`.
  Future<String> signBridgeReady({
    required SimpleKeyPair identityKeyPair,
    required SimplePublicKey phoneEphemeralKey,
    required SimplePublicKey bridgeEphemeralKey,
    required SimplePublicKey deviceKey,
    required String bridgeId,
  }) async {
    return await _sign(
      message: bridgeReadyTranscript(
        phoneEphemeralKey: phoneEphemeralKey,
        bridgeEphemeralKey: bridgeEphemeralKey,
        deviceKey: deviceKey,
        bridgeId: bridgeId,
      ),
      keyPair: identityKeyPair,
    );
  }

  /// Verifies a `ready.signature` against the bridge transcript and the bridge
  /// identity key [identityKey]. A signature that is not base64 of 64 bytes is
  /// invalid and returns false.
  Future<bool> verifyBridgeReady({
    required SimplePublicKey identityKey,
    required SimplePublicKey phoneEphemeralKey,
    required SimplePublicKey bridgeEphemeralKey,
    required SimplePublicKey deviceKey,
    required String bridgeId,
    required String signature,
  }) async {
    return await _verify(
      message: bridgeReadyTranscript(
        phoneEphemeralKey: phoneEphemeralKey,
        bridgeEphemeralKey: bridgeEphemeralKey,
        deviceKey: deviceKey,
        bridgeId: bridgeId,
      ),
      publicKey: identityKey,
      signature: signature,
    );
  }

  Future<String> _sign({required List<int> message, required SimpleKeyPair keyPair}) async {
    final signature = await _ed25519.sign(message, keyPair: keyPair);
    return base64.encode(signature.bytes);
  }

  Future<bool> _verify({
    required List<int> message,
    required SimplePublicKey publicKey,
    required String signature,
  }) async {
    final List<int> signatureBytes;
    try {
      signatureBytes = base64.decode(signature);
    } on FormatException {
      // A signature that is not even base64 is simply not a valid signature.
      return false;
    }
    if (signatureBytes.length != _signatureLength) return false;
    return await _ed25519.verify(
      message,
      signature: Signature(
        signatureBytes,
        publicKey: _requireEd25519(key: publicKey, name: "publicKey"),
      ),
    );
  }

  static List<int> _rawX25519({required SimplePublicKey key, required String name}) {
    if (key.type != KeyPairType.x25519 || key.bytes.length != _x25519KeyLength) {
      throw ArgumentError.value(key, name, "expected a $_x25519KeyLength-byte X25519 public key");
    }
    return key.bytes;
  }

  static List<int> _rawEd25519({required SimplePublicKey key, required String name}) {
    return _requireEd25519(key: key, name: name).bytes;
  }

  static SimplePublicKey _requireEd25519({required SimplePublicKey key, required String name}) {
    if (key.type != KeyPairType.ed25519 || key.bytes.length != _identityKeyLength) {
      throw ArgumentError.value(key, name, "expected a $_identityKeyLength-byte Ed25519 public key");
    }
    return key;
  }

  static Uint8List _concat({required List<List<int>> parts}) {
    final builder = BytesBuilder(copy: false);
    parts.forEach(builder.add);
    return builder.takeBytes();
  }
}

const _phoneTranscriptDomain = "sesori-kx-v2/phone";
const _bridgeTranscriptDomain = "sesori-kx-v2/bridge";
const _x25519KeyLength = 32;
const _identityKeyLength = 32;
const _signatureLength = 64;
