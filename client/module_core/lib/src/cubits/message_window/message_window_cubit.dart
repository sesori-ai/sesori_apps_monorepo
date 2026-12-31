import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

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
  required final String _sessionId,
  required final String _messageId,
  required final int _seq,
}) extends Cubit<MessageWindowState> {
  static const pageSize = 50;

  this : super(const MessageWindowLoading()) {
    unawaited(_open());
  }

  Future<void> _open() async {
    final result = await _sessionRepository.getMessageWindow(
      sessionId: _sessionId,
      position: SessionMessageWindowPosition.around(seq: _seq),
      limit: pageSize,
    );
    if (isClosed) return;
    emit(switch (result) {
      SessionMessageWindowAvailable(:final messages) when !messages.any((message) => message.info.id == _messageId) =>
        const MessageWindowUnavailable(problem: MessageWindowProblem.messageGone),
      SessionMessageWindowAvailable(
        :final messages,
        :final olderCursor,
        :final newerCursor,
        :final userMessagesBefore,
        :final promptBefore,
      ) =>
        MessageWindowLoaded(
          messages: messages,
          olderCursor: olderCursor,
          newerCursor: newerCursor,
          userMessagesBefore: userMessagesBefore,
          promptBefore: promptBefore,
          isLoadingOlder: false,
          isLoadingNewer: false,
          isStale: false,
        ),
      SessionMessageWindowUnsupported() => const MessageWindowUnavailable(
        problem: MessageWindowProblem.bridgeUpdateRequired,
      ),
      SessionMessageWindowFailure(:final error) => _failed(error: error),
    });
  }

  static MessageWindowState _failed({required ApiError error}) {
    logw("Failed to load the messages around an old one: $error");
    return const MessageWindowUnavailable(problem: MessageWindowProblem.failed);
  }

  /// Loads the page above. A failure keeps the cursor, so asking again retries.
  Future<void> loadOlder() async {
    final current = state;
    if (current is! MessageWindowLoaded || current.isLoadingOlder || current.isStale) return;
    final cursor = current.olderCursor;
    if (cursor == null) return;
    emit(_loaded(from: current, isLoadingOlder: true));
    final response = await _sessionRepository.getMessages(
      sessionId: _sessionId,
      // One past the cursor, which brings the edge message again.
      limit: pageSize + 1,
      before: cursor + 1,
      storedOnly: true,
    );
    final latest = state;
    if (isClosed || latest is! MessageWindowLoaded) return;
    switch (response) {
      case ErrorResponse(:final error):
        logw("Failed to load older messages of a window: $error");
        emit(_loaded(from: latest, isLoadingOlder: false));
      case SuccessResponse(:final data) when data.messages.lastOrNull?.info.id != latest.messages.first.info.id:
        emit(_loaded(from: latest, isLoadingOlder: false, isStale: true));
      case SuccessResponse(:final data):
        emit(
          MessageWindowLoaded(
            messages: [...data.messages.take(data.messages.length - 1), ...latest.messages],
            olderCursor: data.nextCursor,
            newerCursor: latest.newerCursor,
            userMessagesBefore: data.userMessagesBefore,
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
    emit(_loaded(from: current, isLoadingNewer: true));
    final result = await _sessionRepository.getMessageWindow(
      sessionId: _sessionId,
      // One before the cursor, which brings the edge message again.
      position: SessionMessageWindowPosition.after(seq: cursor - 1),
      limit: pageSize + 1,
    );
    final latest = state;
    if (isClosed || latest is! MessageWindowLoaded) return;
    switch (result) {
      case SessionMessageWindowFailure(:final error):
        logw("Failed to load newer messages of a window: $error");
        emit(_loaded(from: latest, isLoadingNewer: false));
      // Another bridge took over meanwhile; it can't continue this window.
      case SessionMessageWindowUnsupported():
        emit(_loaded(from: latest, isLoadingNewer: false, isStale: true));
      case SessionMessageWindowAvailable(:final messages)
          when messages.firstOrNull?.info.id != latest.messages.last.info.id:
        emit(_loaded(from: latest, isLoadingNewer: false, isStale: true));
      case SessionMessageWindowAvailable(:final messages, :final newerCursor):
        emit(
          MessageWindowLoaded(
            messages: [...latest.messages, ...messages.skip(1)],
            olderCursor: latest.olderCursor,
            newerCursor: newerCursor,
            userMessagesBefore: latest.userMessagesBefore,
            promptBefore: latest.promptBefore,
            isLoadingOlder: latest.isLoadingOlder,
            isLoadingNewer: false,
            isStale: latest.isStale,
          ),
        );
    }
  }

  static MessageWindowLoaded _loaded({
    required MessageWindowLoaded from,
    bool? isLoadingOlder,
    bool? isLoadingNewer,
    bool? isStale,
  }) => MessageWindowLoaded(
    messages: from.messages,
    olderCursor: from.olderCursor,
    newerCursor: from.newerCursor,
    userMessagesBefore: from.userMessagesBefore,
    promptBefore: from.promptBefore,
    isLoadingOlder: isLoadingOlder ?? from.isLoadingOlder,
    isLoadingNewer: isLoadingNewer ?? from.isLoadingNewer,
    isStale: isStale ?? from.isStale,
  );
}
