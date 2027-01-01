import "dart:async";

import "package:clock/clock.dart";
import "package:collection/collection.dart";
import "package:sesori_shared/sesori_shared.dart"
    show
        PullRequestMergeFailureReason,
        PullRequestWatchStatus,
        PullRequestWatchStatusMerged,
        PullRequestWatchStatusNeedsYou,
        PullRequestWatchStatusReady,
        PullRequestWatchStatusUnknown,
        PullRequestWatchStatusWaiting;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../models/gh_cli_exception.dart";
import "../models/pull_request_target.dart";
import "../repositories/models/pull_request_auto_merge_source.dart";
import "../repositories/models/pull_request_ci_phase.dart";
import "../repositories/models/pull_request_linked_work.dart";
import "../repositories/models/pull_request_merge_outcome.dart";
import "../repositories/models/pull_request_monitor_config.dart";
import "../repositories/models/pull_request_readiness_hold.dart";
import "../repositories/models/pull_request_snapshot.dart";
import "../repositories/models/stored_pull_request_watch.dart";
import "../repositories/pull_request_action_repository.dart";
import "../repositories/pull_request_linked_work_repository.dart";
import "../repositories/pull_request_snapshot_repository.dart";
import "../repositories/pull_request_watch_repository.dart";
import "models/pull_request_approval_answer.dart";
import "models/pull_request_config_change.dart";
import "models/pull_request_effective_auto_merge.dart";
import "models/pull_request_merge_state.dart";
import "models/pull_request_settled.dart";
import "models/pull_request_watch_results.dart";
import "models/pull_request_watch_state.dart";
import "pull_request_activity_calculator.dart";
import "pull_request_config_description_builder.dart";
import "pull_request_feedback_builder.dart";
import "pull_request_merge_service.dart";
import "pull_request_readiness_calculator.dart";
import "pull_request_report_builder.dart";

