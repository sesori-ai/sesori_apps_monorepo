import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../session_detail/prompt_turn_shape.dart";
import "../session_detail/prompt_turn_shape_calculator.dart";

@immutable
sealed class const MessageWindowState();

/// The live transcript shows.
final class const MessageWindowClosed() extends MessageWindowState;

/// A stretch of the history around the message the window opened on.
final class const MessageWindowLoaded({
  /// Tells this opening from any other, also of the same message.
  required final int opening,

  /// The message the window opened on.
  required final String messageId,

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
}) extends MessageWindowState {
  /// Which of [messages]' prompts show as a card, as in the live transcript.
  PromptTurnShapes get promptTurnShapes => const PromptTurnShapeCalculator().shapes(
    // Only decides prompts still on their way, which a window has none of.
    namesCommandInvocations: true,
    launch: null,
    messages: messages,
    bridgeQueuedPrompts: const [],
    submissions: const [],
  );

  MessageWindowLoaded withPaging({
    required bool isLoadingOlder,
    required bool isLoadingNewer,
    required bool isStale,
  }) => MessageWindowLoaded(
    opening: opening,
    messageId: messageId,
    messages: messages,
    olderCursor: olderCursor,
    newerCursor: newerCursor,
    userMessagesBefore: userMessagesBefore,
    promptBefore: promptBefore,
    isLoadingOlder: isLoadingOlder,
    isLoadingNewer: isLoadingNewer,
    isStale: isStale,
  );
}

/// What a request to open a window came to.
enum MessageWindowOpening() {
  /// It has loaded and waits to be shown.
  ready,

  /// The live transcript should load through the message instead, which is near
  /// what it holds, or the bridge can't send an old part on its own.
  loadThrough,

  /// The message is no longer where the caller learned it was.
  messageGone,

  /// The request failed; already logged. Opening again may succeed.
  failed,

  /// The reader moved on before it loaded.
  superseded,
}
