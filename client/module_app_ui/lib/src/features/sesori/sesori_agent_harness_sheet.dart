import "package:material_ui/material_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "sesori_first_run_view.dart";

/// Lets the user pick the harness the agent [name] moves to from [harnesses],
/// the one it runs on left out. A harness that cannot start now says why when
/// tapped. Returns the picked one, or null when the sheet is dismissed.
Future<SesoriEligibleHarness?> showSesoriAgentHarnessSheet({
  required BuildContext context,
  required String name,
  required List<SesoriEligibleHarness> harnesses,
}) {
  final loc = context.loc;
  return showPregoModal<SesoriEligibleHarness>(
    context: context,
    title: loc.sesoriAgentHarness,
    builder: (sheetContext) {
      final prego = sheetContext.prego;
      return Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.sesoriAgentHarnessIntro(name),
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
            for (final harness in harnesses) ...[
              const SizedBox(height: PregoSpacing.md),
              PregoButtonsSolid(
                key: Key("sesori-agent-harness-${harness.pluginId}"),
                label: harness.available
                    ? harness.name
                    : "${harness.name} · ${sesoriHarnessUnavailableText(loc: loc, reason: harness.unavailableReason)}",
                hierarchy: harness.available
                    ? PregoButtonsSolidHierarchy.secondary
                    : PregoButtonsSolidHierarchy.tertiary,
                size: PregoButtonsSolidSize.xl,
                fullWidth: true,
                // ignore: no_slop_linter/avoid_navigator_of, pops the sheet showSesoriAgentHarnessSheet pushed
                onPressed: harness.available
                    ? () => Navigator.of(sheetContext).pop(harness)
                    : () => PregoPopupAlertPresenter.of(sheetContext).show(
                        title: loc.sesoriAgentHarnessUnavailable(harness.name),
                        variant: PregoPopupAlertsNotificationsVariant.error,
                      ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Asks whether to move the agent [name] to [harness], on [model]; says the
/// running turn stops when [busy]. True for Move.
Future<bool?> showSesoriAgentMoveDialog({
  required BuildContext context,
  required String name,
  required String harness,
  required String model,
  required bool busy,
}) {
  final loc = context.loc;
  return showPregoModal<bool>(
    context: context,
    title: loc.sesoriAgentMoveTitle(name, harness),
    builder: (sheetContext) {
      final prego = sheetContext.prego;
      return Padding(
        padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [loc.sesoriAgentMoveBody(model), if (busy) loc.sesoriAgentMoveBusy].join(" "),
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
            const SizedBox(height: PregoSpacing.x2l),
            PregoButtonsSolid(
              key: const Key("sesori-agent-move"),
              label: loc.sesoriAgentMove,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.xl,
              fullWidth: true,
              // ignore: no_slop_linter/avoid_navigator_of, pops the dialog showSesoriAgentMoveDialog pushed
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            const SizedBox(height: PregoSpacing.md),
            PregoButtonsSolid(
              key: const Key("sesori-agent-move-cancel"),
              label: loc.sesoriAgentMoveCancel,
              hierarchy: PregoButtonsSolidHierarchy.tertiary,
              size: PregoButtonsSolidSize.xl,
              fullWidth: true,
              // ignore: no_slop_linter/avoid_navigator_of, pops the dialog showSesoriAgentMoveDialog pushed
              onPressed: () => Navigator.of(sheetContext).pop(false),
            ),
          ],
        ),
      );
    },
  );
}
