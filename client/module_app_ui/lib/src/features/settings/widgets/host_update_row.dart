import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "../../../widgets/bridge_update_sheet.dart";
import "restart_impact_lines.dart";

const Duration _resizeDuration = Duration(milliseconds: 200);

/// What a tap on the updates row does.
sealed class const _Tap();

final class const _Check() extends _Tap;

/// A check is already running: say so.
final class const _AlreadyChecking() extends _Tap;

/// [restartable] when systemd brings the bridge back, so the sheet offers
/// the restart; otherwise it explains how to restart by hand.
final class const _OpenRestartSheet({required final String version, required final bool restartable}) extends _Tap;

final class const _OpenManualSteps() extends _Tap;

/// Reads the bridge's status again after a failed read.
final class const _Reload() extends _Tap;

/// The Bridge settings row that checks the connected computer's Sesori for an
/// update and installs it.
///
/// It shows [state], the cubit's state when the row was last listed, so a row
/// leaving the list keeps its last look while it collapses. Every tap answers:
/// it checks, opens a sheet, or says why it can't.
class const HostUpdateRow({
  super.key,
  required final HostUpdateState state,

  /// No bridge is connected: the row dims with its group, and a tap says why.
  required final bool offline,
}) extends StatefulWidget {
  @override
  State<HostUpdateRow> createState() => _HostUpdateRowState();
}

