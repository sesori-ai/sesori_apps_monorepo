import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/open_on_computer.dart";
import "../../core/widgets/other_bridge_message.dart";

/// How long the status's own changes take: the body crossfade and the
/// slow-start line fading in.
const Duration _homeMotionDuration = Duration(milliseconds: 220);

/// What Sesori's chat says over its placeholder while no computer is
/// connected: the offline flow for another computer, supervised recovery for
/// this one, or, while this one starts, nothing until the start runs long.
/// Each kind cross-fades into the next.
class const DesktopDisconnectedStatus({
  super.key,

  /// Account settings, for a bridge that needs the Sesori account.
  required final VoidCallback onOpenAccountSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: _homeMotionDuration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      // Unkeyed, unlike the default, so each switch gets an entry of its own: a
      // body back before its last one has faded out would otherwise replace
      // that one at once, which then vanishes mid-fade.
      transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [
          for (final child in previous) _crossing(child: child, leaving: true),
          if (current != null) _crossing(child: current, leaving: false),
        ],
      ),
      child: _disconnectedView(context: context, onOpenAccountSettings: onOpenAccountSettings),
    );
  }

  /// Wraps a body under its entry's key, so a body that starts leaving keeps
  /// its state, and takes no clicks, focus or announcements.
  static Widget _crossing({required Widget child, required bool leaving}) => IgnorePointer(
    key: child.key,
    ignoring: leaving,
    child: ExcludeFocus(
      excluding: leaving,
      child: ExcludeSemantics(excluding: leaving, child: child),
    ),
  );

  /// Another computer's bridge is out of this desktop's reach, so its
  /// recovery is switching away; only this computer's own offers supervised
  /// start, and while that start is under way the chat is still loading.
  static Widget _disconnectedView({required BuildContext context, required VoidCallback onOpenAccountSettings}) {
    final bridge = switch (context.watch<BridgeIdentityCubit>().state) {
      BridgeIdentityNamed(:final bridge) => bridge,
      BridgeIdentityPending() || BridgeIdentityUnnamed() => null,
    };
    if (_viewsAnotherComputer(context: context)) {
      return _centred(
        key: const Key("desktop-home-offline"),
        child: DesktopRemoteComputerOfflineView(bridge: bridge, onSwitchComputer: _switchComputer),
      );
    }
    if (startsThisComputer(context: context)) {
      return const _SlowStartLine(key: Key("desktop-home-loading"));
    }
    return _centred(
      key: const Key("desktop-home-recovery"),
      child: DesktopBridgeRecoveryView(
        bridge: bridge,
        onStartBridge: context.read<BridgeControlCubit>().recoverConnection,
        onOpenAccountSettings: onOpenAccountSettings,
      ),
    );
  }

  /// Whether this computer's own bridge is starting, which is still a load:
  /// the chat's rows shimmer on, and this says nothing until it runs long.
  static bool startsThisComputer({required BuildContext context}) =>
      !_viewsAnotherComputer(context: context) &&
      context.select((LocalBridgeStartupCubit cubit) => cubit.state == LocalBridgeStartupState.starting);

  static bool _viewsAnotherComputer({required BuildContext context}) =>
      context.select((ComputerSwitcherCubit cubit) => cubit.state.viewsAnotherComputer);

  /// A status centred in the chat, scrolling once it outgrows its room.
  static Widget _centred({required Key key, required Widget child}) => Center(
    key: key,
    child: SingleChildScrollView(primary: false, child: child),
  );

  static void _switchComputer({required String bridgeId, required ComputerSwitchSource source}) =>
      unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source));
}

/// The page while the first setup may still be ahead and the computer has not
/// said yet: the app's plain loading look, promising neither a chat nor a
/// setup. While this computer's bridge starts, a slow start says so.
class const DesktopSetupCheckView({super.key}) extends StatelessWidget {
  /// How far below the spinner's centre the slow-start line sits, doubled.
  static const double _lineOffset = PregoSpacing.x5l * 2;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const Center(child: PregoActivityIndicator(color: null)),
      if (DesktopDisconnectedStatus.startsThisComputer(context: context))
        const Padding(
          padding: EdgeInsetsDirectional.only(top: _lineOffset),
          child: _SlowStartLine(),
        ),
    ],
  );
}

