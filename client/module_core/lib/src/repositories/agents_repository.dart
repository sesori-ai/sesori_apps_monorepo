import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/agents_api.dart";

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

  /// [agentId]'s work list: open items oldest first, then recently completed
  /// ones, newest first.
  Future<ApiResponse<List<SesoriWorkItem>>> loadWork({required String agentId}) async {
    return switch (await _api.getWork(agentId: agentId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.items),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// What [agentId] and Sesori said to each other, oldest first.
  Future<ApiResponse<List<SesoriAgentMessage>>> loadMessages({required String agentId}) async {
    return switch (await _api.getMessages(agentId: agentId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.messages),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// [agentId]'s instructions, its own skills and the ones everyone shares.
  Future<ApiResponse<SesoriAgentSkills>> loadSkills({required String agentId}) => _api.getSkills(agentId: agentId);

  /// Every skill of [profileId], oldest first, whoever loads it.
  Future<ApiResponse<List<SesoriSkill>>> listProfileSkills({required String profileId}) async {
    return switch (await _api.listSkills(profileId: profileId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.skills),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }
}
