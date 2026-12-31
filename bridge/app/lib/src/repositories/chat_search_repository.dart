import "package:sesori_shared/sesori_shared.dart";

import "../api/database/history/chat_search_dao.dart";
import "models/message_text.dart";

/// One page of matching messages, newest first.
typedef ChatSearchPage = ({
  List<SessionSearchMatch> matches,

  /// Null when no older match exists.
  int? nextCursor,

  /// How many of the session's messages match.
  int total,
});

/// Keeps the searchable texts of chats and finds words in them.
class ChatSearchRepository({required final ChatSearchDao _chatSearchDao}) {
  /// The index knows no shorter words.
  static const _indexedLength = 3;

  Future<void> keepOnly({required Set<String> sessionIds}) => _chatSearchDao.keepOnly(sessionIds: sessionIds);

  /// Keeps [texts] as the texts of [messageIds]; one of them without a text
  /// keeps none.
  Future<void> saveTexts({
    required String sessionId,
    required List<String> messageIds,
    required List<MessageText> texts,
  }) => _chatSearchDao.saveTexts(
    sessionId: sessionId,
    messageIds: messageIds,
    texts: [
      for (final (:messageId, :author, :text) in texts)
        (
          messageId: messageId,
          isUser: switch (author) {
            MessageAuthor.user => true,
            MessageAuthor.agent => false,
          },
          text: text,
        ),
    ],
  );

  /// Finds [query] in the texts of the session's messages by [author], or of
  /// all of them when it is null. A blank query finds nothing.
  Future<ChatSearchPage> find({
    required String sessionId,
    required String query,
    required MessageAuthor? author,
    required int? before,
    required int limit,
  }) async {
    // SQLite ends a text at a NUL character, which pasted text can hold.
    final text = query.replaceAll("\u0000", "").trim();
    final pattern = promptSearchPattern(query: text);
    if (pattern == null) return (matches: const <SessionSearchMatch>[], nextCursor: null, total: 0);
    final match = text.runes.length < _indexedLength ? ChatTextScanMatch(text: text) : ChatTextIndexMatch(text: text);
    final isUser = switch (author) {
      MessageAuthor.user => true,
      MessageAuthor.agent => false,
      null => null,
    };
    // One more than asked for tells whether an older one exists.
    final rows = await _chatSearchDao.find(
      sessionId: sessionId,
      match: match,
      isUser: isUser,
      before: before,
      limit: limit + 1,
    );
    final page = rows.take(limit).toList();
    return (
      matches: [
        for (final row in page)
          SessionSearchMatch(
            messageId: row.messageId,
            seq: row.seq,
            createdAt: row.createdAt,
            author: row.isUser ? SessionSearchAuthor.user : SessionSearchAuthor.sesori,
            excerpt: _excerptOf(row: row, pattern: pattern),
          ),
      ],
      nextCursor: rows.length > limit ? page.last.seq : null,
      total: await _chatSearchDao.count(sessionId: sessionId, match: match, isUser: isUser),
    );
  }

  SessionPromptExcerpt _excerptOf({required ChatSearchRow row, required RegExp pattern}) {
    // The index may have found other letters than the query's, such as "é" for "e",
    // so the excerpt is around what it marked first.
    final match = switch (row.marked) {
      final marked? => RegExp(
        RegExp.escape(marked.split(ChatSearchDao.foundStart).skip(1).join().split(ChatSearchDao.foundEnd).first),
      ).firstMatch(row.text),
      null => pattern.firstMatch(row.text),
    };
    return match == null
        ? SessionPromptExcerpt(before: "", match: "", after: row.text)
        : promptExcerpt(text: row.text, match: match);
  }
}
