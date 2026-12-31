import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

@immutable
sealed class const MessageWindowState();

final class const MessageWindowLoading() extends MessageWindowState;

/// A stretch of the history around the message the window opened on.
final class const MessageWindowLoaded({
  /// Oldest first, without gaps.
  required final List<MessageWithParts> messages,

  /// Where the page above [messages] ends; null at the start of the history.
  required final int? olderCursor,

  /// Where the page below [messages] starts; null at the newest message.
  required final int? newerCursor,
  required final int? userMessagesBefore,
  required final SessionPromptBefore? promptBefore,
  required final bool isLoadingOlder,
  required final bool isLoadingNewer,

  /// Whether the history was renumbered under the window, so its cursors no
  /// longer lead anywhere. What it shows stays readable, and no page joins it.
  required final bool isStale,
}) extends MessageWindowState;

final class const MessageWindowUnavailable({required final MessageWindowProblem problem}) extends MessageWindowState;

enum MessageWindowProblem {
  /// The bridge can't show an old part of the history on its own.
  bridgeUpdateRequired,

  /// The message is no longer where the caller learned it was.
  messageGone,

  /// The request failed; already logged. Opening again may succeed.
  failed,
}
