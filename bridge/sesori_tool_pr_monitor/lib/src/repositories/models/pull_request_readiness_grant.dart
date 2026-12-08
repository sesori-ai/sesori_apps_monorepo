import "package:freezed_annotation/freezed_annotation.dart";

part "pull_request_readiness_grant.freezed.dart";
part "pull_request_readiness_grant.g.dart";

/// The bridge's own readiness handoff: the ready label the monitor or
/// `mark_pr_ready` added while the PR stood at [headSha] on [baseBranch].
/// Only a grant for the PR's current head and base approves a merge; a label
/// without one never does. Stored with each watch, so it survives a restart.
@freezed
sealed class PullRequestReadinessGrant with _$PullRequestReadinessGrant {
  const factory({
    required String headSha,
    required String baseBranch,

    /// Where the grant's failed merge stands, or null while no merge failed.
    /// Until the label changes or a retry merges it, the PR waits for
    /// someone rather than for auto-merge.
    required PullRequestFailedMerge? failedMerge,
  }) = _PullRequestReadinessGrant;

  factory fromJson(Map<String, dynamic> json) => _$PullRequestReadinessGrantFromJson(json);
}

/// A failed auto-merge is not retried without new activity on the PR.
enum PullRequestFailedMerge() {
  /// Waits for new activity.
  awaitingChange,

  /// The PR changed since, so the next report tries the merge again.
  retryDue,
}
