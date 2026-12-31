import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/agents_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "models/agent_account_switch.dart";
import "models/agent_harness_switch.dart";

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
  Future<ApiResponse<SessionPromptDefaults>> setModel({
    required OnlyComputer computer,
    required String agentId,
    required AgentModel model,
  }) => _api.setAgentModel(computer: computer, agentId: agentId, model: model);

  /// Moves the agent or orchestrator [agentId] to a new session on the
  /// harness [pluginId], on [model] or the harness's default and its added
  /// account [accountId] or the computer's own login, and answers with the
  /// agent as it is now, or why it did not move.
  Future<AgentHarnessSwitch> setHarness({
    required OnlyComputer computer,
    required String agentId,
    required String pluginId,
    required AgentModel? model,
    required String? accountId,
  }) async {
    switch (await _api.setAgentHarness(
      computer: computer,
      agentId: agentId,
      pluginId: pluginId,
      model: model,
      accountId: accountId,
    )) {
      case SuccessResponse(data: final agent):
        return AgentHarnessSwitched(agent: agent);
      case ErrorResponse(:final error):
        logw("Could not move Sesori's agent $agentId to harness $pluginId", error);
        return AgentHarnessSwitchNotDone(
          outcome: switch (error) {
            NonSuccessCodeError(errorCode: 404) => AgentHarnessSwitchOutcome.notFound,
            NonSuccessCodeError(errorCode: 409) => AgentHarnessSwitchOutcome.refused,
            NonSuccessCodeError(errorCode: 400) => AgentHarnessSwitchOutcome.unavailable,
            JsonParsingError() ||
            DartHttpClientError() ||
            GenericError() ||
            NotAuthenticatedError() ||
            NonSuccessCodeError() ||
            EmptyResponseError() => AgentHarnessSwitchOutcome.failed,
          },
        );
    }
  }

  /// Puts the agent or orchestrator [agentId] on its harness's added account
  /// [accountId], or on the computer's own login when it is null, and answers
  /// with its session as it is now, or why it did not switch.
  Future<AgentAccountSwitch> setAccount({
    required OnlyComputer computer,
    required String agentId,
    required String? accountId,
  }) async {
    switch (await _api.setAgentAccount(computer: computer, agentId: agentId, accountId: accountId)) {
      case SuccessResponse(data: final session):
        return AgentAccountSwitched(session: session);
      case ErrorResponse(:final error):
        logw("Could not switch the account of Sesori's agent $agentId", error);
        return AgentAccountSwitchNotDone(
          outcome: switch (error) {
            NonSuccessCodeError(errorCode: 404) => AgentAccountSwitchOutcome.notFound,
            NonSuccessCodeError(errorCode: 409, :final rawErrorString) => _refusalOf(body: rawErrorString),
            JsonParsingError() ||
            DartHttpClientError() ||
            GenericError() ||
            NotAuthenticatedError() ||
            NonSuccessCodeError() ||
            EmptyResponseError() => AgentAccountSwitchOutcome.failed,
          },
        );
    }
  }

  /// The reason a 409 [body] gives as a [SetAgentAccountRefusalResponse];
  /// [AgentAccountSwitchOutcome.refused] when it names none this app knows.
  static AgentAccountSwitchOutcome _refusalOf({required String? body}) {
    if (body == null) return AgentAccountSwitchOutcome.refused;
    try {
      return switch (SetAgentAccountRefusalResponse.fromJson(jsonDecodeMap(body)).reason) {
        SetAgentAccountRefusalReason.turnNotStopped => AgentAccountSwitchOutcome.turnNotStopped,
        SetAgentAccountRefusalReason.moveInProgress => AgentAccountSwitchOutcome.moveInProgress,
        SetAgentAccountRefusalReason.processKept => AgentAccountSwitchOutcome.processKept,
        SetAgentAccountRefusalReason.unknown => AgentAccountSwitchOutcome.refused,
      };
    } on Object catch (error, stackTrace) {
      logw("Could not read the bridge's account switch refusal", error, stackTrace);
      return AgentAccountSwitchOutcome.refused;
    }
  }

  /// [agentId]'s work list: open items oldest first, then recently completed
  /// ones, newest first.
  Future<ApiResponse<List<SesoriWorkItem>>> loadWork({required OnlyComputer computer, required String agentId}) async {
    return switch (await _api.getWork(computer: computer, agentId: agentId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.items),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// [agentId]'s instructions, its own skills and the ones everyone shares.
  Future<ApiResponse<SesoriAgentSkills>> loadSkills({required OnlyComputer computer, required String agentId}) =>
      _api.getSkills(computer: computer, agentId: agentId);

  /// The worktrees [agentId] made with `create_worktree`, oldest first, each
  /// with what the bridge's cleanup would do with it now.
  Future<ApiResponse<List<SesoriAgentWorktree>>> loadWorktrees({
    required OnlyComputer computer,
    required String agentId,
  }) async {
    return switch (await _api.getWorktrees(computer: computer, agentId: agentId)) {
      SuccessResponse(:final data) => ApiResponse.success(data.worktrees),
      ErrorResponse(:final error) => ApiResponse.error(error),
    };
  }

  /// Removes [agentId]'s worktree [worktreeId] when the bridge's cleanup rule
  /// lets it go, never forced, and answers with what happened and the
  /// agent's worktrees after it.
  Future<ApiResponse<SesoriAgentWorktreeRemoval>> removeWorktree({
    required OnlyComputer computer,
    required String agentId,
    required String worktreeId,
  }) => _api.removeWorktree(computer: computer, agentId: agentId, worktreeId: worktreeId);

  /// Pauses [agentId] for the user, which stops its running turn, or resumes
  /// it, whoever paused it. Answers with the agent as it is now. Throws
  /// [SesoriAgentPauseUnavailableException] on a bridge without the routes.
  Future<ApiResponse<SesoriAgentSummary>> setPaused({
    required OnlyComputer computer,
    required String agentId,
    required bool paused,
  }) async {
    final response = paused
        ? await _api.pauseAgent(computer: computer, agentId: agentId)
        : await _api.resumeAgent(computer: computer, agentId: agentId);
    return switch (response) {
      // COMPATIBILITY 2026-12-11 (v2.0.0): bridges before the app's Pause
      // answer route-not-found 404/405. Remove when those bridges are unsupported.
      ErrorResponse(:final NonSuccessCodeError error)
          when error.errorCode == 405 ||
              (error.errorCode == 404 && (error.rawErrorString?.startsWith("no handler found for ") ?? false)) =>
        throw SesoriAgentPauseUnavailableException(innerError: error),
      SuccessResponse() || ErrorResponse() => response,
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
