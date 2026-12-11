import "package:meta/meta.dart";

import "../../models/pull_request_target.dart";

/// How a watched PR settled for whoever waits on it.
enum PullRequestSettlement() {
  /// Its current head is approved: by every required reviewer when the
  /// settings name some, otherwise by anyone.
  approved,
  merged,
  closed,
}

/// A watched PR settled. Emitted once per head for an approval, and once for
/// a merge or a close, by the poll that first sees it; a restart may emit it
/// again.
@immutable
final class const PullRequestSettled({
  required final PullRequestTarget target,
  required final PullRequestSettlement outcome,
});
