import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_agent_service.dart";
import "request_handler.dart";

/// Handles `POST /agents/:id/pause`: the user pauses an agent from the app,
/// which stops its running turn. Answers with the agent; one already paused
/// keeps its pause.
class PostAgentPauseHandler({required final SesoriAgentService _agents}) extends RequestHandlerBase {
  this : super(method: HttpMethod.post, path: "/agents/:id/pause");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final agentId = targetParams.pathParams["id"];
    if (agentId == null) return buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final agent = await _agents.pauseForUser(agentId: agentId);
    if (agent == null) return buildErrorResponse(request: request, status: 404, message: "agent not found");
    return buildOkJsonResponse(request: request, body: agent);
  }
}

/// Handles `POST /agents/:id/resume`: the user resumes an agent from the app,
/// whoever paused it. Answers with the agent; one that runs stays as it is.
class PostAgentResumeHandler({required final SesoriAgentService _agents}) extends RequestHandlerBase {
  this : super(method: HttpMethod.post, path: "/agents/:id/resume");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final agentId = targetParams.pathParams["id"];
    if (agentId == null) return buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final agent = await _agents.resumeForUser(agentId: agentId);
    if (agent == null) return buildErrorResponse(request: request, status: 404, message: "agent not found");
    return buildOkJsonResponse(request: request, body: agent);
  }
}
