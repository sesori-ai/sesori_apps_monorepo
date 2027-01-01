import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// Side chats carry prompt and answer text, so both routes keep their
/// responses out of error reports.
@lazySingleton
class SideChatApi({required final RelayHttpApiClient _client}) {
  /// Above the bridge's longest per-plugin bound for one side question, so
  /// the bridge's own answer or refusal arrives first.
  static const _askTimeout = Duration(minutes: 3, seconds: 30);

  Future<ApiResponse<SideChatListResponse>> listSideChats({
    required OnlyComputer computer,
    required String sessionId,
  }) => _client.postWithTimeout(
    "/session/side-chats",
    fromJson: SideChatListResponse.fromJson,
    body: SessionIdRequest(sessionId: sessionId),
    timeout: RelayHttpApiClient.defaultRequestTimeout,
    computer: computer,
  );

  Future<ApiResponse<AskSideQuestionResponse>> askSideQuestion({
    required OnlyComputer computer,
    required AskSideQuestionRequest request,
  }) => _client.postWithTimeout(
    "/session/side-question",
    fromJson: AskSideQuestionResponse.fromJson,
    body: request,
    timeout: _askTimeout,
    computer: computer,
  );

  /// The bridge answers once it has taken the merge on and summarizes on its
  /// own afterwards, so the default timeout fits.
  Future<ApiResponse<SuccessEmptyResponse>> mergeSideChat({
    required OnlyComputer computer,
    required MergeSideChatRequest request,
  }) => _client.postWithTimeout(
    "/session/side-chats/merge",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    timeout: RelayHttpApiClient.defaultRequestTimeout,
    computer: computer,
  );
}
