import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/widgets/desktop_restart_locked_reason.dart";

/// Renders [DesktopUpdateCubit]. "Restart to update" exits through
/// [BridgeControlCubit], which owns every quit.
class const DesktopUpdateSection({
  super.key,

  /// Goes up each time Settings opened for this section: it then scrolls into
  /// view and checks for updates.
  required final int requests,
}) extends StatefulWidget {
  @override
  State<DesktopUpdateSection> createState() => _DesktopUpdateSectionState();
}

class _DesktopUpdateSectionState() extends State<DesktopUpdateSection> {
  @override
  void initState() {
    super.initState();
    if (widget.requests > 0) _answerRequest();
  }

  @override
  void didUpdateWidget(DesktopUpdateSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.requests > oldWidget.requests) _answerRequest();
  }

  void _answerRequest() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
    unawaited(context.read<DesktopUpdateCubit>().checkForUpdates());
  });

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

/// "Check for updates", which names each stage of a found update until
/// "Restart to update" takes its place.
class const _CheckForUpdatesRow({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.watch<DesktopUpdateCubit>();
    final DesktopUpdateSettingsState(:check, :progress) = cubit.state;
    // Idle shows the title alone, since a tap is the check; a Linux package
    // still says its system updater installs new versions.
    final (String title, String? status, Widget trailing) = switch (progress) {
      final DesktopUpdateProgress progress => (
        loc.desktopUpdatesFound(
          _versionLabel(loc: loc, version: progress.version, internalBuildNumber: progress.internalBuildNumber),
        ),
        _progressStatus(loc: loc, progress: progress),
        _ProgressTrailing(
          key: ValueKey(_progressFraction(progress: progress) == null ? "progress-spinner" : "progress-ring"),
          progress: progress,
        ),
      ),
      null => switch (check) {
        DesktopUpdateCheckStatus.idle => (
          loc.desktopUpdatesCheck,
          cubit.installKind == DesktopInstallKind.linuxPackage ? loc.desktopUpdatesCheckPackageDescription : null,
          const SizedBox.shrink(key: ValueKey("idle")),
        ),
        DesktopUpdateCheckStatus.checking => (
          loc.desktopUpdatesCheck,
          loc.desktopUpdatesChecking,
          const SizedBox.square(
            key: ValueKey("checking"),
            dimension: 18,
            child: PregoActivityIndicator(color: null),
          ),
        ),
        DesktopUpdateCheckStatus.upToDate => (
          loc.desktopUpdatesCheck,
          loc.desktopUpdatesUpToDate,
          const Icon(TablerRegular.check, key: ValueKey("up-to-date")),
        ),
        DesktopUpdateCheckStatus.failed => (
          loc.desktopUpdatesCheck,
          loc.desktopUpdatesCheckFailed,
          const _CheckNowButton(key: ValueKey("check-now")),
        ),
        DesktopUpdateCheckStatus.downloadFailed => (
          loc.desktopUpdatesCheck,
          loc.desktopUpdatesDownloadFailed,
          const _CheckNowButton(key: ValueKey("check-now")),
        ),
      },
    };
    // Bytes count up in place; every other new text fades in.
    final String? statusKey = switch (progress) {
      DesktopUpdateDownloading() => "downloading",
      DesktopUpdatePreparing() || null => status,
    };
    final Duration duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 180);
    return PregoGroupedRow(
      iconDot: null,
      icon: TablerRegular.cloud_download,
      title: _FadingText(text: title, textKey: title, duration: duration),
      minHeight: _updateRowMinHeight(context: context),
      // The subtitle slot stays even when empty, so a status line grows in
      // under the title instead of swapping the row's layout.
      subtitle: PregoAnimatedSize(
        duration: duration,
        curve: Curves.easeOut,
        alignment: AlignmentDirectional.topStart,
        child: _FadingText(text: status, textKey: statusKey, duration: duration),
      ),
      trailing: AnimatedSwitcher(duration: duration, child: trailing),
      // Stays tappable while checking so focus and hover remain; the cubit ignores repeat taps.
      onTap: () => unawaited(cubit.checkForUpdates()),
    );
  }
}

/// Fades to [text] when [textKey] changes; the text it leaves is not read out.
class const _FadingText({
  required final String? text,
  required final String? textKey,
  required final Duration duration,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: duration,
    layoutBuilder: (current, previous) => Stack(
      alignment: AlignmentDirectional.topStart,
      children: [
        for (final child in previous) ExcludeSemantics(child: child),
        ?current,
      ],
    ),
    child: switch (text) {
      final String text => Text(text, key: ValueKey(textKey)),
      null => const SizedBox.shrink(),
    },
  );
}

