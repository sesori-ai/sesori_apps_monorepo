import "package:sesori_bridge/src/routing/get_session_message_window_handler.dart";
import "package:sesori_bridge/src/services/streaming_text_tracker.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";
import "routing_test_helpers.dart";

void main() {
  group("GetSessionMessageWindowHandler", () {
    late GetSessionMessageWindowHandler handler;

    setUp(() {
      handler = GetSessionMessageWindowHandler(
        chatHistoryService: createTestChatHistory().service,
        streamingTextTracker: StreamingTextTracker(),
      );
    });

    Future<SessionMessageWindowResponse> handle({required String sessionId, required int limit}) => handler.handle(
      request: makeRequest("POST", "/session/messages/window"),
      body: SessionMessageWindowRequest(
        sessionId: sessionId,
        limit: limit,
        position: const SessionMessageWindowPosition.around(seq: 3),
        attachmentDelivery: MessageAttachmentDelivery.storedReference,
        toolOutputDelivery: ToolOutputDelivery.inline,
      ),
    );

    test("handles POST /session/messages/window only", () {
      expect(handler.canHandle(makeRequest("POST", "/session/messages/window")), isTrue);
      expect(handler.canHandle(makeRequest("GET", "/session/messages/window")), isFalse);
      expect(handler.canHandle(makeRequest("POST", "/session/messages")), isFalse);
    });

    test("answers an unknown session with an empty window, never a 404", () async {
      expect(
        await handle(sessionId: "unknown", limit: 50),
        const SessionMessageWindowResponse(
          messages: [],
          olderCursor: null,
          newerCursor: null,
          userMessagesBefore: 0,
          promptBefore: SessionPromptBefore.none(),
        ),
      );
    });

    test("returns 400 for an empty session id or a limit below one", () async {
      for (final (sessionId, limit) in const [("", 50), ("s1", 0), ("s1", -1)]) {
        await expectLater(
          () => handle(sessionId: sessionId, limit: limit),
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
        );
      }
    });
  });
}
