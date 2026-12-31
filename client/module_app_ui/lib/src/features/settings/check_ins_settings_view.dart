import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../session_detail/widgets/transcript_motion.dart";
import "widgets/sesori_settings_rows.dart";
import "widgets/sesori_settings_section.dart";
import "widgets/settings_section.dart";
import "widgets/settings_window_page.dart";

/// Vertical inset between the nav bar and the list.
const double _contentTopPadding = 10.0;

/// The intervals the Every row steps through.
const List<int> _cadenceSteps = [15, 30, 60, 120, 240, 480, 720, 1440];

/// The limits the Daily limit row steps through; zero turns check-ins off.
const List<int> _dailyCapSteps = [0, 6, 12, 24, 48, 96];

/// How often Sesori checks in by itself, for the whole computer, and whether
/// each agent of the open profile runs or paused itself.
class const CheckInsSettingsView({
  super.key,
  required final SettingsPageChrome chrome,
  required final void Function({required SesoriAgentSummary agent}) onOpenAgent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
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
              SesoriSettingsOpen(:final checkIns, :final agents) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SettingsSection(
                    title: loc.settingsCheckInsSesoriSection,
                    child: _CheckInRows(checkIns: checkIns),
                  ),
                  AnimatedBanner(
                    banner: switch (checkIns) {
                      SesoriCheckInsLoaded(:final problem?) => Padding(
                        padding: const EdgeInsetsDirectional.only(top: PregoSpacing.md),
                        child: Text(
                          switch (problem) {
                            SesoriCheckInsProblem.saveFailed => loc.settingsCheckInsSaveFailed,
                            SesoriCheckInsProblem.emptyWindow => loc.settingsCheckInsEmptyWindow,
                          },
                          key: const Key("check-ins-problem"),
                          style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textWarningPrimary),
                        ),
                      ),
                      SesoriCheckInsLoaded() || SesoriCheckInsLoading() || SesoriCheckInsLoadFailed() => null,
                    },
                  ),
                  const SizedBox(height: PregoSpacing.xl),
                  SettingsSection(
                    title: loc.settingsCheckInsAgents,
                    child: _AgentRows(agents: agents, onOpenAgent: onOpenAgent),
                  ),
                  const SizedBox(height: PregoSpacing.md),
                  Text(
                    loc.settingsCheckInsFooter,
                    style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textTertiary),
                  ),
                ],
              ),
            },
          ),
        ),
      ],
    );
  }
}

class const _CheckInRows({required final SesoriCheckIns checkIns}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final settings = switch (checkIns) {
      SesoriCheckInsLoaded(:final settings) => settings,
      SesoriCheckInsLoading() => null,
      SesoriCheckInsLoadFailed() => null,
    };
    if (settings == null) {
      return PregoGroupedRows(
        children: [
          switch (checkIns) {
            SesoriCheckInsLoadFailed() => SesoriSettingsFailedRow(
              title: loc.settingsCheckInsLoadFailed,
              onRetry: context.read<SesoriSettingsCubit>().refresh,
            ),
            SesoriCheckInsLoading() || SesoriCheckInsLoaded() => SesoriSettingsLoadingRow(
              title: loc.settingsCheckInsTitle,
            ),
          },
        ],
      );
    }
    final cubit = context.read<SesoriSettingsCubit>();
    void edit(CheckInSettings next) => cubit.editCheckIns(settings: next);
    final quietHours = settings.quietHours;
    return PregoAnimatedSize(
      duration: transcriptMotionDuration,
      curve: transcriptMotionCurve,
      alignment: Alignment.topCenter,
      child: PregoGroupedRows(
        children: [
          _StepperRow(
            key: const Key("check-ins-every"),
            icon: TablerRegular.repeat,
            title: loc.settingsCheckInsEvery,
            value: checkInsInterval(loc: loc, minutes: settings.cadenceMinutes),
            current: settings.cadenceMinutes,
            steps: _cadenceSteps,
            lowerLabel: loc.settingsCheckInsMoreOften,
            raiseLabel: loc.settingsCheckInsLessOften,
            onChanged: (minutes) => edit(settings.copyWith(cadenceMinutes: minutes)),
          ),
          PregoGroupedRow(
            iconDot: null,
            icon: TablerRegular.moon,
            title: Text(loc.settingsCheckInsOnlyBetween),
            trailing: PregoSwitch(
              key: const Key("check-ins-only-between"),
              value: quietHours != null,
              onChanged: (on) => edit(
                settings.copyWith(quietHours: on ? CheckInSettings.defaults.quietHours : null),
              ),
            ),
          ),
          // The active window is the quiet hours turned inside out: check-ins
          // start when the quiet hours end, and stop when they start.
          if (quietHours != null) ...[
            _TimeRow(
              key: const Key("check-ins-from"),
              label: loc.settingsCheckInsFrom,
              minuteOfDay: quietHours.endMinute,
              onChanged: (minute) => edit(settings.copyWith(quietHours: quietHours.copyWith(endMinute: minute))),
            ),
            _TimeRow(
              key: const Key("check-ins-until"),
              label: loc.settingsCheckInsUntil,
              minuteOfDay: quietHours.startMinute,
              onChanged: (minute) => edit(settings.copyWith(quietHours: quietHours.copyWith(startMinute: minute))),
            ),
          ],
          _StepperRow(
            key: const Key("check-ins-daily-limit"),
            icon: TablerRegular.gauge,
            title: loc.settingsCheckInsDailyLimit,
            value: loc.settingsCheckInsPerDay(settings.dailyCheckInCap),
            current: settings.dailyCheckInCap,
            steps: _dailyCapSteps,
            lowerLabel: loc.settingsCheckInsLowerLimit,
            raiseLabel: loc.settingsCheckInsRaiseLimit,
            onChanged: (cap) => edit(settings.copyWith(dailyCheckInCap: cap)),
          ),
          PregoGroupedRow(
            iconDot: null,
            icon: TablerRegular.refresh,
            title: Text(loc.settingsCheckInsContinueAfterLimit),
            trailing: PregoSwitch(
              key: const Key("check-ins-continue-after-limit"),
              value: settings.autoContinueAfterQuota,
              onChanged: (on) => edit(settings.copyWith(autoContinueAfterQuota: on)),
            ),
          ),
        ],
      ),
    );
  }
}

