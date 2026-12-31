import "package:sesori_shared/sesori_shared.dart";

import "../services/chat_history_service.dart";
import "request_handler.dart";

/// Handles `POST /session/prompts/page` — lists some of the prompts in a
/// session's history, oldest first.
///
/// Never answers 404: an unknown or empty session lists no prompts, so a 404
/// from this route always means a bridge that predates it.
class GetSessionPromptPageHandler({required final ChatHistoryService _chatHistoryService})
    extends BodyRequestHandler<SessionPromptPageRequest, SessionPromptPageResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/session/prompts/page",
        fromJson: SessionPromptPageRequest.fromJson,
      );

  @override
  Future<SessionPromptPageResponse> handle({
    required RelayRequest request,
    required SessionPromptPageRequest body,
  }) async {
    final sessionId = body.sessionId;
    requireNonEmpty(request: request, value: sessionId, label: "session id");
    if (body.limit <= 0) {
      throw buildErrorResponse(request: request, status: 400, message: "limit must be greater than zero");
    }
    final page = await _chatHistoryService.getPromptPage(
      sessionId: sessionId,
      position: body.position,
      limit: body.limit,
    );
    return SessionPromptPageResponse(
      entries: page.entries,
      olderCursor: page.olderCursor,
      newerCursor: page.newerCursor,
      total: page.total,
    );
  }
}
