import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/chat_history_repository.dart";
import "../repositories/chat_search_repository.dart";
import "../repositories/models/message_text.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/sesori_agent_repository.dart";

/// Searches the messages of Sesori's own chats, and keeps their texts in line
/// with the stored messages: each chat is compared once after a start, in the
/// background, and then the messages written since before a search reads.
class ChatSearchService({
  required final ChatHistoryRepository _chatHistoryRepository,
  required final ChatSearchRepository _chatSearchRepository,
  required final SesoriAgentRepository _sesoriAgents,
}) {
  /// How long a search waits for texts that are still being compared: a little
  /// less than the app waits for an answer, so it gets one.
  static const _followTimeout = Duration(seconds: 25);

  /// Few enough that a chat opened meanwhile hardly waits.
  static const _messagesPerStep = 250;

  /// The chats compared as a whole since the start.
  final Set<String> _compared = {};

  /// The messages of each chat written since their texts were compared.
  final Map<String, Set<String>> _written = {};
  final Map<String, Future<void>> _following = {};
  Future<void> _comparison = Future.value();
  bool _isStopping = false;

  /// Compares every chat, without making the caller wait. Messages written from
  /// now on must reach [observeWritten].
  void start() => _comparison = _compareAll();

  /// Leaves the messages of a searchable chat to be compared by its next search.
  void observeWritten({required StoredMessagesWritten written}) {
    if (_isSearchable(sessionId: written.sessionId)) {
      _written.putIfAbsent(written.sessionId, () => {}).addAll(written.messageIds);
    }
  }

  bool _isSearchable({required String sessionId}) =>
      _sesoriAgents.roleOfSession(sessionId: sessionId) == SesoriAgentRole.orchestrator;

  Future<void> _compareAll() async {
    try {
      final sessionIds = _sesoriAgents.pivotSessionIds.where((id) => _isSearchable(sessionId: id)).toSet();
      await _chatSearchRepository.keepOnly(sessionIds: sessionIds);
      for (final sessionId in sessionIds) {
        if (_isStopping) return;
        await _follow(sessionId: sessionId);
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not prepare the search of Sesori's chats; the next search tries again", error, stackTrace);
    }
  }

  /// Finds [query] in the session's messages as [ChatSearchRepository.find]
  /// does; null when its texts are not kept, as an archived chat's, or not
  /// ready in time or before the bridge stops.
  Future<ChatSearchPage?> search({
    required String sessionId,
    required String query,
    required MessageAuthor? author,
    required int? before,
    required int limit,
  }) async {
    if (!_isSearchable(sessionId: sessionId)) return null;
    try {
      if (await _chatHistoryRepository.hasArchive(sessionId: sessionId)) return null;
      await _follow(sessionId: sessionId).timeout(_followTimeout);
      if (_isStopping) return null;
    } on TimeoutException {
      return null;
    } on Object catch (error, stackTrace) {
      Log.w("Could not prepare the search of session $sessionId", error, stackTrace);
      return null;
    }
    return await _chatSearchRepository.find(
      sessionId: sessionId,
      query: query,
      author: author,
      before: before,
      limit: limit,
    );
  }

  /// Joins the comparison that is already running, if any.
  Future<void> _follow({required String sessionId}) =>
      _following[sessionId] ??= _bringUpToDate(sessionId: sessionId).whenComplete(() {
        // Returning the removed future would make it wait for itself.
        unawaited(_following.remove(sessionId));
      });

  Future<void> _bringUpToDate({required String sessionId}) async {
    if (!_compared.contains(sessionId) && !_isStopping) {
      int? before;
      do {
        final page = await _chatHistoryRepository.getMessageTextsBefore(
          sessionId: sessionId,
          before: before,
          limit: _messagesPerStep,
        );
        await _chatSearchRepository.saveTexts(
          sessionId: sessionId,
          messageIds: page.messageIds,
          texts: page.texts,
        );
        before = page.nextCursor;
      } while (before != null && !_isStopping);
      if (_isStopping) return;
      _compared.add(sessionId);
    }
    while (!_isStopping) {
      final written = _written[sessionId];
      if (written == null) return;
      final messageIds = written.take(_messagesPerStep).toList();
      // Taken out first, so a write that lands meanwhile is not lost.
      written.removeAll(messageIds);
      if (written.isEmpty) _written.remove(sessionId);
      try {
        await _chatSearchRepository.saveTexts(
          sessionId: sessionId,
          messageIds: messageIds,
          texts: await _chatHistoryRepository.getMessageTexts(sessionId: sessionId, messageIds: messageIds),
        );
      } on Object {
        _written.putIfAbsent(sessionId, () => {}).addAll(messageIds);
        rethrow;
      }
    }
  }

  /// Ends the comparison after its running step, and with it every search that
  /// waits for it. The next start compares again.
  void beginShutdown() => _isStopping = true;

  /// Stops comparing and waits for the step that is running, so the store can
  /// close.
  Future<void> dispose() async {
    beginShutdown();
    await _comparison;
    try {
      await Future.wait(_following.values.toList());
    } on Object {
      // The search that started it logged why.
    }
  }
}
