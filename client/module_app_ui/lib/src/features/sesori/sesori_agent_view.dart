import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../platform/external_link_opener.dart";
import "../../widgets/regroup_hold.dart";
import "../session_list/session_list_headings.dart";
import "sesori_agent_parts.dart";
import "sesori_collapsible_markdown.dart";
import "sesori_pull_requests_view.dart";
import "sesori_status_view.dart";
import "sesori_work_sections.dart";

/// An agent's page, read-only but for Stop, Pause and Resume and cancelling
/// its wake-ups: what it and
/// Sesori said to each other, its work, wake-ups and the pull requests it
/// watches, and its skills. The user talks to
/// Sesori about it, never to it. A pull request opens the same detail card as
/// on Sesori's PRs tab, through the [SesoriPullRequestsCubit] above.
class const SesoriAgentView({
  super.key,
  required final AgentDetailCubit Function() createCubit,

  /// The agent's name while its page loads, when the opener knows it.
  required final String? name,

  /// Goes back to Sesori's chat, whose composer now starts a question about
  /// the agent.
  required final VoidCallback onAskedSesori,

  /// Opens a pull request the agent watches, from its card.
  required final ExternalLinkOpener openExternalLink,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: _AgentPage(name: name, onAskedSesori: onAskedSesori, openExternalLink: openExternalLink),
  );
}

enum _AgentTab() {
  messages,
  work,
  skills,
}

class const _AgentPage({
  required final String? name,
  required final VoidCallback onAskedSesori,
  required final ExternalLinkOpener openExternalLink,
}) extends StatefulWidget {
  @override
  State<_AgentPage> createState() => _AgentPageState();
}

class _AgentPageState() extends State<_AgentPage> {
  _AgentTab _tab = _AgentTab.messages;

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
        AgentDetailLoaded(:final agent, :final activity) => [
          PregoBrandLogo.displayNameFor(agent.pluginId),
          sesoriAgentStateText(loc: loc, agent: agent, activity: activity),
        ].join(" · "),
        _ => null,
      },
      actions: switch (state) {
        AgentDetailLoaded(:final agent, :final activity) when agent.retiredAt == null => [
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
        _ => null,
      },
      onRefresh: _refresh,
      slivers: switch (state) {
        AgentDetailLoading() => const [
          SliverFillRemaining(hasScrollBody: false, child: Center(child: PregoActivityIndicator(color: null))),
        ],
        AgentDetailLoaded() => [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.lg, PregoSpacing.xl, 0),
            sliver: SliverToBoxAdapter(
              child: GlassSegmentedControl(
                segments: [
                  GlassSegment(label: loc.sesoriAgentTabMessages),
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
                  _AgentTab.messages => _MessagesTab(
                    loaded: state,
                    onAsk: () {
                      cubit.askSesori(text: loc.sesoriAskAboutDraft(state.agent.name));
                      // ponytail: while Sesori restarts the question is not kept; its chat says why.
                      widget.onAskedSesori();
                    },
                  ),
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

// Messages.

class const _MessagesTab({required final AgentDetailLoaded loaded, required final VoidCallback onAsk})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final AgentDetailLoaded(:agent, :messages) = loaded;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: PregoSpacing.sm),
          child: Text(
            loc.sesoriAgentMessagesSubtitle(agent.name),
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
        ),
        if (messages.isEmpty)
          _EmptyNote(text: loc.sesoriAgentMessagesEmpty(agent.name))
        else
          for (final message in messages)
            Padding(
              key: Key("sesori-agent-message-${message.id}"),
              padding: const EdgeInsets.symmetric(vertical: PregoSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Agents write Markdown; the speaker, escaped as plain text,
                  // leads its first line. A message can be selected and copied.
                  PregoReadableSelectionArea(
                    child: SesoriAgentMarkdown(
                      data:
                          "**${_escapeMarkdown(text: switch (message.direction) {
                            SesoriMessageDirection.toAgent => sesoriName,
                            SesoriMessageDirection.toSesori => agent.name,
                          })}** · ${message.text}",
                    ),
                  ),
                  if (message.sentAt == null)
                    Padding(
                      padding: const EdgeInsets.only(top: PregoSpacing.xs),
                      child: Text(
                        loc.sesoriAgentMessageWaiting,
                        style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                      ),
                    ),
                ],
              ),
            ),
        const SizedBox(height: PregoSpacing.xl),
        PregoButtonsSolid(
          key: const Key("sesori-agent-ask"),
          label: loc.sesoriAskAbout(agent.name),
          hierarchy: PregoButtonsSolidHierarchy.secondary,
          size: PregoButtonsSolidSize.lg,
          onPressed: onAsk,
        ),
      ],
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
    final AgentDetailLoaded(:openItems, :blockedItems, :doneItems, :wakeUps, :recurring, :pullRequests) = widget.loaded;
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
        pullRequests.isEmpty) {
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
      ],
    );
  }
}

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
          key: Key("sesori-agent-skill-${skill.id}"),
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

/// [text] with every Markdown punctuation mark backslash-escaped, so it reads
/// as written: "my_agent" stays upright.
String _escapeMarkdown({required String text}) =>
    text.replaceAllMapped(RegExp(r"[\\`*_{}\[\]()#+\-.!|<>~]"), (m) => "\\${m[0]}");