/// Owns every watch at run time: one shared poll per PR, fanned out to each
/// session that watches it, with reports rendered against each session's own
/// baseline (spec §3–§5).
///
/// Each PR's polls and tool calls run one at a time on its queue. A report
/// is claimed right before the send only while its watch still has the
/// baseline it was rendered against, and becomes the new baseline once sent,
/// so a restart resumes from the stored baselines.
///
/// It also owns the settings: their timings apply to every watch from its
/// next poll, and their auto-merge default to watches started after them.
class PullRequestWatchService({
  required final PullRequestSnapshotRepository _snapshots,
  required final PullRequestActionRepository _actions,
  required final PullRequestWatchRepository _watches,
  required final PullRequestLinkedWorkRepository _linkedWork,
  required final SesoriToolHost _host,
  required final PullRequestActivityCalculator _activity,
  required final PullRequestReadinessCalculator _readiness,
  required final PullRequestReportBuilder _reports,
  required final PullRequestFeedbackBuilder _feedback,
  required final PullRequestMergeService _merges,
  required final PullRequestConfigDescriptionBuilder _configDescriptions,
  required final Clock _clock,
}) {
  static const Duration pollInterval = Duration(seconds: 60);

  /// Failed polls in a row, about 10 minutes, after which the watchers hear
  /// once that GitHub can't be reached. The watches go on. A poll that fails
  /// while the computer is offline does not count.
  static const int outageNoticeFailures = 10;

  /// Whether the last failed poll found the computer offline, so the log
  /// tells of an offline spell once.
  bool _offline = false;

  /// By the PR's registry key.
  final Map<String, _PullRequestRuntime> _runtimes = {};

  /// The stored settings, loaded by [resume].
  PullRequestMonitorConfig _config = PullRequestMonitorConfig.defaults;

  final StreamController<Set<String>> _watchesChanged = StreamController<Set<String>>.broadcast();

  /// The sessions whose watches started, ended, or changed their status or
  /// auto-merge, so the app's views of them follow.
  Stream<Set<String>> get watchesChanged => _watchesChanged.stream;

  final StreamController<PullRequestSettled> _settled = StreamController<PullRequestSettled>.broadcast();

  /// Watched PRs approved at their head, merged or closed, for the work
  /// items that wait on them.
  Stream<PullRequestSettled> get settled => _settled.stream;

  /// The session a caller's watches belong to: its family's root, as for
  /// wake-ups. Null when Sesori no longer knows the caller.
  Future<String?> watchSessionOf({required SesoriToolCaller caller}) async =>
      (await _host.sessions(sessionIds: {caller.sessionId}))[caller.sessionId]?.rootSessionId;

  /// Loads every stored watch and its PR's readiness grant. Each PR's first
  /// poll then compares each watch's stored baseline with GitHub, so what
  /// changed while the bridge was off is reported.
  Future<void> resume() async {
    _config = await _watches.loadConfig();
    for (final (:sessionId, :watch) in await _watches.loadAll()) {
      // A merged watch whose last report was sent only stays listed.
      if (watch.baseline.state != PullRequestState.open) continue;
      final runtime = _runtimeOf(
        target: PullRequestTarget(owner: watch.owner, repo: watch.repo, number: watch.number),
      );
      runtime.watches.putIfAbsent(sessionId, () => _Watch(sessionId: sessionId, stored: watch, resumed: true));
      if (watch.readinessGrant case final grant?) runtime.merge = runtime.merge.copyWith(grant: grant);
      if (watch.readinessHold case final hold?) runtime.merge = runtime.merge.copyWith(hold: hold);
    }
  }

  /// Starts [sessionId]'s watch. Auto-merge is off when [requested] is
  /// false, and otherwise follows the settings for the repository: its own
  /// setting when it has one, else the default. An agent asking for it where
  /// the settings leave it off goes through [requestAutoMerge]. With
  /// auto-merge, a ready label the PR already carries is removed first,
  /// unless auto-merge already applied to it. An existing watch is left as
  /// it is.
  Future<PullRequestWatchStart> watch({
    required String sessionId,
    required PullRequestTarget target,
    required bool? requested,
    required List<String>? requiredReviewers,
  }) async {
    final repositoryKey = target.repositoryKey;
    final configured = _config.autoMergeFor(repositoryKey: repositoryKey);
    final (autoMerge, autoMergeSource) = switch (requested) {
      false => (false, PullRequestAutoMergeSource.requested),
      true when configured => (true, PullRequestAutoMergeSource.requested),
      true || null => (configured, _config.autoMergeSourceFor(repositoryKey: repositoryKey)),
    };
    final String selfLogin;
    try {
      selfLogin = await _actions.selfLogin();
    } on GhCliException catch (error) {
      return PullRequestIdentityFailed(error: error);
    }
    final runtime = _runtimeOf(target: target);
    return await _run(
      runtime: runtime,
      operation: () async {
        if (runtime.watches[sessionId] case final existing?) {
          return PullRequestAlreadyWatched(
            status: await _status(runtime: runtime, watch: existing),
          );
        }
        final PullRequestSnapshot fetched;
        try {
          fetched = await _snapshots.fetchSnapshot(
            target: target,
            selfLogin: selfLogin,
            replyLogins: _config.replyLogins,
            ignoredChecks: _config.ignoredChecks,
            polledAt: _clock.now(),
            requiredReviewers: _requiredReviewersOf(
              watchLists: [
                for (final watch in runtime.watches.values) watch.stored.requiredReviewers,
                requiredReviewers,
              ],
            ),
            probe: null,
          );
        } on Exception catch (error) {
          return PullRequestFetchFailed(error: error);
        }
        var snapshot = await _applySnapshot(runtime: runtime, snapshot: fetched);
        if (snapshot.state != PullRequestState.open) return PullRequestAlreadyEnded(state: snapshot.state);
        final readyLabelRemoved =
            autoMerge && !_autoMerge(runtime: runtime) && _readiness.hasReadyLabel(snapshot: snapshot);
        if (readyLabelRemoved) {
          try {
            snapshot = _applyStep(
              runtime: runtime,
              step: await _merges.resetForAutoMerge(target: target, snapshot: snapshot, state: runtime.merge),
            );
          } on Exception catch (error) {
            return PullRequestReadyResetFailed(error: error);
          }
        }
        final stored = StoredPullRequestWatch(
          owner: target.owner,
          repo: target.repo,
          number: target.number,
          title: snapshot.title,
          autoMerge: autoMerge,
          autoMergeSource: autoMergeSource,
          requiredReviewers: requiredReviewers,
          baseline: _activity.baselineOf(snapshot: snapshot),
          lastReportAt: _clock.now(),
          status: _readiness.watchStatus(
            snapshot: snapshot,
            autoMerge: autoMerge || _autoMerge(runtime: runtime),
          ),
          readinessGrant: runtime.merge.grant,
          readinessHold: runtime.merge.hold,
        );
        await _watches.save(sessionId: sessionId, watch: stored);
        final started = _Watch(sessionId: sessionId, stored: stored, resumed: false);
        runtime.watches[sessionId] = started;
        _announce(sessionIds: {sessionId});
        final effective = _effectiveAutoMerge(runtime: runtime, watch: started);
        return PullRequestWatchStarted(
          title: snapshot.title,
          report: _reports.buildReport(
            target: runtime.target,
            snapshot: snapshot,
            baseline: null,
            forcedHoldMinutes: null,
            autoMerge: effective,
            readinessFailure: runtime.merge.retry,
            mergeAttempt: null,
            retarget: null,
            linkedWork: runtime.linkedWork,
            opening: PullRequestReportOpening.watchStarted,
          ),
          autoMerge: effective,
          readyLabelRemoved: readyLabelRemoved,
        );
      },
    );
  }

  /// Ends [sessionId]'s watch of [target] at once, without waiting for a
  /// poll in progress; false when there was none.
  Future<bool> unwatch({required String sessionId, required PullRequestTarget target}) async {
    final runtime = _runtimes[target.registryKey];
    final removed = runtime?.watches.remove(sessionId) != null;
    if (runtime != null) _dropIfUnused(runtime: runtime);
    final deleted = await _watches.delete(sessionId: sessionId, target: target);
    if (removed || deleted) _announce(sessionIds: {sessionId});
    return removed || deleted;
  }

  /// [sessionId]'s watch of [target] as `pr_watch_status` shows it, or null
  /// when it watches none.
  Future<PullRequestWatchDetail?> statusOfWatch({
    required String sessionId,
    required PullRequestTarget target,
  }) async {
    if (_runtimes[target.registryKey] case final runtime?) {
      if (runtime.watches[sessionId] case final watch?) return await _status(runtime: runtime, watch: watch);
    }
    return null;
  }

  Future<PullRequestWatchStatuses> statusOf({required String sessionId}) async => PullRequestWatchStatuses(
    watches: [
      for (final runtime in [..._runtimes.values])
        if (runtime.watches[sessionId] case final watch?) await _status(runtime: runtime, watch: watch),
    ],
    watchedPullRequests: _runtimes.values.where((runtime) => runtime.watches.isNotEmpty).length,
    config: _config,
  );

  /// What the watches of [sessionIds] know of [target], as of its last poll.
  /// A merged watch stays stored after its last report; a closed one ends
  /// with it, so it reads as closed only until then.
  Future<PullRequestWatchState> watchStateIn({
    required Set<String> sessionIds,
    required PullRequestTarget target,
  }) async {
    final runtime = _runtimes[target.registryKey];
    if (runtime != null && runtime.watches.keys.any(sessionIds.contains)) {
      return switch (runtime.snapshot) {
        null => PullRequestWatchState.open,
        final snapshot => switch (_settlementOf(snapshot: snapshot)) {
          null => PullRequestWatchState.open,
          PullRequestSettlement.approved => PullRequestWatchState.approved,
          PullRequestSettlement.merged => PullRequestWatchState.merged,
          PullRequestSettlement.closed => PullRequestWatchState.closed,
        },
      };
    }
    for (final (:sessionId, :watch) in await _watches.loadAll()) {
      if (sessionIds.contains(sessionId) &&
          watch.baseline.state == PullRequestState.merged &&
          PullRequestTarget(owner: watch.owner, repo: watch.repo, number: watch.number).registryKey ==
              target.registryKey) {
        return PullRequestWatchState.merged;
      }
    }
    return PullRequestWatchState.none;
  }

  /// `configure_pr_monitor`: applies [change] at once, except an auto-merge
  /// change that turns it on by default anywhere. That one first asks the
  /// user of [askingSessionId], the session that called the tool, so its own
  /// approval settings decide; once they answer, the watching [sessionId]
  /// hears the outcome.
  Future<PullRequestConfigureResult> configure({
    required String askingSessionId,
    required String sessionId,
    required PullRequestConfigChange change,
  }) async {
    final autoMerge = change.autoMerge;
    var needsAllow = false;
    final shown = await _updateConfig(
      update: (config) {
        final timed = change.settingsAppliedTo(config: config);
        if (autoMerge == null) return timed;
        final next = autoMerge.appliedTo(config: timed);
        needsAllow = _widensAutoMerge(from: timed, to: next);
        return needsAllow ? timed : next;
      },
    );
    if (autoMerge == null || !needsAllow) return PullRequestConfigApplied(config: _config);
    final approval = await _host.requestApproval(
      sessionId: askingSessionId,
      title: PullRequestConfigDescriptionBuilder.approvalTitle,
      body: _configDescriptions.approvalBody(change: autoMerge, config: shown),
    );
    switch (approval) {
      case SesoriToolApprovalAllowed():
        return PullRequestConfigApplied(
          config: await _updateConfig(update: (config) => autoMerge.appliedTo(config: config)),
        );
      case SesoriToolApprovalDropped():
        return PullRequestConfigApprovalDropped(config: _config, autoMerge: autoMerge);
      case SesoriToolApprovalShown(:final answer):
        unawaited(_applyAnswer(sessionId: sessionId, autoMerge: autoMerge, shown: shown, answer: answer));
        return PullRequestConfigAwaitingApproval(config: _config, autoMerge: autoMerge);
    }
  }

  /// `configure_pr_monitor` with a reply token command: the bridge runs
  /// [command] for every reply, so it first asks the user of
  /// [askingSessionId], and [sessionId] hears their answer.
  Future<PullRequestConfigureResult> configureReplyTokenCommand({
    required String askingSessionId,
    required String sessionId,
    required List<String> command,
  }) async {
    final approval = await _host.requestReplyTokenApproval(
      sessionId: askingSessionId,
      title: PullRequestConfigDescriptionBuilder.replyTokenApprovalTitle,
      body: _configDescriptions.replyTokenApprovalBody(command: command),
      command: _configDescriptions.replyTokenCommandDisplay(command: command),
    );
    switch (approval) {
      case SesoriToolApprovalAllowed():
        return PullRequestConfigApplied(
          config: await _updateConfig(update: (config) => config.copyWith(replyTokenCommand: command)),
        );
      case SesoriToolApprovalDropped():
        return PullRequestReplyTokenCommandApprovalDropped(config: _config);
      case SesoriToolApprovalShown(:final answer):
        unawaited(_applyReplyTokenAnswer(sessionId: sessionId, command: command, answer: answer));
        return PullRequestReplyTokenCommandAwaitingApproval(config: _config);
    }
  }

  /// Saves [command] once the user allows it, then tells [sessionId] the
  /// answer.
  Future<void> _applyReplyTokenAnswer({
    required String sessionId,
    required List<String> command,
    required Future<SesoriToolApprovalOutcome> answer,
  }) async {
    final bool allowed;
    switch (await answer) {
      case SesoriToolApprovalOutcome.dropped:
        return;
      case SesoriToolApprovalOutcome.rejected:
        allowed = false;
      case SesoriToolApprovalOutcome.allowed:
        try {
          await _updateConfig(update: (config) => config.copyWith(replyTokenCommand: command));
        } on Exception catch (error, stackTrace) {
          Log.w("PR monitor: saving the allowed reply token command failed", error, stackTrace);
          return;
        }
        allowed = true;
    }
    await _host.deliverNotice(
      sessionId: sessionId,
      summary: _configDescriptions.replyTokenOutcomeSummary(allowed: allowed),
      guidance: _configDescriptions.replyTokenOutcomeGuidance(allowed: allowed, config: _config),
      failed: false,
      waitingAs: null,
      timing: SesoriToolNoticeTiming.derived,
      claim: null,
    );
  }

  /// Applies [autoMerge] once the user allows it, then tells [sessionId] the
  /// answer. The card described [shown]: timings and reply logins may change meanwhile, but if
  /// the auto-merge settings did, the Allow no longer matches and is dropped.
  Future<void> _applyAnswer({
    required String sessionId,
    required PullRequestAutoMergeDefaultChange autoMerge,
    required PullRequestMonitorConfig shown,
    required Future<SesoriToolApprovalOutcome> answer,
  }) async {
    final PullRequestApprovalAnswer result;
    switch (await answer) {
      case SesoriToolApprovalOutcome.dropped:
        return;
      case SesoriToolApprovalOutcome.rejected:
        result = PullRequestApprovalAnswer.declined;
      case SesoriToolApprovalOutcome.allowed:
        var outdated = false;
        try {
          await _updateConfig(
            update: (config) {
              outdated =
                  config.copyWith(
                    quietMinutes: shown.quietMinutes,
                    ciWaitMinutes: shown.ciWaitMinutes,
                    idleReminderMinutes: shown.idleReminderMinutes,
                    replyLogins: shown.replyLogins,
                    requiredReviewers: shown.requiredReviewers,
                    ignoredChecks: shown.ignoredChecks,
                  ) !=
                  shown;
              return outdated ? config : autoMerge.appliedTo(config: config);
            },
          );
        } on Exception catch (error, stackTrace) {
          Log.w("PR monitor: saving the allowed auto-merge default failed", error, stackTrace);
          return;
        }
        result = outdated ? PullRequestApprovalAnswer.outdated : PullRequestApprovalAnswer.allowed;
    }
    await _host.deliverNotice(
      sessionId: sessionId,
      summary: _configDescriptions.outcomeSummary(change: autoMerge, answer: result),
      guidance: _configDescriptions.outcomeGuidance(change: autoMerge, answer: result, config: _config),
      failed: false,
      waitingAs: null,
      timing: SesoriToolNoticeTiming.derived,
      claim: null,
    );
  }

  /// Whether [to] turns auto-merge on by default anywhere [from] leaves it
  /// off: that change needs the user's Allow.
  bool _widensAutoMerge({required PullRequestMonitorConfig from, required PullRequestMonitorConfig to}) =>
      (to.autoMerge && !from.autoMerge) ||
      {...from.repositoryAutoMerge.keys, ...to.repositoryAutoMerge.keys}.any(
        (repositoryKey) =>
            to.autoMergeFor(repositoryKey: repositoryKey) && !from.autoMergeFor(repositoryKey: repositoryKey),
      );

  /// The tail of the config writes: each one computes from the settings the
  /// previous one saved, so overlapping changes keep each other.
  Future<void> _configWrites = Future.value();

  /// Saves `update` of the current settings once earlier writes finish, and
  /// completes with the settings then in effect.
  Future<PullRequestMonitorConfig> _updateConfig({
    required PullRequestMonitorConfig Function(PullRequestMonitorConfig config) update,
  }) {
    final result = _configWrites.then((_) async {
      final next = update(_config);
      if (next != _config) {
        await _watches.saveConfig(config: next);
        _config = next;
      }
      return _config;
    });
    _configWrites = result.then((_) {}, onError: (Object _) {});
    return result;
  }

  /// Fetches [target] now and renders [sessionId]'s report, which then
  /// counts as delivered to it. Other sessions' reports are unaffected.
  Future<PullRequestReportResult> report({required String sessionId, required PullRequestTarget target}) async {
    final runtime = _runtimes[target.registryKey];
    if (runtime == null || !runtime.watches.containsKey(sessionId)) return const PullRequestNotWatched();
    return await _run(
      runtime: runtime,
      operation: () async {
        final watch = runtime.watches[sessionId];
        if (watch == null) return const PullRequestNotWatched();
        final PullRequestSnapshot fetched;
        try {
          fetched = await _snapshots.fetchSnapshot(
            target: runtime.target,
            selfLogin: await _actions.selfLogin(),
            replyLogins: _config.replyLogins,
            ignoredChecks: _config.ignoredChecks,
            polledAt: _clock.now(),
            requiredReviewers: _requiredReviewers(runtime: runtime),
            probe: null,
          );
        } on Exception catch (error) {
          return switch (runtime.snapshot) {
            null => PullRequestReportUnavailable(error: error),
            final previous => PullRequestReportStale(
              report: _render(runtime: runtime, watch: watch, snapshot: previous, forcedHoldMinutes: null),
              error: error,
            ),
          };
        }
        // Read-only: labelling and merging wait for the next due report.
        var snapshot = await _applySnapshot(runtime: runtime, snapshot: fetched);
        // An unwatch while the fetch ran must not be undone.
        if (!_isCurrent(runtime: runtime, watch: watch)) return const PullRequestNotWatched();
        final report = _render(runtime: runtime, watch: watch, snapshot: snapshot, forcedHoldMinutes: null);
        // ponytail: like a delivered report, this one shows the readiness
        // news (from a report still being delivered) once; other watchers
        // see the PR state, not the notice.
        snapshot = _applyStep(
          runtime: runtime,
          step: _merges.afterReport(snapshot: snapshot, state: runtime.merge),
        );
        await _recordReport(runtime: runtime, watch: watch, snapshot: snapshot);
        return PullRequestReportFresh(report: report);
      },
    );
  }

  /// `mark_pr_ready` or `unmark_pr_ready`. On a watched PR it also settles
  /// readiness, and with auto-merge on a mark makes the one merge attempt; on
  /// any other PR it only changes the label. An open work item linked to the
  /// PR, a base other than the default branch, or Codex still reviewing its
  /// head, refuses a mark and changes nothing. Throws when reading the PR or the label change fails.
  Future<PullRequestReadyChange> setReady({
    required String sessionId,
    required PullRequestTarget target,
    required bool ready,
  }) async {
    if (ready) {
      final linkedWork = await _linkedWork.openWorkLinking(target: target);
      if (linkedWork.isNotEmpty) return PullRequestReadyHeldByWork(linkedWork: linkedWork);
      if (await _markBlocker(target: target) case final held?) return held;
    }
    final runtime = _runtimes[target.registryKey];
    if (runtime == null) return await _merges.setStandaloneReady(target: target, ready: ready);
    return await _run(
      runtime: runtime,
      operation: () async {
        if (runtime.watches.isEmpty) return await _merges.setStandaloneReady(target: target, ready: ready);
        if (!ready) return await _unmark(runtime: runtime, sessionId: sessionId);
        // The mark and its merge use the last poll, which may differ from the
        // fresh read checked above.
        final current = await _currentSnapshot(runtime: runtime);
        if (_readiness.stackedBlocker(snapshot: current) case final blocker?) {
          return PullRequestReadyHeldByStackedBase(blocker: blocker);
        }
        final result = await _merges.markReady(
          target: target,
          snapshot: current,
          autoMerge: _autoMerge(runtime: runtime),
          state: runtime.merge,
        );
        final snapshot = _applyStep(runtime: runtime, step: result.step);
        if (result.change case PullRequestMarkedReady(
          mergeAttempt: PullRequestMergeAttempt(outcome: PullRequestMerged()),
        )) {
          runtime.autoMerged = true;
        }
        if (runtime.watches[sessionId] case final watch?) {
          await _saveIfCurrent(
            runtime: runtime,
            watch: watch,
            stored: _acknowledged(stored: watch.stored, snapshot: snapshot),
          );
        }
        return result.change;
      },
    );
  }

  /// Why `mark_pr_ready` must refuse [target] now, read fresh from GitHub:
  /// a stacked base, or Codex still reviewing. Null when neither holds it.
  Future<PullRequestReadyChange?> _markBlocker({required PullRequestTarget target}) async {
    final snapshot = await _snapshots.fetchSnapshot(
      target: target,
      selfLogin: await _actions.selfLogin(),
      replyLogins: _config.replyLogins,
      ignoredChecks: _config.ignoredChecks,
      requiredReviewers: const [],
      polledAt: _clock.now(),
      probe: null,
    );
    if (_readiness.stackedBlocker(snapshot: snapshot) case final blocker?) {
      return PullRequestReadyHeldByStackedBase(blocker: blocker);
    }
    if (_readiness.codexBlocker(snapshot: snapshot, at: snapshot.polledAt) case final blocker?) {
      return PullRequestReadyHeldByCodex(blocker: blocker);
    }
    return null;
  }

  /// Removes the label and holds readiness at the head GitHub shows now, not
  /// at one pushed over since the last poll. Only the head is read, so a
  /// failing full fetch never keeps the label on; the next poll applies the
  /// rest, and no readiness automation runs before the label comes off.
  Future<PullRequestReadyChange> _unmark({required _PullRequestRuntime runtime, required String sessionId}) async {
    final result = await _merges.unmarkReady(
      target: runtime.target,
      snapshot: runtime.snapshot,
      hold: await _liveHold(runtime: runtime),
      state: runtime.merge,
    );
    runtime
      ..merge = result.state
      ..snapshot = result.snapshot;
    // Saved here, not by the status sync, which waits for a polled snapshot.
    for (final watch in [...runtime.watches.values]) {
      final stored = watch.stored.copyWith(readinessGrant: null, readinessHold: result.state.hold);
      await _saveIfCurrent(
        runtime: runtime,
        watch: watch,
        stored: watch.sessionId == sessionId
            ? stored.copyWith(baseline: stored.baseline.copyWith(ready: false), lastReportAt: _clock.now())
            : stored,
      );
    }
    return result.change;
  }

  /// A failed read leaves the hold unbound: a head pushed meanwhile must not
  /// end it at the next poll.
  Future<PullRequestReadinessHold> _liveHold({required _PullRequestRuntime runtime}) async {
    try {
      return PullRequestReadinessHold.atHead(sha: await _actions.headSha(target: runtime.target));
    } on Exception catch (error, stackTrace) {
      Log.w(
        "PR monitor: reading ${runtime.target.displayKey}'s head failed; holding at the next polled head",
        error,
        stackTrace,
      );
      return const PullRequestReadinessHold.unbound();
    }
  }

  /// An agent's request to turn auto-merge on for [sessionId]'s watch. Where
  /// the default is off it first asks the user of [askingSessionId], the
  /// session that called the tool; once they answer, [sessionId] hears the
  /// outcome. Throws when removing a ready label fails.
  Future<PullRequestAutoMergeRequest> requestAutoMerge({
    required String askingSessionId,
    required String sessionId,
    required PullRequestTarget target,
  }) async {
    final watch = _runtimes[target.registryKey]?.watches[sessionId];
    if (watch == null || watch.stored.autoMerge || _config.autoMergeFor(repositoryKey: target.repositoryKey)) {
      return PullRequestAutoMergeRequestApplied(
        result: await setAutoMerge(
          sessionId: sessionId,
          target: target,
          enabled: true,
          source: PullRequestAutoMergeSource.requested,
        ),
      );
    }
    final shown = (watch: watch, choices: watch.autoMergeChoices);
    final approval = await _host.requestApproval(
      sessionId: askingSessionId,
      title: PullRequestConfigDescriptionBuilder.approvalTitle,
      body: _configDescriptions.pullRequestApprovalBody(target: target),
    );
    switch (approval) {
      case SesoriToolApprovalAllowed():
        return PullRequestAutoMergeRequestApplied(
          result: await _setAutoMerge(
            sessionId: sessionId,
            target: target,
            enabled: true,
            source: PullRequestAutoMergeSource.requested,
            shown: shown,
          ),
        );
      case SesoriToolApprovalDropped():
        return const PullRequestAutoMergeApprovalDropped();
      case SesoriToolApprovalShown(:final answer):
        unawaited(_applyAutoMergeAnswer(sessionId: sessionId, target: target, shown: shown, answer: answer));
        return const PullRequestAutoMergeAwaitingApproval();
    }
  }

  /// Turns auto-merge on for [shown], the watch the card was for, once the
  /// user allows it, then tells [sessionId] the answer.
  Future<void> _applyAutoMergeAnswer({
    required String sessionId,
    required PullRequestTarget target,
    required _ShownAutoMerge shown,
    required Future<SesoriToolApprovalOutcome> answer,
  }) async {
    final PullRequestApprovalAnswer result;
    switch (await answer) {
      case SesoriToolApprovalOutcome.dropped:
        return;
      case SesoriToolApprovalOutcome.rejected:
        result = PullRequestApprovalAnswer.declined;
      case SesoriToolApprovalOutcome.allowed:
        try {
          result = switch (await _setAutoMerge(
            sessionId: sessionId,
            target: target,
            enabled: true,
            source: PullRequestAutoMergeSource.requested,
            shown: shown,
          )) {
            PullRequestAutoMergeNotWatched() => PullRequestApprovalAnswer.outdated,
            PullRequestAutoMergeUnchanged() || PullRequestAutoMergeSet() => PullRequestApprovalAnswer.allowed,
          };
        } on Exception catch (error, stackTrace) {
          Log.w("PR monitor: turning on the allowed auto-merge for ${target.displayKey} failed", error, stackTrace);
          return;
        }
    }
    await _host.deliverNotice(
      sessionId: sessionId,
      summary: _configDescriptions.pullRequestOutcomeSummary(target: target, answer: result),
      guidance: _configDescriptions.pullRequestOutcomeGuidance(target: target, answer: result),
      failed: false,
      waitingAs: null,
      timing: SesoriToolNoticeTiming.derived,
      claim: null,
    );
  }

  /// Turns auto-merge on or off for [sessionId]'s watch. When that turns it
  /// on for the PR, a ready label the PR carries is removed so that only a
  /// fresh judgment merges it. Throws when that removal fails.
  Future<PullRequestAutoMergeResult> setAutoMerge({
    required String sessionId,
    required PullRequestTarget target,
    required bool enabled,
    required PullRequestAutoMergeSource source,
  }) => _setAutoMerge(sessionId: sessionId, target: target, enabled: enabled, source: source, shown: null);

  /// The user's own auto-merge switch for [sessionId]'s watch, from the app.
  /// Turning it on for an open PR whose ready label the bridge granted for
  /// its current head and base, while no watch auto-merges it yet, is the
  /// user's merge approval: the one squash
  /// merge at the last polled head happens at once, then a fresh poll shows
  /// its result. When that merge fails, auto-merge stays off. Anything else
  /// is [setAutoMerge].
  Future<PullRequestUserAutoMergeResult> setAutoMergeByUser({
    required String sessionId,
    required PullRequestTarget target,
    required bool enabled,
  }) async {
    final runtime = _runtimes[target.registryKey];
    if (!enabled || runtime == null) {
      await setAutoMerge(
        sessionId: sessionId,
        target: target,
        enabled: enabled,
        source: PullRequestAutoMergeSource.appSwitch,
      );
      return const PullRequestUserAutoMergeApplied();
    }
    return await _run(
      runtime: runtime,
      operation: () async {
        final watch = runtime.watches[sessionId];
        if (watch == null || watch.stored.autoMerge) return const PullRequestUserAutoMergeApplied();
        final approval = await _merges.approveByUser(
          target: target,
          snapshot: await _currentSnapshot(runtime: runtime),
          autoMerge: _autoMerge(runtime: runtime),
          state: runtime.merge,
        );
        _applyStep(runtime: runtime, step: approval.step);
        if (approval.attempt?.outcome is PullRequestMerged) runtime.autoMerged = true;
        final failure = switch (approval.attempt?.outcome) {
          null || PullRequestMerged() => null,
          PullRequestMergeRejected(:final reason) => PullRequestUserAutoMergeNotMerged(
            reason: PullRequestMergeFailureReason.refused,
            detail: reason,
          ),
          PullRequestMergeHeadChanged() => const PullRequestUserAutoMergeNotMerged(
            reason: PullRequestMergeFailureReason.headMoved,
            detail: null,
          ),
          PullRequestMergeOutcomeUnknown() => const PullRequestUserAutoMergeNotMerged(
            reason: PullRequestMergeFailureReason.unconfirmed,
            detail: null,
          ),
        };
        if (failure == null &&
            await _saveIfCurrent(
              runtime: runtime,
              watch: watch,
              stored: watch.stored.copyWith(autoMerge: true, autoMergeSource: PullRequestAutoMergeSource.appSwitch),
            )) {
          _announce(sessionIds: {sessionId});
        }
        if (approval.attempt != null) await _poll(runtime: runtime, probes: null);
        return failure ?? const PullRequestUserAutoMergeApplied();
      },
    );
  }

  /// [setAutoMerge], for [shown] only when it is set: an Allow card's watch
  /// that ended, was replaced by a new watch, or had auto-merge set again
  /// after the card was shown counts as not watched.
  Future<PullRequestAutoMergeResult> _setAutoMerge({
    required String sessionId,
    required PullRequestTarget target,
    required bool enabled,
    required PullRequestAutoMergeSource source,
    required _ShownAutoMerge? shown,
  }) async {
    final runtime = _runtimes[target.registryKey];
    if (runtime == null || !runtime.watches.containsKey(sessionId)) return const PullRequestAutoMergeNotWatched();
    return await _run(
      runtime: runtime,
      operation: () async {
        final watch = runtime.watches[sessionId];
        if (watch == null) return const PullRequestAutoMergeNotWatched();
        switch (shown) {
          case null:
            watch.autoMergeChoices++;
          case (watch: final shownWatch, :final choices)
              when !identical(watch, shownWatch) || watch.autoMergeChoices != choices:
            return const PullRequestAutoMergeNotWatched();
          case _:
        }
        if (watch.stored.autoMerge == enabled) {
          // The value stays, but it is now this choice rather than a setting's.
          if (watch.stored.autoMergeSource != source) {
            await _saveIfCurrent(
              runtime: runtime,
              watch: watch,
              stored: watch.stored.copyWith(autoMergeSource: source),
            );
          }
          return PullRequestAutoMergeUnchanged(enabled: enabled);
        }
        var stored = watch.stored.copyWith(autoMerge: enabled, autoMergeSource: source);
        var readyLabelRemoved = false;
        if (enabled && !_autoMerge(runtime: runtime)) {
          final snapshot = await _currentSnapshot(runtime: runtime);
          if (snapshot.state == PullRequestState.open && _readiness.hasReadyLabel(snapshot: snapshot)) {
            final reset = _applyStep(
              runtime: runtime,
              step: await _merges.resetForAutoMerge(target: target, snapshot: snapshot, state: runtime.merge),
            );
            stored = _acknowledged(stored: stored, snapshot: reset);
            readyLabelRemoved = true;
          }
        }
        if (!await _saveIfCurrent(runtime: runtime, watch: watch, stored: stored)) {
          return const PullRequestAutoMergeNotWatched();
        }
        _announce(sessionIds: {sessionId});
        return PullRequestAutoMergeSet(
          enabled: enabled,
          effective: _autoMerge(runtime: runtime),
          readyLabelRemoved: readyLabelRemoved,
        );
      },
    );
  }

  /// `watch_pr` with `required_reviewers` on a PR [sessionId] already
  /// watches: replaces that watch's list from the PR's next poll. Does
  /// nothing without such a watch.
  Future<void> setRequiredReviewers({
    required String sessionId,
    required PullRequestTarget target,
    required List<String> reviewers,
  }) async {
    final runtime = _runtimes[target.registryKey];
    if (runtime == null || !runtime.watches.containsKey(sessionId)) return;
    await _run(
      runtime: runtime,
      operation: () async {
        if (runtime.watches[sessionId] case final watch?) {
          await _saveIfCurrent(
            runtime: runtime,
            watch: watch,
            stored: watch.stored.copyWith(requiredReviewers: reviewers),
          );
        }
      },
    );
  }

  /// `get_pr_feedback`: the PR's current feedback in full. Throws when the
  /// fetch fails.
  Future<String> feedback({required PullRequestTarget target}) async => _feedback.build(
    target: target,
    snapshot: await _snapshots.fetchSnapshot(
      target: target,
      selfLogin: await _actions.selfLogin(),
      replyLogins: _config.replyLogins,
      ignoredChecks: _config.ignoredChecks,
      polledAt: _clock.now(),
      requiredReviewers: _requiredReviewersOf(
        watchLists: [
          for (final watch in _runtimes[target.registryKey]?.watches.values ?? const <_Watch>[])
            watch.stored.requiredReviewers,
        ],
      ),
      probe: null,
    ),
  );

  /// `reply_on_pr`: posts [body] as the agent's reply and returns its URL.
  Future<String> reply({required PullRequestTarget target, required String? threadId, required String body}) =>
      _actions.reply(target: target, threadId: threadId, body: body, tokenCommand: _config.replyTokenCommand);

  /// Polls each watched PR whose last poll is [pollInterval] old, one at a
  /// time, and sends the reports and reminders that are due. One cheap request
  /// first looks at a batch of them, so only a PR where something moved is
  /// read in full. A PR whose previous operation still runs waits for the next
  /// call, and one no session the host serves watches waits until one does.
  Future<void> pollDue() async {
    if (!_runtimes.values.any((runtime) => _served(runtime: runtime))) return;
    await _dropInactiveWatches();
    final now = _clock.now();
    final due = [
      for (final runtime in _runtimes.values)
        if (_due(runtime: runtime, now: now)) runtime,
    ];
    for (final batch in due.slices(PullRequestSnapshotRepository.probeBatchSize)) {
      // A PR whose last poll failed is read alone, so one that breaks the
      // batch can't keep failing the others.
      final targets = [
        for (final runtime in batch)
          if (runtime.consecutiveFailures == 0) runtime.target,
      ];
      final probed = [for (final runtime in batch) (runtime: runtime, snapshot: runtime.snapshot)];
      final probes = targets.isEmpty ? null : _snapshots.fetchProbes(targets: targets);
      // Each poll of the batch awaits it and handles its failure.
      probes?.ignore();
      for (final (:runtime, :snapshot) in probed) {
        if (!_due(runtime: runtime, now: now)) continue;
        // A tool call changed the PR since the probe, which may be older.
        final usesProbe = runtime.consecutiveFailures == 0 && identical(runtime.snapshot, snapshot);
        await _run(
          runtime: runtime,
          operation: () => _poll(runtime: runtime, probes: usesProbe ? probes : null),
        );
      }
    }
  }

  bool _due({required _PullRequestRuntime runtime, required DateTime now}) {
    final lastPolledAt = runtime.lastPolledAt;
    return _served(runtime: runtime) &&
        runtime.pendingOperations == 0 &&
        (lastPolledAt == null || now.difference(lastPolledAt) >= pollInterval);
  }

  // Per PR, not per watch: a PR's reports advance together, so a session the
  // host no longer serves still hears a PR that a served session also watches.
  bool _served({required _PullRequestRuntime runtime}) =>
      runtime.watches.keys.any((sessionId) => _host.serves(sessionId: sessionId));

  /// Ends watches whose session ended or was deleted, with one lookup for
  /// every watching session.
  Future<void> _dropInactiveWatches() async {
    final sessionIds = {for (final runtime in _runtimes.values) ...runtime.watches.keys};
    if (sessionIds.isEmpty) return;
    final sessions = await _host.sessions(sessionIds: sessionIds);
    for (final runtime in [..._runtimes.values]) {
      for (final sessionId in [...runtime.watches.keys]) {
        if (sessions[sessionId] case SesoriToolSession(ended: false)) continue;
        await _endWatch(runtime: runtime, sessionId: sessionId);
      }
    }
  }

  /// [probes] may hold the PR's probe; without one it is read in full. A
  /// failed [probes] is a failed poll.
  Future<void> _poll({
    required _PullRequestRuntime runtime,
    required Future<Map<String, PullRequestProbe>>? probes,
  }) async {
    if (runtime.watches.isEmpty) return;
    runtime.lastPolledAt = _clock.now();
    final PullRequestSnapshot snapshot;
    try {
      snapshot = await _snapshots.fetchSnapshot(
        target: runtime.target,
        selfLogin: await _actions.selfLogin(),
        replyLogins: _config.replyLogins,
        ignoredChecks: _config.ignoredChecks,
        polledAt: _clock.now(),
        requiredReviewers: _requiredReviewers(runtime: runtime),
        probe: (await probes)?[runtime.target.registryKey],
      );
    } on GhCliNotFoundException catch (error) {
      await _stopAll(
        runtime: runtime,
        reason: "Monitor stopped: PR not found (deleted or inaccessible). Last error: ${error.message}",
      );
      return;
    } on GhCliOfflineException catch (error, stackTrace) {
      // Offline, no poll can work: it is no failure, and polling goes on as
      // before.
      if (!_offline) {
        Log.w(
          "PR monitor: poll of ${runtime.target.displayKey} failed offline; failed polls do not count until it is "
          "back online",
          error,
          stackTrace,
        );
      }
      _offline = true;
      return;
    } on Exception catch (error, stackTrace) {
      _offline = false;
      // Anything but not found may pass, such as a GitHub server error or a
      // rate limit, so the watches go on. The log holds a streak's first
      // error and its notice, not every failed poll.
      final failures = ++runtime.consecutiveFailures;
      final target = runtime.target.displayKey;
      if (failures == 1) Log.w("PR monitor: poll of $target failed; retrying each poll", error, stackTrace);
      if (failures == outageNoticeFailures) {
        Log.w("PR monitor: $failures polls of $target failed in a row; telling its watchers", error);
        _sendOutageNotices(runtime: runtime, error: error);
      }
      return;
    }
    _offline = false;
    if (runtime.consecutiveFailures > 0) {
      Log.i(
        "PR monitor: poll of ${runtime.target.displayKey} works again after ${runtime.consecutiveFailures} failures",
      );
      runtime.consecutiveFailures = 0;
    }
    await _sendDue(
      runtime: runtime,
      snapshot: await _applySnapshot(runtime: runtime, snapshot: snapshot),
    );
  }

  /// The last poll, or a fresh one after a restart.
  Future<PullRequestSnapshot> _currentSnapshot({required _PullRequestRuntime runtime}) async =>
      runtime.snapshot ??
      await _applySnapshot(
        runtime: runtime,
        snapshot: await _fetch(runtime: runtime),
      );

  /// The PR as GitHub shows it now, not yet applied.
  Future<PullRequestSnapshot> _fetch({required _PullRequestRuntime runtime}) async => await _snapshots.fetchSnapshot(
    target: runtime.target,
    selfLogin: await _actions.selfLogin(),
    replyLogins: _config.replyLogins,
    ignoredChecks: _config.ignoredChecks,
    polledAt: _clock.now(),
    requiredReviewers: _requiredReviewers(runtime: runtime),
    probe: null,
  );

  /// Updates the PR's activity clock and readiness from [snapshot] (spec
  /// §4, §6) and returns the PR as it now stands. The first snapshot after a
  /// restart is compared with each watch's stored baseline instead of a
  /// previous poll, and readiness with the stored grant.
  Future<PullRequestSnapshot> _applySnapshot({
    required _PullRequestRuntime runtime,
    required PullRequestSnapshot snapshot,
  }) async {
    final previous = runtime.snapshot;
    var activity = false;
    var ciFailure = false;
    var ended = false;
    var conflict = false;
    if (previous == null) {
      for (final watch in runtime.watches.values) {
        final baseline = watch.stored.baseline;
        if (_activity.covers(baseline: baseline, snapshot: snapshot)) {
          watch.resumed = false;
          continue;
        }
        activity = true;
        ciFailure = ciFailure || _activity.hasNewCiFailureSince(baseline: baseline, next: snapshot);
        ended = ended || (baseline.state == PullRequestState.open && snapshot.state != PullRequestState.open);
        conflict =
            conflict ||
            _activity.hasNewMergeConflict(
              lastDefiniteMergeable: baseline.mergeable == PullRequestMergeable.unknown ? null : baseline.mergeable,
              next: snapshot,
            );
      }
    } else {
      activity = _activity.detectActivity(
        previous: previous,
        next: snapshot,
        lastDefiniteMergeable: runtime.lastDefiniteMergeable,
      );
      ciFailure = _activity.hasNewCiFailure(previous: previous, next: snapshot);
      ended = previous.state == PullRequestState.open && snapshot.state != PullRequestState.open;
      conflict = _activity.hasNewMergeConflict(lastDefiniteMergeable: runtime.lastDefiniteMergeable, next: snapshot);
    }
    if (activity) {
      runtime
        ..dirty = true
        ..lastActivityAt = _clock.now()
        ..holdStartedAt = null;
    }
    // A failing check reports at once, but only once per head.
    final urgentCiFailure =
        ciFailure && snapshot.state == PullRequestState.open && runtime.ciFailureReportedSha != snapshot.headSha;
    if (urgentCiFailure) runtime.ciFailureReportedSha = snapshot.headSha;
    if (urgentCiFailure || conflict || ended) {
      runtime
        ..dirty = true
        ..urgent = true
        ..holdStartedAt = null;
    }
    runtime
      ..snapshot = snapshot
      ..lastPolledAt = _clock.now();
    final current = _applyStep(
      runtime: runtime,
      step: previous == null
          ? await _merges.applyFirstPoll(
              target: runtime.target,
              snapshot: snapshot,
              activity: activity,
              state: runtime.merge,
            )
          : await _merges.applyPoll(
              target: runtime.target,
              previous: previous,
              next: snapshot,
              lastDefiniteMergeable: runtime.lastDefiniteMergeable,
              activity: activity,
              autoMerge: _autoMerge(runtime: runtime),
              heldByWork: await _retryHeldByWork(runtime: runtime, snapshot: snapshot),
              state: runtime.merge,
            ),
    );
    if (snapshot.mergeable != PullRequestMergeable.unknown) runtime.lastDefiniteMergeable = snapshot.mergeable;
    _emitSettled(runtime: runtime, snapshot: current);
    return current;
  }

  /// Whether linked work holds a pending ready-label retry, which would
  /// label and merge the PR. Read only while such a retry waits.
  Future<bool> _retryHeldByWork({required _PullRequestRuntime runtime, required PullRequestSnapshot snapshot}) async {
    if (runtime.merge.retry?.ready != true || snapshot.state != PullRequestState.open) return false;
    runtime.linkedWork = await _linkedWork.openWorkLinking(target: runtime.target);
    return runtime.linkedWork.isNotEmpty;
  }

  /// Tells [settled] the first time [runtime] sees [snapshot]'s settlement:
  /// an approval once per head, and again after it was withdrawn.
  void _emitSettled({required _PullRequestRuntime runtime, required PullRequestSnapshot snapshot}) {
    final outcome = _settlementOf(snapshot: snapshot);
    if (outcome == null) {
      runtime.settledAs = null;
      return;
    }
    final settledAs = (outcome: outcome, headSha: snapshot.headSha);
    if (runtime.settledAs == settledAs) return;
    runtime.settledAs = settledAs;
    _settled.add(PullRequestSettled(target: runtime.target, outcome: outcome));
  }

  static PullRequestSettlement? _settlementOf({required PullRequestSnapshot snapshot}) => switch (snapshot.state) {
    PullRequestState.merged => PullRequestSettlement.merged,
    PullRequestState.closed => PullRequestSettlement.closed,
    PullRequestState.open => snapshot.headApproved ? PullRequestSettlement.approved : null,
  };

  /// Takes on a readiness step's state and snapshot and the report it calls
  /// for, and returns the snapshot.
  PullRequestSnapshot _applyStep({required _PullRequestRuntime runtime, required PullRequestMergeStep step}) {
    runtime
      ..merge = step.state
      ..snapshot = step.snapshot;
    if (step.state.mergeAttempt?.outcome is PullRequestMerged) runtime.autoMerged = true;
    switch (step.need) {
      case PullRequestReportNeed.none:
        break;
      case PullRequestReportNeed.afterQuiet:
        runtime
          ..dirty = true
          ..lastActivityAt = _clock.now()
          ..holdStartedAt = null;
      case PullRequestReportNeed.now:
        runtime
          ..dirty = true
          ..urgent = true
          ..holdStartedAt = null;
    }
    return step.snapshot;
  }

  /// Reads the open work items linked to the PR first: one holds automatic
  /// readiness, and the report names it.
  Future<PullRequestSnapshot> _prepareReport({
    required _PullRequestRuntime runtime,
    required PullRequestSnapshot snapshot,
  }) async {
    runtime.linkedWork = snapshot.state == PullRequestState.open
        ? await _linkedWork.openWorkLinking(target: runtime.target)
        : const [];
    return _applyStep(
      runtime: runtime,
      step: await _merges.prepareReport(
        target: runtime.target,
        snapshot: snapshot,
        autoMerge: _autoMerge(runtime: runtime),
        heldByWork: runtime.linkedWork.isNotEmpty,
        state: runtime.merge,
      ),
    );
  }

  /// Sends each watch its report once one is due, or its idle reminder.
  Future<void> _sendDue({required _PullRequestRuntime runtime, required PullRequestSnapshot snapshot}) async {
    final now = _clock.now();
    if (!runtime.dirty) {
      await _sendIdleReminders(runtime: runtime, snapshot: snapshot, now: now);
      return;
    }
    int? forcedHoldMinutes;
    if (!runtime.urgent) {
      if (now.difference(runtime.lastActivityAt) < _config.quietWindow) return;
      if (snapshot.state == PullRequestState.open &&
          _activity.ciPhase(snapshot: snapshot) == PullRequestCiPhase.running) {
        final held = now.difference(runtime.holdStartedAt ??= now);
        if (held < _config.ciWait) return;
        forcedHoldMinutes = held.inMinutes;
      }
    }
    final current = await _prepareReport(runtime: runtime, snapshot: snapshot);
    // A readiness failure or merge result is news even with the PR unchanged.
    final PullRequestMergeState(:retry, :reportedRetry, :mergeAttempt, :retarget) = runtime.merge;
    final readinessNews =
        mergeAttempt != null || retarget != null || (retry != null && !retry.sameFailureAs(other: reportedRetry));
    // A watch whose previous report still waits gets this activity in its
    // next one, so the PR stays due until every watch has had it.
    var waiting = false;
    for (final watch in [...runtime.watches.values]) {
      if (watch.delivering) {
        waiting = true;
      } else if (readinessNews || !_activity.covers(baseline: watch.stored.baseline, snapshot: current)) {
        _deliverReport(runtime: runtime, watch: watch, snapshot: current, forcedHoldMinutes: forcedHoldMinutes);
      }
    }
    if (!waiting) {
      runtime
        ..dirty = false
        ..urgent = false
        ..holdStartedAt = null;
      _applyStep(
        runtime: runtime,
        step: _merges.afterReport(snapshot: current, state: runtime.merge),
      );
    }
  }

  void _deliverReport({
    required _PullRequestRuntime runtime,
    required _Watch watch,
    required PullRequestSnapshot snapshot,
    required int? forcedHoldMinutes,
  }) {
    final PullRequestMergeState(:mergeAttempt, :retarget) = runtime.merge;
    _deliver(
      runtime: runtime,
      watch: watch,
      reminder: false,
      stillDue: () => true,
      summary: _reports.buildReportSummary(target: runtime.target, snapshot: snapshot, baseline: watch.stored.baseline),
      guidance: _render(runtime: runtime, watch: watch, snapshot: snapshot, forcedHoldMinutes: forcedHoldMinutes),
      timing: SesoriToolNoticeTiming.derived,
      onSent: () => _recordReport(runtime: runtime, watch: watch, snapshot: snapshot),
      // The baseline stayed, so the PR's next poll reports it again, with
      // the readiness news this report carried.
      onDropped: () {
        final merge = runtime.merge;
        runtime
          ..dirty = true
          ..merge = merge.copyWith(
            mergeAttempt: merge.mergeAttempt ?? mergeAttempt,
            retarget: merge.retarget ?? retarget,
            reportedRetry: null,
          );
      },
    );
  }

  /// Nudges each watch of an open PR that has had no activity and no report
  /// for the settings' delay, once until new activity, unless it can't move on
  /// without others or reminders are off.
  Future<void> _sendIdleReminders({
    required _PullRequestRuntime runtime,
    required PullRequestSnapshot snapshot,
    required DateTime now,
  }) async {
    final delay = _config.idleReminderDelay;
    if (delay == null || !_awaitsAgent(runtime: runtime, snapshot: snapshot)) return;
    Duration idleOf({required _Watch watch}) {
      final lastReportAt = watch.stored.lastReportAt;
      return now.difference(lastReportAt.isAfter(runtime.lastActivityAt) ? lastReportAt : runtime.lastActivityAt);
    }

    final due = [
      for (final watch in runtime.watches.values)
        if (!watch.delivering &&
            !watch.reminding &&
            watch.remindedFor != runtime.lastActivityAt &&
            idleOf(watch: watch) >= delay)
          watch,
    ];
    if (due.isEmpty) return;
    // Work-list edits change no snapshot, so the reminder reads the linked
    // work afresh.
    runtime.linkedWork = await _linkedWork.openWorkLinking(target: runtime.target);
    for (final watch in due) {
      final idle = idleOf(watch: watch);
      final activityAt = runtime.lastActivityAt;
      _deliver(
        runtime: runtime,
        watch: watch,
        reminder: true,
        // Activity, a merge or a close since it was queued makes it stale, and
        // so does a report on its way or a hand-off to a human.
        stillDue: () => switch (runtime.snapshot) {
          final current? =>
            runtime.lastActivityAt == activityAt &&
                !runtime.dirty &&
                !watch.delivering &&
                _awaitsAgent(runtime: runtime, snapshot: current),
          null => false,
        },
        summary: _reports.buildIdleReminderSummary(target: runtime.target),
        guidance: _reports.buildIdleReminder(
          target: runtime.target,
          snapshot: snapshot,
          idleMinutes: idle.inMinutes,
          autoMerge: _effectiveAutoMerge(runtime: runtime, watch: watch),
          readinessFailure: runtime.merge.retry,
          linkedWork: runtime.linkedWork,
        ),
        timing: SesoriToolNoticeTiming.afterTurn,
        onSent: () {
          watch.remindedFor = activityAt;
          return _saveIfCurrent(
            runtime: runtime,
            watch: watch,
            stored: watch.stored.copyWith(lastReportAt: _clock.now()),
          );
        },
        // The reminder's time stayed, so the next poll tries again.
        onDropped: () {},
      );
    }
  }

  /// An open PR its agent can move on, now: not handed to a human, which a
  /// ready label with auto-merge off is, nor waiting only for others, nor held
  /// by Codex, which the one reminder waits out.
  bool _awaitsAgent({required _PullRequestRuntime runtime, required PullRequestSnapshot snapshot}) =>
      snapshot.state == PullRequestState.open &&
      (_autoMerge(runtime: runtime) || !_readiness.hasReadyLabel(snapshot: snapshot)) &&
      !_readiness.assess(snapshot: snapshot).waitsOnlyForOthers &&
      _readiness.codexBlocker(snapshot: snapshot, at: snapshot.polledAt) == null;

  /// How Sesori names a report on [target] its agent has not got.
  static String _waitingAs({required PullRequestTarget target}) => "${target.displayKey} (PR report)";

  void _deliver({
    required _PullRequestRuntime runtime,
    required _Watch watch,
    required bool reminder,
    required bool Function() stillDue,
    required String summary,
    required String guidance,
    required SesoriToolNoticeTiming timing,
    required Future<bool> Function() onSent,
    required void Function() onDropped,
  }) {
    if (reminder) {
      watch.reminding = true;
    } else {
      watch.delivering = true;
    }
    // A get_pr_report or a label change while this waited already told the
    // session more.
    final queued = watch.stored.baseline;
    bool unchanged() =>
        _isCurrent(runtime: runtime, watch: watch) && identical(watch.stored.baseline, queued) && stillDue();
    unawaited(
      () async {
        try {
          final outcome = await _host.deliverNotice(
            sessionId: watch.sessionId,
            summary: summary,
            guidance: guidance,
            failed: false,
            waitingAs: _waitingAs(target: runtime.target),
            timing: timing,
            claim: () async => unchanged(),
          );
          // In the PR's queue, so it never interleaves with a tool's save.
          await _run(
            runtime: runtime,
            operation: () async {
              switch (outcome) {
                case SesoriToolNoticeOutcome.sent:
                  if (unchanged()) await onSent();
                case SesoriToolNoticeOutcome.claimLost:
                  break;
                case SesoriToolNoticeOutcome.skippedInactive:
                  if (_isCurrent(runtime: runtime, watch: watch)) {
                    await _endWatch(runtime: runtime, sessionId: watch.sessionId);
                  }
                case SesoriToolNoticeOutcome.dropped:
                  if (_isCurrent(runtime: runtime, watch: watch)) onDropped();
              }
            },
          );
        } finally {
          if (reminder) {
            watch.reminding = false;
          } else {
            watch.delivering = false;
          }
        }
      }().catchError((Object error, StackTrace stackTrace) {
        Log.w("PR monitor: settling a notice for ${runtime.target.displayKey} failed", error, stackTrace);
      }),
    );
  }

  /// Marks [snapshot] as reported to [watch]: its new baseline, or the end
  /// of the watch once the PR is merged or closed. A merged watch stays
  /// listed, unpolled, as long as its session. False when the watch ended
  /// meanwhile.
  Future<bool> _recordReport({
    required _PullRequestRuntime runtime,
    required _Watch watch,
    required PullRequestSnapshot snapshot,
  }) async {
    if (!_isCurrent(runtime: runtime, watch: watch)) return false;
    watch.resumed = false;
    if (snapshot.state == PullRequestState.merged) {
      runtime.watches.remove(watch.sessionId);
      _dropIfUnused(runtime: runtime);
      // A poll that saw the merge already stored its time; a get_pr_report
      // can see it first. The merged baseline tells a restart that the last
      // report was sent.
      await _watches.save(
        sessionId: watch.sessionId,
        watch: watch.stored.copyWith(
          title: snapshot.title,
          baseline: _activity.baselineOf(snapshot: snapshot),
          status: switch (watch.stored.status) {
            final PullRequestWatchStatusMerged merged => merged,
            PullRequestWatchStatusUnknown() ||
            PullRequestWatchStatusNeedsYou() ||
            PullRequestWatchStatusWaiting() ||
            PullRequestWatchStatusReady() => _mergedStatus(runtime: runtime),
          },
        ),
      );
      _announce(sessionIds: {watch.sessionId});
      return true;
    }
    if (snapshot.state != PullRequestState.open) {
      await _endWatch(runtime: runtime, sessionId: watch.sessionId);
      return true;
    }
    return await _saveIfCurrent(
      runtime: runtime,
      watch: watch,
      stored: watch.stored.copyWith(
        title: snapshot.title,
        baseline: _activity.baselineOf(snapshot: snapshot),
        lastReportAt: _clock.now(),
      ),
    );
  }

  Future<bool> _saveIfCurrent({
    required _PullRequestRuntime runtime,
    required _Watch watch,
    required StoredPullRequestWatch stored,
  }) async {
    if (!_isCurrent(runtime: runtime, watch: watch)) return false;
    await _watches.save(sessionId: watch.sessionId, watch: stored);
    watch.stored = stored;
    return true;
  }

  /// Ends every watch of the PR, telling each session why.
  Future<void> _stopAll({required _PullRequestRuntime runtime, required String reason}) async {
    final watches = [...runtime.watches.values];
    runtime.consecutiveFailures = 0;
    for (final watch in watches) {
      await _endWatch(runtime: runtime, sessionId: watch.sessionId);
      unawaited(
        _host.deliverNotice(
          sessionId: watch.sessionId,
          summary: _reports.buildStopSummary(target: runtime.target),
          guidance: _reports.buildStopNotice(
            target: runtime.target,
            snapshot: runtime.snapshot,
            reason: reason,
            autoMerge: _effectiveAutoMerge(runtime: runtime, watch: watch),
            readinessFailure: runtime.merge.retry,
          ),
          failed: true,
          waitingAs: _waitingAs(target: runtime.target),
          timing: SesoriToolNoticeTiming.derived,
          claim: null,
        ),
      );
    }
  }

  /// Tells every watcher once per failure streak that polls keep failing,
  /// with [error], the last one.
  void _sendOutageNotices({required _PullRequestRuntime runtime, required Exception error}) {
    for (final watch in runtime.watches.values) {
      unawaited(
        _host.deliverNotice(
          sessionId: watch.sessionId,
          summary: _reports.buildOutageSummary(target: runtime.target),
          guidance: _reports.buildOutageNotice(target: runtime.target, lastError: error),
          failed: false,
          waitingAs: _waitingAs(target: runtime.target),
          timing: SesoriToolNoticeTiming.derived,
          claim: null,
        ),
      );
    }
  }

  Future<void> _endWatch({required _PullRequestRuntime runtime, required String sessionId}) async {
    runtime.watches.remove(sessionId);
    _dropIfUnused(runtime: runtime);
    await _watches.delete(sessionId: sessionId, target: runtime.target);
    _announce(sessionIds: {sessionId});
  }

  /// Stores each watch's status and the PR's readiness grant when the PR's
  /// last poll changed them. A merge shows at once, while the watch waits to
  /// send its last report.
  Future<void> _syncStatuses({required _PullRequestRuntime runtime}) async {
    final snapshot = runtime.snapshot;
    if (snapshot == null) return;
    final status = switch (snapshot.state) {
      // After a failed merge the PR waits for someone, not for auto-merge.
      PullRequestState.open => _readiness.watchStatus(
        snapshot: snapshot,
        autoMerge: _autoMerge(runtime: runtime) && runtime.merge.grant?.failedMerge == null,
      ),
      PullRequestState.merged => _mergedStatus(runtime: runtime),
      // A closed PR's watches end with their next report.
      PullRequestState.closed => null,
    };
    if (status == null) return;
    final PullRequestMergeState(:grant, :hold) = runtime.merge;
    final changed = <String>{};
    for (final watch in [...runtime.watches.values]) {
      final statusChanged = watch.stored.status != status && watch.stored.status is! PullRequestWatchStatusMerged;
      if (!statusChanged && watch.stored.readinessGrant == grant && watch.stored.readinessHold == hold) {
        continue;
      }
      final saved = await _saveIfCurrent(
        runtime: runtime,
        watch: watch,
        stored: watch.stored.copyWith(
          status: statusChanged ? status : watch.stored.status,
          readinessGrant: grant,
          readinessHold: hold,
        ),
      );
      if (saved && statusChanged) changed.add(watch.sessionId);
    }
    _announce(sessionIds: changed);
  }

  /// Hands the watches of session [from] to [to], whose agent moved there;
  /// their stored records moved with it. Each gets a new [_Watch], so a
  /// report still waiting for [from] loses its claim; the next poll sends it
  /// to [to].
  void moveSession({required String from, required String to}) {
    var moved = false;
    for (final runtime in _runtimes.values) {
      final watch = runtime.watches.remove(from);
      if (watch == null) continue;
      runtime.watches[to] = _Watch(sessionId: to, stored: watch.stored, resumed: watch.resumed)
        ..autoMergeChoices = watch.autoMergeChoices
        // Kept across the move, so a PR already reminded is not reminded again
        // without new activity.
        ..remindedFor = watch.remindedFor;
      // The baseline stayed, so the PR's next poll sends that report again.
      if (watch.delivering) runtime.dirty = true;
      moved = true;
    }
    if (moved) _watchesChanged.add({from, to});
  }

  /// Announces every session with a stored watch, merged ones included, so
  /// the app's views follow the group being turned on or off.
  Future<void> announceAll() async =>
      _announce(sessionIds: {for (final (:sessionId, watch: _) in await _watches.loadAll()) sessionId});

  void _announce({required Set<String> sessionIds}) {
    if (sessionIds.isNotEmpty) _watchesChanged.add(sessionIds);
  }

  String _render({
    required _PullRequestRuntime runtime,
    required _Watch watch,
    required PullRequestSnapshot snapshot,
    required int? forcedHoldMinutes,
  }) => _reports.buildReport(
    target: runtime.target,
    snapshot: snapshot,
    baseline: watch.stored.baseline,
    forcedHoldMinutes: forcedHoldMinutes,
    autoMerge: _effectiveAutoMerge(runtime: runtime, watch: watch),
    readinessFailure: runtime.merge.retry,
    mergeAttempt: runtime.merge.mergeAttempt,
    retarget: runtime.merge.retarget,
    linkedWork: runtime.linkedWork,
    opening: watch.resumed ? PullRequestReportOpening.resumed : PullRequestReportOpening.ongoing,
  );

  /// Reads the linked work afresh, since a work-list edit changes nothing the poll would see.
  Future<PullRequestWatchDetail> _status({required _PullRequestRuntime runtime, required _Watch watch}) async {
    final linkedWork = await _linkedWork.openWorkLinking(target: runtime.target);
    final snapshot = runtime.snapshot;
    return PullRequestWatchDetail(
      target: runtime.target,
      ciHold: runtime.holdStartedAt != null,
      activityBuffered: runtime.dirty,
      sinceLastReport: _clock.now().difference(watch.stored.lastReportAt),
      consecutiveFailures: runtime.consecutiveFailures,
      ready: snapshot == null ? null : _readiness.hasReadyLabel(snapshot: snapshot),
      unmarkHolds: _merges.isHeld(state: runtime.merge, snapshot: snapshot),
      linkedWork: linkedWork,
      autoMerge: _effectiveAutoMerge(runtime: runtime, watch: watch),
      requiredReviewers: _requiredReviewers(runtime: runtime),
    );
  }

  /// The logins whose approval of the head [runtime]'s readiness waits for.
  List<String> _requiredReviewers({required _PullRequestRuntime runtime}) => _requiredReviewersOf(
    watchLists: [for (final watch in runtime.watches.values) watch.stored.requiredReviewers],
  );

  /// Every watch's own required reviewers, or the default for a watch
  /// without its own list; the default alone when the PR has no watch.
  List<String> _requiredReviewersOf({required List<List<String>?> watchLists}) => watchLists.isEmpty
      ? _config.requiredReviewers
      : {for (final list in watchLists) ...(list ?? _config.requiredReviewers)}.toList();

  /// A tool call changed the label, so the caller already knows that state.
  StoredPullRequestWatch _acknowledged({
    required StoredPullRequestWatch stored,
    required PullRequestSnapshot snapshot,
  }) => stored.copyWith(
    baseline: stored.baseline.copyWith(ready: _readiness.hasReadyLabel(snapshot: snapshot)),
    lastReportAt: _clock.now(),
  );

  PullRequestWatchStatus _mergedStatus({required _PullRequestRuntime runtime}) =>
      PullRequestWatchStatus.merged(mergedAt: _clock.now().millisecondsSinceEpoch, autoMerged: runtime.autoMerged);

  /// Auto-merge applies to the PR when any of its watches has it on, counting
  /// only sessions the host still serves: a session whose grant is off never
  /// merges through another session's watch of the same PR.
  bool _autoMerge({required _PullRequestRuntime runtime}) => runtime.watches.entries.any(
    (entry) => entry.value.stored.autoMerge && _host.serves(sessionId: entry.key),
  );

  /// Auto-merge as [watch]'s reports show it: the PR's, as [_autoMerge] has
  /// it, with the choice that decides it. That is [watch]'s own unless it is
  /// off and another served watch turns it on.
  PullRequestEffectiveAutoMerge _effectiveAutoMerge({required _PullRequestRuntime runtime, required _Watch watch}) {
    final own = watch.stored;
    if (own.autoMerge && _host.serves(sessionId: watch.sessionId)) {
      return PullRequestOwnAutoMerge(enabled: true, source: own.autoMergeSource);
    }
    for (final MapEntry(key: sessionId, value: other) in runtime.watches.entries) {
      if (sessionId != watch.sessionId && other.stored.autoMerge && _host.serves(sessionId: sessionId)) {
        return PullRequestOtherWatchAutoMerge(source: other.stored.autoMergeSource);
      }
    }
    return PullRequestOwnAutoMerge(enabled: false, source: own.autoMergeSource);
  }

  bool _isCurrent({required _PullRequestRuntime runtime, required _Watch watch}) =>
      identical(_runtimes[runtime.target.registryKey], runtime) && identical(runtime.watches[watch.sessionId], watch);

  _PullRequestRuntime _runtimeOf({required PullRequestTarget target}) => _runtimes.putIfAbsent(
    target.registryKey,
    () => _PullRequestRuntime(target: target, lastActivityAt: _clock.now()),
  );

  /// Runs [operation] after the PR's earlier ones, then stores the watches'
  /// new status.
  Future<T> _run<T>({required _PullRequestRuntime runtime, required Future<T> Function() operation}) {
    runtime.pendingOperations++;
    final result = runtime.queue.then((_) async {
      final value = await operation();
      await _syncStatuses(runtime: runtime);
      return value;
    });
    runtime.queue = result.then<void>((_) {}, onError: (Object _) {});
    return result.whenComplete(() {
      runtime.pendingOperations--;
      _dropIfUnused(runtime: runtime);
    });
  }

  /// Forgets a PR nobody watches once nothing is queued on it.
  void _dropIfUnused({required _PullRequestRuntime runtime}) {
    final key = runtime.target.registryKey;
    if (runtime.watches.isEmpty && runtime.pendingOperations == 0 && identical(_runtimes[key], runtime)) {
      _runtimes.remove(key);
      _snapshots.forget(target: runtime.target);
    }
  }
}

