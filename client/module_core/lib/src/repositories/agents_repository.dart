import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/agents_api.dart";

/// The connected bridge predates pausing an agent from the app.
final class SesoriAgentPauseUnavailableException({required final Object innerError}) implements Exception;

/// The agents of Sesori's profiles on the connected computer and what each
/// of them holds.
@lazySingleton
class AgentsRepository({required final AgentsApi _api}) {
  /// [profileId]'s agents, oldest first, without its orchestrator.
  Future<ApiResponse<List<SesoriAgentSummary>>> listAgents({required String profileId}) async {
    return switch (await _api.listAgents(profileId: profileId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.agents),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// [profileId]'s agents with what the bridge can do to them.
  Future<ApiResponse<SesoriAgentList>> loadAgentList({required String profileId}) =>
      _api.listAgents(profileId: profileId);

  /// Sets the model and effort [agentId] runs on from its next turn, and
  /// answers with its session's prompt defaults as they are now.
  Future<ApiResponse<SessionPromptDefaults>> setModel({required String agentId, required AgentModel model}) =>
      _api.setAgentModel(agentId: agentId, model: model);

  /// Moves [agentId] to a new session on the harness [pluginId], on [model]
  /// or the harness's default, and answers with the agent as it is now.
  Future<ApiResponse<SesoriAgentSummary>> setHarness({
    required String agentId,
    required String pluginId,
    required AgentModel? model,
  }) => _api.setAgentHarness(agentId: agentId, pluginId: pluginId, model: model);

  /// Puts the agent or orchestrator [agentId] on its harness's added account
  /// [accountId], or on the computer's own login when it is null, and answers
  /// with its session as it is now.
  Future<ApiResponse<Session>> setAccount({required String agentId, required String? accountId}) =>
      _api.setAgentAccount(agentId: agentId, accountId: accountId);

  /// [agentId]'s work list: open items oldest first, then recently completed
  /// ones, newest first.
  Future<ApiResponse<List<SesoriWorkItem>>> loadWork({required String agentId}) async {
    return switch (await _api.getWork(agentId: agentId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.items),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// [agentId]'s instructions, its own skills and the ones everyone shares.
  Future<ApiResponse<SesoriAgentSkills>> loadSkills({required String agentId}) => _api.getSkills(agentId: agentId);

  /// The worktrees [agentId] made with `create_worktree`, oldest first, each
  /// with what the bridge's cleanup would do with it now.
  Future<ApiResponse<List<SesoriAgentWorktree>>> loadWorktrees({required String agentId}) async {
    return switch (await _api.getWorktrees(agentId: agentId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.worktrees),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// Removes [agentId]'s worktree [worktreeId] when the bridge's cleanup rule
  /// lets it go, never forced, and answers with what happened and the
  /// agent's worktrees after it.
  Future<ApiResponse<SesoriAgentWorktreeRemoval>> removeWorktree({
    required String agentId,
    required String worktreeId,
  }) => _api.removeWorktree(agentId: agentId, worktreeId: worktreeId);

  /// Pauses [agentId] for the user, which stops its running turn, or resumes
  /// it, whoever paused it. Answers with the agent as it is now. Throws
  /// [SesoriAgentPauseUnavailableException] on a bridge without the routes.
  Future<ApiResponse<SesoriAgentSummary>> setPaused({required String agentId, required bool paused}) async {
    final response = paused ? await _api.pauseAgent(agentId: agentId) : await _api.resumeAgent(agentId: agentId);
    return switch (response) {
      // COMPATIBILITY 2026-12-11 (v2.0.0): bridges before the app's Pause
      // answer route-not-found 404/405. Remove when those bridges are unsupported.
      ErrorResponse(:final NonSuccessCodeError error)
          when error.errorCode == 405 ||
              (error.errorCode == 404 && (error.rawErrorString?.startsWith("no handler found for ") ?? false)) =>
        throw SesoriAgentPauseUnavailableException(innerError: error),
      _ => response,
    };
  }

  /// Every skill of [profileId], oldest first, whoever loads it.
  Future<ApiResponse<List<SesoriSkill>>> listProfileSkills({required String profileId}) async {
    return switch (await _api.listSkills(profileId: profileId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.skills),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }
}
