import "package:cryptography/cryptography.dart";

/// This app install's Ed25519 device key I_p, which signs the relay key
/// exchange so the bridge can check it against the account's key directory.
abstract interface class DeviceKeyProvider() {
  /// The device key pair, created on first use. When the current login has
  /// not enrolled it with the auth server yet, this enrolls it first. A failed
  /// enrollment is logged and the key is still returned: the bridge then
  /// refuses the exchange, and the next call tries to enroll again.
  Future<SimpleKeyPair> enrolledDeviceKeyPair();
}
