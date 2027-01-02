import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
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

  /// As in [RestartImpactLines].
  required final bool impactIncomplete,

  /// As in [RestartImpactLines].
  required final int unsentFileCount,
  required final bool scheduled,

  /// A request is on its way, so no other can start.
  required final bool busy,
  required final WhenIdleRestart whenIdle,
}) extends StatelessWidget {
  /// The [lead] while a restart into [version] waits. A null [waitingFor] is a
  /// bridge that doesn't say what for; [lossAware] is whether it waits until the
  /// restart loses nothing, not for a fixed time.
  static String waitingLead({
    required AppLocalizations loc,
    required String version,
    required RestartWait? waitingFor,
    required bool lossAware,
  }) => switch (waitingFor) {
    final wait? => loc.settingsDesktopRestartSheetWaiting(version, RestartImpactLines.waitLabel(loc: loc, wait: wait)),
    null when lossAware => loc.settingsDesktopRestartSheetScheduledLossAware(version),
    null => loc.settingsDesktopRestartSheetScheduled(version),
  };

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    void choose(RestartChoice choice) => context.popModal(choice);
    final idleRule = scheduled ? null : _idleRule(loc: loc);
    final bodyStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (lead case final lead?) Text(lead, style: bodyStyle),
          if (_notWaitedFor(loc: loc) case final rule? when scheduled) ...[
            const SizedBox(height: PregoSpacing.sm),
            Text(rule, style: bodyStyle),
          ],
          const SizedBox(height: PregoSpacing.lg),
          RestartImpactLines(impact: impact, impactIncomplete: impactIncomplete, unsentFileCount: unsentFileCount),
          if (idleRule != null) ...[
            const SizedBox(height: PregoSpacing.lg),
            Text(
              [idleRule, ?_notWaitedFor(loc: loc)].join(" "),
              style: bodyStyle,
            ),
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
              else if (idleRule != null)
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

  /// What "Restart when idle" waits for, or null when it isn't offered.
  String? _idleRule({required AppLocalizations loc}) => switch (whenIdle) {
    WhenIdleRestartNotOffered() => null,
    WhenIdleRestartAfterQuietWindow() => loc.settingsDesktopRestartSheetIdleRule,
    WhenIdleRestartUntilNothingIsLost(:final quietPluginIds) =>
      quietPluginIds.isEmpty
          ? loc.settingsDesktopRestartSheetLossRule
          : loc.settingsDesktopRestartSheetLossAndQuietRule(
              RestartImpactLines.harnesses(loc: loc, pluginIds: quietPluginIds),
            ),
  };

  /// What goes although "Restart when idle" waits, or null for nothing.
  String? _notWaitedFor({required AppLocalizations loc}) => switch ((
    secrets: (impact?.secretCount ?? 0) > 0,
    files: unsentFileCount > 0,
  )) {
    (secrets: true, files: true) => loc.settingsDesktopRestartSheetSecretAndFilesRule,
    (secrets: true, files: false) => loc.settingsDesktopRestartSheetSecretRule,
    (secrets: false, files: true) => loc.settingsDesktopRestartSheetFilesRule,
    (secrets: false, files: false) => null,
  };
}