class _HostUpdateRowState() extends State<HostUpdateRow> {
  /// Whether the bridge is being asked what a restart stops.
  bool _askingImpact = false;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final state = widget.state;
    const chevron = Icon(TablerRegular.chevron_right);
    final (String subtitle, Widget? trailing, bool busy, _Tap? tap) = switch (state) {
      // Never listed; kept for an exhaustive match.
      HostUpdateHidden() => (loc.settingsHostUpdateIdle, null, false, const _Check()),
      HostUpdateBridgeTooOld() => (
        loc.settingsHostUpdateBridgeTooOld,
        const BridgeUpdateRowTrailing(),
        false,
        const _OpenManualSteps(),
      ),
      HostUpdateLoadFailed() => (loc.settingsHostUpdateLoadFailed, null, false, const _Reload()),
      HostUpdateShown(requesting: true) || HostUpdateShown(status: HostUpdateChecking()) => (
        loc.settingsHostUpdateChecking,
        null,
        true,
        const _AlreadyChecking(),
      ),
      HostUpdateShown(status: HostUpdateInstalled(:final version, restartable: true), notRestarted: true) => (
        loc.settingsHostRestartNotRestarted(
          context.select((ComputerSwitcherCubit cubit) => cubit.state.currentName) ??
              loc.settingsHostRestartSheetThatComputer,
        ),
        chevron,
        false,
        _OpenRestartSheet(version: version, restartable: true),
      ),
      HostUpdateShown(:final status) => _forStatus(loc: loc, status: status, chevron: chevron),
      // Each stage of the restart names itself; the row has nothing to do
      // until it is over.
      HostUpdateRestarting(:final version, :final stage, :final slow) => (
        slow
            ? loc.connectionRestartSlowTitle
            : switch (stage) {
                HostRestartStage.stopping => loc.settingsHostRestartStopping,
                HostRestartStage.starting => loc.settingsHostRestartStarting(version),
                HostRestartStage.reconnecting => loc.settingsHostRestartReconnecting,
              },
        null,
        true,
        null,
      ),
      HostUpdateUpdated(:final version) => (loc.settingsHostRestartUpdated(version), null, false, null),
    };
    // Through a restart the row holds the height of its tallest line, so a
    // line that wraps at large text never moves the rows below.
    final reserved = switch (state) {
      HostUpdateRestarting(:final version) || HostUpdateUpdated(:final version) => [
        loc.settingsHostRestartStopping,
        loc.settingsHostRestartStarting(version),
        loc.settingsHostRestartReconnecting,
        loc.connectionRestartSlowTitle,
        loc.settingsHostRestartUpdated(version),
      ],
      HostUpdateHidden() || HostUpdateBridgeTooOld() || HostUpdateLoadFailed() || HostUpdateShown() => const <String>[],
    };
    final subtitleText = Text(subtitle, key: const Key("host_update_subtitle"));
    final row = PregoGroupedRow(
      iconDot: null,
      key: const Key("host_update_setting"),
      icon: state is HostUpdateUpdated ? TablerRegular.circle_check : TablerRegular.download,
      busy: busy || _askingImpact,
      title: Text(loc.settingsHostUpdateTitle),
      subtitle: switch (reserved) {
        [] => subtitleText,
        _ => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            // Sizing only: never read out, never selected.
            for (final line in reserved)
              SelectionContainer.disabled(
                child: ExcludeSemantics(child: Visibility.maintain(visible: false, child: Text(line))),
              ),
            subtitleText,
          ],
        ),
      },
      // A failure's detail is worth copying; the tap still checks again.
      selectableText: switch (state) {
        HostUpdateShown(status: HostUpdateFailed(), requesting: false) => true,
        HostUpdateHidden() ||
        HostUpdateBridgeTooOld() ||
        HostUpdateLoadFailed() ||
        HostUpdateShown() ||
        HostUpdateRestarting() ||
        HostUpdateUpdated() => false,
      },
      trailing: trailing,
      onTap: switch (tap) {
        final tap? when !_askingImpact => () => _onTap(context: context, tap: tap),
        _? || null => null,
      },
    );
    // A new status can take more lines, so the row grows instead of jumping.
    // It sizes the whole row, outside the selection wrapper a failure swaps
    // in, and reduced motion gets the plain row.
    if (context.isReducedMotion) return row;
    return AnimatedSize(duration: _resizeDuration, alignment: AlignmentDirectional.topStart, child: row);
  }

  static (String, Widget?, bool, _Tap) _forStatus({
    required AppLocalizations loc,
    required HostUpdateStatus status,
    required Widget chevron,
  }) => switch (status) {
    HostUpdateIdle() => (loc.settingsHostUpdateIdle, null, false, const _Check()),
    HostUpdateChecking() => (loc.settingsHostUpdateChecking, null, true, const _AlreadyChecking()),
    HostUpdateUpToDate() => (loc.settingsHostUpdateUpToDate, null, false, const _Check()),
    HostUpdateInstalled(:final version, :final restartable) => (
      restartable ? loc.settingsHostUpdateInstalledRestartable(version) : loc.settingsHostUpdateInstalled(version),
      chevron,
      false,
      _OpenRestartSheet(version: version, restartable: restartable),
    ),
    HostUpdateSystemManaged() => (loc.settingsHostUpdateSystemManaged, null, false, const _Check()),
    HostUpdateNeedsActionOnComputer() => (loc.settingsHostUpdateNeedsActionOnComputer, null, false, const _Check()),
    HostUpdateCannotUpdate(:final reason) => (
      switch (reason) {
        HostUpdateBlocker.developmentBuild => loc.settingsHostUpdateDevelopmentBuild,
        HostUpdateBlocker.notManagedInstall => loc.settingsHostUpdateNotManagedInstall,
        HostUpdateBlocker.npmPackagePayload => loc.settingsHostUpdateNpmPackage,
        HostUpdateBlocker.unknown => loc.settingsHostUpdateUnknown,
      },
      const BridgeUpdateRowTrailing(),
      false,
      const _OpenManualSteps(),
    ),
    HostUpdateFailed(:final detail) => (loc.settingsHostUpdateFailed(detail), null, false, const _Check()),
    HostUpdateUnknown() => (
      loc.settingsHostUpdateUnknown,
      const BridgeUpdateRowTrailing(),
      false,
      const _OpenManualSteps(),
    ),
  };

  void _onTap({required BuildContext context, required _Tap tap}) {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (widget.offline) {
      presenter.show(title: loc.settingsHostUpdateOffline, variant: PregoPopupAlertsNotificationsVariant.info);
      return;
    }
    switch (tap) {
      case _Check():
        unawaited(_check(context: context));
      case _AlreadyChecking():
        presenter.show(title: loc.settingsHostUpdateBusy, variant: PregoPopupAlertsNotificationsVariant.info);
      case _OpenRestartSheet(:final version, restartable: false):
        unawaited(showBridgeRestartSheet(context: context, version: version));
      case _OpenRestartSheet(:final version, restartable: true):
        unawaited(_offerRestart(context: context, version: version));
      case _OpenManualSteps():
        unawaited(showBridgeUpdateSheet(context: context));
      case _Reload():
        unawaited(context.read<HostUpdateCubit>().reload());
    }
  }

  /// Restarts a bridge that systemd brings back, after a sheet that says what
  /// the restart stops unless that is nothing, and answers with a toast when
  /// the request didn't go through.
  Future<void> _offerRestart({required BuildContext context, required String version}) async {
    final loc = context.loc;
    final presenter = PregoPopupAlertPresenter.of(context);
    final cubit = context.read<HostUpdateCubit>();
    final computer = cubit.computer;
    final computerName = context.read<ComputerSwitcherCubit>().state.currentName;
    setState(() => _askingImpact = true);
    final impact = await cubit.restartImpact(computer: computer);
    if (mounted) setState(() => _askingImpact = false);
    // The app may have moved to another computer meanwhile.
    if (!context.mounted || cubit.computer.bridgeId != computer.bridgeId) return;
    if (!(impact?.stopsNothing ?? false)) {
      final confirmed = await showPregoModal<bool>(
        context: context,
        title: loc.settingsHostRestartSheetTitle,
        width: PregoModalWidth.request,
        builder: (_) => _RestartableSheetBody(version: version, computerName: computerName, impact: impact),
      );
      if (confirmed != true) return;
    }
    switch (await cubit.restart(computer: computer)) {
      case HostRestartResult.accepted:
        return;
      case HostRestartResult.unavailable:
        presenter.show(title: loc.settingsHostRestartUnavailable, variant: PregoPopupAlertsNotificationsVariant.info);
      case HostRestartResult.failed:
        presenter.show(title: loc.settingsHostRestartFailed, variant: PregoPopupAlertsNotificationsVariant.error);
    }
  }

  static Future<void> _check({required BuildContext context}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final failedMessage = context.loc.settingsHostUpdateCheckFailed;
    switch (await context.read<HostUpdateCubit>().check()) {
      case HostUpdateCheckOutcome.started:
        return;
      case HostUpdateCheckOutcome.failed:
        presenter.show(title: failedMessage, variant: PregoPopupAlertsNotificationsVariant.error);
    }
  }
}

