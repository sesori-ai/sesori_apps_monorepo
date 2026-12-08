import "package:sesori_shared/sesori_shared.dart";

import "../services/learning_service.dart";
import "request_handler.dart";

/// Handles `GET /agents/:id/skills`: the instructions of one agent or
/// orchestrator, then its own skills, then the shared ones.
class GetAgentSkillsHandler({required final LearningService _learning}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/agents/:id/skills");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final agentId = targetParams.pathParams["id"];
    if (agentId == null) return buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final skills = await _learning.agentSkills(agentId: agentId);
    if (skills == null) return buildErrorResponse(request: request, status: 404, message: "agent not found");
    return buildOkJsonResponse(request: request, body: skills);
  }
}
