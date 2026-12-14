import "package:cryptography/cryptography.dart";
import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Signs this app install's v2 `key_exchange` with its Ed25519 device key I_p.
abstract interface class RelayDeviceSigner() {
  /// The device key I_p and its signature over the phone transcript for the
  /// ephemeral key [phoneEphemeralKey] (E_p).
  Future<({SimplePublicKey deviceKey, String signature})> signKeyExchange({
    required SimplePublicKey phoneEphemeralKey,
  });
}

/// Signs with the [DeviceKeyProvider] key, which enrolls it with the auth
/// server first when needed, so the first exchange after install already
/// carries an enrolled key.
@LazySingleton(as: RelayDeviceSigner)
class DeviceKeyRelaySigner({
  required final DeviceKeyProvider _deviceKeyProvider,
  required final RelayCryptoService _cryptoService,
}) implements RelayDeviceSigner {
  @override
  Future<({SimplePublicKey deviceKey, String signature})> signKeyExchange({
    required SimplePublicKey phoneEphemeralKey,
  }) async {
    final deviceKeyPair = await _deviceKeyProvider.enrolledDeviceKeyPair();
    final signature = await _cryptoService.signPhoneKeyExchange(
      deviceKeyPair: deviceKeyPair,
      phoneEphemeralKey: phoneEphemeralKey,
    );
    return (deviceKey: await deviceKeyPair.extractPublicKey(), signature: signature);
  }
}
