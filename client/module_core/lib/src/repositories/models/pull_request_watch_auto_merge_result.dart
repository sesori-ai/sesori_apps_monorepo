import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

sealed class const PullRequestWatchAutoMergeResult();

/// The bridge changed auto-merge (and made any merge that came with it); the
/// session now reads as [session].
final class const PullRequestWatchAutoMergeUpdated({required final Session session})
    extends PullRequestWatchAutoMergeResult;

/// Turning auto-merge on for a ready pull request tried to merge it and did
/// not, so auto-merge stayed off.
final class const PullRequestWatchAutoMergeNotMerged({
  required final PullRequestMergeFailureReason reason,
  required final String? detail,
}) extends PullRequestWatchAutoMergeResult;

final class const PullRequestWatchAutoMergeFailure({required final ApiError error})
    extends PullRequestWatchAutoMergeResult;
