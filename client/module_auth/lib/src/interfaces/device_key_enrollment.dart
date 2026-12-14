/// Enrolls this app install's device key with the auth server's key
/// directory, so a bridge can check the key exchange the device key signs.
abstract interface class DeviceKeyEnrollment() {
  /// Enrolls [publicKey] (the Ed25519 device key, padded base64) with the
  /// current login, once per login in this process unless [force] is set.
  /// Does nothing without a login. Throws when the auth server cannot be
  /// reached or refuses; the next call tries again.
  Future<void> enrollDeviceKey({required String publicKey, required bool force});
}
