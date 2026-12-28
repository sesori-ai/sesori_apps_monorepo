import "package:sesori_shared/sesori_shared.dart";

import "../services/added_mcp_server_service.dart";
import "request_handler.dart";

/// Handles `POST /added-mcp-servers/remove`: removes an added MCP server with
/// its key. Succeeds when it is already gone.
class RemoveAddedMcpServerHandler({required final AddedMcpServerService _servers})
    extends BodyRequestHandler<RemoveAddedMcpServerRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/added-mcp-servers/remove",
        fromJson: RemoveAddedMcpServerRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required RemoveAddedMcpServerRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.serverId, label: "server id");
    await _servers.remove(id: body.serverId);
    return const SuccessEmptyResponse();
  }
}
