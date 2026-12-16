import "package:freezed_annotation/freezed_annotation.dart";

part "inbox_counts.freezed.dart";

/// How many question pages and To-dos wait for the user in the Sesori profile
/// `profileId`, and how many of those are `unread` and not snoozed. `unread`
/// is null from a bridge that keeps no read state.
@Freezed()
sealed class InboxCounts with _$InboxCounts {
  const factory({required String profileId, required int questions, required int todos, required int? unread}) =
      _InboxCounts;
}

extension InboxCountsBadge on InboxCounts {
  /// What the Inbox badge shows: the unread items, or every waiting one from
  /// a bridge that keeps no read state.
  int get badge => unread ?? questions + todos;
}
