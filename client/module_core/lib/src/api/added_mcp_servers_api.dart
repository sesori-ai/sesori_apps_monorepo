import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// The MCP servers the user added in Sesori, without their keys.
@lazySingleton
class AddedMcpServersApi({required final RelayHttpApiClient _client}) {
  /// Above the 50 seconds the bridge tries a server for.
  static const Duration _addTimeout = Duration(seconds: 75);

  /// The bridge gets the tokens first, then tries the server.
  static const Duration _finishSignInTimeout = Duration(seconds: 100);

  Future<ApiResponse<AddedMcpServerList>> list({required String profileId}) => _client.get(
    "/added-mcp-servers",
    fromJson: AddedMcpServerList.fromJson,
    queryParameters: {"profile": profileId},
    computer: const ConnectedComputer(),
  );

  Future<ApiResponse<AddAddedMcpServerResult>> add({
    required OnlyComputer computer,
    required AddAddedMcpServerRequest request,
  }) => _client.post(
    "/added-mcp-servers/add",
    fromJson: AddAddedMcpServerResult.fromJson,
    body: request,
    timeout: _addTimeout,
    computer: computer,
  );

  Future<ApiResponse<SuccessEmptyResponse>> cancelAdd({
    required OnlyComputer computer,
    required CancelAddedMcpServerAddRequest request,
  }) => _client.post(
    "/added-mcp-servers/add/cancel",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    computer: computer,
  );

  Future<ApiResponse<SuccessEmptyResponse>> remove({
    required OnlyComputer computer,
    required RemoveAddedMcpServerRequest request,
  }) => _client.post(
    "/added-mcp-servers/remove",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    computer: computer,
  );

  /// Its answer holds the page's address, which never goes to an error report.
  Future<ApiResponse<StartAddedMcpSignInResult>> startSignIn({
    required OnlyComputer computer,
    required StartAddedMcpSignInRequest request,
  }) => _client.postWithTimeout(
    "/added-mcp-servers/sign-in/start",
    fromJson: StartAddedMcpSignInResult.fromJson,
    body: request,
    timeout: _addTimeout,
    computer: computer,
  );

  Future<ApiResponse<FinishAddedMcpSignInResult>> finishSignIn({
    required OnlyComputer computer,
    required FinishAddedMcpSignInRequest request,
  }) => _client.postWithTimeout(
    "/added-mcp-servers/sign-in/finish",
    fromJson: FinishAddedMcpSignInResult.fromJson,
    body: request,
    timeout: _finishSignInTimeout,
    computer: computer,
  );

  Future<ApiResponse<SuccessEmptyResponse>> cancelSignIn({
    required OnlyComputer computer,
    required CancelAddedMcpSignInRequest request,
  }) => _client.post(
    "/added-mcp-servers/sign-in/cancel",
    fromJson: SuccessEmptyResponse.fromJson,
    body: request,
    computer: computer,
  );
}
