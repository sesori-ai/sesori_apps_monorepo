import "dart:convert";
import "dart:developer" as developer;

import "package:cryptography/cryptography.dart";
import "package:http/http.dart" as http;
import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "auth_config.dart";
import "interfaces/bridge_identity_key_registrar.dart";
import "interfaces/device_key_provider.dart";
import "models/auth_secret_key.dart";
import "storage/token_storage_service.dart";

/// This app's writer to the auth server's key directory. It owns the device
/// key (created on first use, enrolled with the current login's refresh
/// token, and its enrollment deleted at logout) and registers the identity
/// key of a bridge the desktop app hosts. Every write carries the refresh
/// token, which the relay never sees, so an access-token holder cannot forge
/// one.
@lazySingleton
class KeyDirectoryService({
  required final http.Client _client,
  required final TokenStorageService _tokenStorage,
  required final SecureStorageRepository _storage,
  required final RelayCryptoService _cryptoService,
}) implements DeviceKeyProvider, BridgeIdentityKeyRegistrar {
  static const _requestTimeout = Duration(seconds: 15);
  static const _logoutRequestTimeout = Duration(seconds: 5);

  Future<SimpleKeyPair>? _deviceKeyPair;
  Future<SimpleKeyPair>? _activeEnrollment;

  /// The refresh token of the login that enrolled the device key in this
  /// process. Kept in memory only: a new login (or a rotated token) enrolls
  /// again, which the server treats as a no-op for a known key.
  String? _enrolledWithRefreshToken;

  @override
  Future<SimpleKeyPair> enrolledDeviceKeyPair() {
    return _activeEnrollment ??= _enrollDeviceKey().whenComplete(() => _activeEnrollment = null);
  }

  Future<SimpleKeyPair> _enrollDeviceKey() async {
    final keyPair = await _loadDeviceKeyPair();
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken == _enrolledWithRefreshToken) return keyPair;
    try {
      final publicKey = _cryptoService.encodeIdentityPublicKey(key: await keyPair.extractPublicKey());
      await _post(
        path: "/auth/device-keys",
        body: DeviceKeyRequest(refreshToken: refreshToken, publicKey: publicKey).toJson(),
        timeout: _requestTimeout,
        context: "Device key enrollment",
      );
      _enrolledWithRefreshToken = refreshToken;
    } catch (error, stackTrace) {
      _log(message: "Failed to enroll the device key", error: error, stackTrace: stackTrace);
    }
    return keyPair;
  }

  /// Removes this device's key from the account's directory. Called at logout
  /// while the refresh token is still valid. Best effort: a failure is logged
  /// and never blocks the logout.
  Future<void> deleteDeviceKeyEnrollment() async {
    _enrolledWithRefreshToken = null;
    try {
      final seed = await _storage.read(key: AuthSecretKey.deviceKeySeed);
      final refreshToken = await _tokenStorage.getRefreshToken();
      // No key was ever created, or there is no login to delete it from.
      if (seed == null || refreshToken == null) return;
      final keyPair = await _cryptoService.importIdentityKeyPair(seed: base64.decode(seed));
      final publicKey = _cryptoService.encodeIdentityPublicKey(key: await keyPair.extractPublicKey());
      await _post(
        path: "/auth/device-keys/delete",
        body: DeviceKeyRequest(refreshToken: refreshToken, publicKey: publicKey).toJson(),
        timeout: _logoutRequestTimeout,
        context: "Device key deletion",
      );
    } catch (error, stackTrace) {
      _log(message: "Failed to delete the device key enrollment at logout", error: error, stackTrace: stackTrace);
    }
  }

  @override
  Future<void> registerBridgeIdentityKey({required String bridgeId, required String identityKey}) async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null) {
      throw StateError("No refresh token to register the identity key of bridge $bridgeId");
    }
    final response = await _client
        .put(
          Uri.parse("$authBaseUrl/auth/bridges/${Uri.encodeComponent(bridgeId)}/identity-key"),
          headers: _jsonHeaders,
          body: jsonEncode(BridgeIdentityKeyRequest(refreshToken: refreshToken, identityKey: identityKey).toJson()),
        )
        .timeout(_requestTimeout);
    _ensureSuccess(response: response, context: "Bridge identity key registration");
  }

  /// The device key pair, read from secure storage or created and stored on
  /// first use. Loaded once per process; a failed load is retried next call.
  Future<SimpleKeyPair> _loadDeviceKeyPair() {
    return _deviceKeyPair ??= _readOrCreateDeviceKeyPair().catchError((Object error, StackTrace stackTrace) {
      _deviceKeyPair = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<SimpleKeyPair> _readOrCreateDeviceKeyPair() async {
    final storedSeed = await _storage.read(key: AuthSecretKey.deviceKeySeed);
    if (storedSeed != null) {
      return await _cryptoService.importIdentityKeyPair(seed: base64.decode(storedSeed));
    }
    final keyPair = await _cryptoService.generateIdentityKeyPair();
    final seed = await _cryptoService.exportIdentitySeed(keyPair: keyPair);
    await _storage.write(key: AuthSecretKey.deviceKeySeed, value: base64.encode(seed));
    return keyPair;
  }

  Future<void> _post({
    required String path,
    required Map<String, dynamic> body,
    required Duration timeout,
    required String context,
  }) async {
    final response = await _client
        .post(Uri.parse("$authBaseUrl$path"), headers: _jsonHeaders, body: jsonEncode(body))
        .timeout(timeout);
    _ensureSuccess(response: response, context: context);
  }

  static const _jsonHeaders = {"Accept": "application/json", "Content-Type": "application/json"};

  static void _ensureSuccess({required http.Response response, required String context}) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError("$context failed (HTTP ${response.statusCode})");
    }
  }

  static void _log({required String message, required Object error, required StackTrace stackTrace}) {
    developer.log(message, error: error, stackTrace: stackTrace, name: "sesori_auth");
  }
}