class const _ProgressTrailing({super.key, required final DesktopUpdateProgress progress}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final double? fraction = _progressFraction(progress: progress);
    return Padding(
      // Keeps the ring's stroke inside the row's edge.
      padding: EdgeInsets.all(fraction == null ? 0 : 5),
      child: PregoProgressRing(
        fraction: fraction,
        semanticsLabel: _progressStatus(loc: context.loc, progress: progress),
      ),
    );
  }
}

class const _CheckNowButton({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeFocus(
    child: ExcludeSemantics(
      child: PregoButtonsSolid(
        label: context.loc.desktopUpdatesCheckNow,
        hierarchy: PregoButtonsSolidHierarchy.secondary,
        size: PregoButtonsSolidSize.xs,
        onPressed: () => unawaited(context.read<DesktopUpdateCubit>().checkForUpdates()),
      ),
    ),
  );
}

/// The words a harness installation uses for the same phases.
String _progressStatus({required AppLocalizations loc, required DesktopUpdateProgress progress}) => switch (progress) {
  DesktopUpdateDownloading(bytes: DesktopUpdateDownloadBytes(:final received, :final total)) =>
    loc.harnessManagementInstallDownloadingMegabytesOfTotal(
      (received / 1000000).round(),
      (total / 1000000).round(),
    ),
  DesktopUpdateDownloading(bytes: null) => loc.harnessManagementInstallDownloading,
  DesktopUpdatePreparing() => loc.harnessManagementInstallFinishing,
};

double? _progressFraction({required DesktopUpdateProgress progress}) => switch (progress) {
  DesktopUpdateDownloading(bytes: DesktopUpdateDownloadBytes(:final received, :final total)) =>
    (received / total).clamp(0.0, 1.0),
  DesktopUpdateDownloading(bytes: null) || DesktopUpdatePreparing() => null,
};

String _versionLabel({
  required AppLocalizations loc,
  required String version,
  required int? internalBuildNumber,
}) => switch (internalBuildNumber) {
  final int build => loc.desktopUpdatesInternalBuildVersion(version, build),
  null => version,
};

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
    final commands = context.select((BridgeControlCubit control) => control.state.stoppingCommandCount);
    final offer = context.select((BridgeControlCubit control) => control.state.controlStatus.updateOffer);
    final lockedReason = desktopRestartLockedReason(loc: loc, activity: activity);
    final ready = widget.ready;
    final String version = _versionLabel(
      loc: loc,
      version: ready.version,
      internalBuildNumber: ready.internalBuildNumber,
    );
    // After the click it says what Sesori is doing until the window goes.
    final (String title, String subtitle) = switch (activity) {
      BridgeControlActivity.restartingToUpdate => (
        RestartImpactLines.stoppingLabel(
          loc: loc,
          agents: agents,
          commands: commands,
          withoutCommands: loc.desktopUpdatesRestartStopping(agents),
        ),
        loc.desktopUpdatesRestartStoppingDescription(agents, version),
      ),
      BridgeControlActivity.idle ||
      BridgeControlActivity.checkingRestart ||
      BridgeControlActivity.toggling ||
      BridgeControlActivity.signingOut ||
      BridgeControlActivity.configuringLaunchAtLogin ||
      BridgeControlActivity.quitting => (
        loc.desktopUpdatesRestart,
        switch (offer) {
          DesktopUpdateOfferRestartWhenIdle(:final waitingFor?) => loc.settingsDesktopRestartWaiting(
            RestartImpactLines.waitLabel(loc: loc, wait: waitingFor),
          ),
          DesktopUpdateOfferRestartWhenIdle() => loc.settingsDesktopRestartScheduled,
          DesktopUpdateOfferReady() || DesktopUpdateOfferNone() => loc.desktopUpdatesRestartDescription(version),
        },
      ),
    };
    return Tooltip(
      key: _tooltip,
      // An empty message shows no tooltip while the restart can run.
      message: lockedReason ?? "",
      child: PregoGroupedRow(
        iconDot: null,
        icon: TablerRegular.rotate_clockwise,
        busy: activity == BridgeControlActivity.restartingToUpdate || activity == BridgeControlActivity.checkingRestart,
        title: Text(title),
        minHeight: _updateRowMinHeight(context: context),
        subtitle: Text(subtitle),
        onTap: lockedReason == null
            ? () => unawaited(context.read<BridgeControlCubit>().askToRestartToUpdate())
            : () => _tooltip.currentState?.ensureTooltipVisible(),
      ),
    );
  }
}
