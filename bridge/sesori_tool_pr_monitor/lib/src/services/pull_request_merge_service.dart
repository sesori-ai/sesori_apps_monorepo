import "package:sesori_tool_interface/sesori_tool_interface.dart" show Log;

import "../models/pull_request_target.dart";
import "../repositories/models/pull_request_merge_outcome.dart";
import "../repositories/models/pull_request_readiness_grant.dart";
import "../repositories/models/pull_request_readiness_hold.dart";
import "../repositories/models/pull_request_snapshot.dart";
import "../repositories/pull_request_action_repository.dart";
import "models/pull_request_merge_state.dart";
import "models/pull_request_watch_results.dart";
import "pull_request_readiness_calculator.dart";

/// The ready label and auto-merge (spec §6–§7). It holds no state: each call
/// takes the PR's [PullRequestMergeState] and snapshot and returns the new
/// ones, so the caller's per-PR queue is the only owner.
///
/// Only a [PullRequestReadinessGrant] approves a merge: the label this
/// service or `mark_pr_ready` added, for the PR's current head and base. A
/// label anyone else added, or one left from an earlier watch, is observed but
/// never merges, not even on the user's own auto-merge switch.
class PullRequestMergeService({
  required final PullRequestActionRepository _actions,
  required final PullRequestReadinessCalculator _readiness,
}) {
  /// What one poll means for readiness: withdraw a ready label the new state
  /// invalidates, retry a failed change, and ask for a report when the PR
  /// became ready-eligible or lost its label from outside. [activity] is
  /// whether the poll found reportable activity. [heldByWork], an open work
  /// item linked to the PR, drops a pending ready-label retry, so it neither
  /// labels nor merges; the next report or idle reminder names the item.
  Future<PullRequestMergeStep> applyPoll({
    required PullRequestTarget target,
    required PullRequestSnapshot previous,
    required PullRequestSnapshot next,
    required PullRequestMergeable? lastDefiniteMergeable,
    required bool activity,
    required bool autoMerge,
    required bool heldByWork,
    required PullRequestMergeState state,
  }) async {
    var current = _bindHold(
      state: activity ? _afterActivity(state: state) : state,
      snapshot: next,
    );
    // A new head ends an unmark's hold for good, even if the branch later
    // returns to the held commit.
    if (current.hold case PullRequestReadinessHoldAtHead(:final sha) when sha != next.headSha) {
      current = current.copyWith(hold: null);
    }
    if (next.state != PullRequestState.open) {
      return _step(
        snapshot: next,
        state: _cleared(state: current),
      );
    }
    final wasReady = _readiness.hasReadyLabel(snapshot: previous);
    final observedReady = _readiness.hasReadyLabel(snapshot: next);
    if (previous.baseBranch != next.baseBranch) {
      current = current.copyWith(retarget: (from: previous.baseBranch, endedReadiness: wasReady));
    }
    // A label gone from GitHub takes its grant along.
    if (!observedReady) current = current.copyWith(grant: null);

    if (current.retry case final retry?) {
      if (retry.ready &&
          _readiness.hasReadinessInvalidation(
            previous: retry.baseline,
            next: next,
            lastDefiniteMergeable: lastDefiniteMergeable,
          )) {
        current = _cleared(state: current);
        if (!observedReady) return _step(snapshot: next, state: current, need: PullRequestReportNeed.afterQuiet);
        return await _withdraw(target: target, snapshot: next, state: current);
      }
      if (observedReady == retry.ready) {
        // A failed add never authorizes a merge, even when its label shows up.
        return _step(
          snapshot: next,
          state: _cleared(state: current).copyWith(restoreAfterReport: current.restoreAfterReport || !retry.ready),
          need: PullRequestReportNeed.now,
        );
      }
      // Linked work drops a ready retry like an ineligible PR's.
      if (!retry.ready || (!heldByWork && _readiness.assess(snapshot: next).eligible)) {
        final changed = await _change(
          target: target,
          snapshot: next,
          state: current,
          ready: retry.ready,
          autoMerge: autoMerge,
        );
        if (_readiness.hasReadyLabel(snapshot: changed.snapshot) != retry.ready) return changed;
        return _step(
          snapshot: changed.snapshot,
          state: changed.state.copyWith(restoreAfterReport: changed.state.restoreAfterReport || !retry.ready),
          need: PullRequestReportNeed.now,
        );
      }
      current = _cleared(state: current);
    }

    if (wasReady &&
        _readiness.hasReadinessInvalidation(
          previous: previous,
          next: next,
          lastDefiniteMergeable: lastDefiniteMergeable,
        )) {
      // The grant was for the old head or base, and is gone even when the
      // label's removal fails: the head pin alone would merge into whatever
      // base the PR now targets.
      current = current.copyWith(grant: null);
      if (!observedReady) {
        return _step(
          snapshot: next,
          state: current.copyWith(restoreAfterReport: true),
          need: PullRequestReportNeed.now,
        );
      }
      return await _withdraw(target: target, snapshot: next, state: current);
    }
    // A label removed from outside, or a PR that just became eligible, is
    // labelled again by the next quiet report.
    if (!observedReady &&
        !isHeld(state: current, snapshot: next) &&
        (wasReady || (_readiness.assess(snapshot: next).eligible && !_readiness.assess(snapshot: previous).eligible))) {
      return _step(snapshot: next, state: current, need: PullRequestReportNeed.afterQuiet);
    }
    return _step(snapshot: next, state: current);
  }

  /// The first poll after a restart, which has no earlier poll for
  /// [applyPoll] to compare: the stored grant stands in for it. A label still
  /// on the head and base its grant was for keeps it. One whose head or base
  /// moved while the bridge was off (a push or a retarget), or that now has a
  /// failed check or a conflict, is withdrawn, as [applyPoll] does for a
  /// change it sees. New feedback has no stored baseline here, so a failed
  /// merge is never retried past a change the bridge missed: with [activity],
  /// whether the PR changed since the watches' last reports, its label is
  /// withdrawn for a fresh judgment instead.
  Future<PullRequestMergeStep> applyFirstPoll({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required bool activity,
    required PullRequestMergeState state,
  }) async {
    final bound = _bindHold(state: state, snapshot: snapshot);
    final grant = bound.grant;
    if (grant == null || snapshot.state != PullRequestState.open) return _step(snapshot: snapshot, state: bound);
    if (!_readiness.hasReadyLabel(snapshot: snapshot)) {
      return _step(
        snapshot: snapshot,
        state: _cleared(state: bound),
      );
    }
    if (grant.headSha == snapshot.headSha &&
        grant.baseBranch == snapshot.baseBranch &&
        _readiness.stackedBlocker(snapshot: snapshot) == null &&
        !_readiness.hasFailedCheckOrConflict(snapshot: snapshot) &&
        !(activity && grant.failedMerge != null)) {
      return _step(snapshot: snapshot, state: bound);
    }
    return await _withdraw(
      target: target,
      snapshot: snapshot,
      state: bound.copyWith(
        grant: null,
        retarget: grant.baseBranch != snapshot.baseBranch ? (from: grant.baseBranch, endedReadiness: true) : null,
      ),
    );
  }

  /// Right before a report: labels an eligible PR ready, and with
  /// [autoMerge] makes the one merge attempt whose result the report shows.
  /// [heldByWork], an open work item linked to the PR, holds both; the
  /// report names the item.
  Future<PullRequestMergeStep> prepareReport({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required bool autoMerge,
    required bool heldByWork,
    required PullRequestMergeState state,
  }) async {
    if (heldByWork) return _step(snapshot: snapshot, state: state);
    // A report after new activity, such as an approval or finished checks,
    // is the one moment a failed merge is tried again. A pending label
    // change, such as a failed withdrawal, holds it back: that label no
    // longer approves a merge.
    if (_approvedGrant(state: state, snapshot: snapshot) case final grant?
        when grant.failedMerge == PullRequestFailedMerge.retryDue && autoMerge) {
      final attempt = await _merge(target: target, snapshot: snapshot);
      return _step(
        snapshot: snapshot,
        state: state.copyWith(
          mergeAttempt: attempt,
          grant: grant.copyWith(failedMerge: _failed(attempt: attempt)),
        ),
      );
    }
    if (state.restoreAfterReport ||
        state.resetPending ||
        isHeld(state: state, snapshot: snapshot) ||
        snapshot.state != PullRequestState.open ||
        _readiness.hasReadyLabel(snapshot: snapshot) ||
        !_readiness.assess(snapshot: snapshot).eligible) {
      return _step(snapshot: snapshot, state: state);
    }
    return await _change(target: target, snapshot: snapshot, state: state, ready: true, autoMerge: autoMerge);
  }

  /// Once a report went out: its failure and merge notice were shown, and a
  /// withdrawn label may come back after the next quiet window.
  PullRequestMergeStep afterReport({required PullRequestSnapshot snapshot, required PullRequestMergeState state}) {
    final restore =
        state.restoreAfterReport &&
        !isHeld(state: state, snapshot: snapshot) &&
        snapshot.state == PullRequestState.open &&
        !_readiness.hasReadyLabel(snapshot: snapshot) &&
        _readiness.assess(snapshot: snapshot).eligible;
    return _step(
      snapshot: snapshot,
      state: state.copyWith(
        reportedRetry: state.retry,
        mergeAttempt: null,
        retarget: null,
        restoreAfterReport: false,
      ),
      need: restore ? PullRequestReportNeed.afterQuiet : PullRequestReportNeed.none,
    );
  }

  /// `mark_pr_ready` on a watched PR. It accepts the current state as it is,
  /// and with [autoMerge] merges at the last polled head. A failed label
  /// change throws.
  Future<({PullRequestMergeStep step, PullRequestReadyChange change})> markReady({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required bool autoMerge,
    required PullRequestMergeState state,
  }) async {
    await setStandaloneReady(target: target, ready: true);
    final changed = _withReadyLabel(snapshot: snapshot, ready: true);
    final attempt = autoMerge ? await _merge(target: target, snapshot: changed) : null;
    final next = _cleared(state: state).copyWith(mergeAttempt: null, resetPending: false, restoreAfterReport: false);
    return (
      step: _step(
        snapshot: changed,
        state: next.copyWith(
          hold: null,
          grant: _grantFor(
            snapshot: changed,
            failedMerge: attempt == null ? null : _failed(attempt: attempt),
          ),
        ),
      ),
      change: PullRequestMarkedReady(mergeAttempt: attempt),
    );
  }

  /// `unmark_pr_ready` on a watched PR: removes the label and starts [hold]. [snapshot] is null when
  /// nothing was polled yet; the next poll fills it in. A failed label change
  /// throws.
  Future<({PullRequestSnapshot? snapshot, PullRequestMergeState state, PullRequestReadyChange change})> unmarkReady({
    required PullRequestTarget target,
    required PullRequestSnapshot? snapshot,
    required PullRequestReadinessHold hold,
    required PullRequestMergeState state,
  }) async {
    final wasCarried = await _actions.removeReadyLabel(target: target);
    return (
      snapshot: snapshot == null ? null : _withReadyLabel(snapshot: snapshot, ready: false),
      state: _cleared(
        state: state,
      ).copyWith(mergeAttempt: null, resetPending: false, restoreAfterReport: false, hold: hold),
      change: PullRequestUnmarkedReady(wasCarried: wasCarried, holdsReadiness: true),
    );
  }

  /// The label change alone, for a PR nobody watches. Throws on failure.
  Future<PullRequestReadyChange> setStandaloneReady({required PullRequestTarget target, required bool ready}) async {
    if (!ready) {
      final wasCarried = await _actions.removeReadyLabel(target: target);
      return PullRequestUnmarkedReady(wasCarried: wasCarried, holdsReadiness: false);
    }
    await _actions.addReadyLabel(target: target);
    return const PullRequestMarkedReady(mergeAttempt: null);
  }

  /// Turning auto-merge on removes an existing ready label, so a handoff made
  /// without it is never merged without a fresh judgment. Throws on failure.
  Future<PullRequestMergeStep> resetForAutoMerge({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required PullRequestMergeState state,
  }) async {
    await _actions.removeReadyLabel(target: target);
    final changed = _withReadyLabel(snapshot: snapshot, ready: false);
    return _step(
      snapshot: changed,
      state: _cleared(
        state: state,
      ).copyWith(resetPending: _readiness.assess(snapshot: changed).eligible, restoreAfterReport: false),
    );
  }

  /// The user turning auto-merge on from the app is their merge approval for
  /// an open PR whose ready label has the bridge's grant for its current head
  /// and base, while [autoMerge] is still off for it: the one merge at
  /// [snapshot]'s head, as `mark_pr_ready` makes. A label without that grant
  /// (added by someone else, left from an earlier watch, or still being
  /// withdrawn) is removed instead, as [resetForAutoMerge] does, so only a
  /// fresh judgment merges the PR. [attempt] is null when no merge was made.
  Future<({PullRequestMergeStep step, PullRequestMergeAttempt? attempt})> approveByUser({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required bool autoMerge,
    required PullRequestMergeState state,
  }) async {
    if (autoMerge || snapshot.state != PullRequestState.open || !_readiness.hasReadyLabel(snapshot: snapshot)) {
      return (step: _step(snapshot: snapshot, state: state), attempt: null);
    }
    final grant = _approvedGrant(state: state, snapshot: snapshot);
    if (grant == null) {
      return (step: await resetForAutoMerge(target: target, snapshot: snapshot, state: state), attempt: null);
    }
    return (
      step: _step(
        snapshot: snapshot,
        // A failed merge here leaves auto-merge off, so the grant stays for
        // the next try.
        state: _cleared(state: state).copyWith(
          grant: grant.copyWith(failedMerge: null),
          mergeAttempt: null,
          resetPending: false,
          restoreAfterReport: false,
        ),
      ),
      attempt: await _merge(target: target, snapshot: snapshot),
    );
  }

  /// Removes an invalidated ready label; the report saying so goes now.
  Future<PullRequestMergeStep> _withdraw({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required PullRequestMergeState state,
  }) async {
    final changed = await _change(target: target, snapshot: snapshot, state: state, ready: false, autoMerge: false);
    final withdrawn = !_readiness.hasReadyLabel(snapshot: changed.snapshot);
    return _step(
      snapshot: changed.snapshot,
      state: withdrawn ? changed.state.copyWith(restoreAfterReport: true) : changed.state,
      need: PullRequestReportNeed.now,
    );
  }

  /// An automatic label change. A failure keeps the PR as it was, records the
  /// retry, and asks for a report at once when its error is new.
  Future<PullRequestMergeStep> _change({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
    required PullRequestMergeState state,
    required bool ready,
    required bool autoMerge,
  }) async {
    try {
      if (ready) {
        await _actions.addReadyLabel(target: target);
      } else {
        await _actions.removeReadyLabel(target: target);
      }
    } on Exception catch (error, stackTrace) {
      Log.w("PR monitor: readiness automation failed for ${target.displayKey}", error, stackTrace);
      final previous = state.retry;
      final retry = PullRequestReadinessRetry(
        ready: ready,
        baseline: previous != null && previous.ready == ready ? previous.baseline : snapshot,
        cause: error,
      );
      return _step(
        snapshot: snapshot,
        state: state.copyWith(retry: retry),
        need: retry.sameFailureAs(other: state.reportedRetry) ? PullRequestReportNeed.none : PullRequestReportNeed.now,
      );
    }
    final changed = _withReadyLabel(snapshot: snapshot, ready: ready);
    final next = _cleared(state: state);
    if (!ready) return _step(snapshot: changed, state: next);
    if (!autoMerge) {
      return _step(
        snapshot: changed,
        state: next.copyWith(grant: _grantFor(snapshot: changed, failedMerge: null)),
      );
    }
    final attempt = await _merge(target: target, snapshot: changed);
    return _step(
      snapshot: changed,
      state: next.copyWith(
        mergeAttempt: attempt,
        grant: _grantFor(
          snapshot: changed,
          failedMerge: _failed(attempt: attempt),
        ),
      ),
    );
  }

  /// The one squash merge a ready label from this service, or the user's own
  /// auto-merge switch on a ready PR, allows, at [snapshot]'s head and title.
  Future<PullRequestMergeAttempt> _merge({
    required PullRequestTarget target,
    required PullRequestSnapshot snapshot,
  }) async {
    final head = snapshot.headSha;
    final outcome = await _actions.squashMerge(target: target, headSha: head, title: snapshot.title);
    switch (outcome) {
      case PullRequestMerged():
        break;
      case PullRequestMergeHeadChanged():
        Log.i("PR monitor: auto-merge of ${target.displayKey} canceled, the head moved from $head");
      case PullRequestMergeRejected(:final reason, :final cause):
        Log.w("PR monitor: auto-merge of ${target.displayKey} failed: $reason", cause);
      case PullRequestMergeOutcomeUnknown(:final detail, :final cause):
        Log.w("PR monitor: auto-merge outcome of ${target.displayKey} is unknown: $detail", cause);
    }
    return PullRequestMergeAttempt(headSha: head, outcome: outcome);
  }

  /// Whether `unmark_pr_ready` holds readiness off for [snapshot]'s head.
  /// A null [snapshot] is one not polled yet, so its head may still be the held one.
  bool isHeld({required PullRequestMergeState state, required PullRequestSnapshot? snapshot}) => switch (state.hold) {
    PullRequestReadinessHoldUnbound() => true,
    PullRequestReadinessHoldAtHead(:final sha) => snapshot == null || sha == snapshot.headSha,
    null => false,
  };

  PullRequestMergeState _bindHold({required PullRequestMergeState state, required PullRequestSnapshot snapshot}) =>
      state.hold is PullRequestReadinessHoldUnbound
      ? state.copyWith(hold: PullRequestReadinessHold.atHead(sha: snapshot.headSha))
      : state;

  /// A label change starts over: its failures and its grant go.
  PullRequestMergeState _cleared({required PullRequestMergeState state}) =>
      state.copyWith(retry: null, reportedRetry: null, grant: null);

  /// New activity ends a wait for activity: a failed merge becomes due again.
  PullRequestMergeState _afterActivity({required PullRequestMergeState state}) => state.copyWith(
    resetPending: false,
    grant: switch (state.grant) {
      final PullRequestReadinessGrant grant when grant.failedMerge != null => grant.copyWith(
        failedMerge: PullRequestFailedMerge.retryDue,
      ),
      final grant => grant,
    },
  );

  /// The grant that approves merging [snapshot] now: the bridge's own, for
  /// its head and base, with its label present and no label change pending,
  /// while no check failed and nothing conflicts.
  PullRequestReadinessGrant? _approvedGrant({
    required PullRequestMergeState state,
    required PullRequestSnapshot snapshot,
  }) => switch (state.grant) {
    final grant?
        when state.retry == null &&
            snapshot.state == PullRequestState.open &&
            _readiness.hasReadyLabel(snapshot: snapshot) &&
            !_readiness.hasFailedCheckOrConflict(snapshot: snapshot) &&
            grant.headSha == snapshot.headSha &&
            grant.baseBranch == snapshot.baseBranch &&
            _readiness.stackedBlocker(snapshot: snapshot) == null =>
      grant,
    _ => null,
  };

  PullRequestReadinessGrant _grantFor({
    required PullRequestSnapshot snapshot,
    required PullRequestFailedMerge? failedMerge,
  }) => PullRequestReadinessGrant(headSha: snapshot.headSha, baseBranch: snapshot.baseBranch, failedMerge: failedMerge);

  PullRequestFailedMerge? _failed({required PullRequestMergeAttempt attempt}) =>
      attempt.outcome is PullRequestMerged ? null : PullRequestFailedMerge.awaitingChange;

  /// [snapshot] as if GitHub already showed the label change.
  PullRequestSnapshot _withReadyLabel({required PullRequestSnapshot snapshot, required bool ready}) =>
      snapshot.copyWith(
        labels: [
          for (final label in snapshot.labels)
            if (label.toLowerCase() != agentReadyLabel) label,
          if (ready) agentReadyLabel,
        ],
      );

  PullRequestMergeStep _step({
    required PullRequestSnapshot snapshot,
    required PullRequestMergeState state,
    PullRequestReportNeed need = PullRequestReportNeed.none,
  }) => PullRequestMergeStep(snapshot: snapshot, state: state, need: need);
}
