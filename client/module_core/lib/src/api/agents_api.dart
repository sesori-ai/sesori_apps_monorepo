import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "client/relay_http_client.dart";

/// Sesori's agents: who they are, their work lists and what they know.
@lazySingleton
class AgentsApi({required final RelayHttpApiClient _client}) {
  /// A harness move may start a dormant harness and open the agent's new session
  /// before the bridge answers, as Sesori setup does.
  static const _harnessMoveTimeout = Duration(seconds: 180);

  Future<ApiResponse<SesoriAgentList>> listAgents({required String profileId}) =>
      _client.get("/agents", fromJson: SesoriAgentList.fromJson, queryParameters: {"profile": profileId});

  Future<ApiResponse<SesoriWorkList>> getWork({required String agentId}) =>
      _client.get("${_agentPath(agentId: agentId)}/work", fromJson: SesoriWorkList.fromJson);

  Future<ApiResponse<SesoriAgentSkills>> getSkills({required String agentId}) =>
      _client.get("${_agentPath(agentId: agentId)}/skills", fromJson: SesoriAgentSkills.fromJson);

  Future<ApiResponse<SesoriAgentWorktreeList>> getWorktrees({required String agentId}) =>
      _client.get("${_agentPath(agentId: agentId)}/worktrees", fromJson: SesoriAgentWorktreeList.fromJson);

  Future<ApiResponse<SesoriAgentWorktreeRemoval>> removeWorktree({
    required String agentId,
    required String worktreeId,
  }) => _client.post(
    "${_agentPath(agentId: agentId)}/worktrees/remove",
    fromJson: SesoriAgentWorktreeRemoval.fromJson,
    body: RemoveAgentWorktreeRequest(worktreeId: worktreeId),
  );

  Future<ApiResponse<SesoriSkillList>> listSkills({required String profileId}) =>
      _client.get("/skills", fromJson: SesoriSkillList.fromJson, queryParameters: {"profile": profileId});

  Future<ApiResponse<SesoriAgentSummary>> pauseAgent({required String agentId}) =>
      _client.post("${_agentPath(agentId: agentId)}/pause", fromJson: SesoriAgentSummary.fromJson, body: null);

  Future<ApiResponse<SesoriAgentSummary>> resumeAgent({required String agentId}) =>
      _client.post("${_agentPath(agentId: agentId)}/resume", fromJson: SesoriAgentSummary.fromJson, body: null);

  Future<ApiResponse<SessionPromptDefaults>> setAgentModel({required String agentId, required AgentModel model}) =>
      _client.post(
        "${_agentPath(agentId: agentId)}/model",
        fromJson: SessionPromptDefaults.fromJson,
        body: SetAgentModelRequest(model: model),
      );

  Future<ApiResponse<SesoriAgentSummary>> setAgentHarness({
    required String agentId,
    required String pluginId,
    required AgentModel? model,
    required String? accountId,
  }) => _client.post(
    "${_agentPath(agentId: agentId)}/harness",
    fromJson: SesoriAgentSummary.fromJson,
    body: SetAgentHarnessRequest(pluginId: pluginId, model: model, accountId: accountId),
    timeout: _harnessMoveTimeout,
  );

  Future<ApiResponse<Session>> setAgentAccount({required String agentId, required String? accountId}) => _client.post(
    "${_agentPath(agentId: agentId)}/account",
    fromJson: Session.fromJson,
    body: SetAgentAccountRequest(accountId: accountId),
  );

  String _agentPath({required String agentId}) => "/agents/${Uri.encodeComponent(agentId)}";
}
