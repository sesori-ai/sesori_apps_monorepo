import "dart:convert";

import "package:drift/drift.dart";

import "chat_history_database.dart";

/// How a search is matched against the kept texts.
sealed class const ChatTextMatch();

/// The texts that hold [text], of three letters or more, ignoring case and
/// accents.
final class const ChatTextIndexMatch({required final String text}) extends ChatTextMatch;

/// The texts that hold [text], too short for the index, ignoring the case of
/// ASCII letters only.
final class const ChatTextScanMatch({required final String text}) extends ChatTextMatch;

/// One matching message with its kept text.
typedef ChatSearchRow = ({
  String messageId,
  int seq,
  int? createdAt,
  bool isUser,
  String text,

  /// What of [text] a [ChatTextIndexMatch] found first; null for a scan.
  String? found,
});

/// The searchable texts of stored messages: a prompt's or a reply's text parts,
/// one row a message, and a trigram index over them.
///
/// Both are copies that a comparison with the stored messages rebuilds, so
/// they are created beside the schema when the file opens. Without a schema
/// version of their own, a bridge that predates them still opens the file.
class ChatSearchDao(super.attachedDatabase) extends DatabaseAccessor<ChatHistoryDatabase> {
  static const _foundStart = "\u0001";
  static const _foundEnd = "\u0002";

  Future<void> ensureTables() async {
    for (final statement in _tables) {
      await customStatement(statement);
    }
  }

  static const _tables = [
    """
    CREATE TABLE IF NOT EXISTS history_search_texts (
      id INTEGER PRIMARY KEY, session_id TEXT NOT NULL, message_id TEXT NOT NULL,
      is_user INTEGER NOT NULL, text TEXT NOT NULL, UNIQUE (session_id, message_id)
    )
    """,
    """
    CREATE VIRTUAL TABLE IF NOT EXISTS history_search_index USING fts5(
      text, content='history_search_texts', content_rowid='id', tokenize='trigram remove_diacritics 1'
    )
    """,
    """
    CREATE TRIGGER IF NOT EXISTS history_search_text_added AFTER INSERT ON history_search_texts BEGIN
      INSERT INTO history_search_index(rowid, text) VALUES (new.id, new.text);
    END
    """,
    """
    CREATE TRIGGER IF NOT EXISTS history_search_text_removed AFTER DELETE ON history_search_texts BEGIN
      INSERT INTO history_search_index(history_search_index, rowid, text) VALUES ('delete', old.id, old.text);
    END
    """,
    """
    CREATE TRIGGER IF NOT EXISTS history_search_text_changed AFTER UPDATE OF text ON history_search_texts BEGIN
      INSERT INTO history_search_index(history_search_index, rowid, text) VALUES ('delete', old.id, old.text);
      INSERT INTO history_search_index(rowid, text) VALUES (new.id, new.text);
    END
    """,
  ];

  /// Removes the texts of every session but [sessionIds], and those whose
  /// message is gone.
  Future<void> keepOnly({required Set<String> sessionIds}) => customStatement(
    "DELETE FROM history_search_texts WHERE session_id NOT IN (SELECT value FROM json_each(?)) "
    "OR NOT EXISTS (SELECT 1 FROM history_messages m "
    "WHERE m.session_id = history_search_texts.session_id AND m.message_id = history_search_texts.message_id)",
    [jsonEncode(sessionIds.toList())],
  );

  Future<void> deleteSessions({required List<String> sessionIds}) => customStatement(
    "DELETE FROM history_search_texts WHERE session_id IN (SELECT value FROM json_each(?))",
    [jsonEncode(sessionIds)],
  );

  /// Keeps [texts] as the texts of [messageIds]; one of them without a text
  /// keeps none. Only a text that differs is written, and none of a message
  /// that was deleted meanwhile.
  Future<void> saveTexts({
    required String sessionId,
    required List<String> messageIds,
    required List<({String messageId, bool isUser, String text})> texts,
  }) => transaction(() async {
    await customStatement(
      "DELETE FROM history_search_texts WHERE session_id = ? AND message_id IN (SELECT value FROM json_each(?)) "
      "AND message_id NOT IN (SELECT value FROM json_each(?))",
      [
        sessionId,
        jsonEncode(messageIds),
        jsonEncode([for (final text in texts) text.messageId]),
      ],
    );
    await customStatement(
      "INSERT INTO history_search_texts (session_id, message_id, is_user, text) "
      r"SELECT ?1, value ->> '$[0]', value ->> '$[1]', value ->> '$[2]' FROM json_each(?2) "
      r"WHERE EXISTS (SELECT 1 FROM history_messages m WHERE m.session_id = ?1 AND m.message_id = value ->> '$[0]') "
      "ON CONFLICT (session_id, message_id) DO UPDATE SET is_user = excluded.is_user, text = excluded.text "
      "WHERE text <> excluded.text OR is_user <> excluded.is_user",
      [
        sessionId,
        jsonEncode([
          for (final (:messageId, :isUser, :text) in texts) [messageId, isUser, text],
        ]),
      ],
    );
  });

