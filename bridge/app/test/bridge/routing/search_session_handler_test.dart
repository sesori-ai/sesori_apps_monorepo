import "package:sesori_bridge/src/repositories/chat_search_repository.dart";
import "package:sesori_bridge/src/repositories/models/message_text.dart";
import "package:sesori_bridge/src/routing/search_session_handler.dart";
import "package:sesori_bridge/src/services/chat_search_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "routing_test_helpers.dart";

void main() {
  group("SearchSessionHandler", () {
    late _FakeChatSearchService service;
    late SearchSessionHandler handler;

    setUp(() {
      service = _FakeChatSearchService();
      handler = SearchSessionHandler(chatSearchService: service);
    });

    Future<SessionSearchResponse> handle({
      String sessionId = "s1",
      int limit = 50,
      SessionSearchAuthor? author,
    }) => handler.handle(
      request: makeRequest("POST", "/session/search"),
      body: SessionSearchRequest(sessionId: sessionId, query: "bread", author: author, limit: limit, before: null),
    );

    test("handles POST /session/search only", () {
      expect(handler.canHandle(makeRequest("POST", "/session/search")), isTrue);
      expect(handler.canHandle(makeRequest("GET", "/session/search")), isFalse);
      expect(handler.canHandle(makeRequest("POST", "/session/prompts/search")), isFalse);
    });

    test("answers a chat without kept texts as not indexed, never with an error", () async {
      expect(await handle(), const SessionSearchResponse.notIndexed());
    });

    test("passes the author on and answers the page", () async {
      service.page = (matches: const [], nextCursor: 7, total: 9);

      expect(
        await handle(author: SessionSearchAuthor.sesori),
        const SessionSearchResponse.results(matches: [], nextCursor: 7, total: 9),
      );
      expect(service.author, MessageAuthor.agent);
    });

    test("returns 400 for an empty session id, a limit below one or an unknown author", () async {
      for (final search in [
        () => handle(sessionId: ""),
        () => handle(limit: 0),
        () => handle(author: SessionSearchAuthor.unknown),
      ]) {
        await expectLater(
          search,
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
        );
      }
    });
  });
}

class _FakeChatSearchService() implements ChatSearchService {
  ChatSearchPage? page;
  MessageAuthor? author;

  @override
  Future<ChatSearchPage?> search({
    required String sessionId,
    required String query,
    required MessageAuthor? author,
    required int? before,
    required int limit,
  }) async {
    this.author = author;
    return page;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