/// Over the chat's shimmering rows, or under the spinner of
/// [DesktopSetupCheckView]: once a launch of this computer's bridge
/// has gone on for [delay] without the app reaching it (a registration retry,
/// say), a line fades in to say it is still under way. A normal start
/// connects well before then, so it never shows.
class const _SlowStartLine({super.key}) extends StatefulWidget {
  static const Duration delay = Duration(seconds: 10);

  @override
  State<_SlowStartLine> createState() => _SlowStartLineState();
}

class _SlowStartLineState() extends State<_SlowStartLine> {
  late final Timer _timer;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_SlowStartLine.delay, () => setState(() => _shown = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Align(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.x2l),
        // Left out of semantics while hidden; once shown, a live region.
        child: AnimatedOpacity(
          opacity: _shown ? 1 : 0,
          duration: _homeMotionDuration,
          curve: Curves.easeOut,
          child: Semantics(
            container: true,
            liveRegion: true,
            child: Text(
              context.loc.projectsDesktopBridgeStillStarting,
              textAlign: TextAlign.center,
              style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

/// The offline body for another computer, as the phone shows it: the computer
/// by name and when it was last seen, or its restart into an update, then the account's other online
/// computers to switch to. Its bridge runs elsewhere, so there is nothing to
/// start from here; the line under the heading says how to start it on that
/// computer, by how its bridge was installed.
class const DesktopRemoteComputerOfflineView({
  super.key,

  /// Null while the account's list has not named it yet.
  required final BridgeSummary? bridge,
  required final ComputerSwitchCallback onSwitchComputer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final status = switch (context.watch<ConnectionOverlayCubit>().state) {
      ConnectionOverlayBridgeRestarting(:final computerName, :final app, :final step) => ComputerRestartStatus(
        key: ValueKey(step),
        computerName: computerName,
        app: app,
        step: step,
      ),
      ConnectionOverlayHidden() ||
      ConnectionOverlayReconnecting() ||
      ConnectionOverlayConnectionLost() ||
      ConnectionOverlayBridgeOffline() => Column(
        key: const ValueKey("offline"),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // An illustration, not a glyph: no icon token applies.
          Icon(TablerRegular.device_desktop_off, size: 48, color: prego.colors.textTertiary),
          const SizedBox(height: PregoSpacing.lg),
          ComputerOfflineHeading(bridge: bridge),
          const SizedBox(height: PregoSpacing.xl),
          Text(
            // Sesori Desktop starts its bridge with the app; the
            // command-line bridge is started by hand; an unknown kind (an
            // older auth server or registration, or no named computer)
            // names both.
            switch (bridge) {
              BridgeSummary(kind: BridgeKind.desktop) => context.loc.projectsDesktopRemoteOfflineOpenDesktop,
              BridgeSummary(kind: BridgeKind.cli) => context.loc.projectsDesktopRemoteOfflineInfo,
              BridgeSummary(kind: null) || null => context.loc.projectsDesktopRemoteOfflineUnknownKind,
            },
            textAlign: TextAlign.center,
            style: prego.textTheme.textSm.regular,
          ),
        ],
      ),
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(PregoSpacing.x2l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PregoAnimatedSize(
                duration: _homeMotionDuration,
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: context.isReducedMotion ? Duration.zero : _homeMotionDuration,
                  child: status,
                ),
              ),
              OtherComputersCard(onSwitchComputer: onSwitchComputer),
            ],
          ),
        ),
      ),
    );
  }
}