  /// Up to [limit] matching messages older than [before], newest first.
  ///
  /// The cross join walks the chat from its newest message, so a common word
  /// fills the page at once, and the `+` below keeps SQLite from looking up
  /// every found row for each message.
  Future<List<ChatSearchRow>> find({
    required String sessionId,
    required ChatTextMatch match,
    required bool? isUser,
    required int? before,
    required int limit,
  }) async {
    final (:where, :variables) = _matching(sessionId: sessionId, match: match, isUser: isUser);
    final rows = await customSelect(
      "SELECT t.id, t.message_id, m.seq, t.is_user, t.text, "
      r"json_extract(m.info_json, '$.time.created') AS created_at "
      "FROM history_messages m CROSS JOIN history_search_texts t "
      "ON t.session_id = m.session_id AND t.message_id = m.message_id "
      "WHERE m.session_id = ? AND $where ${before == null ? "" : "AND m.seq < ?"} ORDER BY m.seq DESC LIMIT ?",
      variables: [
        Variable<String>(sessionId),
        ...variables,
        if (before != null) Variable<int>(before),
        Variable<int>(limit),
      ],
    ).get();
    final found = switch (match) {
      ChatTextIndexMatch() => await _foundIn(match: match, ids: [for (final row in rows) row.read<int>("id")]),
      ChatTextScanMatch() => const <int, String>{},
    };
    return [
      for (final row in rows)
        (
          messageId: row.read<String>("message_id"),
          seq: row.read<int>("seq"),
          createdAt: row.readNullable<int>("created_at"),
          isUser: row.read<bool>("is_user"),
          text: row.read<String>("text"),
          found: found[row.read<int>("id")],
        ),
    ];
  }

  /// How many of the session's messages match.
  Future<int> count({required String sessionId, required ChatTextMatch match, required bool? isUser}) async {
    final (:where, :variables) = _matching(sessionId: sessionId, match: match, isUser: isUser);
    final row = await customSelect(
      "SELECT COUNT(*) AS c FROM history_search_texts t WHERE $where",
      variables: variables,
    ).getSingle();
    return row.read<int>("c");
  }

  ({String where, List<Variable<Object>> variables}) _matching({
    required String sessionId,
    required ChatTextMatch match,
    required bool? isUser,
  }) => (
    where:
        "t.session_id = ? ${isUser == null ? "" : "AND t.is_user = ?"} AND ${switch (match) {
          ChatTextIndexMatch() => "+t.id IN (SELECT rowid FROM history_search_index WHERE history_search_index MATCH ?)",
          ChatTextScanMatch() => r"t.text LIKE ? ESCAPE '\'",
        }}",
    variables: [
      Variable<String>(sessionId),
      if (isUser != null) Variable<bool>(isUser),
      Variable<String>(switch (match) {
        ChatTextIndexMatch(:final text) => _phrase(text: text),
        ChatTextScanMatch(:final text) => "%${text.replaceAllMapped(RegExp(r"[\\%_]"), (m) => "\\${m[0]}")}%",
      }),
    ],
  );

  /// [text] as one literal phrase of the index's query language.
  String _phrase({required String text}) => '"${text.replaceAll('"', '""')}"';

  /// The first words each of the texts [ids] matched with, as written there.
  Future<Map<int, String>> _foundIn({required ChatTextIndexMatch match, required List<int> ids}) async {
    final rows = await customSelect(
      "SELECT rowid AS id, highlight(history_search_index, 0, ?, ?) AS marked FROM history_search_index "
      "WHERE history_search_index MATCH ? AND +rowid IN (SELECT value FROM json_each(?))",
      variables: [
        const Variable<String>(_foundStart),
        const Variable<String>(_foundEnd),
        Variable<String>(_phrase(text: match.text)),
        Variable<String>(jsonEncode(ids)),
      ],
    ).get();
    return {
      for (final row in rows)
        row.read<int>("id"): row.read<String>("marked").split(_foundStart).skip(1).join().split(_foundEnd).first,
    };
  }
}
