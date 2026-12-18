import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../sesori/sesori_ai_sheet.dart";
import "settings_section.dart";

/// The open Sesori profile's settings on the Settings landing page: the AI
/// Sesori runs on, and the Check-ins and Skills pages when their callbacks
/// are given. Shows nothing while no profile is open.
class const SesoriSettingsSection({
  super.key,
  required final VoidCallback? onOpenCheckIns,
  required final VoidCallback? onOpenSkills,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final valueStyle = prego.textTheme.textMd.regular.copyWith(color: prego.colors.textTertiary);
    switch (context.watch<SesoriSettingsCubit>().state) {
      case SesoriSettingsClosed():
        return const SizedBox.shrink();
      case SesoriSettingsOpen(:final profileName, :final pluginId, :final ai, :final checkIns):
        final onOpenCheckIns = this.onOpenCheckIns;
        final onOpenSkills = this.onOpenSkills;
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
                PregoGroupedRow(
                  iconDot: null,
                  key: const Key("sesori-settings-ai"),
                  // The touch row's height on desktop too: the row opens a sheet.
                  minHeight: _aiRowHeight,
                  icon: TablerRegular.cpu,
                  // The value sits in the title's row, so it gives way first: the
                  // name stays whole and a long value ends in an ellipsis.
                  title: Row(
                    spacing: PregoSpacing.xl,
                    children: [
                      Text(loc.settingsSesoriAi),
                      Expanded(
                        child: Text(
                          _aiText(loc: loc, pluginId: pluginId, ai: ai),
                          style: valueStyle,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  trailing: const Icon(TablerRegular.chevron_right),
                  onTap: () => _tapAi(context: context, ai: ai),
                ),
                if (onOpenCheckIns != null)
                  PregoGroupedRow(
                    iconDot: null,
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
                if (onOpenSkills != null)
                  PregoGroupedRow(
                    iconDot: null,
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

/// The height of the Sesori's AI row, on touch and pointer alike.
const double _aiRowHeight = 52;

/// `Claude Code · Opus 5.5 · High`, or only the harness while the rest is not
/// loaded.
String _aiText({required AppLocalizations loc, required String pluginId, required SesoriSettingsAi ai}) => switch (ai) {
  SesoriSettingsAiLoaded(ai: SesoriOrchestratorAi(:final pluginId, :final model, :final accountId, :final accounts)) =>
    sesoriAiText(
      loc: loc,
      pluginId: pluginId,
      model: model,
      account: accounts[pluginId]?.where((account) => account.id == accountId).firstOrNull,
    ),
  SesoriSettingsAiLoading() ||
  SesoriSettingsAiLoadFailed() ||
  SesoriSettingsAiOlderBridge() => PregoBrandLogo.displayNameFor(pluginId),
};

/// Opens Sesori's AI sheet, or says why it cannot open now.
void _tapAi({required BuildContext context, required SesoriSettingsAi ai}) {
  final loc = context.loc;
  final cubit = context.read<SesoriSettingsCubit>();
  final presenter = PregoPopupAlertPresenter.of(context);
  switch (ai) {
    case SesoriSettingsAiLoaded(ai: final current, :final harnesses):
      unawaited(
        showSesoriAiSheet(
          context: context,
          name: loc.settingsAppName,
          harnesses: harnesses,
          current: (pluginId: current.pluginId, model: current.model, accountId: current.accountId),
          busy: cubit.orchestratorBusy(),
          loadModels: cubit.loadModels,
          accountsOf: ({required pluginId}) => current.accounts[pluginId] ?? const [],
          // Bound to the chat shown, so a sheet left open while Sesori moves
          // elsewhere changes nothing there.
          setModel: ({required model}) => cubit.setModel(sessionId: current.sessionId, model: model),
          setAccount: ({required accountId}) => cubit.setAccount(sessionId: current.sessionId, accountId: accountId),
          switchHarness: ({required pluginId, required model, required accountId}) => cubit.setHarness(
            sessionId: current.sessionId,
            pluginId: pluginId,
            model: model,
            accountId: accountId,
          ),
        ),
      );
    case SesoriSettingsAiLoading():
      presenter.show(title: loc.settingsSesoriAiLoading, variant: PregoPopupAlertsNotificationsVariant.info);
    case SesoriSettingsAiLoadFailed():
      unawaited(cubit.refresh());
      presenter.show(title: loc.settingsSesoriAiLoadFailed, variant: PregoPopupAlertsNotificationsVariant.error);
    case SesoriSettingsAiOlderBridge():
      presenter.show(title: loc.sesoriAiOlderBridge, variant: PregoPopupAlertsNotificationsVariant.error);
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
