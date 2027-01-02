import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../l10n/app_localizations.dart";
import "restart_choice_body.dart";
import "restart_impact_lines.dart";

const Duration _switchDuration = Duration(milliseconds: 200);

/// The largest text at which a waiting row still has room for its button.
const double _maxButtonTextScale = 1.5;

/// The Bridge settings row that restarts the connected computer's Sesori
/// Desktop into the update it has already downloaded.
///
/// It shows [offer], the cubit's state when the row was last listed, so a
/// row leaving the list keeps its last look while it collapses. Its actions
/// read the cubit's live state.
class const DesktopRestartRow({
  super.key,
  required final DesktopRestartOfferState offer,

  /// No bridge is connected: the row dims with its group and waits.
  required final bool offline,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final (String? subtitle, Widget? trailing, bool busy, VoidCallback? onTap) = switch (offer) {
      DesktopRestartOfferReady(:final update, :final busy, :final notRestarted) => (
        notRestarted
            ? loc.settingsDesktopRestartNotRestarted(
                context.select((ComputerSwitcherCubit cubit) => cubit.state.currentName) ??
                    loc.settingsHostRestartSheetThatComputer,
              )
            : loc.settingsDesktopRestartReady(_versionLabel(loc: loc, update: update)),
        const Icon(TablerRegular.chevron_right, key: ValueKey("chevron")),
        busy,
        busy ? null : () => unawaited(_askToRestart(context: context)),
      ),
      DesktopRestartOfferScheduled(:final waitingFor, :final busy, :final lossAware) => (
        lossAware
            ? (waitingFor == null
                  ? loc.settingsDesktopRestartScheduled
                  : loc.settingsDesktopRestartWaiting(RestartImpactLines.waitLabel(loc: loc, wait: waitingFor)))
            // A legacy bridge waits a fixed 15 quiet minutes and can't report a hold.
            : loc.settingsDesktopRestartScheduledLegacy,
        // At large text the button would leave the line no room; the row itself
        // opens the same sheet.
        lossAware
            ? (MediaQuery.textScalerOf(context).scale(1) > _maxButtonTextScale
                  ? const Icon(TablerRegular.chevron_right, key: ValueKey("chevron"))
                  : PregoButtonsSolid(
                      key: const Key("desktop_restart_waiting_now"),
                      label: loc.settingsDesktopRestartNow,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.sm,
                      onPressed: busy || offline ? null : () => unawaited(_askToRestart(context: context)),
                    ))
            // A legacy bridge can't report a hold, so keep its working Cancel.
            : PregoButtonsSolid(
                key: const Key("desktop_restart_cancel"),
                label: loc.settingsDesktopRestartCancel,
                hierarchy: PregoButtonsSolidHierarchy.secondary,
                size: PregoButtonsSolidSize.sm,
                onPressed: busy || offline ? null : () => unawaited(_cancelScheduled(context: context)),
              ),
        busy,
        busy ? null : () => unawaited(_askToRestart(context: context)),
      ),
      // Each stage of the restart names itself; the row has nothing to do
      // until it is over.
      DesktopRestartOfferRestarting(:final update, :final stage, :final slow) => (
        slow
            ? loc.connectionRestartSlowTitle
            : switch (stage) {
                DesktopRestartStopping(:final runningSessionCount, :final commandCount) => _stoppingLine(
                  loc: loc,
                  runningSessionCount: runningSessionCount,
                  commandCount: commandCount,
                ),
                DesktopRestartInstalling() => loc.settingsDesktopRestartInstalling(
                  _versionLabel(loc: loc, update: update),
                ),
                DesktopRestartReconnecting() => loc.settingsDesktopRestartReconnecting,
              },
        null,
        true,
        null,
      ),
      DesktopRestartOfferUpdated() || DesktopRestartOfferHidden() => (null, null, false, null),
    };
    // Through a restart the row holds the height of its tallest look, so a
    // line that wraps at large text never moves the rows below.
    final reserved = switch (offer) {
      DesktopRestartOfferRestarting(:final update, :final stage) => _restartLooks(
        context: context,
        update: update,
        stoppingLine: switch (stage) {
          DesktopRestartStopping(:final runningSessionCount, :final commandCount) => _stoppingLine(
            loc: loc,
            runningSessionCount: runningSessionCount,
            commandCount: commandCount,
          ),
          DesktopRestartInstalling() || DesktopRestartReconnecting() => null,
        },
      ),
      DesktopRestartOfferUpdated(:final update) => _restartLooks(
        context: context,
        update: update,
        stoppingLine: null,
      ),
      DesktopRestartOfferReady() || DesktopRestartOfferScheduled() || DesktopRestartOfferHidden() => const <Widget>[],
    };
    // "Restart to update" is an instruction, so it goes once the restart runs.
    final title = switch (offer) {
      DesktopRestartOfferReady() ||
      DesktopRestartOfferScheduled() ||
      DesktopRestartOfferHidden() => loc.settingsDesktopRestartTitle,
      DesktopRestartOfferRestarting() => loc.settingsDesktopRestartRunningTitle,
      DesktopRestartOfferUpdated(:final update) => loc.settingsDesktopRestartUpdated(
        _versionLabel(loc: loc, update: update),
      ),
    };
    final duration = context.isReducedMotion ? Duration.zero : _switchDuration;
    Widget easing({required Widget child}) =>
        AnimatedSwitcher(duration: duration, layoutBuilder: _startAlignedLayout, child: child);
    final row = PregoGroupedRow(
      iconDot: null,
      key: const Key("desktop_restart_setting"),
      icon: offer is DesktopRestartOfferUpdated ? TablerRegular.circle_check : TablerRegular.rotate_clockwise,
      busy: busy,
      // Title and line share one slot: once updated, the title stands alone
      // in the middle of the same height.
      title: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          // Sizing only: never read out, never selected.
          for (final look in reserved)
            SelectionContainer.disabled(
              child: ExcludeSemantics(child: Visibility.maintain(visible: false, child: look)),
            ),
          easing(
            child: offer is DesktopRestartOfferUpdated
                ? Text(title, key: ValueKey(title))
                : _TitleAndLine(
                    key: const ValueKey("lines"),
                    title: easing(
                      child: Text(title, key: ValueKey(title)),
                    ),
                    line: switch (subtitle) {
                      final subtitle? => easing(
                        child: Text(subtitle, key: ValueKey(subtitle)),
                      ),
                      null => const SizedBox.shrink(),
                    },
                  ),
          ),
        ],
      ),
      // Keeps the height of a row with two lines.
      subtitle: const SizedBox.shrink(),
      trailing: AnimatedSwitcher(
        duration: duration,
        child: trailing ?? const SizedBox.shrink(key: ValueKey("none")),
      ),
      onTap: offline ? null : onTap,
    );
    // The line about a restart that never happened can take more room, so the
    // row grows instead of jumping.
    if (context.isReducedMotion) return row;
    return AnimatedSize(duration: _switchDuration, alignment: AlignmentDirectional.topStart, child: row);
  }

  static String _stoppingLine({
    required AppLocalizations loc,
    required int runningSessionCount,
    required int commandCount,
  }) => RestartImpactLines.stoppingLabel(
    loc: loc,
    agents: runningSessionCount,
    commands: commandCount,
    withoutCommands: loc.settingsDesktopRestartStopping(runningSessionCount),
  );

  /// Every look a restart into [update] can take, [stoppingLine] being its
  /// current one while it stops.
  static List<Widget> _restartLooks({
    required BuildContext context,
    required DesktopUpdateVersion update,
    required String? stoppingLine,
  }) {
    final loc = context.loc;
    final version = _versionLabel(loc: loc, update: update);
    return [
      for (final line in [
        ?stoppingLine,
        // The later stages don't know what was stopped, so every stage makes
        // room for the line that names both.
        _stoppingLine(loc: loc, runningSessionCount: 2, commandCount: 2),
        loc.settingsDesktopRestartStopping(0),
        loc.settingsDesktopRestartInstalling(version),
        loc.settingsDesktopRestartReconnecting,
        loc.connectionRestartSlowTitle,
      ])
        _TitleAndLine(title: Text(loc.settingsDesktopRestartRunningTitle), line: Text(line)),
      Text(loc.settingsDesktopRestartUpdated(version)),
    ];
  }

  // ignore: no_slop_linter/prefer_required_named_parameters, matches Flutter's AnimatedSwitcherLayoutBuilder
  static Widget _startAlignedLayout(Widget? currentChild, List<Widget> previousChildren) => Stack(
    alignment: AlignmentDirectional.centerStart,
    children: [...previousChildren, ?currentChild],
  );
}

