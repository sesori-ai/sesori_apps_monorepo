import "package:sesori_shared/sesori_shared.dart";

import "interrupted_turn.dart";
import "session_composer_mode.dart";

/// Decides how the transcript ends the turn a bridge stop cut off: where the
/// Interrupted line goes, which Stopped lines it replaces, and whether it
/// offers Continue. Decides the same Continue for a turn that failed.
///
/// Pure and stateless like `PromptTurnShapeCalculator`; the cubit keeps its
/// result on the loaded state, so widgets only render it.
class const TurnEndCalculator() {
  InterruptedTurnView interruptedTurn({
    required List<MessageWithParts> messages,
    required SessionInterruption? interruption,
    required SessionStatus sessionStatus,

    /// The open edit's phase, or null while no message is being edited.
    required SessionEditPhase? editPhase,

    /// Whether a prompt is on its way: sending, failed, queued here or on
    /// the bridge, or a launch follow-up not yet answered.
    required bool hasPendingPrompts,
  }) {
    if (interruption == null) return const InterruptedTurnView.absent();
    final afterMessageId = interruption.afterMessageId;
    final turns = splitPromptTurns(messages: messages, turnEndMessageIds: {afterMessageId});
    final index = turns.indexWhere((turn) => turn.messages.any((message) => message.info.id == afterMessageId));
    if (index == -1) return const InterruptedTurnView.absent();
    final turn = turns[index];
    return InterruptedTurnView.shown(
      afterMessageId: afterMessageId,
      lineAfterMessageId: turn.messages.last.info.id,
      supersededStoppedIds: {
        for (final message in turn.messages)
          if (message.info case MessageError(
            kind: MessageErrorKind.stopped || MessageErrorKind.permissionRefused,
            :final id,
          ))
            id,
      },
      continueRefusal: index == turns.length - 1
          ? _pendingRefusal(sessionStatus: sessionStatus, editPhase: editPhase, hasPendingPrompts: hasPendingPrompts)
          : TurnContinueRefusal.laterTurn,
    );
  }

  /// The failed turn [messages] end with, absent when they end with anything
  /// else. A turn the user stopped or refused a step of did not fail, and one a bridge stop cut off
  /// ends with [interruptedTurn], which offers its own Continue.
  FailedTurnView failedTurn({
    required List<MessageWithParts> messages,
    required InterruptedTurnView interruptedTurn,
    required SessionAutoContinuationView? autoContinuation,
    required SessionStatus sessionStatus,
    required SessionEditPhase? editPhase,
    required bool hasPendingPrompts,
  }) {
    final messageId = switch (messages.lastOrNull?.info) {
      MessageError(kind: MessageErrorKind.failure, :final id) => id,
      MessageError(kind: MessageErrorKind.stopped || MessageErrorKind.permissionRefused) ||
      MessageUser() ||
      MessageAssistant() ||
      null => null,
    };
    if (messageId == null) return const FailedTurnView.absent();
    if (interruptedTurn case InterruptedTurnShown(:final lineAfterMessageId) when lineAfterMessageId == messageId) {
      return const FailedTurnView.absent();
    }
    return FailedTurnView.shown(
      messageId: messageId,
      continueRefusal:
          _pendingRefusal(sessionStatus: sessionStatus, editPhase: editPhase, hasPendingPrompts: hasPendingPrompts) ??
          (_autoContinues(view: autoContinuation) ? TurnContinueRefusal.autoContinuing : null),
    );
  }

  /// Whether the bridge still means to continue the turn by itself.
  static bool _autoContinues({required SessionAutoContinuationView? view}) => switch (view?.status) {
    SessionAutoContinuationResetKnown() ||
    SessionAutoContinuationPaused() ||
    SessionAutoContinuationAttemptUnconfirmed() => view?.enabled ?? false,
    SessionAutoContinuationIdle() ||
    SessionAutoContinuationResetUnknown() ||
    SessionAutoContinuationSubmitted() ||
    SessionAutoContinuationSubmissionFailed() ||
    SessionAutoContinuationUnknown() ||
    null => false,
  };

  /// Why the latest turn cannot be continued right now, or null when it can.
  static TurnContinueRefusal? _pendingRefusal({
    required SessionStatus sessionStatus,
    required SessionEditPhase? editPhase,
    required bool hasPendingPrompts,
  }) => switch ((sessionStatus, editPhase, hasPendingPrompts)) {
    (SessionStatusBusy() || SessionStatusRetry(), _, _) => TurnContinueRefusal.sessionWorking,
    (SessionStatusIdle(), SessionEditPhase.restoring || SessionEditPhase.composing, _) => TurnContinueRefusal.editOpen,
    (SessionStatusIdle(), SessionEditPhase.stopping || SessionEditPhase.sending, _) => TurnContinueRefusal.editSending,
    (SessionStatusIdle(), null, true) => TurnContinueRefusal.promptPending,
    (SessionStatusIdle(), null, false) => null,
  };
}