/// One watched PR, shared by every session that watches it.
class _PullRequestRuntime({required final PullRequestTarget target, required var DateTime lastActivityAt}) {
  /// By session id.
  final Map<String, _Watch> watches = {};

  /// The last successful poll; null after a restart until the first one.
  PullRequestSnapshot? snapshot;
  PullRequestMergeable? lastDefiniteMergeable;
  DateTime? lastPolledAt;
  int consecutiveFailures = 0;

  /// Activity is waiting for a report.
  bool dirty = false;

  /// The waiting report skips the quiet window and the CI hold.
  bool urgent = false;
  DateTime? holdStartedAt;
  String? ciFailureReportedSha;
  PullRequestMergeState merge = PullRequestMergeState.initial;

  /// The open work items linked to the PR when its last report was
  /// prepared, which held automatic readiness.
  List<PullRequestLinkedWork> linkedWork = const [];

  /// The settlement last emitted for the PR, and at which head.
  ({PullRequestSettlement outcome, String headSha})? settledAs;

  /// The bridge's own squash merge succeeded. Memory only: a restart before
  /// the next poll stores the merge shows it without the mark.
  bool autoMerged = false;

  Future<void> queue = Future<void>.value();
  int pendingOperations = 0;
}

/// The watch an Allow card was for, and its [_Watch.autoMergeChoices] then.
typedef _ShownAutoMerge = ({_Watch watch, int choices});

/// One session's watch of a [_PullRequestRuntime]'s PR.
///
/// [resumed] is true until the first report after a restart, which says it
/// covers the downtime.
class _Watch({
  required final String sessionId,
  required var StoredPullRequestWatch stored,
  required var bool resumed,
}) {
  /// A report is waiting for the session.
  bool delivering = false;

  /// The PR's last activity at the watch's last idle reminder, which the next
  /// one needs newer. Memory only: a restart may cost one extra reminder.
  DateTime? remindedFor;

  /// An idle reminder is waiting for the session. It never holds a report
  /// back: it can wait for the session's next idle for as long as the
  /// session stays busy.
  bool reminding = false;

  /// How many times auto-merge was set for this watch; an Allow card shown
  /// before a later setting is outdated.
  int autoMergeChoices = 0;
}
