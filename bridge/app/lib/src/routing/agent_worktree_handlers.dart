import "package:sesori_shared/sesori_shared.dart";

import "../services/agent_worktree_service.dart";
import "request_handler.dart";

/// Handles `GET /agents/:id/worktrees`: the worktrees an agent made with
/// `create_worktree`, each with what the cleanup pass would do with it now,
/// as `list_worktrees` says.
class GetAgentWorktreesHandler({required final AgentWorktreeService _worktrees}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/agents/:id/worktrees");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final agentId = targetParams.pathParams["id"];
    if (agentId == null) return buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final worktrees = await _worktrees.listForUser(agentId: agentId);
    if (worktrees == null) return buildErrorResponse(request: request, status: 404, message: "agent not found");
    return buildOkJsonResponse(request: request, body: worktrees);
  }
}

/// Handles `POST /agents/:id/worktrees/remove`: the user removes one of an
/// agent's worktrees now, under the cleanup pass's rule, never forced.
/// Answers with what happened and the agent's worktrees after it.
class PostAgentWorktreeRemoveHandler({required final AgentWorktreeService _worktrees})
    extends TargetBodyRequestHandler<RemoveAgentWorktreeRequest, SesoriAgentWorktreeRemoval> {
  this
    : super(
        method: HttpMethod.post,
        path: "/agents/:id/worktrees/remove",
        fromJson: RemoveAgentWorktreeRequest.fromJson,
      );

  @override
  Future<SesoriAgentWorktreeRemoval> handle({
    required RelayRequest request,
    required RemoveAgentWorktreeRequest body,
    required Map<String, String> pathParams,
  }) async {
    final agentId = pathParams["id"];
    if (agentId == null) throw buildErrorResponse(request: request, status: 400, message: "agent id is required");
    return await _worktrees.removeForUser(agentId: agentId, worktreeId: body.worktreeId) ??
        (throw buildErrorResponse(request: request, status: 404, message: "worktree not found"));
  }
}
