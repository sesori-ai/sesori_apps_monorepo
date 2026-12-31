import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/regroup_hold.dart";
import "../session_detail/session_detail_presentation_scope.dart";
import "../session_list/session_list_headings.dart";
import "sesori_agent_parts.dart";
import "sesori_ai_sheet.dart";
import "sesori_collapsible_markdown.dart";
import "sesori_pull_requests_view.dart";
import "sesori_status_view.dart";
import "sesori_work_sections.dart";

/// An agent's page, read-only but for Stop, Pause and Resume, cancelling its
/// wake-ups and removing its worktrees: its work, wake-ups, the pull requests
/// it watches and its worktrees, and its skills. The chip under its name opens
/// the AI sheet, which picks its harness, model, effort and account; its ⋯
/// menu opens the agent's session. A pull request opens the same detail
/// card as on Sesori's PRs tab, through the [SesoriPullRequestsCubit] above.
class const SesoriAgentView({
  super.key,
  required final AgentDetailCubit Function() createCubit,

  /// The agent's name while its page loads, when the opener knows it.
  required final String? name,

  /// Opens a pull request the agent watches, from its card.
  required final ExternalLinkOpener openExternalLink,

  /// Opens the agent's session, from the ⋯ menu.
  required final SessionDetailSessionOpener openSession,

  /// The agent's AI sheet write queue, which outlives every sheet.
  required final SesoriAiWrites aiWrites,

  /// Lists the models harness `pluginId` offers in project `projectId`, as
  /// the composer's picker lists them, or null when they cannot load.
  required final Future<List<ProviderInfo>?> Function({required String projectId, required String pluginId}) loadModels,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: _AgentPage(
      name: name,
      openExternalLink: openExternalLink,
      openSession: openSession,
      aiWrites: aiWrites,
      loadModels: loadModels,
    ),
  );
}

enum _AgentTab() {
  work,
  skills,
}

class const _AgentPage({
  required final String? name,
  required final ExternalLinkOpener openExternalLink,
  required final SessionDetailSessionOpener openSession,
  required final SesoriAiWrites aiWrites,
  required final Future<List<ProviderInfo>?> Function({required String projectId, required String pluginId}) loadModels,
}) extends StatefulWidget {
  @override
  State<_AgentPage> createState() => _AgentPageState();
}

class _AgentPageState() extends State<_AgentPage> {
  _AgentTab _tab = _AgentTab.work;

  /// Set from an AI chip tap until the sheet it opened is dismissed, so a
  /// tap meanwhile opens no second sheet.
  bool _aiShowing = false;

