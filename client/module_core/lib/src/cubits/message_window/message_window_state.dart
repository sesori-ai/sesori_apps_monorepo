import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../session_detail/prompt_turn_shape.dart";
import "../session_detail/prompt_turn_shape_calculator.dart";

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

final class const MessageWindowUnavailable({required final MessageWindowProblem problem}) extends MessageWindowState;

enum MessageWindowProblem() {
  /// The bridge can't show an old part of the history on its own.
  bridgeUpdateRequired,

  /// The message is no longer where the caller learned it was.
  messageGone,

  /// The request failed; already logged. Opening again may succeed.
  failed,
}
