import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/request_computer.dart";
import "../../logging/logging.dart";
import "../../repositories/models/session_message_window_result.dart";
import "../../repositories/session_repository.dart";
import "message_window_state.dart";

/// Shows the part of a session's stored history around one old message, and
/// grows it a page at a time in both directions.
///
/// It is read-only and knows nothing of the live transcript, which goes on by
/// itself in the session's own cubit.
///
/// Cursors are `seq` numbers, which a re-read of the history can shift. So each
/// page asks for the window's edge message once more: a page without it belongs
/// to a renumbered history and is dropped, never spliced in with a gap.
class MessageWindowCubit({
  required final SessionRepository _sessionRepository,

  /// Tells the computer the chat is on, which can register again under a new id.
  required final OnlyComputer Function() _computer,
  required final String _sessionId,
}) extends Cubit<MessageWindowState> {
  static const pageSize = 50;

  /// Counts what the reader asked to see, so a load they moved on from is
  /// dropped when it lands.
  int _opening = 0;

  /// The window that has loaded and waits for [show].
  MessageWindowLoaded? _ready;

  this : super(const MessageWindowClosed());

  /// Loads the part of the chat around the message [messageId] at [seq], for
  /// [show] to move to. [transcriptCursor] is where the messages above the live
  /// transcript end, or null when it holds the start of the history.
  Future<MessageWindowOpening> open({
    required String messageId,
    required int seq,
    required int? transcriptCursor,
  }) async {
    _ready = null;
    final opening = ++_opening;
    if (transcriptCursor == null || transcriptCursor - seq <= pageSize) return MessageWindowOpening.loadThrough;
    final result = await _sessionRepository.getMessageWindow(
      computer: _computer(),
      sessionId: _sessionId,
      position: SessionMessageWindowPosition.around(seq: seq),
      limit: pageSize,
    );
    if (isClosed || opening != _opening) return MessageWindowOpening.superseded;
    switch (result) {
      case SessionMessageWindowAvailable(:final messages) when !messages.any((message) => message.info.id == messageId):
        return MessageWindowOpening.messageGone;
      case SessionMessageWindowAvailable(
        :final messages,
        :final olderCursor,
        :final newerCursor,
        :final promptBefore,
      ):
        _ready = MessageWindowLoaded(
          opening: opening,
          messageId: messageId,
          messages: messages,
          olderCursor: olderCursor,
          newerCursor: newerCursor,
          promptBefore: promptBefore,
          isLoadingOlder: false,
          isLoadingNewer: false,
          isStale: false,
        );
        return MessageWindowOpening.ready;
      case SessionMessageWindowUnsupported():
        return MessageWindowOpening.loadThrough;
      case SessionMessageWindowFailure(:final error):
        logw("Failed to load the messages around an old one", error);
        return MessageWindowOpening.failed;
    }
  }

  /// Shows the window [open] loaded for [messageId]. Without one the message is
  /// in the live transcript, which then shows. Returns whether a window shows.
  bool show({required String messageId}) {
    final ready = _ready;
    if (ready == null || ready.messageId != messageId) {
      leave();
      return false;
    }
    cancelOpening();
    emit(ready);
    return true;
  }

  /// Returns to the live transcript.
  void leave() {
    cancelOpening();
    emit(const MessageWindowClosed());
  }

  /// Drops a window that loads or waits to be shown; one that shows stays.
  void cancelOpening() {
    _opening++;
    _ready = null;
  }

  /// Loads the page above. A failure keeps the cursor, so asking again retries.
  Future<void> loadOlder() async {
    final current = state;
    if (current is! MessageWindowLoaded || current.isLoadingOlder || current.isStale) return;
    final cursor = current.olderCursor;
    if (cursor == null) return;
    emit(current.withPaging(isLoadingOlder: true, isLoadingNewer: current.isLoadingNewer, isStale: current.isStale));
    final response = await _sessionRepository.getMessages(
      computer: _computer(),
      sessionId: _sessionId,
      // One past the cursor, which brings the edge message again.
      limit: pageSize + 1,
      before: cursor + 1,
      storedOnly: true,
    );
    final latest = state;
    if (isClosed || latest is! MessageWindowLoaded || latest.opening != current.opening) return;
    switch (response) {
      case ErrorResponse(:final error):
        logw("Failed to load older messages of a window", error);
        emit(latest.withPaging(isLoadingOlder: false, isLoadingNewer: latest.isLoadingNewer, isStale: latest.isStale));
      case SuccessResponse(:final data) when data.messages.lastOrNull?.info.id != latest.messages.first.info.id:
        emit(latest.withPaging(isLoadingOlder: false, isLoadingNewer: latest.isLoadingNewer, isStale: true));
      case SuccessResponse(:final data):
        emit(
          MessageWindowLoaded(
            opening: latest.opening,
            messageId: latest.messageId,
            messages: [...data.messages.take(data.messages.length - 1), ...latest.messages],
            olderCursor: data.nextCursor,
            newerCursor: latest.newerCursor,
            promptBefore: data.promptBefore,
            isLoadingOlder: false,
            isLoadingNewer: latest.isLoadingNewer,
            isStale: latest.isStale,
          ),
        );
    }
  }

  /// Loads the page below. A failure keeps the cursor, so asking again retries.
  Future<void> loadNewer() async {
    final current = state;
    if (current is! MessageWindowLoaded || current.isLoadingNewer || current.isStale) return;
    final cursor = current.newerCursor;
    if (cursor == null) return;
    emit(current.withPaging(isLoadingOlder: current.isLoadingOlder, isLoadingNewer: true, isStale: current.isStale));
    final result = await _sessionRepository.getMessageWindow(
      computer: _computer(),
      sessionId: _sessionId,
      // One before the cursor, which brings the edge message again.
      position: SessionMessageWindowPosition.after(seq: cursor - 1),
      limit: pageSize + 1,
    );
    final latest = state;
    if (isClosed || latest is! MessageWindowLoaded || latest.opening != current.opening) return;
    switch (result) {
      case SessionMessageWindowFailure(:final error):
        logw("Failed to load newer messages of a window", error);
        emit(latest.withPaging(isLoadingOlder: latest.isLoadingOlder, isLoadingNewer: false, isStale: latest.isStale));
      // Another bridge took over meanwhile; it can't continue this window.
      case SessionMessageWindowUnsupported():
        emit(latest.withPaging(isLoadingOlder: latest.isLoadingOlder, isLoadingNewer: false, isStale: true));
      case SessionMessageWindowAvailable(:final messages)
          when messages.firstOrNull?.info.id != latest.messages.last.info.id:
        emit(latest.withPaging(isLoadingOlder: latest.isLoadingOlder, isLoadingNewer: false, isStale: true));
      case SessionMessageWindowAvailable(:final messages, :final newerCursor):
        emit(
          MessageWindowLoaded(
            opening: latest.opening,
            messageId: latest.messageId,
            messages: [...latest.messages, ...messages.skip(1)],
            olderCursor: latest.olderCursor,
            newerCursor: newerCursor,
            promptBefore: latest.promptBefore,
            isLoadingOlder: latest.isLoadingOlder,
            isLoadingNewer: false,
            isStale: latest.isStale,
          ),
        );
    }
  }
}