  /// A pull to refresh that fails while the page shows says so, and why.
  Future<void> _refresh() async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final title = switch (await context.read<AgentDetailCubit>().refresh()) {
      AgentDetailRefresh.refreshed => null,
      AgentDetailRefresh.failed => loc.sesoriAgentRefreshFailed,
      AgentDetailRefresh.pullRequestsFailed => loc.sesoriPullRequestsRefreshFailed,
    };
    if (title == null) return;
    presenter.show(
      title: title,
      content: PregoPopupAlertContent(message: loc.sesoriRefreshFailedReason),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  Future<void> _stop() async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final failed = context.loc.sesoriAgentStopFailed;
    if (await context.read<AgentDetailCubit>().stop()) return;
    presenter.show(title: failed, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  Future<void> _setPaused({required bool paused}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final title = switch (await context.read<AgentDetailCubit>().setPaused(paused: paused)) {
      AgentPauseOutcome.done => null,
      AgentPauseOutcome.failed => paused ? loc.sesoriAgentPauseFailed : loc.sesoriAgentResumeFailed,
      AgentPauseOutcome.olderBridge => loc.sesoriAgentPauseOlderBridge,
    };
    if (title == null) return;
    presenter.show(title: title, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  /// Opens the AI sheet, or says why a retired agent or an older bridge
  /// changes nothing.
  void _tapAi({required AgentDetailLoaded page}) {
    final loc = context.loc;
    final reason = switch (page) {
      AgentDetailLoaded(agent: SesoriAgentSummary(retiredAt: _?)) => loc.sesoriAiAgentRetired,
      // A bridge that cannot set the model can change nothing the sheet offers.
      AgentDetailLoaded(canSetModel: false) => loc.sesoriAiOlderBridge,
      _ => null,
    };
    if (reason != null) {
      return PregoPopupAlertPresenter.of(
        context,
      ).show(title: reason, variant: PregoPopupAlertsNotificationsVariant.error);
    }
    unawaited(_openAi(page: page));
  }

  /// Opens the AI sheet, the agent's harness, model, effort and account
  /// picked together, once what the agent runs on is read; or says it could
  /// not be read. Nothing shows once the page is no longer on top, such as
  /// after its session opened over it during the read.
  Future<void> _openAi({required AgentDetailLoaded page}) async {
    if (_aiShowing) return;
    _aiShowing = true;
    try {
      final presenter = PregoPopupAlertPresenter.of(context);
      final failed = context.loc.sesoriAiLoadFailed;
      final cubit = context.read<AgentDetailCubit>();
      final projectId = page.projectId;
      final shown = await cubit.readAi();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (shown == null) {
        return presenter.show(title: failed, variant: PregoPopupAlertsNotificationsVariant.error);
      }
      await showSesoriAiSheet(
        context: context,
        name: page.agent.name,
        harnesses: page.harnesses,
        opened: shown,
        // Follows the agent while the sheet is open: a turn may start meanwhile.
        busy: cubit.stream
            .map((state) => state is AgentDetailLoaded && state.activity is! SesoriAgentIdle)
            .shareValueSeeded(switch (cubit.state) {
              AgentDetailLoaded(:final activity) => activity is! SesoriAgentIdle,
              AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() => false,
            }),
        loadModels: ({required pluginId}) => widget.loadModels(projectId: projectId, pluginId: pluginId),
        accountsOf: ({required pluginId}) => page.accounts[pluginId] ?? const [],
        // A bridge that cannot move the agent lists no harnesses.
        canSwitch: page.harnesses.isNotEmpty,
        writes: widget.aiWrites,
      );
    } finally {
      _aiShowing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.read<AgentDetailCubit>();
    final state = context.watch<AgentDetailCubit>().state;
    // The bar's second line would cut the state short at large text, so there
    // it opens the page instead.
    final stateInPage = MediaQuery.textScalerOf(context).scale(10) > 13;
    return PregoGlassScaffold(
      title: switch (state) {
        AgentDetailLoaded(:final agent) => agent.name,
        AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() => widget.name ?? loc.sesoriAgents,
      },
      titleLeading: switch (state) {
        AgentDetailLoaded(:final agent, :final activity) => sesoriAgentDot(
          state: SesoriAgentState.ofAgent(agent: agent, activity: activity),
          colors: context.prego.colors,
        ),
        AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() => null,
      },
      titleKeptSuffix: null,
      titleMode: PregoTopNavigationTitleMode.inline,
      subtitleText: switch (state) {
        AgentDetailLoaded() when stateInPage => null,
        AgentDetailLoaded(:final agent, :final activity) => [
          ...sesoriAgentStateParts(context: context, agent: agent, activity: activity),
          // The one line has little room; the AI chip below names the harness too.
          if (!SesoriAgentState.ofAgent(agent: agent, activity: activity).isOutage)
            PregoBrandLogo.displayNameFor(agent.pluginId),
        ].join(" · "),
        AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() => null,
      },
      actions: switch (state) {
        AgentDetailLoaded(:final agent, :final activity) => [
          if (agent.retiredAt == null) ...[
            if (activity is! SesoriAgentIdle)
              PregoButtonsIconGlass(
                icon: TablerRegular.player_stop,
                semanticLabel: loc.sesoriAgentStop,
                onPressed: () => unawaited(_stop()),
              ),
            if (agent.pause == null)
              PregoButtonsIconGlass(
                icon: TablerRegular.player_pause,
                semanticLabel: loc.sesoriAgentPause,
                onPressed: () => unawaited(_setPaused(paused: true)),
              )
            else
              PregoButtonsIconGlass(
                icon: TablerRegular.player_play,
                semanticLabel: loc.sesoriAgentResume,
                onPressed: () => unawaited(_setPaused(paused: false)),
              ),
          ],
        ],
        AgentDetailLoading() || AgentDetailLoadFailed() || AgentDetailMissing() => null,
      },
      onRefresh: _refresh,
      slivers: switch (state) {
        AgentDetailLoading() => const [
          SliverFillRemaining(hasScrollBody: false, child: Center(child: PregoActivityIndicator(color: null))),
        ],
        final AgentDetailLoaded page => [
          if (stateInPage)
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, 0),
              sliver: SliverToBoxAdapter(
                child: PregoAnimatedSize(
                  duration: pregoAnimatedListItemDuration,
                  alignment: AlignmentDirectional.topStart,
                  child: Text(
                    sesoriAgentStateParts(context: context, agent: page.agent, activity: page.activity).join(" · "),
                    key: const Key("sesori-agent-state"),
                    style: context.prego.textTheme.textSm.medium.copyWith(color: context.prego.colors.textTertiary),
                  ),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, 0),
            sliver: SliverToBoxAdapter(
              child: Wrap(
                spacing: PregoSpacing.md,
                runSpacing: PregoSpacing.md,
                children: [
                  PregoComposerChip(
                    key: const Key("sesori-agent-ai-chip"),
                    icon: TablerRegular.cpu,
                    label: sesoriAiText(
                      loc: loc,
                      pluginId: page.agent.pluginId,
                      ai: page.ai,
                      account: page.account,
                    ),
                    showLabel: true,
                    isWarning: false,
                    surfaceStyle: PregoComposerSurfaceStyle.subtle,
                    onPressed: () => _tapAi(page: page),
                  ),
                  PregoComposerChip(
                    key: const Key("sesori-agent-open-chat"),
                    icon: TablerRegular.message_circle,
                    label: loc.sesoriTodoOpenChat,
                    showLabel: true,
                    isWarning: false,
                    surfaceStyle: PregoComposerSurfaceStyle.subtle,
                    onPressed: () => widget.openSession(
                      projectId: page.projectId,
                      sessionId: page.agent.sessionId,
                      sessionTitle: page.agent.name,
                      readOnly: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, 0),
            sliver: SliverToBoxAdapter(
              child: GlassSegmentedControl(
                segments: [
                  GlassSegment(label: loc.sesoriAgentTabWork),
                  GlassSegment(label: loc.sesoriAgentTabSkills),
                ],
                selectedIndex: _tab.index,
                onSegmentSelected: (index) => setState(() => _tab = _AgentTab.values[index]),
                // Its labels are 13 px in 2 px of padding; large text outgrows the usual 32.
                height: math.max(
                  32,
                  MediaQuery.textScalerOf(context).lineHeightOf(style: const TextStyle(fontSize: 13)) + 4,
                ),
                useOwnLayer: true,
              ),
            ),
          ),
          SesoriSliverFadeIn(
            key: ValueKey(_tab),
            sliver: SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                PregoSpacing.xl,
                PregoSpacing.lg,
                PregoSpacing.xl,
                PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(
                child: switch (_tab) {
                  _AgentTab.work => _WorkTab(loaded: state, openExternalLink: widget.openExternalLink),
                  _AgentTab.skills => _SkillsTab(loaded: state, openExternalLink: widget.openExternalLink),
                },
              ),
            ),
          ),
        ],
        AgentDetailLoadFailed() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: SesoriStatusView(
              leading: null,
              title: loc.sesoriAgentLoadFailed,
              body: null,
              actions: [
                PregoButtonsSolid(
                  label: loc.sesoriRetry,
                  hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                  size: PregoButtonsSolidSize.md,
                  onPressed: () => unawaited(cubit.refresh()),
                ),
              ],
            ),
          ),
        ],
        AgentDetailMissing() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: SesoriStatusView(
              leading: null,
              title: loc.sesoriAgentMissing,
              body: loc.sesoriAgentMissingBody,
              actions: const [],
            ),
          ),
        ],
      },
    );
  }
}

// Work.

class const _WorkTab({required final AgentDetailLoaded loaded, required final ExternalLinkOpener openExternalLink})
    extends StatefulWidget {
  @override
  State<_WorkTab> createState() => _WorkTabState();
}

class _WorkTabState() extends State<_WorkTab> with RegroupHold<_WorkTab> {
  /// The pull requests' sections as this tab last showed them, so a watch
  /// changing never moves a row under the user's finger.
  List<SesoriPullRequestSection>? _shownPullRequests;

  /// The open and blocked cards as this tab last showed them.
  SesoriShownWork? _shownWork;

  @override
  void regroup() {
    _shownPullRequests = null;
    _shownWork = null;
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final AgentDetailLoaded(
      :openItems,
      :blockedItems,
      :doneItems,
      :wakeUps,
      :recurring,
      :pullRequests,
      :worktrees,
    ) = widget.loaded;
    // Arranged even when nothing shows, so pull requests that come back
    // join their groups afresh rather than where they last were.
    final sections = sesoriPullRequestSections(pullRequests: pullRequests, shown: _shownPullRequests);
    _shownPullRequests = sections;
    final (:open, :blocked, :shown) = sesoriArrangeWork(
      openItems: openItems,
      blockedItems: blockedItems,
      shown: _shownWork,
    );
    _shownWork = shown;
    noteMisgrouped(
      misgrouped:
          sesoriPullRequestsMisgrouped(sections: sections) || sesoriWorkMisgrouped(open: open, blocked: blocked),
    );
    if (open.isEmpty &&
        blocked.isEmpty &&
        doneItems.isEmpty &&
        wakeUps.isEmpty &&
        recurring.isEmpty &&
        pullRequests.isEmpty &&
        worktrees.isEmpty) {
      return _EmptyNote(text: loc.sesoriWorkEmpty);
    }
    final openPullRequests = [
      for (final (:group, rows: grouped) in sections)
        if (group != SesoriPullRequestGroup.merged) ...grouped,
    ];
    final mergedPullRequests = [
      for (final (:group, rows: grouped) in sections)
        if (group == SesoriPullRequestGroup.merged) ...grouped,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SesoriActiveWorkSections(open: open, blocked: blocked),
        _WakeUpSection(wakeUps: wakeUps, isFirst: open.isEmpty && blocked.isEmpty),
        if (recurring.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriWorkRecurring,
            isFirst: open.isEmpty && blocked.isEmpty && wakeUps.isEmpty,
            action: null,
            accent: null,
          ),
          PregoGroupedRows(
            children: [
              for (final duty in recurring)
                PregoGroupedRow(
                  iconDot: null,
                  key: Key("sesori-agent-duty-${duty.id}"),
                  icon: sesoriDutyIcon(cadence: duty.cadence),
                  title: Text(duty.name),
                  subtitle: SesoriDutySubtitle(
                    text: [
                      sesoriDutyCadenceText(loc: loc, duty: duty),
                      if (!duty.enabled)
                        loc.sesoriDutyOff
                      // A one-off's cadence already is its time; an unknown one has none to trust.
                      else if ((duty.nextDueAt, _runOf(duty: duty)) case (final next?, _DutyRun.repeats))
                        loc.sesoriDutyNext(sesoriWhenText(context: context, ms: next)),
                    ].join(" · "),
                    duty: duty,
                  ),
                ),
            ],
          ),
        ],
        if (openPullRequests.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriPullRequests,
            isFirst: open.isEmpty && blocked.isEmpty && wakeUps.isEmpty && recurring.isEmpty,
            action: null,
            accent: null,
          ),
          SesoriPullRequestRows(
            pullRequests: openPullRequests,
            showsOwner: false,
            openExternalLink: widget.openExternalLink,
          ),
        ],
        if (mergedPullRequests.isNotEmpty)
          SesoriMergedPullRequests(
            merged: mergedPullRequests,
            isFirst:
                open.isEmpty && blocked.isEmpty && wakeUps.isEmpty && recurring.isEmpty && openPullRequests.isEmpty,
            showsOwner: false,
            openExternalLink: widget.openExternalLink,
          ),
        if (doneItems.isNotEmpty)
          SesoriDoneWorkSection(
            doneItems: doneItems,
            isFirst: open.isEmpty && blocked.isEmpty && wakeUps.isEmpty && recurring.isEmpty && pullRequests.isEmpty,
            // With nothing going on, what the agent finished is what the page is about.
            // A switched-off duty is listed, but not going on.
            startsUnfolded:
                open.isEmpty &&
                blocked.isEmpty &&
                wakeUps.isEmpty &&
                recurring.every((duty) => !duty.enabled) &&
                openPullRequests.isEmpty,
          ),
        // Last, since the worktrees load after the page shows: nothing above
        // them moves when they arrive.
        _WorktreeSection(
          worktrees: worktrees,
          isFirst:
              open.isEmpty &&
              blocked.isEmpty &&
              wakeUps.isEmpty &&
              recurring.isEmpty &&
              pullRequests.isEmpty &&
              doneItems.isEmpty,
        ),
      ],
    );
  }
}

