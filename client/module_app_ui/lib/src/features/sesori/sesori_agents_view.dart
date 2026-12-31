import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../session_list/session_list_headings.dart";
import "sesori_agent_parts.dart";
import "sesori_status_view.dart";

/// The open profile's Sesori with its own work list, and its agents: what
/// each one runs on, what it is doing, its label and when its next duty
/// fires, then the agents Sesori retired. Read-only; Sesori manages agents in
/// the chat.
class const SesoriAgentsView({
  super.key,
  required final AgentsCubit Function() createCubit,
  required final void Function({required SesoriAgentSummary agent}) onOpenAgent,

  /// Goes back to Sesori's chat.
  required final VoidCallback onOpenSesori,

  /// Opens Sesori's own work list.
  required final VoidCallback onOpenSesoriWork,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: SesoriAgentsPage(
      onOpenAgent: onOpenAgent,
      onOpenSesori: onOpenSesori,
      onOpenSesoriWork: onOpenSesoriWork,
    ),
  );
}

/// [SesoriAgentsView] over an [AgentsCubit] its caller provides, such as one
/// the page shares with other readers of the roster.
class const SesoriAgentsPage({
  super.key,
  required final void Function({required SesoriAgentSummary agent}) onOpenAgent,
  required final VoidCallback onOpenSesori,
  required final VoidCallback onOpenSesoriWork,
}) extends StatelessWidget {
  /// A pull to refresh that fails while the page shows says so, and why.
  Future<void> _refresh({required BuildContext context}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (await context.read<AgentsCubit>().refresh()) return;
    presenter.show(
      title: loc.sesoriAgentsRefreshFailed,
      content: PregoPopupAlertContent(message: loc.sesoriRefreshFailedReason),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.read<AgentsCubit>();
    final state = context.watch<AgentsCubit>().state;
    return PregoGlassScaffold(
      title: loc.sesoriAgents,
      titleLeading: null,
      titleKeptSuffix: null,
      onRefresh: () => _refresh(context: context),
      slivers: switch (state) {
        AgentsLoading() => const [
          SliverFillRemaining(hasScrollBody: false, child: Center(child: PregoActivityIndicator(color: null))),
        ],
        AgentsLoadFailed() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: SesoriStatusView(
              leading: null,
              title: loc.sesoriAgentsLoadFailed,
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
        final AgentsLoaded state => [
          SesoriSliverFadeIn(
            sliver: SliverPadding(
              padding: const EdgeInsets.all(PregoSpacing.xl),
              sliver: SliverToBoxAdapter(
                child: _AgentRows(
                  loaded: state,
                  onOpenAgent: onOpenAgent,
                  onOpenSesori: onOpenSesori,
                  onOpenSesoriWork: onOpenSesoriWork,
                ),
              ),
            ),
          ),
        ],
      },
    );
  }
}

class const _AgentRows({
  required final AgentsLoaded loaded,
  required final void Function({required SesoriAgentSummary agent}) onOpenAgent,
  required final VoidCallback onOpenSesori,
  required final VoidCallback onOpenSesoriWork,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final sesoriState = SesoriAgentState.ofActivity(activity: loaded.sesori, outage: loaded.sesoriOutage);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PregoGroupedRows(
          children: [
            PregoGroupedRow(
              iconDot: null,
              key: const Key("sesori-agents-sesori"),
              selectableText: true,
              leading: const SesoriAgentMark(),
              title: SesoriAgentName(name: sesoriName, state: sesoriState),
              subtitle: SesoriAgentStateLine(
                state: sesoriState,
                stateParts: switch (loaded.sesori) {
                  final activity? => sesoriActivityParts(
                    context: context,
                    activity: activity,
                    outage: loaded.sesoriOutage,
                  ),
                  null => [loc.sesoriAgentRestarting],
                },
                details: [loc.sesoriOrchestrator],
              ),
              trailing: const Icon(TablerRegular.chevron_right),
              onTap: onOpenSesori,
            ),
            // Sesori's own list, apart from its chat and from the user's
            // To-dos.
            PregoGroupedRow(
              iconDot: null,
              key: const Key("sesori-agents-sesori-work"),
              selectableText: true,
              // An avatar-sized box, so the text lines up with the other rows.
              leading: SizedBox.square(
                dimension: 32,
                child: Icon(TablerRegular.list_check, size: 20, color: prego.colors.textTertiary),
              ),
              title: Text(loc.sesoriWorkListTitle),
              subtitle: Text(loc.sesoriWorkListRowSubtitle),
              trailing: const Icon(TablerRegular.chevron_right),
              onTap: onOpenSesoriWork,
            ),
            for (final AgentsRow(:agent, :activity, :nextDueAt) in loaded.agents)
              PregoGroupedRow(
                iconDot: null,
                key: Key("sesori-agent-${agent.id}"),
                selectableText: true,
                leading: SesoriAgentInitials(name: agent.name),
                title: SesoriAgentName(
                  name: agent.name,
                  state: SesoriAgentState.ofAgent(agent: agent, activity: activity),
                ),
                subtitle: SesoriAgentStateLine(
                  state: SesoriAgentState.ofAgent(agent: agent, activity: activity),
                  stateParts: sesoriAgentStateParts(context: context, agent: agent, activity: activity),
                  details: [
                    PregoBrandLogo.displayNameFor(agent.pluginId),
                    if (nextDueAt != null) loc.sesoriAgentNextFire(sesoriWhenText(context: context, ms: nextDueAt)),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (agent.label case final label?) PregoTag(label: label, accent: null),
                    const Icon(TablerRegular.chevron_right),
                  ],
                ),
                onTap: () => onOpenAgent(agent: agent),
              ),
          ],
        ),
        if (loaded.retired.isNotEmpty) ...[
          SessionListHeading(heading: loc.sesoriAgentsRetired, isFirst: false, action: null, accent: null),
          PregoGroupedRows(
            children: [
              for (final agent in loaded.retired)
                PregoGroupedRow(
                  iconDot: null,
                  key: Key("sesori-agent-${agent.id}"),
                  selectableText: true,
                  leading: SesoriAgentInitials(name: agent.name),
                  title: Text(agent.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    "${loc.sesoriAgentRetired} · ${PregoBrandLogo.displayNameFor(agent.pluginId)}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(TablerRegular.chevron_right),
                  onTap: () => onOpenAgent(agent: agent),
                ),
            ],
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.lg),
          child: Text(
            loc.sesoriAgentsFooter,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
        ),
      ],
    );
  }
}
