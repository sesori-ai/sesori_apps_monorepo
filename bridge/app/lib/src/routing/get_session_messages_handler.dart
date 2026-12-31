import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/history_window.dart";
import "../services/chat_history_service.dart";
import "../services/session_prompt_service.dart";
import "../services/streaming_text_tracker.dart";
import "request_handler.dart";

/// Handles `POST /session/messages` — returns a page of a session's messages,
/// or the whole transcript when the request carries no limit.
class GetSessionMessagesHandler({
  required final ChatHistoryService _chatHistoryService,
  required final SessionPromptService _sessionPromptService,
  required final StreamingTextTracker _streamingTextTracker,
}) extends BodyRequestHandler<SessionMessagesRequest, MessageWithPartsResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/session/messages",
        fromJson: SessionMessagesRequest.fromJson,
      );

  /// One session read from the harness; longer than that, the open goes ahead.
  static const _reconcileTimeout = Duration(seconds: 2);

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
    // Opening reads the newest page, and the agent or model may have changed
    // in the harness's own UI meanwhile. Reconciled after the page, whose
    // history import stores the defaults its transcript implies, and answered
    // with: the client applies the response's defaults last, so the stale
    // replayed ones would undo the change it just heard of. A stored-only read
    // must not reach the harness. A slow harness doesn't hold the open: past
    // the timeout the reconcile still lands, as a change event after this.
    final reconciled = body.before == null && !body.storedOnly
        ? await _sessionPromptService
              .reconcileBackendPromptDefaults(sessionId: sessionId)
              .timeout(_reconcileTimeout, onTimeout: () => null)
        : null;
    return MessageWithPartsResponse(
      messages: _streamingTextTracker.withTextSoFar(sessionId: sessionId, messages: page.messages),
      nextCursor: page.nextCursor,
      replayedPromptDefaults: reconciled ?? page.replayedPromptDefaults,
      awaitingHarnessSync: page.awaitingHarnessSync,
      userMessagesBefore: page.userMessagesBefore,
      promptBefore: page.promptBefore,
      cannotContinueMessage: page.cannotContinueMessage,
    );
  }
}
