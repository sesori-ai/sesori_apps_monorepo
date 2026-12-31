import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

/// What searching a session's messages came back with.
sealed class const SessionSearchResult();

/// One page of matching messages, newest first.
final class const SessionSearchAvailable({
  required final List<SessionSearchMatch> matches,

  /// Asks for the matches older than these; null when there are none.
  required final int? nextCursor,

  /// How many messages of the whole session match.
  required final int total,
}) extends SessionSearchResult;

/// The bridge keeps no texts of this session, or can't search them yet; its
/// prompts are still searchable on their own.
final class const SessionSearchNotIndexedResult() extends SessionSearchResult;

final class const SessionSearchFailure({required final ApiError error}) extends SessionSearchResult;