/// A value stepped through [steps] with minus and plus buttons. A [current]
/// value between steps, set elsewhere, steps to its nearest neighbours.
class const _StepperRow({
  super.key,
  required final IconData icon,
  required final String title,
  required final String value,
  required final int current,
  required final List<int> steps,
  required final String lowerLabel,
  required final String raiseLabel,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final lower = steps.reversed.where((step) => step < current).firstOrNull;
    final higher = steps.where((step) => step > current).firstOrNull;
    return PregoGroupedRow(
      iconDot: null,
      icon: icon,
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: PregoSpacing.sm,
        children: [
          Text(value, style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textTertiary)),
          PregoButtonsSolid.iconOnly(
            leadingIcon: TablerRegular.minus,
            semanticLabel: lowerLabel,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.sm,
            onPressed: lower == null ? null : () => onChanged(lower),
          ),
          PregoButtonsSolid.iconOnly(
            leadingIcon: TablerRegular.plus,
            semanticLabel: raiseLabel,
            hierarchy: PregoButtonsSolidHierarchy.secondary,
            size: PregoButtonsSolidSize.sm,
            onPressed: higher == null ? null : () => onChanged(higher),
          ),
        ],
      ),
    );
  }
}

class const _TimeRow({
  super.key,
  required final String label,
  required final int minuteOfDay,
  required final ValueChanged<int> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final time = DateTime(2000, 1, 1, minuteOfDay ~/ 60, minuteOfDay % 60);
    return PregoDateTimeField(
      icon: TablerRegular.clock,
      label: label,
      valueLabel: context.formatTimeOfDay(time.millisecondsSinceEpoch),
      value: time,
      mode: PregoDateTimeFieldMode.time,
      minimum: null,
      maximum: null,
      onChanged: (moment) => onChanged(moment.hour * 60 + moment.minute),
    );
  }
}

/// Each agent, and whether it runs or paused itself.
class const _AgentRows({
  required final SesoriSettingsAgents agents,
  required final void Function({required SesoriAgentSummary agent}) onOpenAgent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    return PregoGroupedRows(
      children: switch (agents) {
        SesoriSettingsAgentsLoading() => [SesoriSettingsLoadingRow(title: loc.settingsCheckInsAgents)],
        SesoriSettingsAgentsLoadFailed() => [
          SesoriSettingsFailedRow(
            title: loc.settingsCheckInsAgentsLoadFailed,
            onRetry: context.read<SesoriSettingsCubit>().refresh,
          ),
        ],
        SesoriSettingsAgentsLoaded(skills: SesoriProfileSkills(agents: [])) => [
          PregoGroupedRow(iconDot: null, icon: TablerRegular.robot, title: Text(loc.settingsCheckInsNoAgents)),
        ],
        SesoriSettingsAgentsLoaded(skills: SesoriProfileSkills(:final agents)) => [
          for (final agent in agents)
            PregoGroupedRow(
              iconDot: null,
              key: ValueKey("check-ins-agent-${agent.id}"),
              icon: TablerRegular.robot,
              title: Text(agent.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                switch (agent.pause) {
                  null => loc.settingsCheckInsAgentRunning,
                  SesoriAgentPauseSummary(pausedBy: SesoriAgentPausedBy.user) => loc.settingsCheckInsAgentPausedByYou,
                  SesoriAgentPauseSummary(pausedBy: SesoriAgentPausedBy.sesori, :final reason) =>
                    loc.settingsCheckInsAgentPausedBySesori(reason),
                  SesoriAgentPauseSummary(pausedBy: SesoriAgentPausedBy.self, :final reason) =>
                    loc.settingsCheckInsAgentPaused(reason),
                  SesoriAgentPauseSummary(pausedBy: SesoriAgentPausedBy.unknown, :final reason) =>
                    loc.settingsCheckInsAgentPausedOther(reason),
                },
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(TablerRegular.chevron_right),
              onTap: () => onOpenAgent(agent: agent),
            ),
        ],
      },
    );
  }
}