/// The row's two lines, styled as [PregoGroupedRow] styles its own.
class const _TitleAndLine({super.key, required final Widget title, required final Widget line})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      title,
      DefaultTextStyle(
        style: context.prego.textTheme.textXs.regular.copyWith(color: context.prego.colors.textSecondary),
        child: line,
      ),
    ],
  );
}

/// [update]'s version as Desktop shows it, with the build number on internal
/// builds.
String _versionLabel({required AppLocalizations loc, required DesktopUpdateVersion update}) =>
    switch (update.internalBuildNumber) {
      final build? => loc.desktopUpdatesInternalBuildVersion(update.version, build),
      null => update.version,
    };

/// Restarts at once when the restart loses nothing; otherwise the sheet says
/// what it stops first. A scheduled restart always opens the sheet, which can
/// cancel it.
Future<void> _askToRestart({required BuildContext context}) async {
  final cubit = context.read<DesktopRestartOfferCubit>();
  final computer = cubit.computer;
  final impact = await cubit.restartImpact(computer: computer);
  // The app may have moved to another computer meanwhile.
  if (!context.mounted || cubit.computer.bridgeId != computer.bridgeId) return;
  final RestartChoice? choice;
  switch (cubit.state) {
    case DesktopRestartOfferReady() when impact?.stopsNothing ?? false:
      choice = RestartChoice.now;
    case DesktopRestartOfferReady() || DesktopRestartOfferScheduled():
      choice = await showPregoModal<RestartChoice>(
        context: context,
        title: context.loc.settingsDesktopRestartSheetTitle,
        builder: (sheetContext) => BlocProvider.value(
          value: cubit,
          child: _DesktopRestartSheetBody(impact: impact),
        ),
      );
    // The offer went while the bridge answered; the row already says so.
    case DesktopRestartOfferHidden() || DesktopRestartOfferRestarting() || DesktopRestartOfferUpdated():
      return;
  }
  if (choice == null || !context.mounted) return;
  await _run(
    context: context,
    choice: choice,
    request: switch (choice) {
      RestartChoice.now => () => cubit.restart(computer: computer, timing: DesktopRestartTiming.now),
      RestartChoice.whenIdle => () => cubit.restart(computer: computer, timing: DesktopRestartTiming.whenIdle),
      RestartChoice.cancelScheduled => cubit.cancelScheduled,
    },
  );
}