/// The worktrees the agent made with `create_worktree`, shown only while it
/// has some: each one's branch, what the bridge's cleanup would do with it,
/// and its folder, with a Remove that applies the cleanup's rule. A refused
/// remove says why, a failed one says so, and a removed row closes.
class const _WorktreeSection({required final List<SesoriAgentWorktree> worktrees, required final bool isFirst})
    extends StatefulWidget {
  @override
  State<_WorktreeSection> createState() => _WorktreeSectionState();
}

class _WorktreeSectionState() extends State<_WorktreeSection> {
  /// The worktrees whose remove is on its way, which show a spinner.
  final Set<String> _removing = {};

  Future<void> _remove({required String worktreeId}) async {
    // The spinner already answers a second tap.
    if (!_removing.add(worktreeId)) return;
    setState(() {});
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final outcome = await context.read<AgentDetailCubit>().removeWorktree(worktreeId: worktreeId);
    if (mounted) setState(() => _removing.remove(worktreeId));
    switch (outcome) {
      case AgentWorktreeRemoveAnswered(verdict: SesoriAgentWorktreeVerdict.removable):
        presenter.show(title: loc.sesoriWorktreeRemoved, variant: PregoPopupAlertsNotificationsVariant.success);
      case AgentWorktreeRemoveAnswered(verdict: SesoriAgentWorktreeVerdict.folderGone):
        presenter.show(title: loc.sesoriWorktreeForgotten, variant: PregoPopupAlertsNotificationsVariant.success);
      case AgentWorktreeRemoveAnswered(:final verdict):
        presenter.show(
          title: loc.sesoriWorktreeKeptTitle,
          content: PregoPopupAlertContent(
            message: _keptReasonText(loc: loc, verdict: verdict),
          ),
          variant: PregoPopupAlertsNotificationsVariant.error,
        );
      case AgentWorktreeRemoveFailed():
        presenter.show(title: loc.sesoriWorktreeRemoveFailed, variant: PregoPopupAlertsNotificationsVariant.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final worktrees = widget.worktrees;
    return PregoAnimatedSize(
      duration: pregoAnimatedListItemDuration,
      alignment: Alignment.topCenter,
      child: worktrees.isEmpty
          ? const SizedBox(width: double.infinity)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SessionListHeading(heading: loc.sesoriWorktrees, isFirst: widget.isFirst, action: null, accent: null),
                PregoGroupedRows(
                  children: [
                    PregoAnimatedList<SesoriAgentWorktree>(
                      items: worktrees,
                      itemKey: (worktree) => ValueKey(worktree.id),
                      itemBuilder: (context, index, worktree) => PregoGroupedRowPosition(
                        isLast: index == worktrees.length - 1,
                        child: PregoGroupedRow(
                          iconDot: null,
                          key: Key("sesori-agent-worktree-${worktree.id}"),
                          icon: TablerRegular.git_fork,
                          busy: _removing.contains(worktree.id),
                          title: Text(worktree.branch),
                          subtitle: Text("${_verdictText(loc: loc, verdict: worktree.verdict)}\n${worktree.path}"),
                          trailing: PregoButtonsSolid(
                            key: Key("sesori-agent-worktree-remove-${worktree.id}"),
                            label: loc.sesoriWorktreeRemove,
                            hierarchy: PregoButtonsSolidHierarchy.secondary,
                            size: PregoButtonsSolidSize.xs,
                            onPressed: () => unawaited(_remove(worktreeId: worktree.id)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// What the bridge's cleanup would do with a worktree, in `list_worktrees`'
/// words.
String _verdictText({required AppLocalizations loc, required SesoriAgentWorktreeVerdict verdict}) => switch (verdict) {
  SesoriAgentWorktreeVerdict.removable => loc.sesoriWorktreeRemovable,
  SesoriAgentWorktreeVerdict.folderGone => loc.sesoriWorktreeFolderGone,
  SesoriAgentWorktreeVerdict.outsideRoot ||
  SesoriAgentWorktreeVerdict.otherAgentInside ||
  SesoriAgentWorktreeVerdict.agentPaused ||
  SesoriAgentWorktreeVerdict.agentRunning ||
  SesoriAgentWorktreeVerdict.agentHasOpenWork ||
  SesoriAgentWorktreeVerdict.uncommittedChanges ||
  SesoriAgentWorktreeVerdict.ownEnvFiles ||
  SesoriAgentWorktreeVerdict.commitsOnNoBranch ||
  SesoriAgentWorktreeVerdict.noPullRequest ||
  SesoriAgentWorktreeVerdict.pullRequestOpen ||
  SesoriAgentWorktreeVerdict.pullRequestClosed ||
  SesoriAgentWorktreeVerdict.commitsAfterMerge ||
  SesoriAgentWorktreeVerdict.pullRequestUnchecked ||
  SesoriAgentWorktreeVerdict.removalFailed ||
  SesoriAgentWorktreeVerdict.unknown => loc.sesoriWorktreeKept(_keptReasonText(loc: loc, verdict: verdict)),
};

/// Why the cleanup keeps a worktree.
String _keptReasonText({required AppLocalizations loc, required SesoriAgentWorktreeVerdict verdict}) =>
    switch (verdict) {
      SesoriAgentWorktreeVerdict.outsideRoot => loc.sesoriWorktreeReasonOutsideRoot,
      SesoriAgentWorktreeVerdict.otherAgentInside => loc.sesoriWorktreeReasonOtherAgentInside,
      SesoriAgentWorktreeVerdict.agentPaused => loc.sesoriWorktreeReasonAgentPaused,
      SesoriAgentWorktreeVerdict.agentRunning => loc.sesoriWorktreeReasonAgentRunning,
      SesoriAgentWorktreeVerdict.agentHasOpenWork => loc.sesoriWorktreeReasonAgentHasOpenWork,
      SesoriAgentWorktreeVerdict.uncommittedChanges => loc.sesoriWorktreeReasonUncommittedChanges,
      SesoriAgentWorktreeVerdict.ownEnvFiles => loc.sesoriWorktreeReasonOwnEnvFiles,
      SesoriAgentWorktreeVerdict.commitsOnNoBranch => loc.sesoriWorktreeReasonCommitsOnNoBranch,
      SesoriAgentWorktreeVerdict.noPullRequest => loc.sesoriWorktreeReasonNoPullRequest,
      SesoriAgentWorktreeVerdict.pullRequestOpen => loc.sesoriWorktreeReasonPullRequestOpen,
      SesoriAgentWorktreeVerdict.pullRequestClosed => loc.sesoriWorktreeReasonPullRequestClosed,
      SesoriAgentWorktreeVerdict.commitsAfterMerge => loc.sesoriWorktreeReasonCommitsAfterMerge,
      SesoriAgentWorktreeVerdict.pullRequestUnchecked => loc.sesoriWorktreeReasonPullRequestUnchecked,
      SesoriAgentWorktreeVerdict.removalFailed => loc.sesoriWorktreeReasonRemovalFailed,
      // Removable and gone are never kept; an unknown verdict is a newer bridge's.
      SesoriAgentWorktreeVerdict.removable ||
      SesoriAgentWorktreeVerdict.folderGone ||
      SesoriAgentWorktreeVerdict.unknown => loc.sesoriWorktreeReasonUnknown,
    };

/// How a duty runs, for its row's icon and "next" line.
enum _DutyRun() {
  /// On a repeating schedule, with a next time worth showing.
  repeats,

  /// A script checked on an interval.
  script,

  /// Once, then gone.
  once,

  /// A cadence or schedule this app doesn't know.
  unknown,
}

_DutyRun _runOf({required SesoriCalendarDuty duty}) => switch (duty.cadence) {
  SesoriDutyCadenceScheduled(:final schedule) => switch (schedule) {
    TaskScheduleDaily() ||
    TaskScheduleWeekdays() ||
    TaskScheduleWeekly() ||
    TaskScheduleEveryHours() => _DutyRun.repeats,
    TaskScheduleOnce() => _DutyRun.once,
    TaskScheduleUnknown() => _DutyRun.unknown,
  },
  SesoriDutyCadenceScript() => _DutyRun.script,
  SesoriDutyCadenceUnknown() => _DutyRun.unknown,
};

/// The agent's wake-ups, soonest first: when each fires next, whether it
/// repeats or runs a command, and its Cancel. A cancel that fails says so.
/// A cancelled row closes while the rows below rise into its place, and the
/// section closes with its last row; both happen at once under reduced motion.
class const _WakeUpSection({required final List<SessionWakeUp> wakeUps, required final bool isFirst})
    extends StatelessWidget {
  Future<void> _cancel({required BuildContext context, required String wakeUpId}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final failed = context.loc.sessionWakeUpCancelFailed;
    if (await context.read<AgentDetailCubit>().cancelWakeUp(wakeUpId: wakeUpId)) return;
    presenter.show(title: failed, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return PregoAnimatedSize(
      duration: pregoAnimatedListItemDuration,
      alignment: Alignment.topCenter,
      child: wakeUps.isEmpty
          ? const SizedBox(width: double.infinity)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SessionListHeading(heading: loc.sessionWakeUpsTitle, isFirst: isFirst, action: null, accent: null),
                PregoGroupedRows(
                  children: [
                    PregoAnimatedList<SessionWakeUp>(
                      items: wakeUps,
                      itemKey: (wakeUp) => ValueKey(wakeUp.id),
                      itemBuilder: (context, index, wakeUp) => PregoGroupedRowPosition(
                        isLast: index == wakeUps.length - 1,
                        child: PregoGroupedRow(
                          iconDot: null,
                          key: Key("sesori-agent-wake-up-${wakeUp.id}"),
                          icon: wakeUp.repeats ? TablerRegular.repeat : TablerRegular.alarm,
                          title: Text(wakeUp.label),
                          subtitle: Text(
                            [
                              sesoriWhenText(context: context, ms: wakeUp.nextDueAt),
                              if (wakeUp.repeats) loc.sessionWakeUpRepeats,
                              if (wakeUp.runsCommand) loc.sessionWakeUpRunsCommand,
                            ].join(" · "),
                          ),
                          trailing: PregoButtonsSolid(
                            key: Key("sesori-agent-wake-up-cancel-${wakeUp.id}"),
                            label: loc.sessionWakeUpCancel,
                            hierarchy: PregoButtonsSolidHierarchy.secondary,
                            size: PregoButtonsSolidSize.xs,
                            onPressed: () => unawaited(_cancel(context: context, wakeUpId: wakeUp.id)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

// Skills.

class const _SkillsTab({required final AgentDetailLoaded loaded, required final ExternalLinkOpener openExternalLink})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final AgentDetailLoaded(:agent, skills: SesoriAgentSkills(:instructions, :own, :shared)) = loaded;
    if (instructions == null && own.isEmpty && shared.isEmpty) {
      return _EmptyNote(text: loc.sesoriSkillsEmpty(agent.name));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (instructions != null) ...[
          SessionListHeading(heading: loc.sesoriSkillsInstructions, isFirst: true, action: null, accent: null),
          Container(
            padding: const EdgeInsets.all(PregoSpacing.xl),
            decoration: BoxDecoration(
              color: prego.colors.bgSurface3,
              borderRadius: BorderRadius.circular(PregoRadius.x2l),
              border: Border.all(color: prego.colors.borderSecondary),
            ),
            child: SesoriCollapsibleMarkdown(
              key: const ValueKey("sesori-agent-instructions"),
              data: instructions,
              fadeColor: prego.colors.bgSurface3,
              openExternalLink: openExternalLink,
            ),
          ),
        ],
        if (own.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriSkillsOwn(agent.name),
            isFirst: instructions == null,
            action: null,
            accent: null,
          ),
          _SkillRows(
            openExternalLink: openExternalLink,
            skills: own,
            subtitle: (skill) => _ownSkillNote(context: context, agent: agent, skill: skill),
          ),
        ],
        if (shared.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriSkillsShared,
            isFirst: instructions == null && own.isEmpty,
            action: null,
            accent: null,
          ),
          _SkillRows(openExternalLink: openExternalLink, skills: shared, subtitle: (skill) => skill.description),
        ],
      ],
    );
  }
}

/// Where one of an agent's own skills came from: that the agent wrote it,
/// that other agents load it too, or else what it is for.
String _ownSkillNote({
  required BuildContext context,
  required SesoriAgentSummary agent,
  required SesoriSkill skill,
}) {
  final loc = context.loc;
  if (skill.audience case SesoriSkillAudienceAgents(:final agentIds) when agentIds.length > 1) {
    return loc.sesoriSkillSharedWith(agentIds.length - 1);
  }
  return skill.learnedByAgentId == agent.id
      ? loc.sesoriSkillLearned(context.formatTimestamp(skill.createdAt))
      : skill.description;
}

class const _SkillRows({
  required final ExternalLinkOpener openExternalLink,
  required final List<SesoriSkill> skills,
  required final String Function(SesoriSkill skill) subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoGroupedRows(
    children: [
      for (final skill in skills)
        PregoGroupedRow(
          iconDot: null,
          key: Key("sesori-agent-skill-${skill.id}"),
          selectableText: true,
          title: Text(skill.name),
          subtitle: Text(subtitle(skill), maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const Icon(TablerRegular.chevron_right),
          onTap: () => unawaited(
            showPregoBottomSheet<void>(
              context: context,
              title: skill.name,
              // Tapping the skill already asked to see it, so the sheet shows
              // it whole rather than behind another "Show all" fold.
              builder: (_) => SesoriAgentMarkdown(data: skill.text, openExternalLink: openExternalLink),
            ),
          ),
        ),
    ],
  );
}

class const _EmptyNote({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: PregoSpacing.x3l),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: context.prego.textTheme.textSm.regular.copyWith(color: context.prego.colors.textSecondary),
    ),
  );
}
