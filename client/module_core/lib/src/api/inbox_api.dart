import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The question pages and To-dos Sesori files for the user, per profile.
@lazySingleton
class InboxApi({required final RelayHttpApiClient _client}) {
  /// The waiting items and the [settledLimit] newest settled ones of each kind.
  Future<ApiResponse<SesoriInbox>> getInbox({required String profileId, required int settledLimit}) => _client.get(
    "/inbox",
    fromJson: SesoriInbox.fromJson,
    queryParameters: {"profile": profileId, "settledLimit": "$settledLimit"},
    computer: const ConnectedComputer(),
  );

  /// Up to [limit] settled pages older than the cursor [before], newest first.
  Future<ApiResponse<SesoriInboxSettledPages>> getSettledPages({
    required String profileId,
    required String before,
    required int limit,
  }) => _client.get(
    "/inbox/pages/settled",
    fromJson: SesoriInboxSettledPages.fromJson,
    queryParameters: {"profile": profileId, "before": before, "limit": "$limit"},
    computer: const ConnectedComputer(),
  );

  /// Up to [limit] settled To-dos older than the cursor [before], newest first.
  Future<ApiResponse<SesoriInboxSettledTodos>> getSettledTodos({
    required String profileId,
    required String before,
    required int limit,
  }) => _client.get(
    "/inbox/todos/settled",
    fromJson: SesoriInboxSettledTodos.fromJson,
    queryParameters: {"profile": profileId, "before": before, "limit": "$limit"},
    computer: const ConnectedComputer(),
  );

  Future<ApiResponse<SuccessEmptyResponse>> openPage({
    required OnlyComputer computer,
    required OpenInboxPageRequest request,
  }) => _client.post(
    "/inbox/page/open",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    computer: computer,
  );

  Future<ApiResponse<SuccessEmptyResponse>> setItemRead({
    required OnlyComputer computer,
    required SetInboxItemReadRequest request,
  }) => _client.post(
    "/inbox/item/read",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    computer: computer,
  );

  Future<ApiResponse<SuccessEmptyResponse>> snoozeItem({
    required OnlyComputer computer,
    required SnoozeInboxItemRequest request,
  }) => _client.post(
    "/inbox/item/snooze",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    computer: computer,
  );

  Future<ApiResponse<PageSubmitResult>> submitPage({
    required OnlyComputer computer,
    required SubmitInboxPageRequest request,
  }) => _client.postWithTimeout(
    "/inbox/page/submit",
    fromJson: PageSubmitResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
    computer: computer,
  );

  Future<ApiResponse<PageSubmitResult>> rejectPage({
    required OnlyComputer computer,
    required RejectInboxPageRequest request,
  }) => _client.postWithTimeout(
    "/inbox/page/reject",
    fromJson: PageSubmitResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
    computer: computer,
  );

  Future<ApiResponse<PageSubmitResult>> returnPage({
    required OnlyComputer computer,
    required ReturnInboxPageRequest request,
  }) => _client.postWithTimeout(
    "/inbox/page/return",
    fromJson: PageSubmitResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
    computer: computer,
  );

  Future<ApiResponse<TodoSettleResult>> settleTodo({
    required OnlyComputer computer,
    required SettleTodoRequest request,
  }) => _client.postWithTimeout(
    "/todo/settle",
    fromJson: TodoSettleResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
    computer: computer,
  );

  Future<ApiResponse<TodoSettleResult>> answerApproval({
    required OnlyComputer computer,
    required AnswerApprovalRequest request,
    required Duration timeout,
  }) => _client.postWithTimeout(
    "/todo/approval",
    fromJson: TodoSettleResult.fromJson,
    body: request,
    timeout: timeout,
    computer: computer,
  );

  Future<ApiResponse<TodoSettleResult>> askTodo({required OnlyComputer computer, required AskTodoRequest request}) =>
      _client.postWithTimeout(
        "/todo/ask",
        fromJson: TodoSettleResult.fromJson,
        body: request,
        timeout: const Duration(seconds: 30),
        computer: computer,
      );
}
