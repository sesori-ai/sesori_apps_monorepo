import "dart:developer" as developer;

import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../models/auth_secret_key.dart";
import "../models/oauth_handoff.dart";
import "../models/saved_oauth_flow.dart";

@lazySingleton
class OAuthStorageService({required final SecureStorageRepository _storage}) {
  Future<void> clearPkceVerifier() async {
    try {
      await _storage.delete(key: AuthSecretKey.pkceVerifier);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to clear PKCE verifier",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      rethrow;
    }
  }

  Future<void> clearAuthProvider() async {
    try {
      await _storage.delete(key: AuthSecretKey.oauthProvider);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to clear OAuth provider",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      rethrow;
    }
  }

  Future<void> saveOAuthSession({required String sessionToken, required SavedOAuthFlow flow}) async {
    final handoff = flow.handoff;
    try {
      await _storage.write(key: AuthSecretKey.oauthProvider, value: flow.provider.key);
      await _storage.write(key: AuthSecretKey.oauthAuthUrl, value: handoff.authUrl.toString());
      await _storage.write(key: AuthSecretKey.oauthDeviceName, value: handoff.deviceName);
      await _storage.write(key: AuthSecretKey.oauthSessionToken, value: sessionToken);
      await _storage.write(key: AuthSecretKey.oauthSessionExpiry, value: handoff.expiresAt.toIso8601String());
    } catch (error, stackTrace) {
      developer.log(
        "Failed to persist OAuth session",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      rethrow;
    }
  }

  Future<({String? sessionToken, DateTime? expiresAt})> getOAuthSession() async {
    try {
      final sessionToken = await _storage.read(key: AuthSecretKey.oauthSessionToken);
      final expiryString = await _storage.read(key: AuthSecretKey.oauthSessionExpiry);
      if (sessionToken == null || expiryString == null) {
        return (sessionToken: null, expiresAt: null);
      }
      final expiresAt = DateTime.tryParse(expiryString);
      if (expiresAt == null) {
        await _storage.delete(key: AuthSecretKey.oauthSessionToken);
        await _storage.delete(key: AuthSecretKey.oauthSessionExpiry);
        return (sessionToken: null, expiresAt: null);
      }
      return (sessionToken: sessionToken, expiresAt: expiresAt);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to read OAuth session",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      return (sessionToken: null, expiresAt: null);
    }
  }

  /// What the login screen needs to show the saved session again, or null when
  /// any part of it is missing or unreadable.
  Future<({String sessionToken, SavedOAuthFlow flow})?> getSavedOAuthFlow() async {
    final (:sessionToken, :expiresAt) = await getOAuthSession();
    if (sessionToken == null || expiresAt == null) return null;
    final provider = AuthProvider.fromKey(await _storage.read(key: AuthSecretKey.oauthProvider));
    final authUrl = Uri.tryParse(await _storage.read(key: AuthSecretKey.oauthAuthUrl) ?? "");
    final deviceName = await _storage.read(key: AuthSecretKey.oauthDeviceName);
    if (provider is! OAuthProvider || authUrl == null || !authUrl.hasScheme || deviceName == null) return null;
    return (
      sessionToken: sessionToken,
      flow: SavedOAuthFlow(
        provider: provider,
        handoff: OAuthHandoff(authUrl: authUrl, expiresAt: expiresAt, deviceName: deviceName),
      ),
    );
  }

  Future<void> clearOAuthSession() async {
    try {
      await _storage.delete(key: AuthSecretKey.oauthSessionToken);
      await _storage.delete(key: AuthSecretKey.oauthSessionExpiry);
      await _storage.delete(key: AuthSecretKey.oauthAuthUrl);
      await _storage.delete(key: AuthSecretKey.oauthDeviceName);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to clear OAuth session",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      rethrow;
    }
  }
}
