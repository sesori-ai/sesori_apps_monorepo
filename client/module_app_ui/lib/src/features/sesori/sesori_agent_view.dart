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

/// An agent's page, read-only: what it and Sesori said to each other, its
/// work and the pull requests it watches, and its skills. The user talks to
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
  bool _showsDone = false;

  /// The pull requests' sections as this tab last showed them, so a watch
  /// changing never moves a row under the user's finger.
  List<SesoriPullRequestSection>? _shownPullRequests;

  /// The ids of the open and blocked cards as this tab last showed them, so
  /// an item that blocks or unblocks keeps its place until the user lets go.
  ({List<String> open, List<String> blocked})? _shownWork;

  @override
  void regroup() {
    _shownPullRequests = null;
    _shownWork = null;
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final AgentDetailLoaded(:doneItems, :recurring, :pullRequests) = widget.loaded;
    // Arranged even when nothing shows, so pull requests that come back
    // join their groups afresh rather than where they last were.
    final sections = sesoriPullRequestSections(pullRequests: pullRequests, shown: _shownPullRequests);
    _shownPullRequests = sections;
    final (:openItems, :blockedItems) = _arrangeWork();
    noteMisgrouped(
      misgrouped:
          sesoriPullRequestsMisgrouped(sections: sections) ||
          openItems.any((item) => item.state is! SesoriWorkItemOpen) ||
          blockedItems.any((item) => item.state is! SesoriWorkItemBlocked),
    );
    if (openItems.isEmpty && blockedItems.isEmpty && doneItems.isEmpty && recurring.isEmpty && pullRequests.isEmpty) {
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
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (openItems.isNotEmpty) ...[
          SessionListHeading(heading: loc.sesoriWorkOpen(openItems.length), isFirst: true, action: null, accent: null),
          for (final item in openItems) _WorkCard(item: item),
        ],
        if (blockedItems.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriWorkBlocked(blockedItems.length),
            isFirst: openItems.isEmpty,
            action: null,
            accent: null,
          ),
          for (final item in blockedItems) _WorkCard(item: item),
        ],
        if (recurring.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriWorkRecurring,
            isFirst: openItems.isEmpty && blockedItems.isEmpty,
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
            isFirst: openItems.isEmpty && blockedItems.isEmpty && recurring.isEmpty,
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
            isFirst: openItems.isEmpty && blockedItems.isEmpty && recurring.isEmpty && openPullRequests.isEmpty,
            showsOwner: false,
            openExternalLink: widget.openExternalLink,
          ),
        if (doneItems.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriWorkDone(doneItems.length),
            isFirst: openItems.isEmpty && blockedItems.isEmpty && recurring.isEmpty && pullRequests.isEmpty,
            action: (
              label: _showsDone ? loc.sesoriWorkHideDone : loc.sesoriWorkShowDone,
              onTap: () => setState(() => _showsDone = !_showsDone),
            ),
            accent: null,
          ),
          PregoAnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: _showsDone
                ? PregoGroupedRows(
                    children: [
                      for (final item in doneItems)
                        PregoGroupedRow(
                          key: Key("sesori-agent-done-${item.id}"),
                          icon: TablerRegular.circle_check,
                          title: Text(item.name),
                          subtitle: Text(
                            [
                              if (item.state case SesoriWorkItemCompleted(:final note?)) note,
                              if (item.state case SesoriWorkItemCompleted(:final completedAt))
                                context.formatTimestamp(completedAt),
                            ].join(" · "),
                            style: secondary,
                          ),
                        ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );
  }

  /// Splits the open and blocked items into the sections last shown, adding
  /// new ones by their state, and remembers the result.
  ({List<SesoriWorkItem> openItems, List<SesoriWorkItem> blockedItems}) _arrangeWork() {
    final AgentDetailLoaded(:openItems, :blockedItems) = widget.loaded;
    final byId = {
      for (final item in [...openItems, ...blockedItems]) item.id: item,
    };
    final shown = _shownWork ?? (open: const <String>[], blocked: const <String>[]);
    final known = {...shown.open, ...shown.blocked};
    List<SesoriWorkItem> section({required List<String> shownIds, required List<SesoriWorkItem> current}) => [
      for (final id in shownIds) ?byId[id],
      for (final item in current)
        if (!known.contains(item.id)) item,
    ];
    final open = section(shownIds: shown.open, current: openItems);
    final blocked = section(shownIds: shown.blocked, current: blockedItems);
    _shownWork = (open: [for (final item in open) item.id], blocked: [for (final item in blocked) item.id]);
    return (openItems: open, blockedItems: blocked);
  }
}

/// A work item's card for its state, with the list's spacing below it.
class const _WorkCard({required final SesoriWorkItem item}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: PregoSpacing.lg),
    child: switch (item.state) {
      final SesoriWorkItemBlocked blocked => _BlockedItemCard(id: item.id, name: item.name, blocked: blocked),
      SesoriWorkItemOpen() || SesoriWorkItemCompleted() => _OpenItemCard(item: item),
    },
  );
}

