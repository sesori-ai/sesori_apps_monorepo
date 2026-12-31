import "dart:convert";

import "package:http/http.dart" as http;
import "package:sesori_shared/sesori_shared.dart"
    show DismissNotificationRequest, SendNotificationPayload, SendNotificationResponse, jsonDecodeMap;

import "../auth/token_refresher.dart";
import "push_send_exception.dart";

class PushNotificationClient({
  required final String authBackendURL,
  required final TokenRefresher _tokenRefreshManager,
  required final http.Client _client,
}) {
  /// Sends [payload] and returns what the auth server knows about its
  /// delivery. Throws on a failed request or a reply it can't read.
  Future<SendNotificationResponse> sendNotification({required SendNotificationPayload payload}) async {
    final response = await _post(path: "/notifications/send", body: payload.toJson());
    return SendNotificationResponse.fromJson(jsonDecodeMap(response.body));
  }

  /// Asks the auth server to take a sent push back on every device of the
  /// user. Throws on a failed request; an auth server without the route
  /// answers 404.
  Future<void> dismissNotification({required DismissNotificationRequest request}) async {
    await _post(path: "/notifications/dismiss", body: request.toJson());
  }

  Future<http.Response> _post({required String path, required Map<String, dynamic> body}) async {
    final token = await _tokenRefreshManager.getAccessToken();
    var response = await _sendPost(path: path, body: body, token: token);
    var isRetry = false;

    // 401: force refresh and retry once
    if (response.statusCode == 401) {
      final refreshedToken = await _tokenRefreshManager.getAccessToken(forceRefresh: true);
      response = await _sendPost(path: path, body: body, token: refreshedToken);
      isRetry = true;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PushSendException(statusCode: response.statusCode, isRetry: isRetry);
    }
    return response;
  }

  Future<http.Response> _sendPost({
    required String path,
    required Map<String, dynamic> body,
    required String token,
  }) {
    return _client.post(
      Uri.parse("$authBackendURL$path"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(body),
    );
  }
}
