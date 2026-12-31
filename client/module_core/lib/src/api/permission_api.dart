import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

@lazySingleton
class PermissionApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<void>> replyToPermission({
    required OnlyComputer computer,
    required String requestId,
    required String sessionId,
    required PermissionReply reply,
  }) {
    return _client.post(
      "/permission/reply",
      fromJson: SuccessEmptyResponse.fromJson,
      body: ReplyToPermissionRequest(requestId: requestId, sessionId: sessionId, reply: reply),
      computer: computer,
    );
  }
}
