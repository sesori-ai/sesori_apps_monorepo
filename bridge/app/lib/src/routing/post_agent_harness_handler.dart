import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/sesori_agent_mapper.dart";
import "../services/sesori_agent_service.dart";
import "request_handler.dart";

/// Handles `POST /agents/:id/harness`: the user moves an agent or the
/// orchestrator to a new session on another harness and one of its accounts,
/// from the app, as the `set_agent_model` tool moves an agent with a harness,
/// and gets it back on its new session. An account the harness does not have
/// answers 404 through the shared handler mapping.
class PostAgentHarnessHandler({required final SesoriAgentService _agents})
    extends TargetBodyRequestHandler<SetAgentHarnessRequest, SesoriAgentSummary> {
  this : super(method: HttpMethod.post, path: "/agents/:id/harness", fromJson: SetAgentHarnessRequest.fromJson);

  @override
  Future<SesoriAgentSummary> handle({
    required RelayRequest request,
    required SetAgentHarnessRequest body,
    required Map<String, String> pathParams,
  }) async {
    final agentId = pathParams["id"];
    if (agentId == null) throw buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final model = body.model;
    final variant = model?.variant;
    try {
      final agent =
          await _agents.changeHarnessForUser(
            agentId: agentId,
            pluginId: body.pluginId,
            accountId: body.accountId,
            model: model == null ? null : PromptModel(providerID: model.providerID, modelID: model.modelID),
            variant: variant == null ? null : SessionVariant(id: variant),
          ) ??
          (throw buildErrorResponse(request: request, status: 404, message: "agent not found"));
      // It left any outage with its old login.
      return agent.toSummary(outage: null);
    } on SesoriAgentRefusedException catch (error) {
      final conflict = switch (error.reason) {
        SesoriAgentRefusal.turnNotStopped => "the agent's running turn did not stop; try again",
        SesoriAgentRefusal.moveInProgress => "the agent is moving already",
        SesoriAgentRefusal.notSesori ||
        SesoriAgentRefusal.orchestratorOnly ||
        SesoriAgentRefusal.agentOnly ||
        SesoriAgentRefusal.blankName ||
        SesoriAgentRefusal.nameTooLong ||
        SesoriAgentRefusal.nameTaken ||
        SesoriAgentRefusal.labelTooLong ||
        SesoriAgentRefusal.blankRole ||
        SesoriAgentRefusal.roleTooLong ||
        SesoriAgentRefusal.harnessNotEligible ||
        SesoriAgentRefusal.modelNotOffered ||
        SesoriAgentRefusal.effortNotOffered ||
        SesoriAgentRefusal.modelRequired ||
        SesoriAgentRefusal.sameHarness ||
        SesoriAgentRefusal.agentMoved ||
        SesoriAgentRefusal.processKept ||
        SesoriAgentRefusal.folderNotAbsolute ||
        SesoriAgentRefusal.folderNotFound ||
        SesoriAgentRefusal.folderNotDirectory ||
        SesoriAgentRefusal.unknownAgent ||
        SesoriAgentRefusal.notPaused ||
        SesoriAgentRefusal.pausedByUser ||
        SesoriAgentRefusal.sameAgent ||
        SesoriAgentRefusal.targetPaused => null,
      };
      if (conflict != null) throw buildErrorResponse(request: request, status: 409, message: conflict);
      final message = switch (error.reason) {
        SesoriAgentRefusal.harnessNotEligible => "that harness cannot run an agent",
        SesoriAgentRefusal.sameHarness => "the agent runs on that harness already",
        SesoriAgentRefusal.modelNotOffered => "that harness does not offer that model",
        SesoriAgentRefusal.effortNotOffered => "that model does not offer that effort",
        SesoriAgentRefusal.notSesori ||
        SesoriAgentRefusal.orchestratorOnly ||
        SesoriAgentRefusal.agentOnly ||
        SesoriAgentRefusal.blankName ||
        SesoriAgentRefusal.nameTooLong ||
        SesoriAgentRefusal.nameTaken ||
        SesoriAgentRefusal.labelTooLong ||
        SesoriAgentRefusal.blankRole ||
        SesoriAgentRefusal.roleTooLong ||
        SesoriAgentRefusal.modelRequired ||
        SesoriAgentRefusal.turnNotStopped ||
        SesoriAgentRefusal.moveInProgress ||
        SesoriAgentRefusal.agentMoved ||
        SesoriAgentRefusal.processKept ||
        SesoriAgentRefusal.folderNotAbsolute ||
        SesoriAgentRefusal.folderNotFound ||
        SesoriAgentRefusal.folderNotDirectory ||
        SesoriAgentRefusal.unknownAgent ||
        SesoriAgentRefusal.notPaused ||
        SesoriAgentRefusal.pausedByUser ||
        SesoriAgentRefusal.sameAgent ||
        SesoriAgentRefusal.targetPaused => throw error,
      };
      throw buildErrorResponse(request: request, status: 400, message: message);
    } on SesoriHarnessUnavailableException {
      throw buildErrorResponse(request: request, status: 400, message: "that harness cannot start a session now");
    }
  }
}
