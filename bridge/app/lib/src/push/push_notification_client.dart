import "dart:convert";

import "package:http/http.dart" as http;
import "package:sesori_shared/sesori_shared.dart" show SendNotificationPayload, SendNotificationResponse, jsonDecodeMap;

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
    final token = await _tokenRefreshManager.getAccessToken();
    var response = await _sendPost(payload: payload, token: token);
    var isRetry = false;

    // 401: force refresh and retry once
    if (response.statusCode == 401) {
      final refreshedToken = await _tokenRefreshManager.getAccessToken(forceRefresh: true);
      response = await _sendPost(payload: payload, token: refreshedToken);
      isRetry = true;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PushSendException(statusCode: response.statusCode, isRetry: isRetry);
    }
    return SendNotificationResponse.fromJson(jsonDecodeMap(response.body));
  }

  Future<http.Response> _sendPost({required SendNotificationPayload payload, required String token}) {
    return _client.post(
      Uri.parse("$authBackendURL/notifications/send"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(payload.toJson()),
    );
  }
}
