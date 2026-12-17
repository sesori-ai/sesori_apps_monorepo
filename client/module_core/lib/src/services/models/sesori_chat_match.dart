/// Whether a session is a Sesori profile's orchestrator chat, as far as
/// Sesori's profiles have told.
enum SesoriChatMatch() {
  /// Sesori's profiles have not loaded for the computer yet, or failed to.
  unknown,

  /// A profile's orchestrator chat.
  sesoriChat,

  /// Any other session.
  otherSession,
}
