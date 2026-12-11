import "../models/pull_request_target.dart";
import "models/pull_request_linked_work.dart";

/// The open work items linked to a PR that hold its merge. The bridge
/// implements it from its members' work lists, which the PR monitor never
/// reads directly.
abstract interface class PullRequestLinkedWorkRepository() {
  /// The items, on any member's list, that hold [target]'s merge. Empty when
  /// none does.
  Future<List<PullRequestLinkedWork>> openWorkLinking({required PullRequestTarget target});
}
