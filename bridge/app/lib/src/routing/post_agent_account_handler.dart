import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_agent_service.dart";
import "request_handler.dart";

/// Handles `POST /agents/:id/account`: the user puts an agent or the
/// orchestrator on another account of its harness, or on the computer's own
/// login, from the app, and gets its session back. An account its harness
/// does not have answers 404 through the shared handler mapping.
class PostAgentAccountHandler({required final SesoriAgentService _agents})
    extends TargetBodyRequestHandler<SetAgentAccountRequest, Session> {
  this : super(method: HttpMethod.post, path: "/agents/:id/account", fromJson: SetAgentAccountRequest.fromJson);

  @override
  Future<Session> handle({
    required RelayRequest request,
    required SetAgentAccountRequest body,
    required Map<String, String> pathParams,
  }) async {
    final agentId = pathParams["id"];
    if (agentId == null) throw buildErrorResponse(request: request, status: 400, message: "agent id is required");
    try {
      return await _agents.setAccountForUser(agentId: agentId, accountId: body.accountId) ??
          (throw buildErrorResponse(request: request, status: 404, message: "agent not found"));
    } on SesoriAgentRefusedException catch (error) {
      // The app parses the 409 body as SetAgentAccountRefusalResponse JSON.
      final reason = switch (error.reason) {
        SesoriAgentRefusal.turnNotStopped => SetAgentAccountRefusalReason.turnNotStopped,
        SesoriAgentRefusal.moveInProgress => SetAgentAccountRefusalReason.moveInProgress,
        SesoriAgentRefusal.processKept => SetAgentAccountRefusalReason.processKept,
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
        SesoriAgentRefusal.folderNotAbsolute ||
        SesoriAgentRefusal.folderNotFound ||
        SesoriAgentRefusal.folderNotDirectory ||
        SesoriAgentRefusal.unknownAgent ||
        SesoriAgentRefusal.notPaused ||
        SesoriAgentRefusal.pausedByUser ||
        SesoriAgentRefusal.sameAgent ||
        SesoriAgentRefusal.targetPaused => throw error,
      };
      throw buildJsonErrorResponse(
        request: request,
        status: 409,
        body: SetAgentAccountRefusalResponse(reason: reason).toJson(),
      );
    }
  }
}
