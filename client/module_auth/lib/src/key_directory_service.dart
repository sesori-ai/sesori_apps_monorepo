import "dart:convert";

import "package:http/http.dart" as http;
import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "auth_config.dart";
import "interfaces/bridge_identity_key_registrar.dart";
import "storage/token_storage_service.dart";

/// This app's writer to the auth server's key directory. It registers the
/// identity key of a bridge the desktop app hosts. Every write carries the
/// refresh token, which the relay never sees, so an access-token holder
/// cannot forge one.
@LazySingleton(as: BridgeIdentityKeyRegistrar)
class KeyDirectoryService({
  required final http.Client _client,
  required final TokenStorageService _tokenStorage,
}) implements BridgeIdentityKeyRegistrar {
  static const _requestTimeout = Duration(seconds: 15);

  @override
  Future<void> registerBridgeIdentityKey({required String bridgeId, required String identityKey}) async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null) {
      throw StateError("No refresh token to register the identity key of bridge $bridgeId");
    }
    final response = await _client
        .put(
          Uri.parse("$authBaseUrl/auth/bridges/${Uri.encodeComponent(bridgeId)}/identity-key"),
          headers: const {"Accept": "application/json", "Content-Type": "application/json"},
          body: jsonEncode(BridgeIdentityKeyRequest(refreshToken: refreshToken, identityKey: identityKey).toJson()),
        )
        .timeout(_requestTimeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError("Bridge identity key registration failed (HTTP ${response.statusCode})");
    }
  }
}
