import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/request_computer.dart";
import "client/relay_http_client.dart";

/// Sesori's agents: who they are, their work lists and what they know.
@lazySingleton
class AgentsApi({required final RelayHttpApiClient _client}) {
  /// A harness move may start a dormant harness and open the agent's new session
  /// before the bridge answers, as Sesori setup does.
  static const _harnessMoveTimeout = Duration(seconds: 180);

  Future<ApiResponse<SesoriAgentList>> listAgents({required String profileId}) => _client.get(
    "/agents",
    fromJson: SesoriAgentList.fromJson,
    queryParameters: {"profile": profileId},
    computer: const ConnectedComputer(),
  );

  Future<ApiResponse<SesoriWorkList>> getWork({required OnlyComputer computer, required String agentId}) => _client.get(
    "${_agentPath(agentId: agentId)}/work",
    fromJson: SesoriWorkList.fromJson,
    computer: computer,
  );

  Future<ApiResponse<SesoriAgentSkills>> getSkills({required OnlyComputer computer, required String agentId}) =>
      _client.get(
        "${_agentPath(agentId: agentId)}/skills",
        fromJson: SesoriAgentSkills.fromJson,
        computer: computer,
      );

  Future<ApiResponse<SesoriAgentWorktreeList>> getWorktrees({
    required OnlyComputer computer,
    required String agentId,
  }) => _client.get(
    "${_agentPath(agentId: agentId)}/worktrees",
    fromJson: SesoriAgentWorktreeList.fromJson,
    computer: computer,
  );

  Future<ApiResponse<SesoriAgentWorktreeRemoval>> removeWorktree({
    required OnlyComputer computer,
    required String agentId,
    required String worktreeId,
  }) => _client.post(
    "${_agentPath(agentId: agentId)}/worktrees/remove",
    fromJson: SesoriAgentWorktreeRemoval.fromJson,
    body: RemoveAgentWorktreeRequest(worktreeId: worktreeId),
    computer: computer,
  );

  Future<ApiResponse<SesoriSkillList>> listSkills({required String profileId}) => _client.get(
    "/skills",
    fromJson: SesoriSkillList.fromJson,
    queryParameters: {"profile": profileId},
    computer: const ConnectedComputer(),
  );

  Future<ApiResponse<SesoriAgentSummary>> pauseAgent({required OnlyComputer computer, required String agentId}) =>
      _client.post(
        "${_agentPath(agentId: agentId)}/pause",
        fromJson: SesoriAgentSummary.fromJson,
        body: null,
        computer: computer,
      );

  Future<ApiResponse<SesoriAgentSummary>> resumeAgent({required OnlyComputer computer, required String agentId}) =>
      _client.post(
        "${_agentPath(agentId: agentId)}/resume",
        fromJson: SesoriAgentSummary.fromJson,
        body: null,
        computer: computer,
      );

  Future<ApiResponse<SessionPromptDefaults>> setAgentModel({
    required OnlyComputer computer,
    required String agentId,
    required AgentModel model,
  }) => _client.post(
    "${_agentPath(agentId: agentId)}/model",
    fromJson: SessionPromptDefaults.fromJson,
    body: SetAgentModelRequest(model: model),
    computer: computer,
  );

  Future<ApiResponse<SesoriAgentSummary>> setAgentHarness({
    required OnlyComputer computer,
    required String agentId,
    required String pluginId,
    required AgentModel? model,
    required String? accountId,
  }) => _client.post(
    "${_agentPath(agentId: agentId)}/harness",
    fromJson: SesoriAgentSummary.fromJson,
    body: SetAgentHarnessRequest(pluginId: pluginId, model: model, accountId: accountId),
    timeout: _harnessMoveTimeout,
    computer: computer,
  );

  Future<ApiResponse<Session>> setAgentAccount({
    required OnlyComputer computer,
    required String agentId,
    required String? accountId,
  }) => _client.post(
    "${_agentPath(agentId: agentId)}/account",
    fromJson: Session.fromJson,
    body: SetAgentAccountRequest(accountId: accountId),
    computer: computer,
  );

  String _agentPath({required String agentId}) => "/agents/${Uri.encodeComponent(agentId)}";
}
