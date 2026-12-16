import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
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
import "sesori_agent_account_sheet.dart";
import "sesori_agent_harness_sheet.dart";
import "sesori_agent_model_sheet.dart";
import "sesori_agent_parts.dart";
import "sesori_collapsible_markdown.dart";
import "sesori_pull_requests_view.dart";
import "sesori_status_view.dart";
import "sesori_work_sections.dart";

/// An agent's page, read-only but for Stop, Pause and Resume, cancelling its
/// wake-ups and removing its worktrees: its work, wake-ups, the pull requests
/// it watches and its worktrees, and its skills. Its ⋯ menu opens the agent's session, sets its model and effort,
/// and moves it to another harness. A pull request opens the same detail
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
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: _AgentPage(name: name, openExternalLink: openExternalLink, openSession: openSession),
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
}) extends StatefulWidget {
  @override
  State<_AgentPage> createState() => _AgentPageState();
}

class _AgentPageState() extends State<_AgentPage> {
  _AgentTab _tab = _AgentTab.work;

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

  /// Opens the composer's model picker for the agent, and sets the model
  /// and effort picked there.
  Future<void> _pickModel({required String pluginId, required AgentModel? current}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final cubit = context.read<AgentDetailCubit>();
    final picked = await showSesoriAgentModelSheet(
      context: context,
      loadModels: () => cubit.loadModels(pluginId: pluginId),
      selected: current,
    );
    // An explicit pick is stored even when it matches the shown model, which
    // Sesori may have changed meanwhile.
    if (picked == null) return;
    if (await cubit.setModel(model: picked)) {
      presenter.show(
        title: loc.sesoriAgentModelSet(sesoriAgentModelText(model: picked)),
        variant: PregoPopupAlertsNotificationsVariant.success,
      );
      return;
    }
    presenter.show(title: loc.sesoriAgentModelSetFailed, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  Future<void> _switchAccount({
    required SesoriAgentSummary agent,
    required HarnessAccountSummary? account,
    required List<HarnessAccountSummary> accounts,
    required String? computerAccountEmail,
  }) => switchSesoriAccount(
    context: context,
    name: agent.name,
    pluginId: agent.pluginId,
    accounts: accounts,
    computerAccountEmail: computerAccountEmail,
    currentAccountId: account?.id,
    setAccount: context.read<AgentDetailCubit>().setAccount,
  );

  /// Moves the agent to the harness picked from [harnesses], on the model
  /// picked next, or that harness's default when none is, once the user
  /// confirms.
  Future<void> _moveHarness({required SesoriAgentSummary agent, required List<SesoriEligibleHarness> harnesses}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    final cubit = context.read<AgentDetailCubit>();
    final harness = await showSesoriAgentHarnessSheet(context: context, name: agent.name, harnesses: harnesses);
    if (harness == null || !mounted) return;
    final model = await showSesoriAgentModelSheet(
      context: context,
      loadModels: () => cubit.loadModels(pluginId: harness.pluginId),
      selected: null,
    );
    if (!mounted) return;
    final confirmed = await showSesoriAgentMoveDialog(
      context: context,
      name: agent.name,
      harness: harness.name,
      model: model == null ? loc.sesoriAgentModelDefault : sesoriAgentModelText(model: model),
      busy: switch (cubit.state) {
        AgentDetailLoaded(:final activity) => activity is! SesoriAgentIdle,
        _ => false,
      },
    );
    if (confirmed != true) return;
    if (await cubit.setHarness(pluginId: harness.pluginId, model: model)) {
      presenter.show(
        title: loc.sesoriAgentMoved(agent.name, harness.name),
        variant: PregoPopupAlertsNotificationsVariant.success,
      );
      return;
    }
    presenter.show(title: loc.sesoriAgentMoveFailed, variant: PregoPopupAlertsNotificationsVariant.error);
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.read<AgentDetailCubit>();
    final state = context.watch<AgentDetailCubit>().state;
    return PregoGlassScaffold(
      title: switch (state) {
        AgentDetailLoaded(:final agent) => agent.name,
        _ => widget.name ?? loc.sesoriAgents,
      },
      titleKeptSuffix: null,
      titleMode: PregoTopNavigationTitleMode.inline,
      subtitleText: switch (state) {
        AgentDetailLoaded(:final agent, :final account, :final activity) => [
          switch (account) {
            final account? => loc.harnessAccountName(PregoBrandLogo.displayNameFor(agent.pluginId), account.label),
            null => PregoBrandLogo.displayNameFor(agent.pluginId),
          },
          sesoriAgentStateText(loc: loc, agent: agent, activity: activity),
        ].join(" · "),
        _ => null,
      },
      actions: switch (state) {
        AgentDetailLoaded(
          :final agent,
          :final activity,
          :final projectId,
          :final model,
          :final canSetModel,
          :final account,
          :final accounts,
          :final computerAccountEmail,
          :final harnesses,
        ) =>
          [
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
            PregoAnchorMenu(
              key: const Key("sesori-agent-menu"),
              flat: true,
              placement: PregoMenuPlacement.belowRightAligned,
              entriesBuilder: () => [
                PregoMenuItem(
                  key: const Key("sesori-agent-open-session"),
                  title: loc.sesoriAgentOpenSession,
                  subtitle: null,
                  isSelected: false,
                  isEnabled: true,
                  leadingIcon: TablerRegular.message_circle,
                  shortcutLabel: null,
                  onTap: () => widget.openSession(
                    projectId: projectId,
                    sessionId: agent.sessionId,
                    sessionTitle: agent.name,
                    readOnly: false,
                  ),
                ),
                if (canSetModel && agent.retiredAt == null)
                  PregoMenuItem(
                    key: const Key("sesori-agent-model"),
                    title: loc.sesoriAgentModel,
                    subtitle: model == null ? loc.sesoriAgentModelDefault : sesoriAgentModelText(model: model),
                    isSelected: false,
                    isEnabled: true,
                    leadingIcon: TablerRegular.cpu,
                    shortcutLabel: null,
                    onTap: () => unawaited(_pickModel(pluginId: agent.pluginId, current: model)),
                  ),
                if (accounts.isNotEmpty && agent.retiredAt == null)
                  PregoMenuItem(
                    key: const Key("sesori-agent-account"),
                    title: loc.sesoriAgentAccount,
                    subtitle: sesoriAccountText(loc: loc, pluginId: agent.pluginId, account: account),
                    isSelected: false,
                    isEnabled: true,
                    leadingIcon: TablerRegular.user_circle,
                    shortcutLabel: null,
                    onTap: () => unawaited(
                      _switchAccount(
                        agent: agent,
                        account: account,
                        accounts: accounts,
                        computerAccountEmail: computerAccountEmail,
                      ),
                    ),
                  ),
                if (agent.retiredAt == null && harnesses.any((harness) => harness.pluginId != agent.pluginId))
                  PregoMenuItem(
                    key: const Key("sesori-agent-harness"),
                    title: loc.sesoriAgentHarness,
                    subtitle: PregoBrandLogo.displayNameFor(agent.pluginId),
                    isSelected: false,
                    isEnabled: true,
                    leadingIcon: TablerRegular.arrows_exchange,
                    shortcutLabel: null,
                    onTap: () => unawaited(
                      _moveHarness(
                        agent: agent,
                        harnesses: [
                          for (final harness in harnesses)
                            if (harness.pluginId != agent.pluginId) harness,
                        ],
                      ),
                    ),
                  ),
              ],
              triggerBuilder: (context, openMenu) => PregoButtonsIconGlass(
                icon: TablerRegular.dots,
                semanticLabel: loc.sesoriAgentMoreActions,
                onPressed: openMenu,
              ),
            ),
          ],
        _ => null,
      },
      onRefresh: _refresh,
      slivers: switch (state) {
        AgentDetailLoading() => const [
          SliverFillRemaining(hasScrollBody: false, child: Center(child: PregoActivityIndicator(color: null))),
        ],
        AgentDetailLoaded(:final agent, :final account, :final accounts, :final computerAccountEmail) => [
          if (accounts.isNotEmpty && agent.retiredAt == null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, 0),
              sliver: SliverToBoxAdapter(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PregoComposerChip(
                    key: const Key("sesori-agent-account-chip"),
                    icon: TablerRegular.user_circle,
                    label: sesoriAccountText(loc: loc, pluginId: agent.pluginId, account: account),
                    showLabel: true,
                    isWarning: false,
                    surfaceStyle: PregoComposerSurfaceStyle.subtle,
                    onPressed: () => unawaited(
                      _switchAccount(
                        agent: agent,
                        account: account,
                        accounts: accounts,
                        computerAccountEmail: computerAccountEmail,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, 0),
            sliver: SliverToBoxAdapter(
              child: GlassSegmentedControl(
                segments: [
                  GlassSegment(label: loc.sesoriAgentTabWork),
                  GlassSegment(label: loc.sesoriAgentTabSkills),
                ],
                selectedIndex: _tab.index,
                onSegmentSelected: (index) => setState(() => _tab = _AgentTab.values[index]),
                useOwnLayer: true,
              ),
            ),
          ),
          SesoriSliverFadeIn(
            key: ValueKey(_tab),
            sliver: SliverPadding(
              padding: EdgeInsets.fromLTRB(
                PregoSpacing.xl,
                PregoSpacing.lg,
                PregoSpacing.xl,
                PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(
                child: switch (_tab) {
                  _AgentTab.work => _WorkTab(loaded: state, openExternalLink: widget.openExternalLink),
                  _AgentTab.skills => _SkillsTab(loaded: state),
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
                  icon: TablerRegular.repeat,
                  title: Text(duty.name),
                  subtitle: SesoriDutySubtitle(
                    text: [
                      sesoriDutyCadenceText(loc: loc, duty: duty),
                      if (!duty.enabled)
                        loc.sesoriDutyOff
                      else if ((duty.nextDueAt, duty.cadence) case (
                        final next?,
                        SesoriDutyCadenceScheduled(),
                      ))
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
  _ => loc.sesoriWorktreeKept(_keptReasonText(loc: loc, verdict: verdict)),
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

class const _SkillsTab({required final AgentDetailLoaded loaded}) extends StatelessWidget {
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
          _SkillRows(skills: shared, subtitle: (skill) => skill.description),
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
  return switch (skill) {
    SesoriSkill(audience: SesoriSkillAudienceAgents(:final agentIds)) when agentIds.length > 1 =>
      loc.sesoriSkillSharedWith(agentIds.length - 1),
    SesoriSkill(:final learnedByAgentId, :final createdAt) when learnedByAgentId == agent.id => loc.sesoriSkillLearned(
      context.formatTimestamp(createdAt),
    ),
    SesoriSkill(:final description) => description,
  };
}

class const _SkillRows({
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
              builder: (_) => SesoriAgentMarkdown(data: skill.text),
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
