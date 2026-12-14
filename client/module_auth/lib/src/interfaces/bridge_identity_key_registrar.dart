/// Registers a bridge's Ed25519 identity key in the account's key directory.
///
/// Used by the desktop app for the bridge it hosts: that bridge holds only an
/// access token, which cannot write keys, so the app registers the key with
/// its own refresh token.
abstract interface class BridgeIdentityKeyRegistrar() {
  /// Sets or replaces the identity key of [bridgeId]
  /// (`PUT /auth/bridges/:bridgeId/identity-key`). Throws when the auth
  /// server does not accept it or cannot be reached.
  Future<void> registerBridgeIdentityKey({required String bridgeId, required String identityKey});
}
