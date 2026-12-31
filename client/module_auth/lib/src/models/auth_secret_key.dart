import "package:sesori_persistence/sesori_persistence.dart";

/// Persisted spellings are stable; enum names are not the storage contract.
enum AuthSecretKey({@override required final String storageKey}) implements SecretStorageKey {
  accessToken(storageKey: "access_token"),
  refreshToken(storageKey: "refresh_token"),
  user(storageKey: "auth_user"),
  // COMPATIBILITY 2026-11-02 (v1.12.0): released app builds (app-v1.0.5,
  // app-v1.0.6) wrote this key; nothing reads it now. The deprecated
  // native-storage v1 importer still copies it and logout still clears it.
  // Remove the key and its clear calls when that importer retires.
  pkceVerifier(storageKey: "pkce_verifier"),
  oauthProvider(storageKey: "oauth_provider"),
  oauthSessionToken(storageKey: "oauth_session_token"),
  oauthSessionExpiry(storageKey: "oauth_session_expiry"),
  oauthAuthUrl(storageKey: "oauth_auth_url"),
  oauthDeviceName(storageKey: "oauth_device_name"),
  lastSignInProvider(storageKey: "last_sign_in_provider"),

  /// The device public key this install enrolled, so logout can delete it.
  enrolledDeviceKey(storageKey: "enrolled_device_key_v1"),

  /// The id of the account whose session ended by itself, until someone logs
  /// out or another account signed in and what it left unsent is cleared.
  endedSessionAccountId(storageKey: "ended_session_account_id"),
}
