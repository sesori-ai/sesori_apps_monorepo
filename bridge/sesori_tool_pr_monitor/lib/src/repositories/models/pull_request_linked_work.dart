/// An open work item of one of Sesori's members that a PR's merge waits for:
/// its owner still has work on it.
final class const PullRequestLinkedWork({
  required final String itemId,
  required final String itemName,
  required final String ownerId,
  required final String ownerName,
});
