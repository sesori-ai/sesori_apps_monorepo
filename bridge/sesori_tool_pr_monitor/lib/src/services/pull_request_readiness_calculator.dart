import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart" show PullRequestWatchNeed, PullRequestWatchStatus;

import "../repositories/models/pull_request_ci_phase.dart";
import "../repositories/models/pull_request_snapshot.dart";
import "pull_request_activity_calculator.dart";

@immutable
class const PullRequestReadinessAssessment({
  /// Why the PR may not be marked ready automatically, as report text.
  required final List<String> blockers,

  /// Only others can move the PR on: all that blocks it is a missing approval
  /// or the PR it is stacked on.
  required final bool waitsOnlyForOthers,
  required final int awaitingThreadReplies,
  required final bool awaitingUnthreadedReply,
}) {
  bool get eligible => blockers.isEmpty;
}

/// When a PR counts as ready, and when a ready PR stops being ready
/// (spec §3 "Handled" and §6).
class const PullRequestReadinessCalculator({required final PullRequestActivityCalculator _activity}) {
  /// How long Codex must stay quiet after finishing the head's review: its
  /// inline comments can land minutes after its summary.
  static const Duration codexQuiet = Duration(minutes: 3);

  /// How long the head waits for Codex's review before a hung Codex stops
  /// holding readiness.
  static const Duration codexReviewWindow = Duration(minutes: 30);

  /// A channel is acknowledged when it is non-empty and every comment at its
  /// latest timestamp is an agent reply. GitHub timestamps collide at
  /// one-second precision, so a mixed tie stays unacknowledged until a later
  /// reply removes the ambiguity.
  bool channelIsAcknowledged({required List<PullRequestComment> comments}) =>
      comments.isNotEmpty &&
      _latestComments(comments: comments).every((comment) => comment.origin == PullRequestCommentOrigin.agentReply);

  bool ciIsReady({required PullRequestSnapshot snapshot}) => switch (_activity.ciPhase(snapshot: snapshot)) {
    PullRequestCiPhase.none => true,
    PullRequestCiPhase.running => false,
    PullRequestCiPhase.concluded => snapshot.checks.every((check) => check.outcome == PullRequestCheckOutcome.success),
  };

  PullRequestReadinessAssessment assess({required PullRequestSnapshot snapshot}) {
    final stacked = stackedBlocker(snapshot: snapshot);
    final blockers = <String>[
      if (snapshot.state != PullRequestState.open) "PR is ${snapshot.state.name}",
      ?stacked,
      if (!ciIsReady(snapshot: snapshot))
        _activity.ciPhase(snapshot: snapshot) == PullRequestCiPhase.running ? "CI is running" : "CI is failing",
      ?switch (snapshot.mergeable) {
        PullRequestMergeable.mergeable => null,
        PullRequestMergeable.conflicting => "the PR has a merge conflict",
        PullRequestMergeable.unknown => "mergeability is still unknown",
      },
      for (final login in snapshot.awaitingApprovalFrom) "waiting for $login approval",
      ?codexBlocker(snapshot: snapshot, at: snapshot.polledAt),
    ];

    final awaitingThreadReplies = snapshot.reviewThreads
        .where((thread) => !channelIsAcknowledged(comments: thread.comments))
        .length;
    if (awaitingThreadReplies > 0) {
      blockers.add(
        "$awaitingThreadReplies review ${awaitingThreadReplies == 1 ? "thread awaits" : "threads await"} "
        "a marked reply from the local GitHub account or a configured reply login",
      );
    }

    final unthreaded = _unthreaded(snapshot: snapshot);
    final awaitingUnthreadedReply = unthreaded.isNotEmpty && !channelIsAcknowledged(comments: unthreaded);
    if (awaitingUnthreadedReply) {
      blockers.add(
        "issue or review-summary feedback awaits a marked reply from the local GitHub account or a configured "
        "reply login",
      );
    }

    final waitingForOthers = snapshot.awaitingApprovalFrom.length + (stacked == null ? 0 : 1);
    return PullRequestReadinessAssessment(
      blockers: blockers,
      waitsOnlyForOthers: waitingForOthers > 0 && blockers.length == waitingForOthers,
      awaitingThreadReplies: awaitingThreadReplies,
      awaitingUnthreadedReply: awaitingUnthreadedReply,
    );
  }

  /// Why a PR stacked on another PR's branch is never ready, or null when it
  /// targets the default branch. Merging it now would squash it into the
  /// parent's branch; the retarget after the parent merges lifts this.
  String? stackedBlocker({required PullRequestSnapshot snapshot}) => snapshot.baseBranch == snapshot.defaultBranch
      ? null
      : 'the PR is stacked on "${snapshot.baseBranch}" and can merge once retargeted to "${snapshot.defaultBranch}"';

  /// Why Codex holds readiness [at] a moment, or null when it does not. Only
  /// a PR Codex is active on is held: until Codex finished reviewing the head
  /// and then stayed quiet for [codexQuiet]. A Codex that has not finished
  /// the head [codexReviewWindow] after its commit, still running or done
  /// only with an older head, holds no longer. A review that failed on the
  /// head holds nothing: no findings will come. Its inline comments need
  /// replies like any review thread's.
  String? codexBlocker({required PullRequestSnapshot snapshot, required DateTime at}) {
    final codex = snapshot.codexReview;
    if (codex == null || codex.failedSha == snapshot.headSha) return null;
    if (codex.completedSha != snapshot.headSha) {
      final liftsAt = codex.headCommittedAt.add(codexReviewWindow);
      if (!at.isBefore(liftsAt)) return null;
      return "waiting for Codex to finish reviewing ${_shortSha(sha: snapshot.headSha)} "
          "(lifts at ${_utcTime(at: liftsAt)} if it hangs)";
    }
    final quietUntil = codex.lastActivityAt.add(codexQuiet);
    if (!at.isBefore(quietUntil)) return null;
    return "waiting ${codexQuiet.inMinutes} minutes after Codex's last comment (until ${_utcTime(at: quietUntil)})";
  }

