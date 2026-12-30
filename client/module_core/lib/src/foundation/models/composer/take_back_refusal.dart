/// Why Edit did not move an unsent message into the composer. Nothing changed:
/// its row stays, and so does what the composer holds.
enum TakeBackRefusal() {
  /// The bridge did not confirm removing it, the device could not store it, or
  /// the composer can't take it now.
  failed,

  /// The composer holds the edit of a sent message, which has to end first.
  otherEditOpen,

  /// It went out, or was settled, before it could be taken back.
  alreadySent,

  /// Its attachments and the composer's are too large for one message.
  attachmentsOverBudget,
}
