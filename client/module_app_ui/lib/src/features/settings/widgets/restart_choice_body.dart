import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "restart_impact_lines.dart";

enum RestartChoice() {
  now,
  whenIdle,
  cancelScheduled,
}

/// Asks when Sesori Desktop restarts into its update, or what to do with a
/// restart that waits ([scheduled]). Pops a [RestartChoice], or null to leave
/// everything as it is.
class const RestartChoiceBody({
  super.key,

  /// Null while the sheet closes because the offer went.
  required final String? lead,

  /// Null when the bridge couldn't say what a restart stops.
  required final RestartImpact? impact,
  required final bool scheduled,

  /// A request is on its way, so no other can start.
  required final bool busy,
  required final bool offersWhenIdle,
}) extends StatelessWidget {
  /// The [lead] while a restart into [version] waits. A null [waitingFor] is a
  /// bridge that doesn't say what for.
  static String waitingLead({
    required AppLocalizations loc,
    required String version,
    required RestartWait? waitingFor,
  }) => waitingFor == null
      ? loc.settingsDesktopRestartSheetScheduled(version)
      : loc.settingsDesktopRestartSheetWaiting(version, RestartImpactLines.waitLabel(loc: loc, wait: waitingFor));

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    void choose(RestartChoice choice) => context.popModal(choice);
    final bodyStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lead case final lead?) Text(lead, style: bodyStyle),
          if (scheduled && (impact?.secretCount ?? 0) > 0) ...[
            const SizedBox(height: PregoSpacing.sm),
            Text(loc.settingsDesktopRestartSheetSecretRule, style: bodyStyle),
          ],
          const SizedBox(height: PregoSpacing.lg),
          RestartImpactLines(impact: impact),
          if (!scheduled && offersWhenIdle) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(_idleRule(loc: loc), style: bodyStyle),
          ],
          const SizedBox(height: PregoSpacing.x2l),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: PregoSpacing.md,
            children: [
              PregoButtonsSolid(
                key: const Key("desktop_restart_now"),
                label: loc.settingsDesktopRestartNow,
                hierarchy: PregoButtonsSolidHierarchy.primary,
                size: PregoButtonsSolidSize.xl,
                fullWidth: true,
                onPressed: busy ? null : () => choose(RestartChoice.now),
              ),
              if (scheduled)
                PregoButtonsSolid(
                  key: const Key("desktop_restart_cancel_scheduled"),
                  label: loc.settingsDesktopRestartCancelScheduled,
                  hierarchy: PregoButtonsSolidHierarchy.secondary,
                  size: PregoButtonsSolidSize.xl,
                  fullWidth: true,
                  onPressed: busy ? null : () => choose(RestartChoice.cancelScheduled),
                )
              else if (offersWhenIdle && impact != null)
                PregoButtonsSolid(
                  key: const Key("desktop_restart_when_idle"),
                  label: loc.settingsDesktopRestartWhenIdle,
                  hierarchy: PregoButtonsSolidHierarchy.secondary,
                  size: PregoButtonsSolidSize.xl,
                  fullWidth: true,
                  onPressed: busy ? null : () => choose(RestartChoice.whenIdle),
                ),
              PregoButtonsSolid(
                key: const Key("desktop_restart_dismiss"),
                label: scheduled ? loc.settingsDesktopRestartSheetKeepWaiting : loc.settingsDesktopRestartSheetCancel,
                hierarchy: PregoButtonsSolidHierarchy.tertiary,
                size: PregoButtonsSolidSize.xl,
                fullWidth: true,
                onPressed: () => context.popModal(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// What "Restart when idle" waits for.
  String _idleRule({required AppLocalizations loc}) {
    final impact = this.impact;
    if (impact == null) return loc.settingsDesktopRestartSheetIdleRule;
    final rule = impact.unseenPluginIds.isEmpty
        ? loc.settingsDesktopRestartSheetLossRule
        : loc.settingsDesktopRestartSheetLossAndQuietRule(
            RestartImpactLines.harnesses(loc: loc, pluginIds: impact.unseenPluginIds),
          );
    return impact.secretCount == 0 ? rule : "$rule ${loc.settingsDesktopRestartSheetSecretRule}";
  }
}
