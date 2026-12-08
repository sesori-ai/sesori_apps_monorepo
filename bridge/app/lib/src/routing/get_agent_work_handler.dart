import "package:sesori_shared/sesori_shared.dart";

import "../services/work_list_service.dart";
import "request_handler.dart";

/// Handles `GET /agents/:id/work`: the work list of one agent or
/// orchestrator.
class GetAgentWorkHandler({required final WorkListService _work}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/agents/:id/work");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final agentId = targetParams.pathParams["id"];
    if (agentId == null) return buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final work = await _work.workOfAgent(agentId: agentId);
    if (work == null) return buildErrorResponse(request: request, status: 404, message: "agent not found");
    return buildOkJsonResponse(request: request, body: work);
  }
}
