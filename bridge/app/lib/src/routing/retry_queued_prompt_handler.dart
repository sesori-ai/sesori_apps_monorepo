import "package:sesori_shared/sesori_shared.dart";

import "../services/session_prompt_service.dart";
import "request_handler.dart";

/// Handles `POST /session/prompt/retry` — sends a kept prompt the bridge could
/// not send, or could not know to be sent, because the user asks for it.
class RetryQueuedPromptHandler({required final SessionPromptService _sessionPromptService})
    extends BodyRequestHandler<RetryQueuedPromptRequest, SuccessEmptyResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/session/prompt/retry",
        fromJson: RetryQueuedPromptRequest.fromJson,
      );

  @override
  Future<SuccessEmptyResponse> handle({
    required RelayRequest request,
    required RetryQueuedPromptRequest body,
  }) async {
    requireNonEmpty(request: request, value: body.sessionId, label: "session or prompt id");
    requireNonEmpty(request: request, value: body.promptId, label: "session or prompt id");

    final sent = await _sessionPromptService.retryQueuedPrompt(sessionId: body.sessionId, promptId: body.promptId);
    if (!sent) {
      throw buildErrorResponse(request: request, status: 404, message: "queued prompt not found");
    }
    return const SuccessEmptyResponse();
  }
}
