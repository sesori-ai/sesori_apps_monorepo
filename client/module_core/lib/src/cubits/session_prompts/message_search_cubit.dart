import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../repositories/models/session_prompt_index_result.dart";
import "../../repositories/models/session_prompt_search_result.dart";
import "../../repositories/models/session_search_result.dart";
import "../../repositories/session_repository.dart";
import "message_search_state.dart";

/// How long typing pauses before the bridge is asked.
const _kDebounce = Duration(milliseconds: 250);

/// How long the bridge searches before the screen says it is searching, so a
/// quick answer shows no such word.
const _kSlowAfter = Duration(milliseconds: 150);

/// How long the bridge may take to answer before the prompts are searched
/// beside it. Right after an update it first reads the texts of a long session.
const _kPromptsAfter = Duration(milliseconds: 300);

/// Searches the prompts of a whole session on the bridge, a page of matches at
/// a time. The latest search wins.
///
/// Neither the query nor a match is ever logged.
class MessageSearchCubit({
  required final SessionRepository _sessionRepository,
  required final String _sessionId,
}) extends Cubit<MessageSearchState> {
  static const pageSize = 50;

  /// The words the latest search looks for: [state]'s query without the
  /// whitespace around it.
  String _words = "";

  /// Asks for the matches older than the found ones.
  int? _olderCursor;

  /// Counts searches; an answer lands only while its search is the latest.
  int _searches = 0;
  Timer? _debounce;
  Timer? _slow;
  Timer? _promptsBeside;

  /// Whether the bridge has answered a search here, so it has the session's
  /// texts at hand and a slow answer means a slow connection.
  bool _isIndexed = false;

  this : super(const MessageSearchIdle(query: ""));

  void search({required String query}) {
    final words = query.trim();
    final current = state;
    if (words == _words) {
      // Only the whitespace around the search changed.
      return emit(switch (current) {
        MessageSearchIdle() => MessageSearchIdle(query: query),
        MessageSearchActive(:final progress, :final found) => MessageSearchActive(
          query: query,
          progress: progress,
          found: found,
        ),
      });
    }
    _words = words;
    final search = ++_searches;
    _debounce?.cancel();
    _slow?.cancel();
    _promptsBeside?.cancel();
    if (words.isEmpty) return emit(MessageSearchIdle(query: query));
    emit(
      MessageSearchActive(
        query: query,
        progress: MessageSearchProgress.pending,
        found: switch (current) {
          MessageSearchIdle() => null,
          MessageSearchActive(:final found) => found,
        },
      ),
    );
    _debounce = Timer(_kDebounce, () => unawaited(_ask(search: search)));
  }

  /// Searches again after a search failed.
  void retry() {
    if (state case MessageSearchActive(progress: MessageSearchProgress.failed)) {
      _emitActive(progress: MessageSearchProgress.pending);
      unawaited(_ask(search: ++_searches));
    }
  }

  Future<void> _ask({required int search}) async {
    _slow = Timer(_kSlowAfter, () => _emitActive(progress: MessageSearchProgress.slow));
    Future<SessionSearchResult>? beside;
    Future<SessionSearchResult> searchPrompts() => beside ??= _findPrompts();
    if (!_isIndexed) {
      _promptsBeside = Timer(_kPromptsAfter, () async {
        final result = await searchPrompts();
        // Should it fail, the search it runs beside may still answer.
        if (isClosed || search != _searches || result is! SessionSearchAvailable) return;
        if (_found?.search != search) _show(result: result, search: search);
      });
    }

    final result = await _find(before: null);
    if (isClosed || search != _searches) return;
    _promptsBeside?.cancel();
    if (result is SessionSearchAvailable) {
      _isIndexed = true;
      return _show(result: result, search: search);
    }
    if (result is SessionSearchNotIndexedResult) {
      final prompts = await searchPrompts();
      if (isClosed || search != _searches || _found?.search == search) return;
      return _show(result: prompts, search: search);
    }
    // The matching prompts that are already there stay.
    if (_found?.search != search) _show(result: result, search: search);
  }

  void _show({required SessionSearchResult result, required int search}) {
    _slow?.cancel();
    switch (result) {
      case SessionSearchAvailable(:final matches, :final nextCursor, :final total):
        _olderCursor = nextCursor;
        _emitFound(
          found: MessageSearchFound(
            search: search,
            matches: matches,
            total: total,
            older: nextCursor == null ? MessageSearchOlder.end : MessageSearchOlder.more,
          ),
        );
      // Searching the prompts alone needs no index.
      case SessionSearchNotIndexedResult():
        _emitActive(progress: MessageSearchProgress.failed);
      case SessionSearchFailure(:final error):
        logw("Failed to search the session's messages", error);
        _emitActive(progress: MessageSearchProgress.failed);
    }
  }

  /// Loads older matches. A failure keeps the cursor, so asking again retries.
  Future<void> loadOlder() async {
    final cursor = _olderCursor;
    final found = _found;
    // The matches a newer search is about to replace don't grow.
    if (cursor == null || found == null || found.search != _searches || found.older == MessageSearchOlder.loading) {
      return;
    }
    _emitFound(found: found.withOlder(older: MessageSearchOlder.loading));
    final result = await _find(before: cursor);
    if (isClosed || found.search != _searches) return;
    switch (result) {
      case SessionSearchAvailable(:final matches, :final nextCursor, :final total):
        _olderCursor = nextCursor;
        final listed = <String>{};
        _emitFound(
          found: MessageSearchFound(
            search: found.search,
            matches: [...found.matches, ...matches].where((match) => listed.add(match.messageId)).toList(),
            total: total,
            older: nextCursor == null ? MessageSearchOlder.end : MessageSearchOlder.more,
          ),
        );
      case SessionSearchNotIndexedResult():
        _emitFound(found: found.withOlder(older: MessageSearchOlder.failed));
      case SessionSearchFailure(:final error):
        logw("Failed to load older matches of a search", error);
        _emitFound(found: found.withOlder(older: MessageSearchOlder.failed));
    }
  }

  Future<SessionSearchResult> _find({required int? before}) => _sessionRepository.searchSession(
    sessionId: _sessionId,
    query: _words,
    author: SessionSearchAuthor.user,
    limit: pageSize,
    before: before,
  );

  /// The matching prompts by the search every bridge has, all at once.
  Future<SessionSearchResult> _findPrompts() async {
    final (found, index) = await (
      _sessionRepository.searchPrompts(sessionId: _sessionId, query: _words),
      // That search names only the messages, so their times come from here.
      _sessionRepository.getPromptIndex(sessionId: _sessionId),
    ).wait;
    switch ((found, index)) {
      case (SessionPromptSearchAvailable(matches: final found), SessionPromptIndexAvailable(:final entries)):
        final excerpts = {for (final match in found) match.messageId: match.excerpt};
        final matches = [
          for (final entry in entries.reversed)
            if (excerpts[entry.messageId] case final excerpt?)
              SessionSearchMatch(
                messageId: entry.messageId,
                seq: entry.seq,
                createdAt: entry.createdAt,
                author: SessionSearchAuthor.user,
                excerpt: excerpt,
              ),
        ];
        return SessionSearchAvailable(matches: matches, nextCursor: null, total: matches.length);
      case (SessionPromptSearchFailure(:final error), _):
        return SessionSearchFailure(error: error);
      case (_, SessionPromptIndexFailure(:final error)):
        return SessionSearchFailure(error: error);
      case (_, SessionPromptIndexUnsupported()):
        return SessionSearchFailure(error: ApiError.generic());
    }
  }

  MessageSearchFound? get _found => switch (state) {
    MessageSearchActive(:final found) => found,
    MessageSearchIdle() => null,
  };

  void _emitFound({required MessageSearchFound found}) =>
      emit(MessageSearchActive(query: state.query, progress: MessageSearchProgress.done, found: found));

  void _emitActive({required MessageSearchProgress progress}) =>
      emit(MessageSearchActive(query: state.query, progress: progress, found: _found));

  @override
  Future<void> close() {
    _debounce?.cancel();
    _slow?.cancel();
    _promptsBeside?.cancel();
    return super.close();
  }
}
