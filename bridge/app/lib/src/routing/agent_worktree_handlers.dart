import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/agent_worktree.dart";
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
    final listings = await _worktrees.listForUser(agentId: agentId);
    if (listings == null) return buildErrorResponse(request: request, status: 404, message: "agent not found");
    return buildOkJsonResponse(
      request: request,
      body: SesoriAgentWorktreeList(worktrees: _wireListings(listings: listings)),
    );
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
    final verdict =
        await _worktrees.removeForUser(agentId: agentId, worktreeId: body.worktreeId) ??
        (throw buildErrorResponse(request: request, status: 404, message: "worktree not found"));
    final listings = await _worktrees.listForUser(agentId: agentId) ?? const [];
    return SesoriAgentWorktreeRemoval(
      verdict: _wireVerdict(verdict: verdict),
      worktrees: _wireListings(listings: listings),
    );
  }
}

List<SesoriAgentWorktree> _wireListings({required List<AgentWorktreeListing> listings}) => [
  for (final AgentWorktreeListing(:worktree, :verdict) in listings)
    SesoriAgentWorktree(
      id: worktree.id,
      path: worktree.path,
      branch: worktree.branch,
      verdict: _wireVerdict(verdict: verdict),
    ),
];

SesoriAgentWorktreeVerdict _wireVerdict({required AgentWorktreeVerdict verdict}) => switch (verdict) {
  AgentWorktreeRemovable() => SesoriAgentWorktreeVerdict.removable,
  AgentWorktreeFolderGone() => SesoriAgentWorktreeVerdict.folderGone,
  AgentWorktreeKept(:final reason) => switch (reason) {
    AgentWorktreeKeepReason.outsideRoot => SesoriAgentWorktreeVerdict.outsideRoot,
    AgentWorktreeKeepReason.agentPaused => SesoriAgentWorktreeVerdict.agentPaused,
    AgentWorktreeKeepReason.agentRunning => SesoriAgentWorktreeVerdict.agentRunning,
    AgentWorktreeKeepReason.agentHasOpenWork => SesoriAgentWorktreeVerdict.agentHasOpenWork,
    AgentWorktreeKeepReason.uncommittedChanges => SesoriAgentWorktreeVerdict.uncommittedChanges,
    AgentWorktreeKeepReason.commitsOnNoBranch => SesoriAgentWorktreeVerdict.commitsOnNoBranch,
    AgentWorktreeKeepReason.noPullRequest => SesoriAgentWorktreeVerdict.noPullRequest,
    AgentWorktreeKeepReason.pullRequestOpen => SesoriAgentWorktreeVerdict.pullRequestOpen,
    AgentWorktreeKeepReason.pullRequestClosed => SesoriAgentWorktreeVerdict.pullRequestClosed,
    AgentWorktreeKeepReason.commitsAfterMerge => SesoriAgentWorktreeVerdict.commitsAfterMerge,
    AgentWorktreeKeepReason.pullRequestUnchecked => SesoriAgentWorktreeVerdict.pullRequestUnchecked,
    AgentWorktreeKeepReason.removalFailed => SesoriAgentWorktreeVerdict.removalFailed,
  },
};
