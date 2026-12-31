import "dart:async";

import "package:flutter/rendering.dart" show Selectable, SelectionRegistrar;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart"
    show ProviderInfo, SesoriInboxAgentTag, SesoriInboxPage, SesoriInboxTodo;
import "package:theme_prego/module_prego.dart";

import "../../core/external_link.dart";
import "desktop_todo_openers.dart";

/// Makes the cubits of the panel's Calendar tab, agent pages and Sesori's
/// work list. The Agents tab reads the [AgentsCubit] above it, which the page
/// shares with the command palette.
class const DesktopSesoriPanelContent({
  /// Makes the preview a file link in a page, Question or To-do opens in
  /// when the bridge runs on another computer.
  required final PageFilePreviewCubitFactory createFilePreviewCubit,
  required final AgentDetailCubit Function({required String agentId}) createAgentCubit,

  /// The AI sheet write queue of agent `agentId`, which outlives every sheet.
  required final SesoriAiWrites Function({required String agentId}) aiWritesOf,

  /// Lists the models harness `pluginId` offers in project `projectId`, for an agent's AI sheet.
  required final Future<List<ProviderInfo>?> Function({required String projectId, required String pluginId})
  loadAgentModels,
  required final CalendarCubit Function() createCalendarCubit,
  required final SesoriWorkCubit Function() createSesoriWorkCubit,

  /// Opens an agent's session, from its page's ⋯ menu.
  required final SessionDetailSessionOpener openSession,
});

/// The panel beside Sesori's chat: Inbox, Calendar, Agents and, once the
/// profile has any, Pull requests under a strip of tabs. A tab is built on its
/// first visit and kept, so each keeps its scroll and pages; switching
/// cross-fades between them. An agent's page opens within the Agents tab, and
/// a To-do within the Inbox tab, so the chat stays in view beside them. It
/// reads the
/// [SesoriPullRequestsCubit] above it.
class const DesktopSesoriSidePanel({
  super.key,
  required final InboxCounts? counts,
  required final void Function({required SesoriInboxPage page}) onOpenPage,

  /// Gives Sesori's chat the keyboard, from the Agents tab's Sesori row.
  required final VoidCallback onOpenSesori,
  required final DesktopSesoriPanelContent content,
}) extends StatefulWidget {
  @override
  State<DesktopSesoriSidePanel> createState() => DesktopSesoriSidePanelState();
}

class DesktopSesoriSidePanelState() extends State<DesktopSesoriSidePanel> {
  final _visited = <DesktopSidePanelTab>{};
  final _agentsNavigator = GlobalKey<NavigatorState>();
  final _inboxNavigator = GlobalKey<NavigatorState>();
  final _selection = GlobalKey<PregoReadableSelectionAreaState>();

  /// An agent's page asked for before the Agents tab was first built, which
  /// its navigator opens with.
  Route<void>? _firstAgentRoute;

  /// As [_firstAgentRoute], for a To-do.
  Route<void>? _firstTodoRoute;

  /// Whether the open profile has shown pull requests since it opened. The
  /// PRs tab stays selected through the last one ending only then; one
  /// carried over from another profile, or restored for a profile without
  /// any, gives way to the Inbox.
  bool _pullRequestsShown = false;

