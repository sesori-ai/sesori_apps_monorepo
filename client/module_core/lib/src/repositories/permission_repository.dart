import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/permission_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "models/permission_reply_result.dart";

@lazySingleton
class PermissionRepository({required final PermissionApi _api}) {
  /// Succeeds once the request is no longer pending. A 409 means the bridge
  /// settled it without applying the reply, as for an agent's task request
  /// whose task changed since; the bridge reports that outcome in the session.
  /// A 404 means the harness no longer has it, for example because another
  /// surface answered it first. A retry would fail the same way, so neither
  /// is a failure. The bridge names the reason when the harness ended the
  /// request itself.
  Future<ApiResponse<PermissionReplyResult>> replyToPermission({
    required OnlyComputer computer,
    required String requestId,
    required String sessionId,
    required PermissionReply reply,
  }) async {
    final response = await _api.replyToPermission(
      computer: computer,
      requestId: requestId,
      sessionId: sessionId,
      reply: reply,
    );
    switch (response) {
      case SuccessResponse():
        return ApiResponse.success(PermissionReplyResult.settled);
      case ErrorResponse(
        error: NonSuccessCodeError(errorCode: final errorCode && (404 || 409), :final rawErrorString),
      ):
        logi("Permission $requestId is no longer pending ($errorCode): $rawErrorString");
        return ApiResponse.success(_endedResult(rawError: rawErrorString));
      case ErrorResponse(:final error):
        return ApiResponse.error(error);
    }
  }

  static PermissionReplyResult _endedResult({required String? rawError}) {
    if (rawError == null) return PermissionReplyResult.settled;
    final PermissionReplyErrorCode code;
    try {
      code = PermissionReplyErrorResponse.fromJson(jsonDecodeMap(rawError)).code;
    } on Object {
      // Other refusals and older bridges answer in plain text.
      return PermissionReplyResult.settled;
    }
    return switch (code) {
      PermissionReplyErrorCode.unanswered => PermissionReplyResult.unanswered,
      PermissionReplyErrorCode.refusedOrUnanswered => PermissionReplyResult.refusedOrUnanswered,
      PermissionReplyErrorCode.alreadyAnswered => PermissionReplyResult.alreadyAnswered,
      PermissionReplyErrorCode.unknown => PermissionReplyResult.settled,
    };
  }
}
