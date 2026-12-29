import "dart:async";
import "dart:convert";
import "dart:isolate";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/relay/relay_client.dart";
import "../../capabilities/relay/relay_request_id_generator.dart";
import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../logging/logging.dart";

@lazySingleton
class RelayHttpApiClient(final ConnectionService _connectionService) {
  /// How long a request waits for its response unless its caller sets longer.
  static const Duration defaultRequestTimeout = Duration(seconds: 30);
  static const String _sensitiveParsingErrorMarker = "Sensitive response omitted";

  final RelayRequestIdGenerator _requestIdGenerator = RelayRequestIdGenerator();

  // ignore: no_slop_linter/prefer_required_named_parameters, optional HTTP parameters
  Future<ApiResponse<T>> get<T>(
    String path, {
    required RequestComputer computer,
    required T Function(Map<String, dynamic> json) fromJson,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _request(
    computer: computer,
    method: HttpMethod.get,
    path: path,
    fromJson: fromJson,
    queryParameters: queryParameters,
    body: null,
    extraHeaders: headers,
    timeout: defaultRequestTimeout,
    acceptsDeflatedResponse: true,
    sensitiveResponse: false,
    decodesInBackground: false,
  );

  /// A GET whose response is large enough that decoding it on the UI isolate
  /// would stall frames, so it decodes on a short-lived isolate instead.
  Future<ApiResponse<T>> getDecodedInBackground<T>({
    required RequestComputer computer,
    required String path,
    required T Function(Map<String, dynamic> json) fromJson,
  }) => _request(
    computer: computer,
    method: HttpMethod.get,
    path: path,
    fromJson: fromJson,
    queryParameters: null,
    body: null,
    extraHeaders: null,
    timeout: defaultRequestTimeout,
    acceptsDeflatedResponse: true,
    sensitiveResponse: false,
    decodesInBackground: true,
  );

  // ignore: no_slop_linter/prefer_required_named_parameters, optional HTTP parameters
  Future<ApiResponse<T>> post<T>(
    String path, {
    required RequestComputer computer,
    required T Function(Map<String, dynamic> json) fromJson,
    // ignore: no_slop_linter/prefer_specific_type
    required Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
    Duration timeout = defaultRequestTimeout,
  }) => _request(
    computer: computer,
    method: HttpMethod.post,
    path: path,
    fromJson: fromJson,
    queryParameters: queryParameters,
    body: body,
    extraHeaders: headers,
    timeout: timeout,
    acceptsDeflatedResponse: true,
    sensitiveResponse: false,
    decodesInBackground: false,
  );

  Future<ApiResponse<T>> postWithTimeout<T>(
    String path, {
    required RequestComputer computer,
    required T Function(Map<String, dynamic> json) fromJson,
    // ignore: no_slop_linter/prefer_specific_type
    required Object body,
    required Duration timeout,
  }) => _request(
    computer: computer,
    method: HttpMethod.post,
    path: path,
    fromJson: fromJson,
    queryParameters: null,
    body: body,
    extraHeaders: null,
    timeout: timeout,
    // Attachment bytes are already compressed; deflating them gains little.
    acceptsDeflatedResponse: false,
    sensitiveResponse: true,
    decodesInBackground: false,
  );

  /// A POST whose response is large enough that decoding it on the UI isolate
  /// would stall frames, so it decodes on a short-lived isolate instead. A
  /// [sensitiveResponse] body is left out of error reports.
  Future<ApiResponse<T>> postDecodedInBackground<T>({
    required RequestComputer computer,
    required String path,
    required T Function(Map<String, dynamic> json) fromJson,
    // ignore: no_slop_linter/prefer_specific_type, any JSON-serializable request body, as for post
    required Object body,
    required bool sensitiveResponse,
    required Duration timeout,
  }) => _request(
    computer: computer,
    method: HttpMethod.post,
    path: path,
    fromJson: fromJson,
    queryParameters: null,
    body: body,
    extraHeaders: null,
    timeout: timeout,
    acceptsDeflatedResponse: true,
    sensitiveResponse: sensitiveResponse,
    decodesInBackground: true,
  );

  // ignore: no_slop_linter/prefer_required_named_parameters, optional HTTP parameters
  Future<ApiResponse<T>> patch<T>(
    String path, {
    required RequestComputer computer,
    required T Function(Map<String, dynamic> json) fromJson,
    // ignore: no_slop_linter/prefer_specific_type
    required Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _request(
    computer: computer,
    method: HttpMethod.patch,
    path: path,
    fromJson: fromJson,
    queryParameters: queryParameters,
    body: body,
    extraHeaders: headers,
    timeout: defaultRequestTimeout,
    acceptsDeflatedResponse: true,
    sensitiveResponse: false,
    decodesInBackground: false,
  );

  // ignore: no_slop_linter/prefer_required_named_parameters, optional HTTP parameters
  Future<ApiResponse<T>> delete<T>(
    String path, {
    required RequestComputer computer,
    required T Function(Map<String, dynamic> json) fromJson,
    // ignore: no_slop_linter/prefer_specific_type
    Object? body,
    Map<String, String>? queryParameters,
    Map<String, String>? headers,
  }) => _request(
    computer: computer,
    method: HttpMethod.delete,
    path: path,
    fromJson: fromJson,
    queryParameters: queryParameters,
    body: body,
    extraHeaders: headers,
    timeout: defaultRequestTimeout,
    acceptsDeflatedResponse: true,
    sensitiveResponse: false,
    decodesInBackground: false,
  );

  Future<ApiResponse<T>> _request<T>({
    required RequestComputer computer,
    required HttpMethod method,
    required String path,
    required T Function(Map<String, dynamic> json) fromJson,
    required Map<String, String>? queryParameters,
    // ignore: no_slop_linter/prefer_specific_type
    required Object? body,
    required Map<String, String>? extraHeaders,
    required Duration timeout,
    required bool acceptsDeflatedResponse,
    required bool sensitiveResponse,
    required bool decodesInBackground,
  }) async {
    final relayClient = _connectionService.relayClient;
    if (relayClient == null || !relayClient.isConnected) {
      return _relayDisconnectedResponse();
    }
    // A relay client serves one computer for its whole life, so from here on
    // the request can only reach this one, however the app moves meanwhile.
    switch (computer) {
      case OnlyComputer(:final bridgeId) when bridgeId != _connectionService.currentStatus.targetBridgeId:
        logw("Request not sent, it was made for another computer: ${method.dioName} $path");
        return ApiResponse.error(ApiError.dartHttpClient(const OtherComputerConnectedException()));
      case OnlyComputer() || ConnectedComputer():
        break;
    }
    return _mapAuthErrors(
      await _sendViaRelay(
        relayClient: relayClient,
        method: method,
        path: path,
        fromJson: fromJson,
        queryParameters: queryParameters,
        body: body,
        extraHeaders: extraHeaders,
        timeout: timeout,
        acceptsDeflatedResponse: acceptsDeflatedResponse,
        sensitiveResponse: sensitiveResponse,
        decodesInBackground: decodesInBackground,
      ),
    );
  }

  ApiResponse<T> _mapAuthErrors<T>(ApiResponse<T> response) {
    if (response case ErrorResponse(error: NonSuccessCodeError(errorCode: 401))) {
      return ApiResponse.error(ApiError.notAuthenticated());
    }
    return response;
  }

  // ignore: no_slop_linter/prefer_required_named_parameters, optional relay request shaping parameters
  Future<ApiResponse<T>> _sendViaRelay<T>({
    required RelayClient relayClient,
    required HttpMethod method,
    required String path,
    required T Function(Map<String, dynamic> json) fromJson,
    Map<String, String>? queryParameters,
    // ignore: no_slop_linter/prefer_specific_type
    Object? body,
    Map<String, String>? extraHeaders,
    required Duration timeout,
    required bool acceptsDeflatedResponse,
    required bool sensitiveResponse,
    required bool decodesInBackground,
  }) async {
    final requestId = _requestIdGenerator();
    final fullPath = Uri(path: path, queryParameters: queryParameters).toString();
    final bodyString = body == null
        ? null
        : body is String
        ? body
        : jsonEncode(body);

    final headers = {
      ...?extraHeaders,
      if (body != null) "content-type": "application/json",
    };

    try {
      final response = await relayClient.sendRequest(
        request: RelayRequest(
          id: requestId,
          method: method.dioName,
          path: fullPath,
          headers: headers,
          body: bodyString,
          acceptsDeflatedResponse: acceptsDeflatedResponse,
        ),
        timeout: timeout,
      );

      if (response.status < 200 || response.status >= 300) {
        return ApiResponse.error(
          ApiError.nonSuccessCode(
            errorCode: response.status,
            rawErrorString: sensitiveResponse ? null : response.body,
          ),
        );
      }

      final responseBody = response.body;
      if (responseBody == null || responseBody.isEmpty) {
        return ApiResponse.error(ApiError.emptyResponse());
      }

      try {
        return ApiResponse.success(
          decodesInBackground
              ? await _decodeInBackground(body: responseBody, fromJson: fromJson)
              : fromJson(jsonDecodeMap(responseBody)),
        );
      } catch (error, stackTrace) {
        final failure = ApiError.jsonParsing(
          jsonString: sensitiveResponse ? _sensitiveParsingErrorMarker : responseBody,
          innerError: error,
        );
        loge("Failed to parse relay response JSON", failure, stackTrace);
        return ApiResponse.error(failure);
      }
    } on TimeoutException catch (error) {
      // The request may have been dispatched before the response was lost;
      // callers (e.g. plugin mutations) must be able to treat this as an
      // uncertain outcome instead of a retryable ordinary failure.
      return ApiResponse.error(ApiError.dartHttpClient(error));
    } on RelayResponseLostException catch (error) {
      return ApiResponse.error(ApiError.dartHttpClient(error));
    } catch (error, stackTrace) {
      loge("Relay API request failed", error, stackTrace);
      return ApiResponse.error(ApiError.generic());
    }
  }

  ApiResponse<T> _relayDisconnectedResponse<T>() {
    return ApiResponse.error(ApiError.dartHttpClient(Exception("Relay is not connected")));
  }
}

/// Top level so the isolate's closure captures only [body] and [fromJson],
/// never the client.
Future<T> _decodeInBackground<T>({
  required String body,
  required T Function(Map<String, dynamic> json) fromJson,
}) => Isolate.run(() => fromJson(jsonDecodeMap(body)));
