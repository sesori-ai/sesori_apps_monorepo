import "package:freezed_annotation/freezed_annotation.dart";

part "interrupted_turn.freezed.dart";

/// How the transcript ends the turn a bridge stop cut off, as
/// `TurnEndCalculator` resolves it from the session's interruption.
@Freezed()
sealed class const InterruptedTurnView._() with _$InterruptedTurnView {
  /// No interruption, or one whose message is not loaded.
  const factory absent() = InterruptedTurnAbsent;

  /// The cut-off turn is loaded: it ends with the Interrupted line.
  const factory shown({
    /// The message the bridge recorded the stop after. The turn ends there, so
    /// a later prompt opens a new turn even when the cut-off one had no reply.
    required String afterMessageId,

    /// The cut-off turn's last loaded message, which the line follows.
    required String lineAfterMessageId,

    /// The cut-off turn's stopped rows. The Interrupted line says how the turn
    /// ended, so they draw no Stopped line of their own.
    required Set<String> supersededStoppedIds,

    /// Why the line offers no Continue, or null while it does.
    required TurnContinueRefusal? continueRefusal,
  }) = InterruptedTurnShown;

  /// The messages after which a turn ended without a reply, for
  /// `splitPromptTurns`.
  Set<String> get turnEndMessageIds => switch (this) {
    InterruptedTurnShown(:final afterMessageId) => {afterMessageId},
    InterruptedTurnAbsent() => const {},
  };
}

/// The failed turn the transcript ends with, as `TurnEndCalculator` resolves it.
@Freezed()
sealed class FailedTurnView with _$FailedTurnView {
  /// The transcript ends with anything else.
  const factory absent() = FailedTurnAbsent;

  /// The transcript ends with the turn's error.
  const factory shown({
    /// The turn's error row, which Continue follows.
    required String messageId,

    /// Why the row offers no Continue, or null while it does.
    required TurnContinueRefusal? continueRefusal,
  }) = FailedTurnShown;
}

/// Why Continue cannot pick an interrupted or failed turn back up.
enum TurnContinueRefusal({
  /// Whether Continue stays under the line, locked, rather than folding away:
  /// an edit holds it only until the edit ends.
  required final bool locksContinue,
}) {
  /// The transcript no longer ends with the tapped turn.
  noTurnToContinue(locksContinue: false),

  /// A later turn follows the interrupted one.
  laterTurn(locksContinue: false),

  /// The session is working.
  sessionWorking(locksContinue: false),

  /// The user is editing a message.
  editOpen(locksContinue: true),

  /// An edited message is stopping the session or being sent.
  editSending(locksContinue: true),

  /// A prompt is waiting to be sent or answered.
  promptPending(locksContinue: false),

  /// Auto continuation picks the turn up when its quota resets.
  autoContinuing(locksContinue: false),
}
