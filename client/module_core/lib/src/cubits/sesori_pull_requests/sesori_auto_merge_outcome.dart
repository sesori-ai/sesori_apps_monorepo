import "package:sesori_shared/sesori_shared.dart";

/// How turning a pull request's auto-merge on or off on the PRs tab ended.
sealed class const SesoriAutoMergeOutcome();

/// Every session of the owner that watches the pull request took the change.
final class const SesoriAutoMergeChanged() extends SesoriAutoMergeOutcome;

/// A newer change of the same switch followed, so its answer is the one that
/// counts and this one says nothing.
final class const SesoriAutoMergeReplaced() extends SesoriAutoMergeOutcome;

/// A session no longer watches the pull request, such as after its watch
/// ended on the computer.
final class const SesoriAutoMergeNotWatched() extends SesoriAutoMergeOutcome;

/// Turning auto-merge on tried to merge the ready pull request and did not.
final class const SesoriAutoMergeNotMerged({
  required final PullRequestMergeFailureReason reason,
  required final String? detail,
}) extends SesoriAutoMergeOutcome;

/// The bridge could not be asked or refused the change.
final class const SesoriAutoMergeFailed() extends SesoriAutoMergeOutcome;