/// Desktop-owned supervised recovery for this computer's own bridge, whether
/// it never registered or is offline.
class const DesktopBridgeRecoveryView({
  super.key,
  required final BridgeSummary? bridge,
  required final Future<void> Function() onStartBridge,
  required final VoidCallback onOpenAccountSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final controlState = context.watch<BridgeControlCubit>().state;
    final controls = context.read<BridgeControlCubit>();
    final bridge = this.bridge;
    final loc = context.loc;
    final prego = context.prego;
    // What went wrong replaces the routine explanation, and retrying replaces
    // starting, so the page gives one reason and one next step. Another
    // bridge owning this computer is taken over rather than started, as the
    // shell's recovery card does; the shell leaves this page to say it.
    final (:reason, :actionLabel, :isFailure, :takeOver) = switch (controlState.processState) {
      _ when controlState.canTakeOver => (
        reason: otherBridgeMessage(loc: loc, state: controlState),
        actionLabel: loc.desktopBridgeTakeOver,
        isFailure: false,
        takeOver: true,
      ),
      BridgeProcessCrashGiveUp() => (
        reason: loc.desktopBridgeCrashGiveUp,
        actionLabel: loc.projectListRetry,
        isFailure: true,
        takeOver: false,
      ),
      BridgeProcessStartFailed(:final message) => (
        reason: message,
        actionLabel: loc.projectListRetry,
        isFailure: true,
        takeOver: false,
      ),
      BridgeProcessLoginRequired() => (
        reason: loc.desktopBridgeLoginRequired,
        actionLabel: loc.projectsDesktopStartBridge,
        isFailure: false,
        takeOver: false,
      ),
      BridgeProcessStopped() ||
      BridgeProcessStarting() ||
      BridgeProcessRunning() ||
      BridgeProcessStopping() ||
      BridgeProcessContention() ||
      BridgeProcessCrashRetryScheduled() => (
        reason: loc.projectsDesktopStartBridgeInfo,
        actionLabel: loc.projectsDesktopStartBridge,
        isFailure: false,
        takeOver: false,
      ),
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(PregoSpacing.x2l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // An illustration, not a glyph: no icon token applies.
              Icon(
                isFailure ? TablerRegular.alert_triangle : TablerRegular.device_laptop,
                size: 32,
                color: isFailure ? prego.colors.fgErrorPrimary : prego.colors.textTertiary,
              ),
              const SizedBox(height: PregoSpacing.lg),
              Text(
                isFailure ? loc.desktopBridgeStoppedTitle : bridge?.name ?? loc.desktopSettingsThisComputer,
                textAlign: TextAlign.center,
                style: prego.textTheme.textLg.medium.copyWith(color: prego.colors.textPrimary),
              ),
              const SizedBox(height: PregoSpacing.xs),
              Text(
                reason,
                textAlign: TextAlign.center,
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              ),
              const SizedBox(height: PregoSpacing.xl),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: PregoSpacing.md,
                runSpacing: PregoSpacing.md,
                children: [
                  PregoButtonsSolid(
                    label: actionLabel,
                    leadingIcon: switch ((isFailure, takeOver)) {
                      (true, _) => TablerRegular.refresh,
                      (false, true) => TablerRegular.arrows_exchange,
                      (false, false) => TablerRegular.player_play,
                    },
                    hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                    size: PregoButtonsSolidSize.md,
                    isLoading: controlState.activity == BridgeControlActivity.toggling,
                    onPressed: controlState.activity.locksCommands
                        ? null
                        : () => unawaited(takeOver ? controls.takeOver() : onStartBridge()),
                  ),
                  // Signed out, the account is the fix; starting again retries
                  // once it is sorted out.
                  if (controlState.processState is BridgeProcessLoginRequired && !takeOver)
                    PregoButtonsSolid(
                      key: const Key("desktop-recovery-account"),
                      label: loc.settingsSectionAccount,
                      leadingIcon: TablerRegular.user,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.md,
                      onPressed: onOpenAccountSettings,
                    ),
                  if (controlState.processState is BridgeProcessCrashGiveUp)
                    PregoButtonsSolid(
                      label: loc.desktopBridgeOpenLogs,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.md,
                      onPressed: () => unawaited(openLogsFolder(context: context)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
