/// How an approval To-do closes.
sealed class const ApprovalAnswer();

/// Do it this once.
final class const ApprovalApproved() extends ApprovalAnswer;

final class const ApprovalDenied() extends ApprovalAnswer;

/// Do it, and every later one of its kind without asking. An approval that
/// offers no Always allow is approved this once.
final class const ApprovalAlwaysAllowed() extends ApprovalAnswer;

/// Do it, and let the asking agent use the secret without asking for
/// [duration]. An approval that offers no time is approved this once.
final class const ApprovalAllowedForTime({required final Duration duration}) extends ApprovalAnswer;

/// The user's answer to another request of the same agent for the same secret
/// covers this one too.
final class const ApprovalCovered({
  /// Whether the permission was set in Settings › Secrets, not in a request.
  required final bool inSettings,
}) extends ApprovalAnswer;
