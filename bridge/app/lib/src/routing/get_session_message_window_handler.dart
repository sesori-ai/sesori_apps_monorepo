import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/history_window.dart";
import "../services/chat_history_service.dart";
import "../services/streaming_text_tracker.dart";
import "request_handler.dart";

/// Handles `POST /session/messages/window` — returns stored messages around
/// one of a session's messages, or after one, without reaching the harness.
///
/// Never answers 404: an unknown or empty session has an empty window, so a
/// 404 from this route always means a bridge that predates it.
class GetSessionMessageWindowHandler({
  required final ChatHistoryService _chatHistoryService,
  required final StreamingTextTracker _streamingTextTracker,
}) extends BodyRequestHandler<SessionMessageWindowRequest, SessionMessageWindowResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/session/messages/window",
        fromJson: SessionMessageWindowRequest.fromJson,
      );

  @override
  Future<SessionMessageWindowResponse> handle({
    required RelayRequest request,
    required SessionMessageWindowRequest body,
  }) async {
    final sessionId = body.sessionId;
    requireNonEmpty(request: request, value: sessionId, label: "session id");
    final limit = body.limit;
    if (limit <= 0) {
      throw buildErrorResponse(request: request, status: 400, message: "limit must be greater than zero");
    }
    final page = await _chatHistoryService.getMessageWindow(
      sessionId: sessionId,
      window: switch (body.position) {
        SessionMessageWindowAround(:final seq) => HistoryWindowFrom(
          from: seq,
          older: limit ~/ 2,
          newer: limit - limit ~/ 2,
        ),
        SessionMessageWindowAfter(:final seq) => HistoryWindowFrom(from: seq + 1, older: 0, newer: limit),
      },
      attachmentDelivery: body.attachmentDelivery,
      toolOutputDelivery: body.toolOutputDelivery,
    );
    return SessionMessageWindowResponse(
      messages: _streamingTextTracker.withTextSoFar(sessionId: sessionId, messages: page.messages),
      olderCursor: page.nextCursor,
      newerCursor: page.newerCursor,
      userMessagesBefore: page.userMessagesBefore,
      promptBefore: page.promptBefore,
    );
  }
}
