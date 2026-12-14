import "package:freezed_annotation/freezed_annotation.dart";

part "pull_request_snapshot.freezed.dart";

/// Every PR reply the agent posts starts with this hidden HTML comment, so the
/// monitor can tell an agent's acknowledgement from other comments by the same
/// GitHub account. GitHub renders it as nothing.
const String sesoriReplyMarker = "<!-- sesori-reply -->";

/// The visible prefix replies started with before [sesoriReplyMarker].
// COMPATIBILITY 2026-12-14 (v2.0.0): replies posted before the marker start with this prefix, and still answer
// their feedback. Remove once those threads no longer matter.
const String legacySesoriReplyPrefix = "[Sesori reply]";

/// Whether [body] is an agent's reply: it starts with [sesoriReplyMarker] or
/// [legacySesoriReplyPrefix].
bool isSesoriReply({required String body}) =>
    body.startsWith(sesoriReplyMarker) || body.startsWith(legacySesoriReplyPrefix);

/// The label that marks a PR as ready: the agent finished its work on it.
const String agentReadyLabel = "agent-ready";

enum PullRequestState() {
  open,
  merged,
  closed,
}

/// GitHub's mergeability. `unknown` means GitHub has not computed it yet.
enum PullRequestMergeable() {
  mergeable,
  conflicting,
  unknown,
}

enum PullRequestCheckOutcome() {
  pending,
  success,
  failure,
}

/// Who wrote a comment, as far as the monitor's rules care.
enum PullRequestCommentOrigin() {
  /// Anyone but the GitHub account `gh` is signed in as.
  other,

  /// The signed-in account, without the reply marker: the user or an agent
  /// that forgot it.
  local,

  /// The signed-in account or a reply login, as an [isSesoriReply] body.
  agentReply,
}

enum PullRequestReviewState() {
  pending,
  commented,
  approved,
  changesRequested,
  dismissed,
  unknown,
}

/// One poll of a pull request, normalized for the monitor's rules.
@freezed
sealed class PullRequestSnapshot with _$PullRequestSnapshot {
  const factory({
    required String title,
    required String url,
    required PullRequestState state,
    required PullRequestMergeable mergeable,
    required String headSha,

    /// The branch the PR merges into; a retarget withdraws the ready label.
    required String baseBranch,

    /// The repository's default branch. A PR whose [baseBranch] differs is
    /// stacked on another PR's branch and is never marked ready.
    required String defaultBranch,

    /// Empty when the head commit has no CI at all.
    required List<PullRequestCheck> checks,

    /// The latest submitted review per reviewer.
    required List<PullRequestReview> reviews,

    /// Reviews with a non-blank body, plus changes-requested reviews that have
    /// no inline comments.
    required List<PullRequestComment> reviewSummaries,

    /// Requested reviewers (user and bot logins, team slugs) who have not
    /// reviewed yet.
    required List<String> pendingReviewers,

    /// Required reviewers, as configured, whose latest review is not an
    /// approval of [headSha]; readiness waits for them.
    required List<String> awaitingApprovalFrom,

    /// [headSha] has an approval, and none of [awaitingApprovalFrom].
    required bool headApproved,
    required List<PullRequestReviewThread> reviewThreads,

    /// GitHub's issue-comment count minus the agent replies in the fetched
    /// window, never below zero.
    required int issueCommentsTotal,

    /// The latest 100 issue comments, agent replies included.
    required List<PullRequestComment> issueComments,
    required List<String> labels,

    /// Codex's review of the PR; null when Codex is not active on it.
    required PullRequestCodexReview? codexReview,

    /// When the monitor read the PR. Time-based holds, such as Codex's, are
    /// judged at this moment, so each poll can lift one.
    required DateTime polledAt,
  }) = _PullRequestSnapshot;
}

/// Codex's review state on a PR, read from its review-summary comment.
@freezed
sealed class PullRequestCodexReview with _$PullRequestCodexReview {
  const factory({
    /// The commit Codex's latest finished review covers; null while a
    /// review runs or after one ended any other way.
    required String? completedSha,

    /// The commit Codex's latest review failed on, such as on hitting its
    /// usage limits; null unless that review failed. No review will follow.
    required String? failedSha,

    /// Codex's latest activity on the PR: the summary comment's last edit, or
    /// its latest review or inline comment.
    required DateTime lastActivityAt,

    /// When the head commit was made, which starts the head's review window.
    required DateTime headCommittedAt,
  }) = _PullRequestCodexReview;
}

/// A CheckRun or a commit StatusContext. A StatusContext's [id] is built from
/// its context name and creation time, which change on every new status.
@freezed
sealed class PullRequestCheck with _$PullRequestCheck {
  const factory({
    required String id,
    required String name,
    required PullRequestCheckOutcome outcome,
  }) = _PullRequestCheck;
}

@freezed
sealed class PullRequestReview with _$PullRequestReview {
  const factory({
    required String login,
    required PullRequestReviewState state,
    required DateTime submittedAt,
  }) = _PullRequestReview;
}

/// An issue comment, a review-thread comment, or a review summary.
@freezed
sealed class PullRequestComment with _$PullRequestComment {
  const factory({
    required String id,

    /// `ghost` when GitHub reports no author (a deleted account).
    required String author,
    required bool isBot,
    required DateTime createdAt,

    /// The raw Markdown text. Only on-demand feedback shows it; reports and
    /// stored baselines never carry it.
    required String body,

    required PullRequestCommentOrigin origin,

    /// The state of the review a thread comment belongs to; null for issue
    /// comments and review summaries.
    required PullRequestReviewState? reviewState,
  }) = _PullRequestComment;
}

@freezed
sealed class PullRequestReviewThread with _$PullRequestReviewThread {
  const factory({
    required String id,
    required bool isResolved,
    required String? path,

    /// The current line, or the original line once the code moved away.
    required int? line,

    /// The latest 100 comments, agent replies included.
    required List<PullRequestComment> comments,
  }) = _PullRequestReviewThread;
}