/// An open work item with its steps.
class const _OpenItemCard({required final SesoriWorkItem item}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final summary = item.summary;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    final done = item.subtasks.where((subtask) => subtask.completedAt != null).length;
    return PregoContentCard(
      key: Key("sesori-agent-work-${item.id}"),
      // A work item's name, summary and steps can be selected and copied.
      child: PregoReadableSelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.name, style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary)),
            if (summary != null) Text(summary, style: secondary),
            if (item.subtasks.isNotEmpty) ...[
              Text(loc.sesoriWorkSubtasksDone(done, item.subtasks.length), style: secondary),
              const SizedBox(height: PregoSpacing.sm),
              for (final subtask in item.subtasks)
                PregoIconTextLine(
                  icon: subtask.completedAt == null ? TablerRegular.square_rounded : TablerRegular.square_rounded_check,
                  iconLabel: subtask.completedAt == null ? loc.sesoriWorkLineNotDone : loc.sesoriWorkLineDone,
                  text: subtask.text,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A blocked work item: why it waits, and one line per thing it waits on,
/// checked once that ended.
class const _BlockedItemCard({
  required final String id,
  required final String name,
  required final SesoriWorkItemBlocked blocked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return PregoContentCard(
      key: Key("sesori-agent-blocked-$id"),
      // Like an open item, its name, reason and waits can be copied.
      child: PregoReadableSelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: prego.textTheme.textMd.bold.copyWith(color: prego.colors.textPrimary)),
            Text(blocked.reason, style: secondary),
            const SizedBox(height: PregoSpacing.sm),
            Text(loc.sesoriWorkWaitingOn, style: secondary),
            if (blocked.until case SesoriWorkUnblockLinks(:final links))
              for (final link in links) _linkLine(context: context, link: link),
            // Without waits, or after a refused one, the block lasts until
            // Sesori lifts it.
            if (blocked.waitsOnSesori)
              PregoIconTextLine(icon: TablerRegular.user_circle, iconLabel: null, text: loc.sesoriWorkSesoriDecides),
          ],
        ),
      ),
    );
  }

  static Widget _linkLine({required BuildContext context, required SesoriWorkLink link}) {
    final loc = context.loc;
    final label = switch (link) {
      SesoriWorkLinkPullRequest(:final number) => loc.sesoriWorkLinkPullRequest("$number"),
      SesoriWorkLinkWorkItem(:final itemName, agentName: final agent?) => loc.sesoriWorkLinkItem(itemName, agent),
      SesoriWorkLinkWorkItem(:final itemName, agentName: null) => loc.sesoriWorkLinkItemUnowned(itemName),
      SesoriWorkLinkTodo(:final title) => loc.sesoriWorkLinkTodo(title),
      SesoriWorkLinkQuestionPage(:final title) => loc.sesoriWorkLinkQuestion(title),
      SesoriWorkLinkTime(:final at) => loc.sesoriWorkLinkTime(sesoriWhenText(context: context, ms: at)),
      SesoriWorkLinkUnknown() => loc.sesoriWorkLinkUnknown,
    };
    return switch (link.resolution?.outcome) {
      null => PregoIconTextLine(icon: TablerRegular.circle, iconLabel: loc.sesoriWorkLineWaiting, text: label),
      SesoriWorkLinkOutcome.rejected => PregoIconTextLine(
        icon: TablerRegular.circle_x,
        iconLabel: null,
        text: loc.sesoriWorkLinkRejected(label),
      ),
      SesoriWorkLinkOutcome.cantDo => PregoIconTextLine(
        icon: TablerRegular.circle_x,
        iconLabel: null,
        text: loc.sesoriWorkLinkCantDo(label),
      ),
      _ => PregoIconTextLine(icon: TablerRegular.circle_check, iconLabel: loc.sesoriWorkLineDone, text: label),
    };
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
              builder: (sheetContext) =>
                  SesoriCollapsibleMarkdown(data: skill.text, fadeColor: sheetContext.prego.colors.bgSecondary),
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
