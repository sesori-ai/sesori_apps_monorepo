import "../models/pull_request_target.dart";
import "../repositories/models/pull_request_auto_merge_source.dart";
import "../repositories/models/pull_request_baseline.dart";
import "../repositories/models/pull_request_ci_phase.dart";
import "../repositories/models/pull_request_linked_work.dart";
import "../repositories/models/pull_request_merge_outcome.dart";
import "../repositories/models/pull_request_snapshot.dart";
import "../repositories/pull_request_action_repository.dart";
import "models/pull_request_effective_auto_merge.dart";
import "models/pull_request_merge_state.dart";
import "pull_request_activity_calculator.dart";
import "pull_request_readiness_calculator.dart";

/// Which report of a watch this is.
enum PullRequestReportOpening() {
  /// Any report after the watch's first.
  ongoing,

  /// The first report of a new watch, where every existing comment is new.
  watchStarted,

  /// The first report after the bridge restarted, covering changes since the
  /// last report before it stopped.
  resumed,
}

/// Renders the report and idle-reminder texts (spec §5). Reports never carry
/// comment bodies or advice about a review's substance.
class const PullRequestReportBuilder({
  required final PullRequestActivityCalculator _activity,
  required final PullRequestReadinessCalculator _readiness,
}) {
  /// The full report. "New" means absent from [baseline]; a null baseline is
  /// a watch's first report, where every existing comment counts as new.
  /// [forcedHoldMinutes] is set when a CI hold ran out and the report goes
  /// out while CI still runs.
  String buildReport({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required PullRequestBaseline? baseline,
    required int? forcedHoldMinutes,
    required PullRequestEffectiveAutoMerge autoMerge,
    required PullRequestReadinessRetry? readinessFailure,
    required PullRequestMergeAttempt? mergeAttempt,
    required PullRequestRetarget? retarget,
    required List<PullRequestLinkedWork> linkedWork,
    required PullRequestReportOpening opening,
  }) {
    final stateSuffix = switch (snapshot.state) {
      PullRequestState.open => "",
      PullRequestState.merged => " — MERGED",
      PullRequestState.closed => " — CLOSED",
    };
    final newIssue = _newSince(comments: snapshot.issueComments, seenIds: baseline?.issueCommentIds);
    final newReviewSummaries = _newSince(comments: snapshot.reviewSummaries, seenIds: baseline?.reviewSummaryIds);
    return [
      "${_header(target: target, snapshot: snapshot)}$stateSuffix",
      if (opening == PullRequestReportOpening.resumed)
        "- Resumed after the bridge restarted; this covers changes since the last report.",
      _ciLine(snapshot: snapshot, forcedHoldMinutes: forcedHoldMinutes),
      _mergeableLine(snapshot: snapshot),
      _reviewLine(snapshot: snapshot),
      if (newReviewSummaries.isEmpty)
        "- [comment:review] 0 new relevant review summaries since last flush"
      else
        _reviewSummaryLine(fresh: newReviewSummaries),
      _inlineLine(snapshot: snapshot, baseline: baseline),
      _issueLine(snapshot: snapshot, fresh: newIssue),
      ..._readinessLines(
        target: target,
        snapshot: snapshot,
        autoMerge: autoMerge,
        readinessFailure: readinessFailure,
        mergeAttempt: mergeAttempt,
        retarget: retarget,
        linkedWork: linkedWork,
      ),
      if (snapshot.labels.isNotEmpty) "- Labels: ${snapshot.labels.join(", ")}",
      ?switch (snapshot.state) {
        PullRequestState.open => null,
        PullRequestState.merged => "- Monitor stopped: PR merged",
        PullRequestState.closed => "- Monitor stopped: PR closed",
      },
      if (opening != PullRequestReportOpening.ongoing && snapshot.state == PullRequestState.open)
        _startupAssessmentLine(target: target),
    ].join("\n");
  }

  /// The line the user sees beside a report, such as
  /// `PR monitor: owner/repo#12 — 2 new comments, CI failing`.
  String buildReportSummary({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required PullRequestBaseline? baseline,
  }) {
    final newComments = [
      ..._newSince(comments: snapshot.issueComments, seenIds: baseline?.issueCommentIds),
      ..._newSince(comments: snapshot.reviewSummaries, seenIds: baseline?.reviewSummaryIds),
      for (final thread in snapshot.reviewThreads)
        ..._newSince(
          comments: thread.comments,
          seenIds: baseline == null ? null : baseline.threadCommentIds[thread.id] ?? const {},
        ),
    ];
    final failing = snapshot.checks.any((check) => check.outcome == PullRequestCheckOutcome.failure);
    final reasons = [
      ?switch (snapshot.state) {
        PullRequestState.open => null,
        PullRequestState.merged => "merged",
        PullRequestState.closed => "closed",
      },
      if (newComments.isNotEmpty) _countLabel(count: newComments.length, singular: "new comment"),
      if (snapshot.state == PullRequestState.open && snapshot.mergeable == PullRequestMergeable.conflicting)
        "merge conflict",
      ?switch (_activity.ciPhase(snapshot: snapshot)) {
        PullRequestCiPhase.none => null,
        PullRequestCiPhase.running => failing ? "CI failing" : null,
        PullRequestCiPhase.concluded => failing ? "CI failing" : "CI passing",
      },
    ];
    return _summary(target: target, reason: reasons.isEmpty ? "PR updated" : reasons.join(", "));
  }

  String buildIdleReminderSummary({required PullRequestTarget target}) =>
      _summary(target: target, reason: "idle reminder");

  /// The user's line for a watch that ends as its PR can't be found.
  String buildStopSummary({required PullRequestTarget target}) =>
      "Sesori stopped watching ${target.displayKey}.\n\n"
      "The PR wasn't found: it was deleted, or this computer has no access to it.";

  /// Tells a watcher its watch ended without a terminal report, such as after
  /// [reason] `Monitor stopped: PR not found …`. The readiness lines come
  /// from [snapshot], the last successful poll, when there was one.
  String buildStopNotice({
    required PullRequestTarget target,
    required PullRequestSnapshot? snapshot,
    required String reason,
    required PullRequestEffectiveAutoMerge autoMerge,
    required PullRequestReadinessRetry? readinessFailure,
  }) => [
    "[PR Monitor] [${target.displayKey}](${target.url}) — $reason",
    if (snapshot != null)
      ..._readinessLines(
        target: target,
        snapshot: snapshot,
        autoMerge: autoMerge,
        readinessFailure: readinessFailure,
        mergeAttempt: null,
        retarget: null,
        linkedWork: const [],
      )
    else
      _autoMergeLine(autoMerge: autoMerge, open: false),
  ].join("\n");

  String buildOutageSummary({required PullRequestTarget target}) =>
      "GitHub can't be reached for ${target.displayKey}.\n\n"
      "Sesori keeps trying. Reports go on once it works again.";

  /// Tells a watcher that polls of [target] keep failing while its watch goes
  /// on, with the first line of [lastError].
  String buildOutageNotice({required PullRequestTarget target, required Exception lastError}) => [
    "[PR Monitor] [${target.displayKey}](${target.url}) — GitHub can't be reached; still watching",
    "- Polls have failed for about 10 minutes. Reports resume once a poll succeeds and cover what changed meanwhile.",
    "- Don't watch it again; act only when the last error asks for it, such as signing `gh` in.",
    "- Last error: ${"$lastError".split("\n").first}",
  ].join("\n");

  String _startupAssessmentLine({required PullRequestTarget target}) =>
      "- Startup/restart assessment: inspect the current head's checks, expected automated reviews, and existing "
      "feedback now. If already settled with nothing left to do, call ${_markReadyCall(target: target)} without "
      "waiting for a new event. Empty results after creation or a fresh push do not prove readiness; PR age alone "
      "is insufficient.";

  String _summary({required PullRequestTarget target, required String reason}) =>
      "PR monitor: ${target.displayKey} — $reason";

  /// A short nudge for an open PR with no activity and no report for
  /// [idleMinutes]: current state only, nothing "new since".
  String buildIdleReminder({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required int idleMinutes,
    required PullRequestEffectiveAutoMerge autoMerge,
    required PullRequestReadinessRetry? readinessFailure,
    required List<PullRequestLinkedWork> linkedWork,
  }) {
    final unresolved = snapshot.reviewThreads.where((thread) => !thread.isResolved).length;
    return [
      "${_header(target: target, snapshot: snapshot)} — idle reminder",
      _idleLine(idleMinutes: idleMinutes),
      _ciLine(snapshot: snapshot, forcedHoldMinutes: null),
      _mergeableLine(snapshot: snapshot),
      _reviewLine(snapshot: snapshot),
      "- [comment:inline] ${_countLabel(count: unresolved, singular: "unresolved thread")}",
      ..._readinessLines(
        target: target,
        snapshot: snapshot,
        autoMerge: autoMerge,
        readinessFailure: readinessFailure,
        mergeAttempt: null,
        retarget: null,
        linkedWork: linkedWork,
      ),
      if (autoMerge.enabled && _readiness.hasReadyLabel(snapshot: snapshot)) _stuckMergeLine(target: target),
    ].join("\n");
  }

  /// What a failed automatic label change was trying to do, and why it failed.
  String readinessFailureText({required PullRequestReadinessRetry retry}) =>
      'could not ${retry.ready ? "add" : "remove"} label "$agentReadyLabel": ${retry.cause}';

  /// The result of the one squash merge a ready label allowed.
  String mergeAttemptText({required PullRequestTarget target, required PullRequestMergeAttempt attempt}) {
    final head = attempt.headSha;
    switch (attempt.outcome) {
      case PullRequestMerged(:final labelError):
        final merged = "Auto-merge succeeded: squash-merged ${target.displayKey} at $head using only the PR title.";
        const label = PullRequestActionRepository.mergedLabel;
        return labelError == null
            ? '$merged Label "$label" added.'
            : '$merged Warning: could not add label "$label": $labelError';
      case PullRequestMergeHeadChanged(:final actualHeadSha):
        final reason = actualHeadSha == null
            ? "GitHub rejected the accepted head $head with HTTP 409 before confirming the merge"
            : "the PR head changed from $head to $actualHeadSha before GitHub confirmed the merge";
        return "Auto-merge was canceled because the accepted head changed; the monitor will reassess readiness on its "
            "next poll: $reason";
      case PullRequestMergeRejected(:final reason):
        return "Auto-merge failed after the ready label was added; the ready label remains and no automatic retry "
            "will occur: $reason";
      case PullRequestMergeOutcomeUnknown(:final detail):
        return "Auto-merge outcome is unknown after the ready label was added; the ready label remains and no "
            "automatic retry will occur: $detail";
    }
  }

  /// `on (source: this repository's PR monitor setting)`: the effective
  /// auto-merge and which choice decides it, for status lines.
  String autoMergeStateText({required PullRequestEffectiveAutoMerge autoMerge}) =>
      "${autoMerge.enabled ? "on" : "off"} (source: ${_autoMergeSourceText(autoMerge: autoMerge)})";

  /// The effective auto-merge and its source; for an [open] PR also what
  /// readiness then does, which a merged or closed PR no longer has.
  String _autoMergeLine({required PullRequestEffectiveAutoMerge autoMerge, required bool open}) {
    final source = "(source: ${_autoMergeSourceText(autoMerge: autoMerge)})";
    if (!open) return "- Auto-merge: ${autoMerge.enabled ? "ENABLED" : "OFF"} $source.";
    return autoMerge.enabled
        ? "- Auto-merge: ENABLED $source — readiness (automatic or mark_pr_ready) makes one squash-merge attempt, as "
              "the user wants; never hold mark_pr_ready back to wait for a human."
        : "- Auto-merge: OFF $source — readiness hands the PR to a human, who merges it.";
  }

  String _autoMergeSourceText({required PullRequestEffectiveAutoMerge autoMerge}) => switch (autoMerge) {
    PullRequestOwnAutoMerge(:final source) => _sourceText(source: source),
    PullRequestOtherWatchAutoMerge(:final source) =>
      "another session's watch of this PR, ${_sourceText(source: source)}",
  };

  String _sourceText({required PullRequestAutoMergeSource source}) => switch (source) {
    PullRequestAutoMergeSource.requested => "set by an agent with watch_pr or set_pr_auto_merge",
    PullRequestAutoMergeSource.repositorySetting => "this repository's PR monitor setting",
    PullRequestAutoMergeSource.defaultSetting => "the PR monitor's default setting",
    PullRequestAutoMergeSource.appSwitch => "set by the user with the app's auto-merge switch",
    PullRequestAutoMergeSource.unrecorded => "not recorded for this watch",
  };

  String _reviewSummaryLine({required List<PullRequestComment> fresh}) =>
      "- [comment:review] ACTION REQUIRED: ${_countLabel(count: fresh.length, singular: "new relevant review summary")} "
      "since last flush (${_authorBreakdown(comments: fresh)}).";

  String _issueLine({required PullRequestSnapshot snapshot, required List<PullRequestComment> fresh}) {
    final freshPart = fresh.isEmpty
        ? "0 new since last flush"
        : "${fresh.length} new relevant since last flush: ${_authorBreakdown(comments: fresh)}";
    return "- [comment:issue] ${snapshot.issueCommentsTotal} total ($freshPart)";
  }

  String _idleLine({required int idleMinutes}) =>
      "- Idle: no PR activity and no report for ${idleMinutes}m. Pick this PR back up now: re-check the "
      "current head's checks, expected reviews, and feedback instead of waiting for another report.";

  String _stuckMergeLine({required PullRequestTarget target}) =>
      "- Required next step: the PR is ready with auto-merge on but is still open, so the merge did not go "
      "through. Find out why (checks, required reviews, branch protection, conflicts), fix what you can and call "
      "${_markReadyCall(target: target)} to retry the merge, or tell the user what blocks it.";

  String _requiredNextStepLine({required PullRequestTarget target}) =>
      "- Required next step: Do more work until the PR is ready, or use ${_markReadyCall(target: target)} if you "
      "believe nothing else is required. Local agent replies count only when they begin with "
      "${_inlineCode(value: sesoriReplyMarker)}, which reply_on_pr adds.";

  String _header({required PullRequestTarget target, required PullRequestSnapshot snapshot}) {
    final title = snapshot.title.replaceAll(RegExp(r"\s+"), " ").trim();
    return '[PR Monitor] [${target.displayKey}](${snapshot.url}) — "$title"';
  }

  List<String> _readinessLines({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required PullRequestEffectiveAutoMerge autoMerge,
    required PullRequestReadinessRetry? readinessFailure,
    required PullRequestMergeAttempt? mergeAttempt,
    required PullRequestRetarget? retarget,
    required List<PullRequestLinkedWork> linkedWork,
  }) {
    final ready = _readiness.hasReadyLabel(snapshot: snapshot);
    // Linked work holds even a merge retry under the label, so it shows
    // either way.
    final blockers = snapshot.state != PullRequestState.open
        ? const <String>[]
        : [
            if (!ready) ..._readiness.assess(snapshot: snapshot).blockers,
            for (final work in linkedWork) linkedWorkText(target: target, work: work),
          ];
    return [
      if (ready)
        '- Ready: YES — label "$agentReadyLabel" is present.'
      else
        '- Ready: NO — label "$agentReadyLabel" is absent.',
      _autoMergeLine(autoMerge: autoMerge, open: snapshot.state == PullRequestState.open),
      if (readinessFailure != null) "- Readiness automation failed: ${readinessFailureText(retry: readinessFailure)}",
      if (mergeAttempt != null) "- ${mergeAttemptText(target: target, attempt: mergeAttempt)}",
      if (retarget != null) _retargetLine(retarget: retarget, to: snapshot.baseBranch),
      if (blockers.isNotEmpty) "- Automatic readiness blocked by: ${blockers.join("; ")}.",
      if (!ready && snapshot.state == PullRequestState.open) _requiredNextStepLine(target: target),
    ];
  }

  String _retargetLine({required PullRequestRetarget retarget, required String to}) {
    final readiness = retarget.endedReadiness ? ": readiness for the old base no longer applies" : "";
    return '- Retargeted from "${retarget.from}" to "$to"$readiness.';
  }

  /// Names an open work item that holds [target]'s merge, and how to end
  /// the hold.
  String linkedWorkText({required PullRequestTarget target, required PullRequestLinkedWork work}) =>
      "open work item “${work.itemName}” (${work.itemId}) of ${work.ownerName} (${work.ownerId}), which links this PR "
      "and still has open subtasks: finish or complete it, or unblock it to unlink the PR, then call "
      "${_markReadyCall(target: target)}";

  String _markReadyCall({required PullRequestTarget target}) =>
      _inlineCode(value: 'mark_pr_ready(pr: "${target.displayKey}")');

  String _ciLine({required PullRequestSnapshot snapshot, required int? forcedHoldMinutes}) {
    final total = snapshot.checks.length;
    final failed = [
      for (final check in snapshot.checks)
        if (check.outcome == PullRequestCheckOutcome.failure) check.name,
    ];
    final pending = [
      for (final check in snapshot.checks)
        if (check.outcome == PullRequestCheckOutcome.pending) check.name,
    ];
    switch (_activity.ciPhase(snapshot: snapshot)) {
      case PullRequestCiPhase.none:
        return "- CI: none";
      case PullRequestCiPhase.concluded:
        return failed.isEmpty
            ? "- CI: passing ($total/$total)"
            : "- CI: failing (${failed.length}/$total failed: ${failed.join(", ")})";
      case PullRequestCiPhase.running:
        if (forcedHoldMinutes != null) {
          return "- CI: running for ${forcedHoldMinutes}m+ (in_progress: ${pending.join(", ")})";
        }
        final failedPart = failed.isEmpty ? "" : ", ${failed.length} failed so far: ${failed.join(", ")}";
        return "- CI: running (${total - pending.length}/$total done$failedPart)";
    }
  }

  String _mergeableLine({required PullRequestSnapshot snapshot}) =>
      "- Mergeable: ${snapshot.mergeable.name.toUpperCase()}";

  String _reviewLine({required PullRequestSnapshot snapshot}) {
    final parts = [
      for (final review in snapshot.reviews)
        "${review.login} ${switch (review.state) {
          PullRequestReviewState.approved => "✓ approved",
          PullRequestReviewState.changesRequested => "✗ changes_requested",
          PullRequestReviewState.commented => "✦ commented",
          PullRequestReviewState.dismissed => "⊘ dismissed",
          PullRequestReviewState.pending => "pending",
          PullRequestReviewState.unknown => "unknown",
        }}",
      for (final login in snapshot.pendingReviewers) "$login ⏳ pending",
    ];
    return "- Reviews: ${parts.isEmpty ? "none" : parts.join(" · ")}";
  }

  String _inlineLine({required PullRequestSnapshot snapshot, required PullRequestBaseline? baseline}) {
    final unresolved = snapshot.reviewThreads.where((thread) => !thread.isResolved).length;
    final changed = [
      for (final thread in snapshot.reviewThreads)
        if (_newSince(
              comments: thread.comments,
              seenIds: baseline == null ? null : baseline.threadCommentIds[thread.id] ?? const {},
            )
            case final comments when comments.isNotEmpty)
          (thread: thread, comments: comments),
    ];
    if (changed.isEmpty) {
      return "- [comment:inline] ${_countLabel(count: unresolved, singular: "unresolved thread")}; "
          "0 threads received new relevant comments since last flush";
    }

    final fresh = [for (final item in changed) ...item.comments];
    final unresolvedNotice = switch (baseline?.unresolvedThreadCount) {
      null => "Inspect every changed thread regardless of the current unresolved-thread count ($unresolved).",
      final previous when previous == unresolved =>
        "The unresolved-thread count is unchanged at $unresolved; inspect every changed thread anyway.",
      final previous =>
        "The unresolved-thread count changed from $previous to $unresolved; inspect every changed thread.",
    };
    final changedUnresolved = changed.where((item) => !item.thread.isResolved).length;
    final changedResolved = changed.length - changedUnresolved;
    final states = [
      if (changedUnresolved > 0) "$changedUnresolved currently unresolved",
      if (changedResolved > 0) "$changedResolved currently resolved",
    ];
    final changedThreads = [
      for (final item in changed)
        "${_threadLocator(thread: item.thread)} (${item.thread.isResolved ? "resolved" : "unresolved"}; ${_authorBreakdown(comments: item.comments)})",
    ].join("; ");
    final localNotice = fresh.any((comment) => comment.origin == PullRequestCommentOrigin.local)
        ? " A listed ${_inlineCode(value: "[local account, unmarked]")} entry is a new human comment, not an "
              "earlier agent reply."
        : "";
    final pendingNotice = fresh.any(_isLocalPending)
        ? " Pending-review comments may be absent from REST pull-comment results; inspect the listed thread through "
              "GraphQL before marking ready."
        : "";
    return "- [comment:inline] ACTION REQUIRED: ${_countLabel(count: changed.length, singular: "thread")} received "
        "${_countLabel(count: fresh.length, singular: "new relevant comment")} since last flush "
        "(${states.join(", ")}; ${_authorBreakdown(comments: fresh)}). $unresolvedNotice "
        "Changed threads: $changedThreads.$localNotice$pendingNotice";
  }

  /// The relevant comments whose id is not in [seenIds]; all of them when
  /// [seenIds] is null.
  List<PullRequestComment> _newSince({
    required List<PullRequestComment> comments,
    required Set<String>? seenIds,
  }) => _activity.relevantComments(
    comments: seenIds == null ? comments : comments.where((comment) => !seenIds.contains(comment.id)).toList(),
  );

  static bool _isLocalPending(PullRequestComment comment) =>
      comment.origin == PullRequestCommentOrigin.local && comment.reviewState == PullRequestReviewState.pending;

  /// `N author` entries, most frequent first, in first-seen order on ties.
  String _authorBreakdown({required List<PullRequestComment> comments}) {
    final counts = <String, int>{};
    for (final comment in comments) {
      final account = comment.isBot ? "${comment.author}[bot]" : comment.author;
      final qualifiers = [
        if (comment.origin == PullRequestCommentOrigin.local) "local account, unmarked",
        if (comment.reviewState == PullRequestReviewState.pending) "pending review",
      ];
      final name = qualifiers.isEmpty ? account : "$account [${qualifiers.join("; ")}]";
      counts[name] = (counts[name] ?? 0) + 1;
    }
    final entries = counts.entries.toList();
    // List.sort is not stable, so ties fall back to first-seen order.
    final order = List.generate(entries.length, (index) => index)
      ..sort((a, b) {
        final byCount = entries[b].value.compareTo(entries[a].value);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return [for (final index in order) "${entries[index].value} ${entries[index].key}"].join(", ");
  }

  String _countLabel({required int count, required String singular}) => "$count $singular${count == 1 ? "" : "s"}";

  /// A Markdown code span whose backtick fence never occurs in [value].
  String _inlineCode({required String value}) {
    var length = 1;
    while (value.contains("`" * length)) {
      length++;
    }
    final fence = "`" * length;
    return "$fence$value$fence";
  }

  String _threadLocator({required PullRequestReviewThread thread}) {
    final threadId = "thread ${_inlineCode(value: thread.id)}";
    final path = thread.path;
    if (path == null) return threadId;
    final line = thread.line;
    return "${_inlineCode(value: line == null ? path : "$path:$line")} [$threadId]";
  }
}
