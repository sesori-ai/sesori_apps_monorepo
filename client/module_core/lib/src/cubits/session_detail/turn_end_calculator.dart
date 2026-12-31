import "package:sesori_shared/sesori_shared.dart";

import "interrupted_turn.dart";
import "session_composer_mode.dart";

/// Decides how the transcript ends the turn a bridge stop cut off: where the
/// Interrupted line goes, which Stopped lines it replaces, and whether it
/// offers Continue.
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
      continueRefusal: switch ((index == turns.length - 1, sessionStatus, editPhase, hasPendingPrompts)) {
        (false, _, _, _) => InterruptedTurnContinueRefusal.laterTurn,
        (true, SessionStatusBusy() || SessionStatusRetry(), _, _) => InterruptedTurnContinueRefusal.sessionWorking,
        (true, SessionStatusIdle(), SessionEditPhase.restoring || SessionEditPhase.composing, _) =>
          InterruptedTurnContinueRefusal.editOpen,
        (true, SessionStatusIdle(), SessionEditPhase.stopping || SessionEditPhase.sending, _) =>
          InterruptedTurnContinueRefusal.editSending,
        (true, SessionStatusIdle(), null, true) => InterruptedTurnContinueRefusal.promptPending,
        (true, SessionStatusIdle(), null, false) => null,
      },
    );
  }
}
