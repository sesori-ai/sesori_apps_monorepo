import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

/// What reading a part of a session's history, away from its newest message,
/// came back with.
sealed class const SessionMessageWindowResult();

/// One stretch of the stored history, oldest first, without gaps.
final class const SessionMessageWindowAvailable({
  required final List<MessageWithParts> messages,

  /// The `seq` of the first message, or null at the start of the history.
  required final int? olderCursor,

  /// The `seq` of the last message, or null at the newest stored one.
  required final int? newerCursor,
  required final int userMessagesBefore,
  required final SessionPromptBefore promptBefore,
}) extends SessionMessageWindowResult;

/// The bridge predates the window route.
final class const SessionMessageWindowUnsupported() extends SessionMessageWindowResult;

final class const SessionMessageWindowFailure({required final ApiError error}) extends SessionMessageWindowResult;
