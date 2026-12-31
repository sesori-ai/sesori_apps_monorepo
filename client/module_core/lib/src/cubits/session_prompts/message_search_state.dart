import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

/// What a session's message search holds and what it finds.
@immutable
sealed class const MessageSearchState({
  /// The field's text, as typed.
  required final String query,
});

/// The field holds no search.
final class const MessageSearchIdle({required super.query}) extends MessageSearchState;

/// A search under way or done.
final class const MessageSearchActive({
  required super.query,
  required final MessageSearchProgress progress,

  /// What the latest answered search found, which stays while a newer one is
  /// under way; null until the first answer.
  required final MessageSearchFound? found,
}) extends MessageSearchState;

enum MessageSearchProgress() {
  /// The bridge is asked, or about to be, too briefly yet to say so.
  pending,

  /// The search has taken long enough that the screen says it is searching.
  slow,
  done,

  /// The search failed; already logged. Trying again may succeed.
  failed,
}

/// The matches of one search, newest first.
@immutable
final class const MessageSearchFound({
  /// Which search found them. Pages joining them keep it.
  required final int search,
  required final List<SessionSearchMatch> matches,

  /// How many messages of the whole session match.
  required final int total,
  required final MessageSearchOlder older,
}) {
  MessageSearchFound withOlder({required MessageSearchOlder older}) =>
      MessageSearchFound(search: search, matches: matches, total: total, older: older);
}

/// What lies beyond the oldest loaded match.
enum MessageSearchOlder() {
  end,
  more,
  loading,
  failed,
}
