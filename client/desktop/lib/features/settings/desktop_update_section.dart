import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/widgets/desktop_restart_locked_reason.dart";

/// Renders [DesktopUpdateCubit]. "Restart to update" exits through
/// [BridgeControlCubit], which owns every quit.
class const DesktopUpdateSection({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final update = context.watch<DesktopUpdateCubit>().state.update;
    return SettingsSection(
      title: loc.desktopUpdatesTitle,
      child: switch (update) {
        DesktopUpdateIdle() || DesktopUpdateManagedBySystem() => const _AutomaticUpdateRows(ready: null),
        final DesktopUpdateReady ready => _AutomaticUpdateRows(ready: ready),
        DesktopUpdateUnavailable(reason: DesktopUpdateUnavailableReason.developmentBuild) => PregoGroupedRows(
          children: [
            PregoGroupedRow(
              iconDot: null,
              icon: TablerRegular.download,
              title: Text(loc.desktopUpdatesDevelopmentBuild),
              subtitle: Text(loc.desktopUpdatesDevelopmentBuildDescription),
            ),
          ],
        ),
      },
    );
  }
}

/// The toggle stays put; below it, "Check for updates" and "Restart to update"
/// share one row slot and cross-fade, so nothing jumps when an update arrives.
class const _AutomaticUpdateRows({required final DesktopUpdateReady? ready}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.watch<DesktopUpdateCubit>();
    final enabled = cubit.state.automaticUpdates.isEnabled;
    final ready = this.ready;
    final Duration duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);

    void toggle({required bool enabled}) => unawaited(cubit.setAutomaticUpdates(enabled: enabled));

    return PregoGroupedRows(
      children: [
        MergeSemantics(
          child: PregoGroupedRow(
            iconDot: null,
            icon: TablerRegular.refresh,
            title: Text(loc.desktopUpdatesAutomatic),
            subtitle: Text(loc.desktopUpdatesAutomaticDescription),
            trailing: PregoSwitch(
              value: enabled,
              onChanged: (enabled) => toggle(enabled: enabled),
            ),
            onTap: () => toggle(enabled: !enabled),
          ),
        ),
        PregoGroupedRowPosition(
          isLast: true,
          child: PregoAnimatedSize(
            duration: duration,
            curve: Curves.easeOut,
            alignment: AlignmentDirectional.topCenter,
            child: AnimatedSwitcher(
              duration: duration,
              // Retained fade-out content must neither intercept clicks nor re-announce.
              layoutBuilder: (current, previous) => Stack(
                alignment: AlignmentDirectional.topCenter,
                children: [
                  for (final child in previous) IgnorePointer(child: ExcludeSemantics(child: child)),
                  ?current,
                ],
              ),
              child: switch (ready) {
                final DesktopUpdateReady ready => _RestartToUpdateRow(key: const ValueKey("restart"), ready: ready),
                null => const _CheckForUpdatesRow(key: ValueKey("check")),
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Fits the title, one status line and the failed state's Check now hit area
/// at the current text size. Check for updates keeps this height in every
/// state, centering its title alone when idle, and Restart to update shares it,
/// so neither a check nor an arriving update moves the row.
double? _updateRowMinHeight({required BuildContext context}) {
  final textTheme = context.prego.textTheme;
  final scaler = MediaQuery.textScalerOf(context);
  return switch ((textTheme.textMd.regular, textTheme.textXs.regular)) {
    (
      TextStyle(fontSize: final titleSize?, height: final titleHeight?),
      TextStyle(fontSize: final subtitleSize?, height: final subtitleHeight?),
    ) =>
      2 * PregoSpacing.md +
          math.max(
            scaler.scale(titleSize) * titleHeight + scaler.scale(subtitleSize) * subtitleHeight,
            PregoTappable.minHitSize,
          ),
    _ => null,
  };
}

class const _CheckForUpdatesRow({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.watch<DesktopUpdateCubit>();
    final check = cubit.state.check;
    // Idle shows the title alone, since a tap is the check; a Linux package
    // still says its system updater installs new versions.
    final String? subtitle = switch (check) {
      DesktopUpdateCheckStatus.checking => loc.desktopUpdatesChecking,
      DesktopUpdateCheckStatus.upToDate => loc.desktopUpdatesUpToDate,
      DesktopUpdateCheckStatus.failed => loc.desktopUpdatesCheckFailed,
      DesktopUpdateCheckStatus.idle =>
        cubit.installKind == DesktopInstallKind.linuxPackage ? loc.desktopUpdatesCheckPackageDescription : null,
    };
    final Duration duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 180);
    return PregoGroupedRow(
      iconDot: null,
      icon: TablerRegular.cloud_download,
      title: Text(loc.desktopUpdatesCheck),
      minHeight: _updateRowMinHeight(context: context),
      // The subtitle slot stays even when empty, so a status line grows in
      // under the title instead of swapping the row's layout.
      subtitle: PregoAnimatedSize(
        duration: duration,
        curve: Curves.easeOut,
        alignment: AlignmentDirectional.topStart,
        child: AnimatedSwitcher(
          duration: duration,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.topStart,
            children: [
              for (final child in previous) ExcludeSemantics(child: child),
              ?current,
            ],
          ),
          child: switch (subtitle) {
            final String text => Text(text, key: ValueKey(check)),
            null => SizedBox.shrink(key: ValueKey(check)),
          },
        ),
      ),
      trailing: AnimatedSwitcher(
        duration: duration,
        child: switch (check) {
          DesktopUpdateCheckStatus.checking => const SizedBox.square(
            key: ValueKey("checking"),
            dimension: 18,
            child: PregoActivityIndicator(color: null),
          ),
          DesktopUpdateCheckStatus.upToDate => const Icon(TablerRegular.check, key: ValueKey("up-to-date")),
          DesktopUpdateCheckStatus.idle => const SizedBox.shrink(key: ValueKey("idle")),
          DesktopUpdateCheckStatus.failed => ExcludeFocus(
            key: const ValueKey("check-now"),
            child: ExcludeSemantics(
              child: PregoButtonsSolid(
                label: loc.desktopUpdatesCheckNow,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.xs,
                onPressed: () => unawaited(cubit.checkForUpdates()),
              ),
            ),
          ),
        },
      ),
      // Stays tappable while checking so focus and hover remain; the cubit ignores repeat taps.
      onTap: () => unawaited(cubit.checkForUpdates()),
    );
  }
}

/// While another action locks the controls, a tap shows why instead of
/// restarting, as the title line's button does.
class const _RestartToUpdateRow({super.key, required final DesktopUpdateReady ready}) extends StatefulWidget {
  @override
  State<_RestartToUpdateRow> createState() => _RestartToUpdateRowState();
}

class _RestartToUpdateRowState() extends State<_RestartToUpdateRow> {
  final _tooltip = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final activity = context.select((BridgeControlCubit control) => control.state.activity);
    final agents = context.select((BridgeControlCubit control) => control.state.controlStatus.activeSessionCount);
    final lockedReason = desktopRestartLockedReason(loc: loc, activity: activity);
    final ready = widget.ready;
    final String version = switch (ready.internalBuildNumber) {
      final int build => loc.desktopUpdatesInternalBuildVersion(ready.version, build),
      null => ready.version,
    };
    // After the click it says what Sesori is doing until the window goes.
    final (String title, String subtitle) = switch (activity) {
      BridgeControlActivity.restartingToUpdate => (
        loc.desktopUpdatesRestartStopping(agents),
        loc.desktopUpdatesRestartStoppingDescription(agents, version),
      ),
      BridgeControlActivity.idle ||
      BridgeControlActivity.toggling ||
      BridgeControlActivity.signingOut ||
      BridgeControlActivity.configuringLaunchAtLogin ||
      BridgeControlActivity.quitting => (loc.desktopUpdatesRestart, loc.desktopUpdatesRestartDescription(version)),
    };
    return Tooltip(
      key: _tooltip,
      // An empty message shows no tooltip while the restart can run.
      message: lockedReason ?? "",
      child: PregoGroupedRow(
        iconDot: null,
        icon: TablerRegular.rotate_clockwise,
        busy: activity == BridgeControlActivity.restartingToUpdate,
        title: Text(title),
        minHeight: _updateRowMinHeight(context: context),
        subtitle: Text(subtitle),
        onTap: lockedReason == null
            ? () => unawaited(context.read<BridgeControlCubit>().restartToUpdate())
            : () => _tooltip.currentState?.ensureTooltipVisible(),
      ),
    );
  }
}