/// The restart confirm sheet for a bridge that systemd brings back.
class const _RestartableSheetBody({
  required final String version,
  required final String? computerName,
  required final RestartImpact? impact,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final bodyStyle = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: PregoSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: PregoSpacing.md,
        children: [
          Text(
            loc.settingsHostRestartSheetRestartableIntro(
              version,
              computerName ?? loc.settingsHostRestartSheetThatComputer,
            ),
            style: bodyStyle,
          ),
          RestartImpactLines(impact: impact),
          Text(loc.settingsHostRestartSheetRestartableAfter, style: bodyStyle),
          const SizedBox(height: PregoSpacing.md),
          PregoButtonsSolid(
            key: const Key("host_restart_now"),
            label: loc.settingsHostRestartNow,
            hierarchy: PregoButtonsSolidHierarchy.primary,
            size: PregoButtonsSolidSize.xl,
            fullWidth: true,
            onPressed: () => context.popModal(true),
          ),
          PregoButtonsSolid(
            key: const Key("host_restart_cancel"),
            label: loc.settingsHostRestartCancel,
            hierarchy: PregoButtonsSolidHierarchy.tertiary,
            size: PregoButtonsSolidSize.xl,
            fullWidth: true,
            onPressed: () => context.popModal(false),
          ),
        ],
      ),
    );
  }
}
