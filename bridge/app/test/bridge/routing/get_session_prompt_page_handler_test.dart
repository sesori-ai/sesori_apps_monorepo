import "package:sesori_bridge/src/routing/get_session_prompt_page_handler.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_chat_history.dart";
import "routing_test_helpers.dart";

void main() {
  group("GetSessionPromptPageHandler", () {
    late GetSessionPromptPageHandler handler;

    setUp(() {
      handler = GetSessionPromptPageHandler(chatHistoryService: createTestChatHistory().service);
    });

    Future<SessionPromptPageResponse> handle({required String sessionId, required int limit}) => handler.handle(
      request: makeRequest("POST", "/session/prompts/page"),
      body: SessionPromptPageRequest(
        sessionId: sessionId,
        limit: limit,
        position: const SessionPromptPagePosition.newest(),
      ),
    );

    test("handles POST /session/prompts/page only", () {
      expect(handler.canHandle(makeRequest("POST", "/session/prompts/page")), isTrue);
      expect(handler.canHandle(makeRequest("GET", "/session/prompts/page")), isFalse);
      expect(handler.canHandle(makeRequest("POST", "/session/prompts")), isFalse);
    });

    test("answers an unknown session with an empty page, never a 404", () async {
      expect(
        await handle(sessionId: "unknown", limit: 50),
        const SessionPromptPageResponse(entries: [], olderCursor: null, newerCursor: null, total: 0),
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

    test("returns 400 for a position it does not know", () async {
      final response = await handler.handleInternal(
        request: makeRequest(
          "POST",
          "/session/prompts/page",
          body: '{"sessionId":"s1","limit":50,"position":{"kind":"later"}}',
        ),
        targetParams: (pathParams: const {}, queryParams: const {}),
      );

      expect(response.status, 400);
    });
  });
}