  String _shortSha({required String sha}) => sha.length > 7 ? sha.substring(0, 7) : sha;

  /// `HH:MM UTC`, rounded up to the next minute so the hold has ended by then.
  String _utcTime({required DateTime at}) {
    final utc = at.toUtc();
    final minute = DateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute);
    final shown = minute.isBefore(utc) ? minute.add(const Duration(minutes: 1)) : minute;
    String twoDigits(int value) => value.toString().padLeft(2, "0");
    return "${twoDigits(shown.hour)}:${twoDigits(shown.minute)} UTC";
  }

  /// What the app shows for an open PR. It needs the user while CI fails, it
  /// conflicts, or it is ready with no watch's [autoMerge] to merge it; CI and
  /// conflict reasons win over ready. Unanswered feedback counts only without
  /// the ready label: marking ready accepts the feedback seen so far, and
  /// [hasReadinessInvalidation] withdraws the label when new feedback arrives.
  PullRequestWatchStatus watchStatus({required PullRequestSnapshot snapshot, required bool autoMerge}) {
    final assessment = assess(snapshot: snapshot);
    final ready = hasReadyLabel(snapshot: snapshot);
    final reasons = [
      if (_activity.ciPhase(snapshot: snapshot) == PullRequestCiPhase.concluded && !ciIsReady(snapshot: snapshot))
        PullRequestWatchNeed.ciFailing,
      if (snapshot.mergeable == PullRequestMergeable.conflicting) PullRequestWatchNeed.conflict,
      if (!ready && (assessment.awaitingThreadReplies > 0 || assessment.awaitingUnthreadedReply))
        PullRequestWatchNeed.newReviewComments,
      if (ready && !autoMerge) PullRequestWatchNeed.readyWithoutAutoMerge,
    ];
    if (reasons.isNotEmpty) return PullRequestWatchStatus.needsYou(reasons: reasons);
    return ready ? const PullRequestWatchStatus.ready() : const PullRequestWatchStatus.waiting();
  }

  /// A failed check, even while others still run, or a merge conflict: a
  /// readiness grant approves no merge while either stands.
  bool hasFailedCheckOrConflict({required PullRequestSnapshot snapshot}) =>
      snapshot.checks.any((check) => check.outcome == PullRequestCheckOutcome.failure) ||
      snapshot.mergeable == PullRequestMergeable.conflicting;

  /// GitHub label names are case-insensitive.
  bool hasReadyLabel({required PullRequestSnapshot snapshot}) =>
      snapshot.labels.any((label) => label.toLowerCase() == agentReadyLabel);

  /// True when a channel that was acknowledged no longer is. A present empty
  /// thread is unacknowledged, so its appearance, or the deletion of its last
  /// marked reply, counts.
  bool hasAcknowledgementRegression({required PullRequestSnapshot previous, required PullRequestSnapshot next}) {
    final unthreaded = _unthreaded(snapshot: next);
    if (unthreaded.isNotEmpty &&
        channelIsAcknowledged(comments: _unthreaded(snapshot: previous)) &&
        !channelIsAcknowledged(comments: unthreaded)) {
      return true;
    }
    final before = {for (final thread in previous.reviewThreads) thread.id: thread.comments};
    return next.reviewThreads.any((thread) {
      if (channelIsAcknowledged(comments: thread.comments)) return false;
      final earlier = before[thread.id];
      return earlier == null || channelIsAcknowledged(comments: earlier);
    });
  }

  /// A present ready label accepts the snapshot it was applied at. Only later
  /// negative activity withdraws it, so a manual mark overrides any current
  /// state without being undone on the next poll. A new head or base branch
  /// withdraws it too, and so does a required approval newly missing, as when
  /// the required reviewers grow. Resolution, approvals,
  /// transient UNKNOWN, merge and close never withdraw it.
  bool hasReadinessInvalidation({
    required PullRequestSnapshot previous,
    required PullRequestSnapshot next,
    required PullRequestMergeable? lastDefiniteMergeable,
  }) {
    if (next.state != PullRequestState.open) return false;
    return previous.headSha != next.headSha ||
        previous.baseBranch != next.baseBranch ||
        _activity.hasNewMergeConflict(lastDefiniteMergeable: lastDefiniteMergeable, next: next) ||
        (ciIsReady(snapshot: previous) && !ciIsReady(snapshot: next)) ||
        _activity.hasNewCiFailure(previous: previous, next: next) ||
        hasAcknowledgementRegression(previous: previous, next: next) ||
        next.awaitingApprovalFrom.any((login) => !previous.awaitingApprovalFrom.contains(login)) ||
        _activity.reviewThreadsReceivedNewComments(previous: previous.reviewThreads, next: next.reviewThreads) ||
        _activity.hasAddedRelevantComment(previous: previous.issueComments, next: next.issueComments) ||
        _activity.hasAddedRelevantComment(previous: previous.reviewSummaries, next: next.reviewSummaries);
  }

  List<PullRequestComment> _unthreaded({required PullRequestSnapshot snapshot}) => [
    ...snapshot.issueComments,
    ...snapshot.reviewSummaries,
  ];

  List<PullRequestComment> _latestComments({required List<PullRequestComment> comments}) {
    final latestAt = comments.map((comment) => comment.createdAt).reduce((a, b) => a.isAfter(b) ? a : b);
    return comments.where((comment) => comment.createdAt.isAtSameMomentAs(latestAt)).toList();
  }
}
