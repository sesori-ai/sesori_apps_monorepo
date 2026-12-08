import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_agent_service.dart";
import "request_handler.dart";

/// Handles `GET /agents?profile=<id>`: the agents of one Sesori profile.
class GetAgentsHandler({required final SesoriAgentService _agents}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/agents");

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
      body: await _agents.agentList(profileId: profileId),
    );
  }
}