  @override
  void initState() {
    super.initState();
    _notePullRequests(state: context.read<SesoriPullRequestsCubit>().state);
    // The cubits may emit while the tree builds, so the first check waits.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _dropUnshownPullRequestsTab();
    });
  }

  void _notePullRequests({required SesoriPullRequestsState state}) {
    switch (state) {
      // Loading starts over for a profile that just opened.
      case SesoriPullRequestsLoading():
        _pullRequestsShown = false;
      case SesoriPullRequestsLoaded(:final pullRequests) when pullRequests.isNotEmpty:
        _pullRequestsShown = true;
      case SesoriPullRequestsLoaded() || SesoriPullRequestsLoadFailed():
        break;
    }
  }

  void _dropUnshownPullRequestsTab() {
    final panel = context.read<DesktopSidePanelCubit>();
    if (panel.state.tab != DesktopSidePanelTab.pullRequests || _pullRequestsShown) return;
    if (context.read<SesoriPullRequestsCubit>().state case SesoriPullRequestsLoaded(pullRequests: [])) {
      unawaited(panel.replaceTab(tab: DesktopSidePanelTab.inbox));
    }
  }

  Route<void> _agentRoute({required String agentId, required String name}) => MaterialPageRoute<void>(
    builder: (_) => SesoriAgentView(
      createCubit: () => widget.content.createAgentCubit(agentId: agentId),
      name: name,
      openExternalLink: openDesktopExternalLink,
      openSession: widget.content.openSession,
      aiWrites: widget.content.aiWritesOf(agentId: agentId),
      loadModels: widget.content.loadAgentModels,
    ),
  );

  /// Shows agent [agentId]'s page in the Agents tab,
  /// revealing the panel when it is hidden. A page already open there gives
  /// way to it.
  void openAgent({required String agentId, required String agentName}) {
    unawaited(context.read<DesktopSidePanelCubit>().selectTab(tab: DesktopSidePanelTab.agents));
    final route = _agentRoute(agentId: agentId, name: agentName);
    final navigator = _agentsNavigator.currentState;
    if (navigator == null) {
      _firstAgentRoute = route;
      return;
    }
    navigator.pushAndRemoveUntil(route, (route) => route.isFirst);
  }

  Route<void> _todoRoute({required SesoriInboxTodo todo, required bool knownClosed}) => MaterialPageRoute<void>(
    builder: (_) => SesoriTodoPage(
      todo: todo,
      openExternalLink: openDesktopExternalLink,
      createFilePreviewCubit: widget.content.createFilePreviewCubit,
      knownClosed: knownClosed,
      createMcpSignInCubit: createDesktopMcpSignInCubit,
      createMcpServerSetupCubit: createDesktopMcpServerSetupCubit,
      openIssueReportEditor: openDesktopIssueReportEditor,
      // Sesori's chat is already beside the panel.
      openSender: ({required agent}) {
        if (agent case SesoriInboxAgentTag(:final id, :final name)) openAgent(agentId: id, agentName: name);
      },
    ),
  );

  /// Shows [todo] in the Inbox tab, as [openAgent] does an agent's page.
  /// [knownClosed] as [SesoriTodoDetail.knownClosed].
  void openTodo({required SesoriInboxTodo todo, required bool knownClosed}) {
    unawaited(context.read<DesktopSidePanelCubit>().selectTab(tab: DesktopSidePanelTab.inbox));
    final route = _todoRoute(todo: todo, knownClosed: knownClosed);
    final navigator = _inboxNavigator.currentState;
    if (navigator == null) {
      _firstTodoRoute = route;
      return;
    }
    navigator.pushAndRemoveUntil(route, (route) => route.isFirst);
  }

  /// Shows the Inbox tab's list, closing any To-do open over it.
  void showInbox() {
    unawaited(context.read<DesktopSidePanelCubit>().selectTab(tab: DesktopSidePanelTab.inbox));
    _firstTodoRoute = null;
    _inboxNavigator.currentState?.popUntil((route) => route.isFirst);
  }

  /// Opens [route] over the list of the tab whose own navigator [tabNavigator] is.
  void _pushInTab({required GlobalKey<NavigatorState> tabNavigator, required Route<void> route}) {
    // ignore: no_slop_linter/avoid_raw_go_router, a tab's page lives in the panel, which has no address
    tabNavigator.currentState?.push(route);
  }

  Widget _page({required DesktopSidePanelTab tab}) {
    final content = widget.content;
    return switch (tab) {
      DesktopSidePanelTab.inbox => Navigator(
        key: _inboxNavigator,
        onGenerateInitialRoutes: (_, _) {
          final todo = _firstTodoRoute;
          _firstTodoRoute = null;
          return [
            MaterialPageRoute<void>(
              builder: (context) => ColoredBox(
                // As the To-do's page, so it covers the list as it slides in.
                color: context.prego.colors.bgSurface1,
                child: SesoriInboxView(
                  onOpenPage: widget.onOpenPage,
                  onOpenTodo: ({required todo}) => _pushInTab(
                    tabNavigator: _inboxNavigator,
                    route: _todoRoute(todo: todo, knownClosed: false),
                  ),
                  // The tab strip names the tab and counts what waits in it.
                  showsHeading: false,
                ),
              ),
            ),
            ?todo,
          ];
        },
      ),
      DesktopSidePanelTab.calendar => SesoriCalendarView(createCubit: content.createCalendarCubit),
      DesktopSidePanelTab.agents => Navigator(
        key: _agentsNavigator,
        onGenerateInitialRoutes: (_, _) {
          final agent = _firstAgentRoute;
          _firstAgentRoute = null;
          return [
            MaterialPageRoute<void>(
              builder: (_) => SesoriAgentsPage(
                onOpenAgent: ({required agent}) => _pushInTab(
                  tabNavigator: _agentsNavigator,
                  route: _agentRoute(agentId: agent.id, name: agent.name),
                ),
                onOpenSesori: widget.onOpenSesori,
                onOpenSesoriWork: () => _pushInTab(
                  tabNavigator: _agentsNavigator,
                  route: MaterialPageRoute<void>(
                    builder: (_) => SesoriWorkView(createCubit: content.createSesoriWorkCubit),
                  ),
                ),
              ),
            ),
            ?agent,
          ];
        },
      ),
      DesktopSidePanelTab.pullRequests => const SesoriPullRequestsView(openExternalLink: openDesktopExternalLink),
    };
  }

  @override
  Widget build(BuildContext context) {
    final selected = context.select((DesktopSidePanelCubit cubit) => cubit.state.tab);
    final media = MediaQuery.of(context);
    _visited.add(selected);
    // The PRs tab shows once the profile has pull requests. While it is
    // selected it stays, saying so when the last one ends; it goes once the
    // user leaves it, or as another profile without any opens.
    final showsPullRequests =
        context.select((SesoriPullRequestsCubit cubit) => cubit.state.showsTab) ||
        selected == DesktopSidePanelTab.pullRequests;
    return MultiBlocListener(
      listeners: [
        // An agent or a To-do left open from another profile or computer would
        // act on it: back to the lists.
        BlocListener<InboxCubit, InboxState>(
          listenWhen: (_, current) => current is InboxLoading,
          listener: (_, _) {
            for (final navigator in [_agentsNavigator, _inboxNavigator]) {
              navigator.currentState?.popUntil((route) => route.isFirst);
            }
          },
        ),
        BlocListener<SesoriPullRequestsCubit, SesoriPullRequestsState>(
          listener: (_, state) {
            _notePullRequests(state: state);
            _dropUnshownPullRequestsTab();
          },
        ),
        BlocListener<DesktopSidePanelCubit, DesktopSidePanelLayout>(
          listenWhen: (previous, current) => previous.tab != current.tab,
          listener: (_, _) {
            // The tab left goes out of sight, and its text out of the selection.
            _selection.currentState?.clearSelection();
            _dropUnshownPullRequestsTab();
          },
        ),
      ],
      // Its own selection, an island in the page's area, as the transcript's
      // is. Sharing the page's, the panel's text would order after the chat's
      // beside it, and a drag here would start at the chat's text below the
      // press, such as the composer's hint.
      child: SelectionContainer.disabled(
        child: PregoReadableSelectionArea(
          key: _selection,
          page: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // The pages scroll behind the tab strip, so it is their top safe area.
              MediaQuery(
                data: media.copyWith(
                  padding: media.padding.copyWith(top: _TabStrip.height),
                  viewPadding: media.viewPadding.copyWith(top: _TabStrip.height),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    for (final tab in DesktopSidePanelTab.values)
                      if (_visited.contains(tab))
                        _TabPage(
                          key: ValueKey(tab),
                          isSelected: tab == selected,
                          child: _page(tab: tab),
                        ),
                  ],
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: PregoTopBarFade(
                  color: context.prego.colors.pointerPanelFill,
                  height: _TabStrip.height,
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                // Its own surface for the tabs' hover and press highlights, which
                // the pages behind it would otherwise cover. A click between tabs
                // does not reach the page behind.
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  child: Material(
                    type: MaterialType.transparency,
                    child: _TabStrip(
                      selected: selected,
                      counts: widget.counts,
                      showsPullRequests: showsPullRequests,
                      onSelect: (tab) => unawaited(context.read<DesktopSidePanelCubit>().selectTab(tab: tab)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The panel's shape while Sesori's chat waits for the computer: its tabs in
/// place, each saying why it has nothing to show yet.
class const DesktopSesoriPendingPanel({super.key, required final String note}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selected = context.select((DesktopSidePanelCubit cubit) => cubit.state.tab);
    return Align(
      alignment: Alignment.topCenter,
      child: Material(
        type: MaterialType.transparency,
        child: _TabStrip(
          // The PRs tab shows only once a profile has pull requests.
          selected: selected == DesktopSidePanelTab.pullRequests ? DesktopSidePanelTab.inbox : selected,
          counts: null,
          showsPullRequests: false,
          onSelect: (_) => PregoPopupAlertPresenter.of(context).show(title: note),
        ),
      ),
    );
  }
}

/// One tab's page, kept built while another shows. A hidden page's text joins
/// no selection: it lies under the shown one, and a drag there would select it.
class const _TabPage({super.key, required final bool isSelected, required final Widget child}) extends StatefulWidget {
  @override
  State<_TabPage> createState() => _TabPageState();
}

class _TabPageState() extends State<_TabPage> {
  final _child = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.isSelected;
    // A hidden tab's content stops its tickers and knows it is out of sight.
    final child = TickerMode(
      key: _child,
      enabled: isSelected,
      child: widget.child,
    );
    return IgnorePointer(
      ignoring: !isSelected,
      child: ExcludeFocus(
        excluding: !isSelected,
        child: ExcludeSemantics(
          excluding: !isSelected,
          child: AnimatedOpacity(
            opacity: isSelected ? 1 : 0,
            duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: isSelected ? child : SelectionRegistrarScope(registrar: const _NoSelection(), child: child),
          ),
        ),
      ),
    );
  }
}

/// Where a hidden tab's text registers, so it joins no selection. Unlike
/// [SelectionContainer.disabled], it leaves the text a registrar: a lazy
/// list's rows throw in Flutter's selection keep-alive when theirs goes away
/// as they let go of their text, which left the list unable to take a click.
final class const _NoSelection() implements SelectionRegistrar {
  @override
  void add(Selectable selectable) {}

  @override
  void remove(Selectable selectable) {}
}

/// Inbox by name with what waits in it, then Calendar, Agents and, with
/// [showsPullRequests], Pull requests by icon.
class const _TabStrip({
  required final DesktopSidePanelTab selected,
  required final InboxCounts? counts,
  required final bool showsPullRequests,
  required final ValueChanged<DesktopSidePanelTab> onSelect,
}) extends StatelessWidget {
  static const double height = 44;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final counts = this.counts;
    Widget button({required DesktopSidePanelTab tab}) => _TabButton(
      key: Key("desktop-sesori-tab-${tab.name}"),
      label: desktopSidePanelTabLabel(loc: loc, tab: tab),
      icon: switch (tab) {
        DesktopSidePanelTab.inbox => null,
        DesktopSidePanelTab.calendar => TablerLight.calendar,
        DesktopSidePanelTab.agents => TablerLight.users,
        DesktopSidePanelTab.pullRequests => TablerLight.git_pull_request,
      },
      count: switch ((tab, counts)) {
        (DesktopSidePanelTab.inbox, final counts?) => counts.badge,
        _ => 0,
      },
      countsUnread: tab == DesktopSidePanelTab.inbox && counts?.unread != null,
      isSelected: tab == selected,
      onPressed: () => onSelect(tab),
    );
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.sm),
        child: Row(
          children: [
            for (final tab in DesktopSidePanelTab.values)
              if (tab != DesktopSidePanelTab.pullRequests || showsPullRequests)
                switch (tab) {
                  // A narrow panel shortens the named tab rather than overflowing.
                  DesktopSidePanelTab.inbox => Flexible(child: button(tab: tab)),
                  DesktopSidePanelTab.calendar ||
                  DesktopSidePanelTab.agents ||
                  DesktopSidePanelTab.pullRequests => button(tab: tab),
                },
          ],
        ),
      ),
    );
  }
}

class const _TabButton({
  super.key,
  required final String label,

  /// Shown instead of [label], which becomes its tooltip.
  required final IconData? icon,
  required final int count,

  /// Whether [count] is of unread items rather than every waiting one.
  required final bool countsUnread,
  required final bool isSelected,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final icon = this.icon;
    final color = isSelected ? prego.colors.textPrimary : prego.colors.textSecondary;
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 150);
    final Widget face = switch (icon) {
      final icon? => Icon(icon, size: PregoIconSize.md, color: color),
      null => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.xs,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (isSelected ? prego.textTheme.textSm.bold : prego.textTheme.textSm.medium).copyWith(
                color: color,
              ),
            ),
          ),
          // The badge fills the height it is given, so it gets its own.
          if (count > 0) SizedBox(height: 18, child: SesoriCountBadge(count: count)),
        ],
      ),
    };
    final button = SelectionContainer.disabled(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: switch ((count > 0, countsUnread)) {
          (false, _) => label,
          (true, true) => loc.sesoriTabUnread(label, count),
          (true, false) => loc.sesoriTabWaiting(label, count),
        },
        onTap: onPressed,
        excludeSemantics: true,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: onPressed,
          borderRadius: BorderRadius.circular(PregoRadius.sm),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md),
                child: SizedBox(
                  height: _TabStrip.height,
                  child: Center(widthFactor: 1, child: face),
                ),
              ),
              // The selected tab's underline fades in rather than jumping across.
              PositionedDirectional(
                start: PregoSpacing.sm,
                end: PregoSpacing.sm,
                bottom: 0,
                child: AnimatedOpacity(
                  opacity: isSelected ? 1 : 0,
                  duration: duration,
                  child: Container(height: 2, color: prego.colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return icon == null ? button : Tooltip(message: label, child: button);
  }
}

/// [tab]'s name, as its button and the command palette show it.
String desktopSidePanelTabLabel({required AppLocalizations loc, required DesktopSidePanelTab tab}) => switch (tab) {
  DesktopSidePanelTab.inbox => loc.sesoriTabInbox,
  DesktopSidePanelTab.calendar => loc.sesoriCalendar,
  DesktopSidePanelTab.agents => loc.sesoriAgents,
  DesktopSidePanelTab.pullRequests => loc.sesoriTabPullRequests,
};
