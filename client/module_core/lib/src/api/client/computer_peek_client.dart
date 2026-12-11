import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/relay/relay_config.dart";
import "../../capabilities/relay/relay_request_id_generator.dart";
import "../../capabilities/relay/room_key_storage.dart";
import "../../capabilities/server_connection/connection_service.dart";
import "../../logging/logging.dart";

/// Reads from a computer other than the one the app works on, without
/// switching to it.
///
/// Each read opens a relay connection of its own, pinned to that computer,
/// sends one GET and closes it. The connection's room key stays in memory,
/// so the app's own connection keeps its stored key. The relay caps an
/// account's phone connections, so callers read one computer at a time.
@lazySingleton
class ComputerPeekClient({
  required final RelayCryptoService _cryptoService,
  required final AuthTokenProvider _authTokenProvider,
  @ignoreParam @visibleForTesting final RelayClientFactory _relayClientFactory = const RelayClientFactory(),
}) {
  static const Duration _requestTimeout = Duration(seconds: 10);

  final RelayRequestIdGenerator _requestIdGenerator = RelayRequestIdGenerator();

  /// GETs [path] from the computer [bridgeId]. Fails when the computer is
  /// offline or does not answer in time.
  Future<ApiResponse<T>> get<T>({
    required String bridgeId,
    required String path,
    required T Function(Map<String, dynamic> json) fromJson,
  }) async {
    final token = await _authTokenProvider.getFreshAccessToken(minTtl: const Duration(minutes: 2));
    if (token == null) return ApiResponse.error(ApiError.notAuthenticated());
    final relayClient = _relayClientFactory.call(
      relayHost: relayHost,
      cryptoService: _cryptoService,
      roomKeyStorage: _InMemoryRoomKeyStorage(),
      authToken: token,
      bridgeId: bridgeId,
    );
    try {
      await relayClient.connect();
      // Held open without a session: the computer is not on the relay.
      if (!relayClient.isConnected) {
        return ApiResponse.error(ApiError.dartHttpClient(Exception("Computer $bridgeId is offline")));
      }
      final response = await relayClient.sendRequest(
        request: RelayRequest(
          id: _requestIdGenerator(),
          method: HttpMethod.get.dioName,
          path: path,
          headers: const {},
          body: null,
        ),
        timeout: _requestTimeout,
      );
      final body = response.body;
      if (response.status == 401) return ApiResponse.error(ApiError.notAuthenticated());
      if (response.status < 200 || response.status >= 300) {
        return ApiResponse.error(ApiError.nonSuccessCode(errorCode: response.status, rawErrorString: body));
      }
      if (body == null || body.isEmpty) return ApiResponse.error(ApiError.emptyResponse());
      try {
        return ApiResponse.success(fromJson(jsonDecodeMap(body)));
      } catch (error, stackTrace) {
        final failure = ApiError.jsonParsing(jsonString: body, innerError: error);
        loge("Failed to parse $path from computer $bridgeId", failure, stackTrace);
        return ApiResponse.error(failure);
      }
    } on Object catch (error, stackTrace) {
      logw("Reading $path from computer $bridgeId failed", error, stackTrace);
      return ApiResponse.error(ApiError.generic());
    } finally {
      await relayClient.disconnect();
    }
  }
}

/// A room key that lives as long as one peek, so the app's stored key for its
/// own computer stays untouched.
class _InMemoryRoomKeyStorage() implements RoomKeyStorage {
  Uint8List? _key;

  @override
  Future<Uint8List?> getRoomKey() async => _key;

  @override
  Future<void> saveRoomKey(Uint8List key) async => _key = key;

  @override
  Future<void> clearRoomKey() async => _key = null;
}
