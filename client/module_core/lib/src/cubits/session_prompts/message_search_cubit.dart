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

/// How long the bridge may take before the screen says that only the user's own
/// messages can be searched. The search goes on.
const _kRepliesPendingAfter = Duration(seconds: 2);

/// How long the bridge gets to read the replies before it is asked again.
const _kAskAgainAfter = Duration(seconds: 3);

/// Searches the messages of a whole session on the bridge, a page of matches at
/// a time. The latest search wins.
///
/// The user's own messages are searchable at any time, the replies only once
/// the bridge has read them. A search that waits for them shows the user's own
/// matches meanwhile, and the full ones take their place when they come.
///
/// Neither the query nor a match is ever logged.
class MessageSearchCubit({
  required final SessionRepository _sessionRepository,
  required final String _sessionId,

  /// Whether the session is archived, whose replies can't be searched.
  required bool isArchived,
}) extends Cubit<MessageSearchState> {
  static const pageSize = 50;
  static const _everyone = MessageSearchEveryone(filter: MessageSearchFilter.all);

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
  Timer? _repliesPending;
  Timer? _askAgain;

  /// Whether the bridge has answered a search here, so it has the session's
  /// texts at hand and a slow answer means a slow connection.
  bool _isIndexed = false;

  /// Whether the user scrolls or holds the matches, which then don't change.
  bool _isReaderBusy = false;

  /// The full answer to the search whose own matches the user is holding.
  SessionSearchAvailable? _heldAnswer;

  this : super(MessageSearchIdle(query: "", scope: isArchived ? const MessageSearchRepliesLeftOut() : _everyone));

  void search({required String query}) {
    final words = query.trim();
    final current = state;
    if (words == _words) {
      // Only the whitespace around the search changed.
      return emit(switch (current) {
        MessageSearchIdle(:final scope) => MessageSearchIdle(query: query, scope: scope),
        MessageSearchActive(:final scope, :final progress, :final found) => MessageSearchActive(
          query: query,
          scope: scope,
          progress: progress,
          found: found,
        ),
      });
    }
    _words = words;
    final search = _startSearch();
    if (words.isEmpty) {
      return emit(
        MessageSearchIdle(
          query: query,
          scope: switch (current.scope) {
            MessageSearchEveryone() => _everyone,
            final MessageSearchRepliesPending scope => scope,
            final MessageSearchRepliesLeftOut scope => scope,
          },
        ),
      );
    }
    _emitActive(query: query, scope: current.scope, progress: MessageSearchProgress.pending);
    _debounce = Timer(_kDebounce, () => unawaited(_ask(search: search)));
  }

  /// Searches the messages of [filter] alone. Without the replies there is
  /// nothing to narrow.
  void selectFilter({required MessageSearchFilter filter}) {
    final scope = MessageSearchEveryone(filter: filter);
    if (state is! MessageSearchActive || state.scope is! MessageSearchEveryone || state.scope == scope) return;
    final search = _startSearch();
    _emitActive(query: state.query, scope: scope, progress: MessageSearchProgress.pending);
    unawaited(_ask(search: search));
  }

  /// Searches again after a search failed.
  void retry() {
    if (state case MessageSearchActive(progress: MessageSearchProgress.failed)) {
      final search = _startSearch();
      _emitActive(query: state.query, scope: state.scope, progress: MessageSearchProgress.pending);
      unawaited(_ask(search: search));
    }
  }

  /// Tells whether the user scrolls or holds the matches. A full answer that
  /// arrives meanwhile waits until they let go.
  void setReaderBusy({required bool isBusy}) {
    _isReaderBusy = isBusy;
    final held = _heldAnswer;
    if (isBusy || held == null) return;
    _heldAnswer = null;
    _showFull(result: held, search: _searches);
  }

  /// Ends whatever the search before was waiting for.
  int _startSearch() {
    _debounce?.cancel();
    _slow?.cancel();
    _promptsBeside?.cancel();
    _repliesPending?.cancel();
    _askAgain?.cancel();
    _heldAnswer = null;
    // The matches it brings are not the ones being read.
    _isReaderBusy = false;
    return ++_searches;
  }

  Future<void> _ask({required int search}) async {
    final scope = state.scope;
    _slow = Timer(
      _kSlowAfter,
      () => _emitActive(query: state.query, scope: state.scope, progress: MessageSearchProgress.slow),
    );
    Future<SessionSearchResult>? beside;
    Future<SessionSearchResult> searchPrompts() => beside ??= _findPrompts();
    if (scope is MessageSearchRepliesLeftOut) {
      final result = await searchPrompts();
      if (!isClosed && search == _searches) _show(result: result, search: search, scope: scope);
      return;
    }
    var isAnswered = false;
    // A failure is not shown, as the search these run beside may still answer.
    void showOwnAfter({required SessionSearchResult own, required MessageSearchScope scope}) {
      if (isClosed || search != _searches || isAnswered || own is! SessionSearchAvailable) return;
      if (scope != _everyone) return _show(result: own, search: search, scope: scope);
      // Finding nothing yet says nothing about the replies.
      if (own.matches.isNotEmpty) _showOwnMeanwhile(matches: own.matches, search: search);
    }

    if (!_isIndexed) {
      if (scope != const MessageSearchEveryone(filter: MessageSearchFilter.sesori)) {
        _promptsBeside = Timer(_kPromptsAfter, () async => showOwnAfter(own: await searchPrompts(), scope: scope));
      }
      _repliesPending = Timer(
        _kRepliesPendingAfter,
        () async => showOwnAfter(own: await searchPrompts(), scope: const MessageSearchRepliesPending()),
      );
    }

    final result = await _find(author: _authorOf(scope: scope), before: null);
    if (isClosed || search != _searches) return;
    isAnswered = true;
    _promptsBeside?.cancel();
    _repliesPending?.cancel();
    switch (result) {
      case SessionSearchAvailable():
        // A filter goes once the screen has said the replies can't be searched.
        if (scope != state.scope && scope != _everyone) {
          _askAgainLater(after: Duration.zero);
        } else {
          _showFull(result: result, search: search);
        }
      // The user's own matches, already there, outlast the failure.
      case SessionSearchFailure() when _found?.search != search:
        _show(result: result, search: search, scope: scope);
      case SessionSearchFailure() || SessionSearchNotIndexedResult():
        final own = await searchPrompts();
        if (isClosed || search != _searches) return;
        _show(result: own, search: search, scope: const MessageSearchRepliesPending());
        if (own is SessionSearchAvailable) _askAgainLater(after: _kAskAgainAfter);
    }
  }

  /// Asks the same search again until the replies can be searched too.
  void _askAgainLater({required Duration after}) {
    final search = _searches;
    _askAgain = Timer(after, () async {
      final result = await _find(author: null, before: null);
      if (isClosed || search != _searches) return;
      if (result is SessionSearchAvailable) return _showFull(result: result, search: search);
      _askAgainLater(after: _kAskAgainAfter);
    });
  }

  /// Shows an answer that looked through the replies too.
  void _showFull({required SessionSearchAvailable result, required int search}) {
    _isIndexed = true;
    if (_isReaderBusy && _found?.search == search) {
      _heldAnswer = result;
      return;
    }
    final scope = switch (state.scope) {
      final MessageSearchEveryone scope => scope,
      MessageSearchRepliesPending() || MessageSearchRepliesLeftOut() => _everyone,
    };
    _show(result: result, search: search, scope: scope);
  }

  void _showOwnMeanwhile({required List<SessionSearchMatch> matches, required int search}) => emit(
    MessageSearchActive(
      query: state.query,
      scope: state.scope,
      progress: MessageSearchProgress.slow,
      found: MessageSearchFound(search: search, matches: matches, total: null, older: MessageSearchOlder.end),
    ),
  );

  void _show({required SessionSearchResult result, required int search, required MessageSearchScope scope}) {
    _slow?.cancel();
    switch (result) {
      case SessionSearchAvailable(:final matches, :final nextCursor, :final total):
        _olderCursor = nextCursor;
        final shown = _found;
        // Other matches of the same search are a list of their own.
        final replaces = shown != null && shown.search == search && !_isSameList(a: shown.matches, b: matches);
        emit(
          MessageSearchActive(
            query: state.query,
            scope: scope,
            progress: MessageSearchProgress.done,
            found: MessageSearchFound(
              search: replaces ? ++_searches : search,
              matches: matches,
              total: total,
              older: nextCursor == null ? MessageSearchOlder.end : MessageSearchOlder.more,
            ),
          ),
        );
      // Searching the prompts alone needs no index.
      case SessionSearchNotIndexedResult():
        _emitActive(query: state.query, scope: scope, progress: MessageSearchProgress.failed);
      case SessionSearchFailure(:final error):
        logw("Failed to search the session's messages", error);
        _emitActive(query: state.query, scope: scope, progress: MessageSearchProgress.failed);
    }
  }

  static bool _isSameList({required List<SessionSearchMatch> a, required List<SessionSearchMatch> b}) =>
      a.length == b.length && a.indexed.every((entry) => entry.$2.messageId == b[entry.$1].messageId);

  /// Loads older matches. A failure keeps the cursor, so asking again retries.
  Future<void> loadOlder() async {
    final cursor = _olderCursor;
    final found = _found;
    // The matches a newer search is about to replace don't grow.
    if (cursor == null || found == null || found.search != _searches || found.older == MessageSearchOlder.loading) {
      return;
    }
    _emitFound(found: found.withOlder(older: MessageSearchOlder.loading));
    final result = await _find(
      author: _authorOf(scope: state.scope),
      before: cursor,
    );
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

  Future<SessionSearchResult> _find({required SessionSearchAuthor? author, required int? before}) =>
      _sessionRepository.searchSession(
        sessionId: _sessionId,
        query: _words,
        author: author,
        limit: pageSize,
        before: before,
      );

  static SessionSearchAuthor? _authorOf({required MessageSearchScope scope}) => switch (scope) {
    MessageSearchEveryone(filter: MessageSearchFilter.you) => SessionSearchAuthor.user,
    MessageSearchEveryone(filter: MessageSearchFilter.sesori) => SessionSearchAuthor.sesori,
    MessageSearchEveryone(filter: MessageSearchFilter.all) ||
    MessageSearchRepliesPending() ||
    MessageSearchRepliesLeftOut() => null,
  };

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

  void _emitFound({required MessageSearchFound found}) => emit(
    MessageSearchActive(query: state.query, scope: state.scope, progress: MessageSearchProgress.done, found: found),
  );

  void _emitActive({
    required String query,
    required MessageSearchScope scope,
    required MessageSearchProgress progress,
  }) => emit(MessageSearchActive(query: query, scope: scope, progress: progress, found: _found));

  @override
  Future<void> close() {
    _debounce?.cancel();
    _slow?.cancel();
    _promptsBeside?.cancel();
    _repliesPending?.cancel();
    _askAgain?.cancel();
    return super.close();
  }
}
