import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "settings_section.dart";

/// The open Sesori profile's settings on the Settings landing page: the
/// harness Sesori runs on, and the Check-ins and Skills pages. Shows nothing
/// while no profile is open.
class const SesoriSettingsSection({
  super.key,
  required final VoidCallback onOpenCheckIns,
  required final VoidCallback onOpenSkills,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final valueStyle = prego.textTheme.textMd.regular.copyWith(color: prego.colors.textTertiary);
    switch (context.watch<SesoriSettingsCubit>().state) {
      case SesoriSettingsClosed():
        return const SizedBox.shrink();
      case SesoriSettingsOpen(:final profileName, :final pluginId, :final checkIns):
        final checkInsValue = switch (checkIns) {
          SesoriCheckInsLoaded(:final settings) => checkInsSummary(loc: loc, settings: settings),
          SesoriCheckInsLoading() || SesoriCheckInsLoadFailed() => null,
        };
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
          child: SettingsSection(
            title: loc.settingsSesoriSection(profileName),
            child: PregoGroupedRows(
              children: [
                // ponytail: read-only until switching Sesori's harness lands.
                PregoGroupedRow(
                  icon: TablerRegular.cpu,
                  title: Text(loc.settingsSesoriAi),
                  trailing: Text(PregoBrandLogo.displayNameFor(pluginId), style: valueStyle),
                ),
                PregoGroupedRow(
                  key: const Key("sesori-settings-check-ins"),
                  icon: TablerRegular.clock,
                  title: Text(loc.settingsCheckInsTitle),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: PregoSpacing.xl,
                    children: [
                      if (checkInsValue != null) Text(checkInsValue, style: valueStyle),
                      const Icon(TablerRegular.chevron_right),
                    ],
                  ),
                  onTap: onOpenCheckIns,
                ),
                PregoGroupedRow(
                  key: const Key("sesori-settings-skills"),
                  icon: TablerRegular.school,
                  title: Text(loc.settingsSkillsTitle),
                  trailing: const Icon(TablerRegular.chevron_right),
                  onTap: onOpenSkills,
                ),
              ],
            ),
          ),
        );
    }
  }
}

/// "Every 2 hours", or "Off" when no check-in may run.
String checkInsSummary({required AppLocalizations loc, required CheckInSettings settings}) =>
    settings.dailyCheckInCap == 0
    ? loc.settingsCheckInsOff
    : loc.settingsCheckInsEverySummary(checkInsInterval(loc: loc, minutes: settings.cadenceMinutes));

/// "30 min", "2 hours".
String checkInsInterval({required AppLocalizations loc, required int minutes}) =>
    minutes % 60 == 0 ? loc.settingsCheckInsHours(minutes ~/ 60) : loc.settingsCheckInsMinutes(minutes);

/// A Sesori settings group still loading.
class const SesoriSettingsLoadingRow({super.key, required final String title}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoGroupedRow(
    icon: TablerRegular.loader_2,
    title: Text(title),
    trailing: const PregoActivityIndicator(color: null),
  );
}

/// A Sesori settings group that failed to load, with a Retry button.
class const SesoriSettingsFailedRow({super.key, required final String title}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PregoGroupedRow(
    icon: TablerRegular.alert_circle,
    title: Text(title),
    trailing: PregoButtonsSolid(
      label: context.loc.settingsSesoriRetry,
      hierarchy: PregoButtonsSolidHierarchy.secondary,
      size: PregoButtonsSolidSize.sm,
      onPressed: () => unawaited(context.read<SesoriSettingsCubit>().refresh()),
    ),
  );
}

/// The one line a Sesori settings page shows while no profile is open.
class const SesoriSettingsNoProfile({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Text(
      context.loc.settingsSesoriNoProfile,
      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
    );
  }
}
