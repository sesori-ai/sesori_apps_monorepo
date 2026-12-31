import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/message_text.dart";
import "../services/chat_search_service.dart";
import "request_handler.dart";

/// Handles `POST /session/search` — finds a query in the messages of the user
/// and of Sesori in one of Sesori's own chats, newest first.
///
/// Never answers 404: a session whose texts the bridge does not keep, or not
/// yet, is [SessionSearchNotIndexed], so a 404 from this route always means a
/// bridge that predates it.
class SearchSessionHandler({required final ChatSearchService _chatSearchService})
    extends BodyRequestHandler<SessionSearchRequest, SessionSearchResponse> {
  this
    : super(
        method: HttpMethod.post,
        path: "/session/search",
        fromJson: SessionSearchRequest.fromJson,
      );

  @override
  Future<SessionSearchResponse> handle({
    required RelayRequest request,
    required SessionSearchRequest body,
  }) async {
    final sessionId = body.sessionId;
    requireNonEmpty(request: request, value: sessionId, label: "session id");
    if (body.limit <= 0) {
      throw buildErrorResponse(request: request, status: 400, message: "limit must be greater than zero");
    }
    final page = await _chatSearchService.search(
      sessionId: sessionId,
      query: body.query,
      author: switch (body.author) {
        SessionSearchAuthor.user => MessageAuthor.user,
        SessionSearchAuthor.sesori => MessageAuthor.agent,
        SessionSearchAuthor.unknown => throw buildErrorResponse(
          request: request,
          status: 400,
          message: "unknown author",
        ),
        null => null,
      },
      before: body.before,
      limit: body.limit,
    );
    if (page == null) return const SessionSearchResponse.notIndexed();
    return SessionSearchResponse.results(matches: page.matches, nextCursor: page.nextCursor, total: page.total);
  }
}
