import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

/// What asking for a page of a session's prompts came back with.
sealed class const SessionPromptPageResult();

/// One stretch of the session's prompts, oldest first, without gaps.
final class const SessionPromptPageAvailable({
  required final List<SessionPromptIndexEntry> entries,

  /// The `seq` the prompts above start before; null at the first prompt.
  required final int? olderCursor,

  /// The `seq` the prompts below start after; null at the newest prompt.
  required final int? newerCursor,

  /// How many prompts the whole session has.
  required final int total,
}) extends SessionPromptPageResult;

/// The bridge predates the page route.
final class const SessionPromptPageUnsupported() extends SessionPromptPageResult;

final class const SessionPromptPageFailure({required final ApiError error}) extends SessionPromptPageResult;
