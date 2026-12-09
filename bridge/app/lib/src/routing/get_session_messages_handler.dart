import "dart:async";

import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/history_window.dart";
import "../services/chat_history_service.dart";
import "../services/session_prompt_service.dart";
import "request_handler.dart";

/// Handles `POST /session/messages` — returns a page of a session's messages,
/// or the whole transcript when the request carries no limit.
class GetSessionMessagesHandler({
  required final ChatHistoryService _chatHistoryService,
  required final SessionPromptService _sessionPromptService,
}) extends BodyRequestHandler<SessionMessagesRequest, MessageWithPartsResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/session/messages",
        fromJson: SessionMessagesRequest.fromJson,
      );

  @override
  Future<MessageWithPartsResponse> handle({
    required RelayRequest request,
    required SessionMessagesRequest body,
  }) async {
    final sessionId = body.sessionId;
    requireNonEmpty(request: request, value: sessionId, label: "session id");
    // A non-positive limit has no honest answer: it is neither "the whole
    // transcript" (null) nor a page anyone can page onward from, so refuse it
    // rather than returning an empty page that never terminates.
    if (body.limit case final limit? when limit <= 0) {
      throw buildErrorResponse(request: request, status: 400, message: "limit must be greater than zero");
    }

    // Opening reads the newest page. The agent or model may have changed in
    // the harness's own UI meanwhile; clients hear of it as a defaults change.
    if (body.before == null) unawaited(_sessionPromptService.reconcileBackendPromptDefaults(sessionId: sessionId));

    final page = await _chatHistoryService.getSessionMessages(
      sessionId: sessionId,
      window: switch (body.limit) {
        null => const HistoryWindowAll(),
        final limit => HistoryWindowNewest(limit: limit, before: body.before),
      },
      attachmentDelivery: body.attachmentDelivery,
      toolOutputDelivery: body.toolOutputDelivery,
      storedOnly: body.storedOnly,
      backgroundRefresh: body.backgroundRefresh,
    );
    return MessageWithPartsResponse(
      messages: page.messages,
      nextCursor: page.nextCursor,
      replayedPromptDefaults: page.replayedPromptDefaults,
      awaitingHarnessSync: page.awaitingHarnessSync,
      userMessagesBefore: page.userMessagesBefore,
      cannotContinueMessage: page.cannotContinueMessage,
    );
  }
}
