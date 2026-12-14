import "package:injectable/injectable.dart";
import "package:meta/meta.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/relay/bridge_key_lookup.dart";
import "../../capabilities/relay/in_memory_room_key_record_storage.dart";
import "../../capabilities/relay/relay_config.dart";
import "../../capabilities/relay/relay_device_signer.dart";
import "../../capabilities/relay/relay_request_id_generator.dart";
import "../../capabilities/server_connection/connection_service.dart";
import "../../logging/logging.dart";

/// Reads from a computer other than the one the app works on, without
/// switching to it.
///
/// Each read opens a relay connection of its own, pinned to that computer,
/// sends one GET and closes it. It runs the same verified handshake as the
/// app's own connection, but its room key stays in memory, so it never resumes
/// and the app's stored records stay untouched. The relay caps an account's
/// phone connections, so callers read one computer at a time.
@lazySingleton
class ComputerPeekClient({
  required final RelayCryptoService _cryptoService,
  required final AuthTokenProvider _authTokenProvider,
  required final RelayDeviceSigner _deviceSigner,
  required final BridgeKeyLookup _bridgeKeyLookup,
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
      relayUrl: relayUrl,
      cryptoService: _cryptoService,
      roomKeyStorage: InMemoryRoomKeyRecordStorage(),
      deviceSigner: _deviceSigner,
      bridgeKeyLookup: _bridgeKeyLookup,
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
