import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/added_mcp_server_mapper.dart";
import "../services/added_mcp_server_service.dart";
import "request_handler.dart";

/// Handles `GET /added-mcp-servers?profile=<id>`: the MCP servers the user
/// added for one Sesori profile, without their keys.
class GetAddedMcpServersHandler({required final AddedMcpServerService _servers}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/added-mcp-servers");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final profileId = targetParams.queryParams["profile"];
    if (profileId == null || profileId.isEmpty) {
      return buildErrorResponse(request: request, status: 400, message: "Bad Request: missing profile");
    }
    return buildOkJsonResponse(
      request: request,
      body: AddedMcpServerList(
        servers: [for (final server in await _servers.serversOf(profileId: profileId)) server.toSummary()],
      ),
    );
  }
}
