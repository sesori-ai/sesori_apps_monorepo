import "package:sesori_shared/sesori_shared.dart";

import "../repositories/mappers/sesori_agent_mapper.dart";
import "../services/sesori_agent_service.dart";
import "request_handler.dart";

/// Handles `POST /agents/:id/harness`: the user moves an agent to a new
/// session on another harness, from the app, as the `set_agent_model` tool
/// does with a harness, and gets the agent back on its new session.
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
            model: model == null ? null : PromptModel(providerID: model.providerID, modelID: model.modelID),
            variant: variant == null ? null : SessionVariant(id: variant),
          ) ??
          (throw buildErrorResponse(request: request, status: 404, message: "agent not found"));
      return agent.toSummary();
    } on SesoriAgentRefusedException catch (error) {
      final conflict = switch (error.reason) {
        SesoriAgentRefusal.turnNotStopped => "the agent's running turn did not stop; try again",
        SesoriAgentRefusal.moveInProgress => "the agent is moving already",
        _ => null,
      };
      if (conflict != null) throw buildErrorResponse(request: request, status: 409, message: conflict);
      final message = switch (error.reason) {
        SesoriAgentRefusal.harnessNotEligible => "that harness cannot run an agent",
        SesoriAgentRefusal.sameHarness => "the agent runs on that harness already",
        SesoriAgentRefusal.modelNotOffered => "that harness does not offer that model",
        SesoriAgentRefusal.effortNotOffered => "that model does not offer that effort",
        _ => throw error,
      };
      throw buildErrorResponse(request: request, status: 400, message: message);
    } on SesoriHarnessUnavailableException {
      throw buildErrorResponse(request: request, status: 400, message: "that harness cannot start a session now");
    }
  }
}
