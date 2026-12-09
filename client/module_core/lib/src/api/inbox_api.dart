import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

/// The question pages and To-dos Sesori files for the user, per profile.
@lazySingleton
class InboxApi({required final RelayHttpApiClient _client}) {
  Future<ApiResponse<SesoriInbox>> getInbox({required String profileId}) =>
      _client.get("/inbox", fromJson: SesoriInbox.fromJson, queryParameters: {"profile": profileId});

  Future<ApiResponse<SuccessEmptyResponse>> openPage({required OpenInboxPageRequest request}) =>
      _client.post("/inbox/page/open", fromJson: SuccessEmptyResponse.fromJson, body: request);

  Future<ApiResponse<PageSubmitResult>> submitPage({required SubmitInboxPageRequest request}) =>
      _client.postWithTimeout(
        "/inbox/page/submit",
        fromJson: PageSubmitResult.fromJson,
        body: request,
        timeout: const Duration(seconds: 30),
      );

  Future<ApiResponse<PageSubmitResult>> rejectPage({required RejectInboxPageRequest request}) =>
      _client.postWithTimeout(
        "/inbox/page/reject",
        fromJson: PageSubmitResult.fromJson,
        body: request,
        timeout: const Duration(seconds: 30),
      );

  Future<ApiResponse<TodoSettleResult>> settleTodo({required SettleTodoRequest request}) => _client.postWithTimeout(
    "/todo/settle",
    fromJson: TodoSettleResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
  );

  Future<ApiResponse<TodoSettleResult>> askTodo({required AskTodoRequest request}) => _client.postWithTimeout(
    "/todo/ask",
    fromJson: TodoSettleResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
  );
}
