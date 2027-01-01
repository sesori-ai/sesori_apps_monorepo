import "dart:convert";
import "dart:developer" as developer;

import "package:http/http.dart" as http;
import "package:injectable/injectable.dart";
import "package:sesori_persistence/sesori_persistence.dart";
import "package:sesori_shared/sesori_shared.dart";

import "auth_config.dart";
import "interfaces/bridge_identity_key_registrar.dart";
import "interfaces/device_key_enrollment.dart";
import "models/auth_secret_key.dart";
import "storage/token_storage_service.dart";

/// This app's writer to the auth server's key directory. It enrolls the
/// device key the relay handshake signs with (and deletes that enrollment at
/// logout), and registers the identity key of a bridge the desktop app hosts.
/// Every write carries the refresh token, which the relay never sees, so an
/// access-token holder cannot forge one.
@lazySingleton
class KeyDirectoryService({
  required final http.Client _client,
  required final TokenStorageService _tokenStorage,
  required final SecureStorageRepository _storage,
}) implements DeviceKeyEnrollment, BridgeIdentityKeyRegistrar {
  static const _requestTimeout = Duration(seconds: 15);
  static const _logoutRequestTimeout = Duration(seconds: 5);

  /// The (refresh token, public key) pair enrolled in this process. Kept in
  /// memory only: a new login (or a rotated token) enrolls again, which the
  /// server treats as a no-op for a known key.
  ({String refreshToken, String publicKey})? _enrolled;

  /// The login being logged out. Enrollment refuses it, so no key can be
  /// enrolled after its deletion; a new login (or a rotated token) differs.
  String? _loggingOutRefreshToken;

  /// The latest enrollment request, which logout waits for before deleting.
  /// Requests run one after another, so the latest ends after all others.
  Future<void>? _inFlightEnrollment;

  @override
  Future<void> enrollDeviceKey({required String publicKey, required bool force}) async {
    // A previous request's failure is already logged by _enroll.
    final enrollment = (_inFlightEnrollment ?? Future<void>.value())
        .catchError((Object _) {})
        .then((_) => _enroll(publicKey: publicKey, force: force));
    _inFlightEnrollment = enrollment;
    try {
      await enrollment;
    } finally {
      if (identical(_inFlightEnrollment, enrollment)) _inFlightEnrollment = null;
    }
  }

  Future<void> _enroll({required String publicKey, required bool force}) async {
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null) return;
      if (refreshToken == _loggingOutRefreshToken) {
        throw StateError("Device key enrollment refused: this login is logging out");
      }
      final pair = (refreshToken: refreshToken, publicKey: publicKey);
      if (!force && pair == _enrolled) return;
      await _post(
        path: "/auth/device-keys",
        body: DeviceKeyRequest(refreshToken: refreshToken, publicKey: publicKey).toJson(),
        timeout: _requestTimeout,
        context: "Device key enrollment",
      );
      await _storage.write(key: AuthSecretKey.enrolledDeviceKey, value: publicKey);
      // Only after the local record exists, so a failed write is redone.
      _enrolled = pair;
    } catch (error, stackTrace) {
      _log(message: "Failed to enroll the device key", error: error, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Removes this device's key from the account's directory. Called at logout
  /// while the refresh token is still valid. It stops admitting enrollments
  /// for this login and waits for one in flight first, so none can land after
  /// the deletion. Best effort: a failure is logged and never blocks the
  /// logout. The stored key is forgotten either way.
  Future<void> deleteDeviceKeyEnrollment() async {
    _enrolled = null;
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      _loggingOutRefreshToken = refreshToken;
      final inFlight = _inFlightEnrollment;
      // Its failure is already logged by _enroll; only its end matters.
      if (inFlight != null) await inFlight.catchError((Object _) {});
      final publicKey = await _storage.read(key: AuthSecretKey.enrolledDeviceKey);
      // Nothing was enrolled, or there is no login to delete it from.
      if (publicKey == null || refreshToken == null) return;
      await _post(
        path: "/auth/device-keys/delete",
        body: DeviceKeyRequest(refreshToken: refreshToken, publicKey: publicKey).toJson(),
        timeout: _logoutRequestTimeout,
        context: "Device key deletion",
      );
    } catch (error, stackTrace) {
      _log(message: "Failed to delete the device key enrollment at logout", error: error, stackTrace: stackTrace);
    } finally {
      await forgetEnrolledKey();
    }
  }

  /// Undoes the logout guard of [deleteDeviceKeyEnrollment] when that logout
  /// failed and the session stays, so the next call enrolls the deleted key
  /// again.
  void reopenDeviceKeyEnrollment() {
    _loggingOutRefreshToken = null;
    _enrolled = null;
  }

  /// Forgets the stored key without telling the server. Never throws.
  Future<void> forgetEnrolledKey() async {
    _enrolled = null;
    try {
      await _storage.delete(key: AuthSecretKey.enrolledDeviceKey);
    } catch (error, stackTrace) {
      _log(message: "Failed to forget the enrolled device key", error: error, stackTrace: stackTrace);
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
