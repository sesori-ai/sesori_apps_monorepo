import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";

/// Sesori's first run on a computer: pick the harness its orchestrator runs
/// on. A harness that is not set up links to its settings instead.
/// [onOpenSettings] leads to Settings, to switch computers or sign out.
class const SesoriFirstRunView({
  super.key,
  required final List<SesoriEligibleHarness> harnesses,
  required final SesoriFirstRunSetup setup,
  required final void Function({required String pluginId}) onUse,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onOpenSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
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
          SesoriHarnessPicker(
            harnesses: harnesses,
            setup: setup,
            onUse: onUse,
            onOpenHarnessSettings: onOpenHarnessSettings,
          ),
          const SizedBox(height: PregoSpacing.lg),
          Text(
            loc.sesoriFirstRunFooter,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.sm),
          Text(
            loc.sesoriFirstRunPrivacy,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: PregoSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PregoButtonsSolid(
              key: const Key("sesori-first-run-open-settings"),
              label: loc.settingsTitle,
              hierarchy: PregoButtonsSolidHierarchy.link,
              size: PregoButtonsSolidSize.md,
              onPressed: onOpenSettings,
            ),
          ),
        ],
      ),
    );
  }
}

/// The harnesses Sesori can run on, each with Use, or a link to its settings
/// while it is not set up, and below them why the last pick failed. With no
/// harness at all it offers to set one up.
class const SesoriHarnessPicker({
  super.key,
  required final List<SesoriEligibleHarness> harnesses,
  required final SesoriFirstRunSetup setup,
  required final void Function({required String pluginId}) onUse,
  required final VoidCallback onOpenHarnessSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final failedHarness = switch (setup) {
      SesoriFirstRunFailed(:final pluginId) => harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull,
      SesoriFirstRunIdle() || SesoriFirstRunSettingUp() => null,
    };
    if (harnesses.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            loc.sesoriFirstRunNone,
            style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
          ),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("sesori-first-run-set-up-ai"),
            label: loc.sesoriFirstRunSetUpAi,
            hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
            size: PregoButtonsSolidSize.md,
            onPressed: onOpenHarnessSettings,
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                  settingUp: switch (setup) {
                    SesoriFirstRunSettingUp(:final pluginId) =>
                      harnesses.where((harness) => harness.pluginId == pluginId).firstOrNull,
                    SesoriFirstRunIdle() || SesoriFirstRunFailed() => null,
                  },
                  onUse: () => onUse(pluginId: harness.pluginId),
                  onOpenHarnessSettings: onOpenHarnessSettings,
                ),
              ],
            ],
          ),
        ),
        // The failure grows in below the list, so nothing above it moves.
        PregoAnimatedSize(
          duration: const Duration(milliseconds: 200),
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
      ],
    );
  }
}

class const _HarnessRow({
  required final SesoriEligibleHarness harness,

  /// The harness Sesori is starting on, if a pick is under way.
  required final SesoriEligibleHarness? settingUp,
  required final VoidCallback onUse,
  required final VoidCallback onOpenHarnessSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    // One pick at a time: while a setup runs, the other buttons say so, and
    // harness settings wait so the finished setup closes the right screen.
    final explainBusy = switch (settingUp) {
      null => null,
      final busy => () => PregoPopupAlertPresenter.of(context).show(title: loc.sesoriHarnessBusy(busy.name)),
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
                  harness.available
                      ? loc.sesoriFirstRunReady
                      : sesoriHarnessUnavailableText(loc: loc, harness: harness),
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
              isLoading: settingUp?.pluginId == harness.pluginId,
              // The loading button takes no taps.
              onPressed: explainBusy ?? onUse,
            )
          else
            PregoButtonsSolid(
              key: Key("sesori-first-run-how-${harness.pluginId}"),
              label: harness.unavailableReason == SesoriHarnessUnavailableReason.signInRequired
                  ? loc.sesoriFirstRunSignIn
                  : loc.sesoriFirstRunHow,
              hierarchy: PregoButtonsSolidHierarchy.link,
              size: PregoButtonsSolidSize.sm,
              trailingIcon: TablerRegular.chevron_right,
              onPressed: explainBusy ?? onOpenHarnessSettings,
            ),
        ],
      ),
    );
  }
}

/// Why [harness] cannot start now, as the bridge reported it.
String sesoriHarnessUnavailableText({required AppLocalizations loc, required SesoriEligibleHarness harness}) =>
    switch (harness.unavailableReason) {
      SesoriHarnessUnavailableReason.installing => loc.sesoriFirstRunInstalling,
      SesoriHarnessUnavailableReason.notInstalled => loc.sesoriFirstRunNotInstalled,
      SesoriHarnessUnavailableReason.outdated => loc.sesoriFirstRunOutdated,
      SesoriHarnessUnavailableReason.signInRequired => loc.sesoriFirstRunNeedsSignIn,
      SesoriHarnessUnavailableReason.unusable => loc.sesoriFirstRunUnusable,
      SesoriHarnessUnavailableReason.failed => loc.sesoriFirstRunStartFailed,
      SesoriHarnessUnavailableReason.stopping => loc.sesoriFirstRunRestarting,
      SesoriHarnessUnavailableReason.turnedOff => loc.sesoriFirstRunTurnedOff,
      // An older bridge says no reason.
      SesoriHarnessUnavailableReason.setupUnknown ||
      SesoriHarnessUnavailableReason.unknown ||
      null => loc.sesoriFirstRunNotSetUp,
    };
