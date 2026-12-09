import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPage;
import "package:theme_prego/module_prego.dart";

import "../../core/external_link.dart";

/// Makes the cubits of the panel's Calendar and Agents tabs.
class const DesktopSesoriPanelContent({
  required final AgentsCubit Function() createAgentsCubit,
  required final AgentDetailCubit Function({required String agentId}) createAgentCubit,
  required final CalendarCubit Function() createCalendarCubit,
});

/// The panel beside Sesori's chat: Questions, To-dos, Calendar and Agents
/// under a strip of tabs. A tab is built on its first visit and kept, so each
/// keeps its scroll and pages; switching cross-fades between them. An agent's
/// page opens within the Agents tab, so the chat stays in view beside it.
class const DesktopSesoriSidePanel({
  super.key,
  required final InboxCounts? counts,
  required final void Function({required SesoriInboxPage page}) onOpenPage,

  /// Gives Sesori's chat the keyboard, from the Agents tab's Sesori row and
  /// after an agent's Ask Sesori.
  required final VoidCallback onOpenSesori,
  required final DesktopSesoriPanelContent content,
}) extends StatefulWidget {
  @override
  State<DesktopSesoriSidePanel> createState() => _DesktopSesoriSidePanelState();
}

class _DesktopSesoriSidePanelState() extends State<DesktopSesoriSidePanel> {
  final _visited = <DesktopSidePanelTab>{};
  final _agentsNavigator = GlobalKey<NavigatorState>();

  Widget _page({required DesktopSidePanelTab tab}) {
    final content = widget.content;
    return switch (tab) {
      DesktopSidePanelTab.questions => SesoriQuestionsView(
        onOpenPage: widget.onOpenPage,
        openExternalLink: openDesktopExternalLink,
        // The tab strip names the tab and counts what waits in it.
        showsHeading: false,
      ),
      DesktopSidePanelTab.todos => const SesoriTodosView(
        openExternalLink: openDesktopExternalLink,
        showsHeading: false,
      ),
      DesktopSidePanelTab.calendar => SesoriCalendarView(createCubit: content.createCalendarCubit),
      DesktopSidePanelTab.agents => Navigator(
        key: _agentsNavigator,
        onGenerateInitialRoutes: (_, _) => [
          MaterialPageRoute<void>(
            builder: (_) => SesoriAgentsView(
              createCubit: content.createAgentsCubit,
              onOpenAgent: ({required agent}) => _agentsNavigator.currentState?.push(
                MaterialPageRoute<void>(
                  builder: (_) => SesoriAgentView(
                    createCubit: () => content.createAgentCubit(agentId: agent.id),
                    name: agent.name,
                    onAskedSesori: widget.onOpenSesori,
                    openExternalLink: openDesktopExternalLink,
                  ),
                ),
              ),
              onOpenSesori: widget.onOpenSesori,
            ),
          ),
        ],
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final selected = context.select((DesktopSidePanelCubit cubit) => cubit.state.tab);
    _visited.add(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TabStrip(
          selected: selected,
          counts: widget.counts,
          onSelect: (tab) => unawaited(context.read<DesktopSidePanelCubit>().selectTab(tab: tab)),
        ),
        Divider(height: 1, thickness: 1, color: context.prego.colors.borderSecondary),
        Expanded(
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
      ],
    );
  }
}

/// One tab's page, kept built while another shows.
class const _TabPage({super.key, required final bool isSelected, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !isSelected,
    child: ExcludeFocus(
      excluding: !isSelected,
      child: ExcludeSemantics(
        excluding: !isSelected,
        child: AnimatedOpacity(
          opacity: isSelected ? 1 : 0,
          duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: child,
        ),
      ),
    ),
  );
}

/// Questions and To-dos by name with what waits in each, then Calendar and
/// Agents by icon.
class const _TabStrip({
  required final DesktopSidePanelTab selected,
  required final InboxCounts? counts,
  required final ValueChanged<DesktopSidePanelTab> onSelect,
}) extends StatelessWidget {
  static const double height = 44;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final counts = this.counts;
    Widget button({required DesktopSidePanelTab tab}) => _TabButton(
      key: Key("desktop-sesori-tab-${tab.name}"),
      label: switch (tab) {
        DesktopSidePanelTab.questions => loc.sesoriTabQuestions,
        DesktopSidePanelTab.todos => loc.sesoriTabTodos,
        DesktopSidePanelTab.calendar => loc.sesoriCalendar,
        DesktopSidePanelTab.agents => loc.sesoriAgents,
      },
      icon: switch (tab) {
        DesktopSidePanelTab.questions || DesktopSidePanelTab.todos => null,
        DesktopSidePanelTab.calendar => TablerLight.calendar,
        DesktopSidePanelTab.agents => TablerLight.users,
      },
      count: switch ((tab, counts)) {
        (DesktopSidePanelTab.questions, final counts?) => counts.questions,
        (DesktopSidePanelTab.todos, final counts?) => counts.todos,
        _ => 0,
      },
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
              switch (tab) {
                // A narrow panel shortens the named tabs rather than overflowing.
                DesktopSidePanelTab.questions || DesktopSidePanelTab.todos => Flexible(child: button(tab: tab)),
                DesktopSidePanelTab.calendar || DesktopSidePanelTab.agents => button(tab: tab),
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
    final button = Semantics(
      button: true,
      selected: isSelected,
      label: count > 0 ? loc.sesoriTabWaiting(label, count) : label,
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
    );
    return icon == null ? button : Tooltip(message: label, child: button);
  }
}