/// Cancels the scheduled restart from the row; only a legacy bridge's row
/// offers this directly, since its fixed-wait restart can't report a hold.
Future<void> _cancelScheduled({required BuildContext context}) => _run(
  context: context,
  choice: RestartChoice.cancelScheduled,
  request: context.read<DesktopRestartOfferCubit>().cancelScheduled,
);

/// Sends [request] and answers with a toast when it didn't go through.
Future<void> _run({
  required BuildContext context,
  required RestartChoice choice,
  required Future<DesktopRestartRequestOutcome> Function() request,
}) async {
  final presenter = PregoPopupAlertPresenter.of(context);
  final loc = context.loc;
  switch (await request()) {
    case DesktopRestartRequestOutcome.accepted:
      return;
    case DesktopRestartRequestOutcome.updateGone:
      presenter.show(title: loc.settingsDesktopRestartUpdateGone, variant: PregoPopupAlertsNotificationsVariant.info);
    case DesktopRestartRequestOutcome.failed:
      presenter.show(
        title: switch (choice) {
          RestartChoice.now || RestartChoice.whenIdle => loc.settingsDesktopRestartFailed,
          RestartChoice.cancelScheduled => loc.settingsDesktopRestartCancelFailed,
        },
        variant: PregoPopupAlertsNotificationsVariant.error,
      );
  }
}

/// The confirm sheet: what a restart stops, [impact], as it was when the sheet
/// opened. It follows the cubit, so it closes when the offer goes.
class const _DesktopRestartSheetBody({required final RestartImpact? impact}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final state = context.watch<DesktopRestartOfferCubit>().state;
    final (String? lead, bool scheduled, bool busy, WhenIdleRestart whenIdle) = switch (state) {
      DesktopRestartOfferReady(:final update, :final busy, :final lossAware) => (
        loc.settingsDesktopRestartSheetReady(_versionLabel(loc: loc, update: update)),
        false,
        busy,
        _whenIdleOf(impact: impact, lossAware: lossAware),
      ),
      DesktopRestartOfferScheduled(:final update, :final waitingFor, :final busy) => (
        RestartChoiceBody.waitingLead(
          loc: loc,
          version: _versionLabel(loc: loc, update: update),
          waitingFor: waitingFor,
        ),
        true,
        busy,
        const WhenIdleRestart.notOffered(),
      ),
      DesktopRestartOfferRestarting() || DesktopRestartOfferUpdated() || DesktopRestartOfferHidden() => (
        null,
        false,
        true,
        const WhenIdleRestart.notOffered(),
      ),
    };
    return BlocListener<DesktopRestartOfferCubit, DesktopRestartOfferState>(
      listenWhen: (_, next) => switch (next) {
        DesktopRestartOfferHidden() || DesktopRestartOfferRestarting() || DesktopRestartOfferUpdated() => true,
        DesktopRestartOfferReady() || DesktopRestartOfferScheduled() => false,
      },
      // A choice already popped the sheet; while it animates out, popping
      // again would close the route underneath.
      listener: (context, _) {
        if (ModalRoute.of(context)?.isCurrent ?? false) context.popModal();
      },
      child: RestartChoiceBody(
        lead: lead,
        impact: impact,
        unsentFileCount: 0,
        scheduled: scheduled,
        busy: busy,
        whenIdle: whenIdle,
      ),
    );
  }

  /// A bridge that couldn't say what a restart stops can't be asked to wait
  /// either.
  static WhenIdleRestart _whenIdleOf({required RestartImpact? impact, required bool lossAware}) {
    if (impact == null) return const WhenIdleRestart.notOffered();
    return lossAware
        ? WhenIdleRestart.untilNothingIsLost(quietPluginIds: impact.unseenPluginIds)
        : const WhenIdleRestart.afterQuietWindow();
  }
}
