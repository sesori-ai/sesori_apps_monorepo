import "dart:async";
import "dart:convert";

import "package:sesori_bridge/src/api/models/record_first_session_request.dart";
import "package:sesori_bridge/src/api/sesori_server_api.dart";
import "package:sesori_bridge/src/auth/bridge_id_provider.dart";
import "package:sesori_bridge/src/auth/token_refresher.dart";
import "package:sesori_bridge/src/foundation/abortable_request.dart";

/// Records the first-session requests it gets, with the token each was sent
/// with; waits for [pending] when set, and fails the next call with [failure]
/// when set.
class FakeFirstSessionServerApi() implements SesoriServerApi {
  final List<RecordFirstSessionRequest> requests = [];
  final List<String> accessTokens = [];
  Object? failure;
  Completer<void>? pending;

  @override
  Future<void> recordFirstSession({
    required RecordFirstSessionRequest request,
    required String accessToken,
    required AbortSignal abortSignal,
  }) async {
    requests.add(request);
    accessTokens.add(accessToken);
    if (pending case final pending?) await pending.future;
    if (failure case final failure?) {
      this.failure = null;
      throw failure;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(invocation.memberName.toString());
}

class const FixedBridgeIdProvider(@override final String? bridgeId) implements BridgeIdProvider;

/// Hands out [token], which a test can change to switch accounts.
class SwitchableTokenRefresher({required var String token}) implements TokenRefresher {
  @override
  Future<String> getAccessToken({bool forceRefresh = false}) async => token;
}

/// An unsigned JWT whose only claim is [userId].
String unsignedJwt({required String userId}) {
  String encode(Map<String, Object> json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll("=", "");
  return "${encode({"alg": "none"})}.${encode({"userId": userId})}.signature";
}
