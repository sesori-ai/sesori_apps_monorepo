import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../logging/logging.dart";
import "../../repositories/models/session_prompt_page_result.dart";
import "../../repositories/session_repository.dart";
import "../session_detail/transcript_prompt_list.dart";
import "prompt_pages_state.dart";

/// Pages through a session's prompts: the newest first, then more in either
/// direction from wherever a date jump landed.
class PromptPagesCubit({
  required final SessionRepository _sessionRepository,

  /// The computer the chat is on.
  required final OnlyComputer _computer,
  required final String _sessionId,
}) extends Cubit<PromptPagesState> {
  static const pageSize = 50;

  List<SessionPromptIndexEntry> _entries = const [];
  int? _olderCursor;
  int? _newerCursor;

  /// Counts jumps; an answer lands only while its jump is still the latest.
  int _jumps = 0;

  this : super(const PromptPagesLoading()) {
    unawaited(_open());
  }

  Future<void> retry() async {
    if (state is! PromptPagesFailed) return;
    emit(const PromptPagesLoading());
    await _open();
  }

  Future<void> _open() => _jumpTo(position: const SessionPromptPagePosition.newest());

  Future<void> jumpToLatest() => _jumpFromList(position: const SessionPromptPagePosition.newest());

  /// Shows the first prompt of the local day [day] or later, and the ones
  /// after it; the newest prompts when there is none.
  Future<void> jumpToDay({required DateTime day}) => _jumpFromList(
    position: SessionPromptPagePosition.date(at: DateTime(day.year, day.month, day.day).millisecondsSinceEpoch),
  );

  Future<void> _jumpFromList({required SessionPromptPagePosition position}) async {
    final current = state;
    if (current is! PromptPagesLoaded) return;
    emit(current.copyWith(pendingJump: PromptJump.loading));
    await _jumpTo(position: position);
  }

  Future<void> _jumpTo({required SessionPromptPagePosition position}) async {
    final jump = ++_jumps;
    final result = await _sessionRepository.getPromptPage(
      computer: _computer,
      sessionId: _sessionId,
      position: position,
      limit: pageSize,
    );
    if (isClosed || jump != _jumps) return;
    switch (result) {
      case SessionPromptPageUnsupported():
        emit(const PromptPagesUnsupported());
      case SessionPromptPageFailure(:final error):
        logw("Failed to load a page of the session's prompts", error);
        final current = state;
        emit(
          current is PromptPagesLoaded ? current.copyWith(pendingJump: PromptJump.failed) : const PromptPagesFailed(),
        );
      case SessionPromptPageAvailable(:final entries, :final olderCursor, :final newerCursor, :final total):
        _entries = entries;
        _olderCursor = olderCursor;
        _newerCursor = newerCursor;
        emit(
          PromptPagesLoaded(
            jump: jump,
            targetMessageId: switch (position) {
              // The newest prompts answer a date after all of them.
              SessionPromptPageDate(:final at) =>
                entries.where((entry) => (entry.createdAt ?? at - 1) >= at).firstOrNull?.messageId,
              SessionPromptPageNewest() || SessionPromptPageBefore() || SessionPromptPageAfter() => null,
            },
            list: _list(),
            total: total,
            older: _edge(cursor: olderCursor),
            newer: _edge(cursor: newerCursor),
            pendingJump: PromptJump.none,
          ),
        );
    }
  }

  /// Loads the page above. A failure keeps the cursor, so asking again retries.
  Future<void> loadOlder() async {
    final cursor = _olderCursor;
    final current = state;
    if (current is! PromptPagesLoaded || current.older == PromptPageEdge.loading || cursor == null) return;
    emit(current.copyWith(older: PromptPageEdge.loading));
    final page = await _page(
      position: SessionPromptPagePosition.before(seq: cursor),
      jump: current.jump,
    );
    if (page == null) return;
    final (:latest, :result) = page;
    if (result == null) return emit(latest.copyWith(older: PromptPageEdge.failed));
    _entries = _joined(older: result.entries, newer: _entries);
    _olderCursor = result.olderCursor;
    emit(
      latest.copyWith(
        list: _list(),
        total: result.total,
        older: _edge(cursor: result.olderCursor),
      ),
    );
  }

  /// Loads the page below. A failure keeps the cursor, so asking again retries.
  Future<void> loadNewer() async {
    final cursor = _newerCursor;
    final current = state;
    if (current is! PromptPagesLoaded || current.newer == PromptPageEdge.loading || cursor == null) return;
    emit(current.copyWith(newer: PromptPageEdge.loading));
    final page = await _page(
      position: SessionPromptPagePosition.after(seq: cursor),
      jump: current.jump,
    );
    if (page == null) return;
    final (:latest, :result) = page;
    if (result == null) return emit(latest.copyWith(newer: PromptPageEdge.failed));
    _entries = _joined(older: _entries, newer: result.entries);
    _newerCursor = result.newerCursor;
    emit(
      latest.copyWith(
        list: _list(),
        total: result.total,
        newer: _edge(cursor: result.newerCursor),
      ),
    );
  }

  /// The page at [position] beside the state it joins, its result null when
  /// loading failed; null once another jump has replaced the list.
  Future<({PromptPagesLoaded latest, SessionPromptPageAvailable? result})?> _page({
    required SessionPromptPagePosition position,
    required int jump,
  }) async {
    final result = await _sessionRepository.getPromptPage(
      computer: _computer,
      sessionId: _sessionId,
      position: position,
      limit: pageSize,
    );
    final latest = state;
    if (isClosed || latest is! PromptPagesLoaded || latest.jump != jump) return null;
    switch (result) {
      case SessionPromptPageAvailable():
        return (latest: latest, result: result);
      case SessionPromptPageFailure(:final error):
        logw("Failed to load more of the session's prompts", error);
        return (latest: latest, result: null);
      // Another bridge took over meanwhile; it can't continue this list.
      case SessionPromptPageUnsupported():
        return (latest: latest, result: null);
    }
  }

  /// Joins two stretches. A history renumbered between two pages can repeat a
  /// prompt, which stays where it was first listed.
  static List<SessionPromptIndexEntry> _joined({
    required List<SessionPromptIndexEntry> older,
    required List<SessionPromptIndexEntry> newer,
  }) {
    final listed = <String>{};
    return [...older, ...newer].where((entry) => listed.add(entry.messageId)).toList();
  }

  TranscriptPromptList _list() => const TranscriptPromptListBuilder().ofIndex(entries: _entries);

  static PromptPageEdge _edge({required int? cursor}) => cursor == null ? PromptPageEdge.end : PromptPageEdge.more;
}
