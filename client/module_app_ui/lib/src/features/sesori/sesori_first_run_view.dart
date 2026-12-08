import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";

/// Sesori's first run on a computer: pick the harness its orchestrator runs
/// on. A harness that is not set up links to its settings instead.
/// [onOpenSessions] leads to the session list for those not setting up yet.
class const SesoriFirstRunView({
  super.key,
  required final List<SesoriEligibleHarness> harnesses,
  required final SesoriFirstRunSetup setup,
  required final void Function({required String pluginId}) onUse,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onOpenSessions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final failedHarness = switch (setup) {
      SesoriFirstRunFailed(:final pluginId) => harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull,
      SesoriFirstRunIdle() || SesoriFirstRunSettingUp() => null,
    };
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(PregoSpacing.x2l),
        children: [
          Text(
            loc.sesoriFirstRunTitle,
            style: prego.textTheme.displayXs.bold.copyWith(color: prego.colors.textPrimary),
          ),
          const SizedBox(height: PregoSpacing.sm),
          Text(
            loc.sesoriFirstRunIntro,
            style: prego.textTheme.textMd.regular.copyWith(color: prego.colors.textSecondary),
          ),
          const SizedBox(height: PregoSpacing.x2l),
          Text(
            loc.sesoriFirstRunFound.toUpperCase(),
            style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.sm),
          if (harnesses.isEmpty) ...[
            Text(
              loc.sesoriFirstRunNone,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
            const SizedBox(height: PregoSpacing.md),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: PregoButtonsSolid(
                key: const Key("sesori-first-run-set-up-ai"),
                label: loc.sesoriFirstRunSetUpAi,
                hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                size: PregoButtonsSolidSize.md,
                onPressed: onOpenHarnessSettings,
              ),
            ),
          ] else
            DecoratedBox(
              decoration: BoxDecoration(
                color: prego.colors.bgSurface1,
                border: Border.all(color: prego.colors.borderSecondary),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  for (final (index, harness) in harnesses.indexed) ...[
                    if (index > 0) Divider(height: 1, thickness: 1, color: prego.colors.borderSecondary),
                    _HarnessRow(
                      harness: harness,
                      setup: setup,
                      onUse: () => onUse(pluginId: harness.pluginId),
                      onOpenHarnessSettings: onOpenHarnessSettings,
                    ),
                  ],
                ],
              ),
            ),
          // The failure grows in below the list, so nothing above it moves.
          AnimatedSize(
            duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: failedHarness == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: PregoSpacing.md),
                    child: Text(
                      loc.sesoriFirstRunFailed(failedHarness.name),
                      style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textErrorPrimary),
                    ),
                  ),
          ),
          const SizedBox(height: PregoSpacing.lg),
          Text(
            loc.sesoriFirstRunFooter,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PregoButtonsSolid(
              key: const Key("sesori-first-run-open-sessions"),
              label: loc.sesoriOpenSessions,
              hierarchy: PregoButtonsSolidHierarchy.link,
              size: PregoButtonsSolidSize.md,
              onPressed: onOpenSessions,
            ),
          ),
        ],
      ),
    );
  }
}

class const _HarnessRow({
  required final SesoriEligibleHarness harness,
  required final SesoriFirstRunSetup setup,
  required final VoidCallback onUse,
  required final VoidCallback onOpenHarnessSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final settingUp = switch (setup) {
      SesoriFirstRunSettingUp(:final pluginId) => pluginId,
      SesoriFirstRunIdle() || SesoriFirstRunFailed() => null,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  harness.name,
                  style: prego.textTheme.textMd.medium.copyWith(
                    color: harness.available ? prego.colors.textPrimary : prego.colors.textTertiary,
                  ),
                ),
                Text(
                  harness.available ? loc.sesoriFirstRunReady : loc.sesoriFirstRunNotSetUp,
                  style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(width: PregoSpacing.md),
          if (harness.available)
            PregoButtonsSolid(
              key: Key("sesori-first-run-use-${harness.pluginId}"),
              label: loc.sesoriFirstRunUse,
              hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
              size: PregoButtonsSolidSize.sm,
              isLoading: settingUp == harness.pluginId,
              // One pick at a time: the others wait while a setup runs.
              onPressed: settingUp == null ? onUse : null,
            )
          else
            PregoButtonsSolid(
              key: Key("sesori-first-run-how-${harness.pluginId}"),
              label: loc.sesoriFirstRunHow,
              hierarchy: PregoButtonsSolidHierarchy.link,
              size: PregoButtonsSolidSize.sm,
              trailingIcon: TablerRegular.chevron_right,
              onPressed: onOpenHarnessSettings,
            ),
        ],
      ),
    );
  }
}
