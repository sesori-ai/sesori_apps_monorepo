import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

/// The MCP servers the user added in Sesori, without their keys.
@lazySingleton
class AddedMcpServersApi({required final RelayHttpApiClient _client}) {
  /// Above the 50 seconds the bridge tries a server for.
  static const Duration _addTimeout = Duration(seconds: 75);

  Future<ApiResponse<AddedMcpServerList>> list({required String profileId}) => _client.get(
    "/added-mcp-servers",
    fromJson: AddedMcpServerList.fromJson,
    queryParameters: {"profile": profileId},
  );

  Future<ApiResponse<AddAddedMcpServerResult>> add({required AddAddedMcpServerRequest request}) => _client.post(
    "/added-mcp-servers/add",
    fromJson: AddAddedMcpServerResult.fromJson,
    body: request,
    timeout: _addTimeout,
  );

  Future<ApiResponse<SuccessEmptyResponse>> cancelAdd({required CancelAddedMcpServerAddRequest request}) =>
      _client.post("/added-mcp-servers/add/cancel", fromJson: SuccessEmptyResponse.fromJson, body: request);

  Future<ApiResponse<SuccessEmptyResponse>> remove({required RemoveAddedMcpServerRequest request}) =>
      _client.post("/added-mcp-servers/remove", fromJson: SuccessEmptyResponse.fromJson, body: request);
}
