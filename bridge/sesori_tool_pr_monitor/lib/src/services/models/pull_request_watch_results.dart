import "package:sesori_shared/sesori_shared.dart" show PullRequestMergeFailureReason;

import "../../models/gh_cli_exception.dart";
import "../../models/pull_request_target.dart";
import "../../repositories/models/pull_request_linked_work.dart";
import "../../repositories/models/pull_request_monitor_config.dart";
import "../../repositories/models/pull_request_snapshot.dart";
import "pull_request_config_change.dart";
import "pull_request_effective_auto_merge.dart";
import "pull_request_merge_state.dart";

/// How a request to watch a PR ended.
sealed class const PullRequestWatchStart();

final class const PullRequestWatchStarted({
  required final String title,

  /// The first report, where every existing comment counts as new.
  required final String report,

  /// Whether auto-merge applies to the PR, from this watch or another, and
  /// which choice decides it.
  required final PullRequestEffectiveAutoMerge autoMerge,

  /// Turning auto-merge on removed a ready label the PR already carried.
  required final bool readyLabelRemoved,
}) extends PullRequestWatchStart;

final class const PullRequestAlreadyWatched({required final PullRequestWatchDetail status})
    extends PullRequestWatchStart;

/// `gh` could not say which account it is signed in as.
final class const PullRequestIdentityFailed({required final GhCliException error}) extends PullRequestWatchStart;

/// The PR could not be fetched. [error] is a `GhCliException` or a
/// `PullRequestPaginationException`, whose text is actionable.
final class const PullRequestFetchFailed({required final Exception error}) extends PullRequestWatchStart;

/// The PR is already merged or closed, so there is nothing to watch.
final class const PullRequestAlreadyEnded({required final PullRequestState state}) extends PullRequestWatchStart;

/// Auto-merge was asked for, but the ready label the PR carried could not be
/// removed, so no watch started.
final class const PullRequestReadyResetFailed({required final Exception error}) extends PullRequestWatchStart;

/// How a request for a watched PR's report ended.
sealed class const PullRequestReportResult();

final class const PullRequestReportFresh({required final String report}) extends PullRequestReportResult;

/// The refresh failed, so [report] renders the last successful poll and
/// nothing was marked as reported.
final class const PullRequestReportStale({required final String report, required final Exception error})
    extends PullRequestReportResult;

/// The refresh failed and no poll has succeeded since the bridge started.
final class const PullRequestReportUnavailable({required final Exception error}) extends PullRequestReportResult;

final class const PullRequestNotWatched() extends PullRequestReportResult;

/// One watch as `pr_watch_status` shows it.
final class const PullRequestWatchDetail({
  required final PullRequestTarget target,

  /// A report is due but waits for running CI.
  required final bool ciHold,

  /// Activity is waiting for its report.
  required final bool activityBuffered,
  required final Duration sinceLastReport,
  required final int consecutiveFailures,

  /// Whether the PR carries the ready label; null before the first poll
  /// after a restart.
  required final bool? ready,

  /// Whether `unmark_pr_ready` holds automatic readiness off at the PR's head.
  required final bool unmarkHolds,

  /// The blocked work items that hold the PR's ready label and merge.
  required final List<PullRequestLinkedWork> linkedWork,

  /// Whether auto-merge applies to the PR, and which choice decides it.
  required final PullRequestEffectiveAutoMerge autoMerge,

  /// The logins whose approval of the PR's head commit automatic readiness
  /// requires.
  required final List<String> requiredReviewers,
});

final class const PullRequestWatchStatuses({
  required final List<PullRequestWatchDetail> watches,

  /// Every PR this bridge polls, for any session.
  required final int watchedPullRequests,
  required final PullRequestMonitorConfig config,
});

/// What `mark_pr_ready` or `unmark_pr_ready` changed.
sealed class const PullRequestReadyChange();

/// [mergeAttempt] is the merge it made, when auto-merge is on.
final class const PullRequestMarkedReady({required final PullRequestMergeAttempt? mergeAttempt})
    extends PullRequestReadyChange;

