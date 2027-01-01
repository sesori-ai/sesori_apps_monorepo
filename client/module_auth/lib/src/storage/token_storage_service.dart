import "dart:convert";
import "dart:developer" as developer;

import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart" show AuthUser, jsonDecodeMap, parseJwtExpiry;

import "../models/auth_secret_key.dart";

/// Stored in place of an account id; no account has it.
const _severalAccounts = "several";

@lazySingleton
class TokenStorageService({required final SecureStorageRepository _storage}) {
  /// Lets the next read start a fresh native key read instead of waiting on
  /// one that never returned.
  void forgetPendingReads() => _storage.forgetPendingMasterKeyRead();

  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    try {
      await _storage.write(key: AuthSecretKey.accessToken, value: accessToken);
      await _storage.write(key: AuthSecretKey.refreshToken, value: refreshToken);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to persist auth tokens",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      rethrow;
    }
  }

  /// Persists the logged-in account (including its username) alongside the auth
  /// tokens, so the session can be shown after an app restart without a network
  /// call. A null [user] clears any previously stored value.
  Future<void> saveUser(AuthUser? user) async {
    try {
      if (user == null) {
        await _storage.delete(key: AuthSecretKey.user);
      } else {
        // First, so an app closed in between still knows what to clear.
        final previous = await getUser();
        if (previous != null && previous.id != user.id) {
          await _storage.write(key: AuthSecretKey.endedSessionAccountId, value: previous.id);
        }
        await _storage.write(key: AuthSecretKey.user, value: jsonEncode(user.toJson()));
      }
    } catch (error, stackTrace) {
      developer.log(
        "Failed to persist user",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      rethrow;
    }
  }

  Future<AuthUser?> getUser() async {
    try {
      final raw = await _storage.read(key: AuthSecretKey.user);
      if (raw == null || raw.isEmpty) return null;
      return AuthUser.fromJson(jsonDecodeMap(raw));
    } catch (error, stackTrace) {
      developer.log(
        "Failed to read user",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      return null;
    }
  }

  Future<String?> _getAccessToken() async {
    try {
      return await _storage.read(key: AuthSecretKey.accessToken);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to read access token",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      return null;
    }
  }

  Future<({String token, Duration validityLeft})?> getAccessToken() async {
    final token = await _getAccessToken();
    if (token == null || token.isEmpty) return null;

    final validityLeft = _validityLeft(token);
    if (validityLeft == null || validityLeft.isNegative) return null;

    return (token: token, validityLeft: validityLeft);
  }

  Future<bool> hasLocallyValidSession() async {
    final refreshToken = await getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) return false;

    if (await getAccessToken() != null) return true;

    final validityLeft = _validityLeft(refreshToken);
    return validityLeft != null && !validityLeft.isNegative;
  }

  Future<String?> getRefreshToken() async {
    try {
      return await _storage.read(key: AuthSecretKey.refreshToken);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to read refresh token",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      return null;
    }
  }

  /// The accounts whose unsent input can still be on this device: the one that
  /// is signed in, and the one whose session ended or that was replaced.
  Future<Set<String>> getKnownAccountIds() async {
    final user = await getUser();
    String? endedId;
    try {
      endedId = await _storage.read(key: AuthSecretKey.endedSessionAccountId);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to read the account of the ended session",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
    }
    return {?user?.id, ?endedId};
  }

  /// Forgets the account before the signed-in one, once nothing of it is left.
  Future<void> clearReplacedAccount() => _storage.delete(key: AuthSecretKey.endedSessionAccountId);

  /// Clears the session and keeps only the account's id, so the next sign-in
  /// can tell whether it is the same account.
  Future<void> clearEndedSession() async {
    final accountIds = await getKnownAccountIds();
    if (accountIds.isEmpty) return await clearTokens();
    try {
      await _storage.write(
        key: AuthSecretKey.endedSessionAccountId,
        // Input of two accounts can be left, so it goes at any next sign-in.
        value: accountIds.length == 1 ? accountIds.single : _severalAccounts,
      );
    } catch (error, stackTrace) {
      developer.log(
        "Failed to keep the account of the ended session",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      return await clearTokens();
    }
    await Future.wait([
      _storage.delete(key: AuthSecretKey.accessToken),
      _storage.delete(key: AuthSecretKey.refreshToken),
      _storage.delete(key: AuthSecretKey.user),
    ]);
  }

  Future<void> clearTokens() async {
    try {
      await Future.wait([
        _storage.delete(key: AuthSecretKey.accessToken),
        _storage.delete(key: AuthSecretKey.refreshToken),
        _storage.delete(key: AuthSecretKey.user),
        _storage.delete(key: AuthSecretKey.endedSessionAccountId),
      ]);
    } catch (error, stackTrace) {
      developer.log(
        "Failed to clear auth tokens",
        error: error,
        stackTrace: stackTrace,
        name: "sesori_auth",
      );
      rethrow;
    }
  }

  Duration? _validityLeft(String token) {
    final expiry = parseJwtExpiry(token);
    if (expiry == null) return null;
    return expiry.difference(DateTime.now().toUtc());
  }
}
