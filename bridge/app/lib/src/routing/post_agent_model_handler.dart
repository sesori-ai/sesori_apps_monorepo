import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_agent_service.dart";
import "request_handler.dart";

/// Handles `POST /agents/:id/model`: the user sets the model and effort an
/// agent runs on, from the app. It writes the same stored selection as the
/// `set_agent_model` tool and the agent's composer, and answers with it.
class PostAgentModelHandler({required final SesoriAgentService _agents})
    extends TargetBodyRequestHandler<SetAgentModelRequest, SessionPromptDefaults> {
  this : super(method: HttpMethod.post, path: "/agents/:id/model", fromJson: SetAgentModelRequest.fromJson);

  @override
  Future<SessionPromptDefaults> handle({
    required RelayRequest request,
    required SetAgentModelRequest body,
    required Map<String, String> pathParams,
  }) async {
    final agentId = pathParams["id"];
    if (agentId == null) throw buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final variant = body.model.variant;
    try {
      return await _agents.setModelForUser(
            agentId: agentId,
            model: PromptModel(providerID: body.model.providerID, modelID: body.model.modelID),
            variant: variant == null ? null : SessionVariant(id: variant),
          ) ??
          (throw buildErrorResponse(request: request, status: 404, message: "agent not found"));
    } on SesoriAgentRefusedException catch (error) {
      final message = switch (error.reason) {
        SesoriAgentRefusal.modelNotOffered => "the agent's harness does not offer that model",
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
        SesoriAgentRefusal.harnessNotEligible ||
        SesoriAgentRefusal.modelRequired ||
        SesoriAgentRefusal.sameHarness ||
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
    }
  }
}
