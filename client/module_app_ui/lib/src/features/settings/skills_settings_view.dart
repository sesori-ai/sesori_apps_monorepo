import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "widgets/sesori_settings_rows.dart";
import "widgets/settings_section.dart";
import "widgets/settings_window_page.dart";

/// Vertical inset between the nav bar and the list.
const double _contentTopPadding = 10.0;

/// What the open profile's Sesori and agents learned, by who loads it:
/// everyone, Sesori only, or each agent.
class const SkillsSettingsView({
  super.key,
  required final SettingsPageChrome chrome,
  required final void Function({required SesoriAgentSummary agent}) onOpenAgent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final state = context.watch<SesoriSettingsCubit>().state;
    return SettingsChromePage(
      chrome: chrome,
      onRefresh: context.read<SesoriSettingsCubit>().refresh,
      slivers: [
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            PregoSpacing.xl,
            _contentTopPadding,
            PregoSpacing.xl,
            PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverToBoxAdapter(
            child: switch (state) {
              SesoriSettingsClosed() => const SesoriSettingsNoProfile(),
              SesoriSettingsOpen(agents: SesoriSettingsAgentsLoading()) => PregoGroupedRows(
                children: [SesoriSettingsLoadingRow(title: loc.settingsSkillsTitle)],
              ),
              SesoriSettingsOpen(agents: SesoriSettingsAgentsLoadFailed()) => PregoGroupedRows(
                children: [
                  SesoriSettingsFailedRow(
                    title: loc.settingsCheckInsAgentsLoadFailed,
                    onRetry: context.read<SesoriSettingsCubit>().refresh,
                  ),
                ],
              ),
              SesoriSettingsOpen(agents: SesoriSettingsAgentsLoaded(:final skills)) => _SkillGroups(
                loaded: skills,
                onOpenAgent: onOpenAgent,
              ),
            },
          ),
        ),
      ],
    );
  }
}

class const _SkillGroups({
  required final SesoriProfileSkills loaded,
  required final void Function({required SesoriAgentSummary agent}) onOpenAgent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final agentsWithSkills = [
      for (final agent in loaded.agents)
        if (loaded.byAgent[agent.id] case final skills? when skills.isNotEmpty) (agent: agent, skills: skills),
    ];
    final sections = [
      if (loaded.everyone.isNotEmpty)
        SettingsSection(
          title: loc.settingsSkillsEveryone,
          child: _SkillRows(skills: loaded.everyone, agents: loaded.agents),
        ),
      if (loaded.sesoriOnly.isNotEmpty)
        SettingsSection(
          title: loc.settingsSkillsSesoriOnly,
          child: _SkillRows(skills: loaded.sesoriOnly, agents: loaded.agents),
        ),
      if (agentsWithSkills.isNotEmpty)
        SettingsSection(
          title: loc.settingsSkillsAgents,
          child: PregoGroupedRows(
            children: [
              // Newest first, so the first is the newest.
              for (final (:agent, :skills) in agentsWithSkills)
                PregoGroupedRow(
                  iconDot: null,
                  key: ValueKey("skills-agent-${agent.id}"),
                  icon: TablerRegular.robot,
                  title: Text(
                    loc.settingsSkillsAgentCount(agent.name, skills.length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    loc.settingsSkillsAgentNewest(skills.first.name, _day(context: context, skill: skills.first)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(TablerRegular.chevron_right),
                  onTap: () => onOpenAgent(agent: agent),
                ),
            ],
          ),
        ),
    ];
    if (sections.isEmpty) {
      return Text(
        loc.settingsSkillsEmpty,
        style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PregoSpacing.xl,
      children: sections,
    );
  }
}

class const _SkillRows({required final List<SesoriSkill> skills, required final List<SesoriAgentSummary> agents})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final names = {for (final agent in agents) agent.id: agent.name};
    return PregoGroupedRows(
      children: [
        for (final skill in skills)
          PregoGroupedRow(
            iconDot: null,
            key: ValueKey("skills-skill-${skill.id}"),
            icon: TablerRegular.school,
            title: Text(skill.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              switch ((skill.learnedByAgentId, names[skill.learnedByAgentId])) {
                (null, _) => loc.settingsSkillsLearnedBySesori(_day(context: context, skill: skill)),
                (_, final agent?) => loc.settingsSkillsLearnedByAgent(agent, _day(context: context, skill: skill)),
                (_, null) => loc.settingsSkillsLearnedByRemovedAgent(_day(context: context, skill: skill)),
              },
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

String _day({required BuildContext context, required SesoriSkill skill}) =>
    context.formatDayLabel(day: DateTime.fromMillisecondsSinceEpoch(skill.createdAt));
