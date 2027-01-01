import "dart:convert";

import "package:cryptography/cryptography.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/persistence/persistence_keys.dart";

/// Signs this app install's v2 `key_exchange` with its Ed25519 device key I_p.
abstract interface class RelayDeviceSigner() {
  /// The device key I_p and its signature over the phone transcript for the
  /// ephemeral key [phoneEphemeralKey] (E_p). The key is enrolled with the
  /// current login first; [forceEnrollment] enrolls it again even when this
  /// process already did. Throws when enrollment fails, before anything is
  /// signed, so the connect fails retryably.
  Future<({SimplePublicKey deviceKey, String signature})> signKeyExchange({
    required SimplePublicKey phoneEphemeralKey,
    required bool forceEnrollment,
  });

  /// Deletes the device key, so the next account signs with a new one.
  Future<void> forgetDeviceKey();
}

/// Owns the device key: its seed is created on first use and kept in secure
/// storage across logins. Before signing it asks [DeviceKeyEnrollment] to
/// enroll the key with the current login, so the first exchange after install
/// already carries an enrolled key.
@LazySingleton(as: RelayDeviceSigner)
class DeviceKeyRelaySigner({
  required final SecureStorageRepository _storage,
  required final DeviceKeyEnrollment _enrollment,
  required final RelayCryptoService _cryptoService,
}) implements RelayDeviceSigner {
  Future<SimpleKeyPair>? _keyPair;

  @override
  Future<({SimplePublicKey deviceKey, String signature})> signKeyExchange({
    required SimplePublicKey phoneEphemeralKey,
    required bool forceEnrollment,
  }) async {
    final keyPair = await _loadKeyPair();
    final deviceKey = await keyPair.extractPublicKey();
    await _enrollment.enrollDeviceKey(
      publicKey: _cryptoService.encodeIdentityPublicKey(key: deviceKey),
      force: forceEnrollment,
    );
    final signature = await _cryptoService.signPhoneKeyExchange(
      deviceKeyPair: keyPair,
      phoneEphemeralKey: phoneEphemeralKey,
    );
    return (deviceKey: deviceKey, signature: signature);
  }

  @override
  Future<void> forgetDeviceKey() async {
    await _storage.delete(key: CoreSecretKey.deviceKeySeed);
    _keyPair = null;
  }

  /// Loaded once per process; a failed load is retried on the next call.
  Future<SimpleKeyPair> _loadKeyPair() {
    return _keyPair ??= _readOrCreateKeyPair().catchError((Object error, StackTrace stackTrace) {
      _keyPair = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<SimpleKeyPair> _readOrCreateKeyPair() async {
    final storedSeed = await _storage.read(key: CoreSecretKey.deviceKeySeed);
    if (storedSeed != null) {
      return await _cryptoService.importIdentityKeyPair(seed: base64.decode(storedSeed));
    }
    final keyPair = await _cryptoService.generateIdentityKeyPair();
    final seed = await _cryptoService.exportIdentitySeed(keyPair: keyPair);
    await _storage.write(key: CoreSecretKey.deviceKeySeed, value: base64.encode(seed));
    return keyPair;
  }
}