/// [wasCarried] is whether the label was there. [holdsReadiness] is whether automatic readiness is now held at
/// the current commit, which only a watched PR has.
final class const PullRequestUnmarkedReady({required final bool wasCarried, required final bool holdsReadiness})
    extends PullRequestReadyChange;

/// `mark_pr_ready` refused: [linkedWork], never empty, holds the merge, so
/// nothing changed.
final class const PullRequestReadyHeldByWork({required final List<PullRequestLinkedWork> linkedWork})
    extends PullRequestReadyChange;

/// `mark_pr_ready` refused: Codex is still reviewing the head, or finished
/// moments ago, as [blocker] says, so nothing changed.
final class const PullRequestReadyHeldByCodex({required final String blocker}) extends PullRequestReadyChange;

/// `mark_pr_ready` refused: the PR is stacked on another PR's branch, as
/// [blocker] says, so nothing changed.
final class const PullRequestReadyHeldByStackedBase({required final String blocker}) extends PullRequestReadyChange;

/// How `set_pr_auto_merge` ended.
sealed class const PullRequestAutoMergeResult();

final class const PullRequestAutoMergeNotWatched() extends PullRequestAutoMergeResult;

final class const PullRequestAutoMergeUnchanged({required final bool enabled}) extends PullRequestAutoMergeResult;

final class const PullRequestAutoMergeSet({
  required final bool enabled,

  /// Whether auto-merge now applies to the PR, from this watch or another.
  required final bool effective,

  /// Turning auto-merge on removed a ready label the PR already carried.
  required final bool readyLabelRemoved,
}) extends PullRequestAutoMergeResult;

/// How the user's own auto-merge switch from the app ended.
sealed class const PullRequestUserAutoMergeResult();

/// The watch has the asked-for auto-merge, a ready PR was merged, or the
/// watch had already ended.
final class const PullRequestUserAutoMergeApplied() extends PullRequestUserAutoMergeResult;

/// The PR was ready but its merge attempt did not end in a confirmed merge
/// (refused, the head moved, or no clear answer), so auto-merge stayed off.
/// [detail] is GitHub's own explanation of a refusal.
final class const PullRequestUserAutoMergeNotMerged({
  required final PullRequestMergeFailureReason reason,
  required final String? detail,
}) extends PullRequestUserAutoMergeResult;

/// How an agent's request to turn auto-merge on for its watch ended.
sealed class const PullRequestAutoMergeRequest();

/// It needed no Allow, or the session approves everything.
final class const PullRequestAutoMergeRequestApplied({required final PullRequestAutoMergeResult result})
    extends PullRequestAutoMergeRequest;

/// It waits for the user's Allow; auto-merge stays off until then.
final class const PullRequestAutoMergeAwaitingApproval() extends PullRequestAutoMergeRequest;

/// The Allow request could not be shown, so auto-merge stays off.
final class const PullRequestAutoMergeApprovalDropped() extends PullRequestAutoMergeRequest;

/// How `configure_pr_monitor` ended. Each [config] is the settings now in
/// effect.
sealed class const PullRequestConfigureResult();

final class const PullRequestConfigApplied({required final PullRequestMonitorConfig config})
    extends PullRequestConfigureResult;

/// [autoMerge] waits for the user's Allow; the rest of the change applied.
final class const PullRequestConfigAwaitingApproval({
  required final PullRequestMonitorConfig config,
  required final PullRequestAutoMergeDefaultChange autoMerge,
}) extends PullRequestConfigureResult;

/// The Allow request for [autoMerge] could not be shown, so it did not
/// apply; the rest of the change did.
final class const PullRequestConfigApprovalDropped({
  required final PullRequestMonitorConfig config,
  required final PullRequestAutoMergeDefaultChange autoMerge,
}) extends PullRequestConfigureResult;

/// The reply token command waits for the user's Allow.
final class const PullRequestReplyTokenCommandAwaitingApproval({required final PullRequestMonitorConfig config})
    extends PullRequestConfigureResult;

/// The Allow request for the reply token command could not be shown, so it
/// is unchanged.
final class const PullRequestReplyTokenCommandApprovalDropped({required final PullRequestMonitorConfig config})
    extends PullRequestConfigureResult;
