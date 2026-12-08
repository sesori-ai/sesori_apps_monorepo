import "package:sesori_shared/sesori_shared.dart";

import "../services/sesori_message_service.dart";
import "request_handler.dart";

/// Handles `GET /agents/:id/messages`: what one agent and its orchestrator
/// said to each other.
class GetAgentMessagesHandler({required final SesoriMessageService _messages}) extends RequestHandlerBase {
  this : super(method: HttpMethod.get, path: "/agents/:id/messages");

  @override
  Future<RelayResponse> handleInternal({
    required RelayRequest request,
    required RequestTargetParams targetParams,
  }) async {
    final agentId = targetParams.pathParams["id"];
    if (agentId == null) return buildErrorResponse(request: request, status: 400, message: "agent id is required");
    final messages = await _messages.messagesOfAgent(agentId: agentId);
    if (messages == null) return buildErrorResponse(request: request, status: 404, message: "agent not found");
    return buildOkJsonResponse(request: request, body: messages);
  }
}
