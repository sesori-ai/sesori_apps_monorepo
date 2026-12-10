import "package:freezed_annotation/freezed_annotation.dart";

import "../../repositories/models/pull_request_merge_outcome.dart";
import "../../repositories/models/pull_request_readiness_grant.dart";
import "../../repositories/models/pull_request_snapshot.dart";

part "pull_request_merge_state.freezed.dart";

/// [PullRequestMergeState.heldAtHead] for an unmark whose head read failed: it
/// holds at any head, and the next poll binds it to the head it sees.
const String unboundHold = "";

/// A watched PR's readiness bookkeeping between polls (spec §6–§7). Only
/// [grant] and [heldAtHead] are stored, with each watch; the rest starts
/// again from [initial] after a restart.
@freezed
sealed class PullRequestMergeState with _$PullRequestMergeState {
  const factory({
    /// The label change that failed, retried on each poll.
    required PullRequestReadinessRetry? retry,

    /// The failure the last report showed; a different one reports at once.
    required PullRequestReadinessRetry? reportedRetry,

    /// The automatic merge attempt, for the next report only.
    required PullRequestMergeAttempt? mergeAttempt,

    /// The base branch the PR was ready for, when a retarget withdrew the
    /// ready label; for the next report only.
    required String? retargetedFrom,

    /// The bridge's own handoff that the present ready label stands for, or
    /// null when the PR carries no label the bridge vouches for.
    required PullRequestReadinessGrant? grant,

    /// Turning auto-merge on removed the label from an eligible PR. Until new
    /// activity, readiness waits for the agent's own judgment.
    required bool resetPending,

    /// The ready label was just withdrawn: the report saying so goes first,
    /// and only a later quiet report may add it back.
    required bool restoreAfterReport,

    /// The head commit at which `unmark_pr_ready` withdrew readiness. While
    /// the PR stays on it, readiness is never added automatically; a new
    /// head or `mark_pr_ready` ends the hold. [unboundHold] holds at any
    /// head until a poll binds it.
    required String? heldAtHead,
  }) = _PullRequestMergeState;

  static const PullRequestMergeState initial = PullRequestMergeState(
    retry: null,
    reportedRetry: null,
    mergeAttempt: null,
    retargetedFrom: null,
    grant: null,
    resetPending: false,
    restoreAfterReport: false,
    heldAtHead: null,
  );
}

/// [ready] is the label state a failed change wanted, [baseline] the PR as
/// it was at the first failure, and [cause] the latest failure.
final class const PullRequestReadinessRetry({
  required final bool ready,
  required final PullRequestSnapshot baseline,
  required final Exception cause,
}) {
  /// Whether [other] failed the same way, so a report need not repeat it.
  /// Exceptions have no value equality; their type and text identify them.
  bool sameFailureAs({required PullRequestReadinessRetry? other}) =>
      other != null &&
      other.ready == ready &&
      other.cause.runtimeType == cause.runtimeType &&
      other.cause.toString() == cause.toString();
}

/// The one squash merge a ready label allowed, at [headSha].
final class const PullRequestMergeAttempt({
  required final String headSha,
  required final PullRequestMergeOutcome outcome,
});

/// When the PR needs a report because of a readiness change.
enum PullRequestReportNeed() {
  none,

  /// After the quiet window, like any other activity.
  afterQuiet,

  /// In this poll.
  now,
}

/// A readiness step's result: the PR as it now stands (its labels patched to
/// match what the step did), the new state, and the report it calls for.
final class const PullRequestMergeStep({
  required final PullRequestSnapshot snapshot,
  required final PullRequestMergeState state,
  required final PullRequestReportNeed need,
});
