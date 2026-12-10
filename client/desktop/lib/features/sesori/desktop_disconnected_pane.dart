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
import "desktop_file_access_card.dart";

/// How long the pane's own changes take: the body crossfade and the slow-start
/// line fading in.
const Duration _homeMotionDuration = Duration(milliseconds: 220);

/// Sesori's home while no computer is connected: the offline flow for another
/// computer, supervised recovery for this one, or the loader while this one
/// starts. Each kind cross-fades into the next.
class const DesktopDisconnectedPane({
  super.key,

  /// Account settings, for a bridge that needs the Sesori account.
  required final VoidCallback onOpenAccountSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // The pane paints the page's background once, beneath every body.
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: AnimatedSwitcher(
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
      ),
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

  /// A status page under the file-access card, which the connected page docks
  /// under the chat instead.
  static Widget _statusPage({required Key key, required Widget status}) => CustomScrollView(
    key: key,
    slivers: [
      const SliverToBoxAdapter(child: SafeArea(bottom: false, child: DesktopFileAccessCard())),
      SliverFillRemaining(hasScrollBody: false, child: SafeArea(child: status)),
    ],
  );

  /// The loader while this computer's bridge starts, centred with equal room
  /// above and below it. [_SlowStartLine] waits in the room below, so it fades
  /// in without moving the loader.
  static Widget _starting({required BuildContext context}) => _statusPage(
    key: const Key("desktop-home-loading"),
    status: Column(
      children: [
        const Spacer(),
        Semantics(
          label: context.loc.projectListLoadingSemantics,
          child: const PregoAiLoader(size: 32),
        ),
        const Expanded(child: _SlowStartLine()),
      ],
    ),
  );

  /// Another computer's bridge is out of this desktop's reach, so its
  /// recovery is switching away; only this computer's own offers supervised
  /// start, and while that start is under way it is still loading.
  static Widget _disconnectedView({required BuildContext context, required VoidCallback onOpenAccountSettings}) {
    final bridge = switch (context.watch<BridgeIdentityCubit>().state) {
      BridgeIdentityNamed(:final bridge) => bridge,
      BridgeIdentityPending() || BridgeIdentityUnnamed() => null,
    };
    if (context.select((ComputerSwitcherCubit cubit) => cubit.state.viewsAnotherComputer)) {
      return _statusPage(
        key: const Key("desktop-home-offline"),
        status: DesktopRemoteComputerOfflineView(bridge: bridge, onSwitchComputer: _switchComputer),
      );
    }
    if (context.select((LocalBridgeStartupCubit cubit) => cubit.state == LocalBridgeStartupState.starting)) {
      return _starting(context: context);
    }
    return _statusPage(
      key: const Key("desktop-home-recovery"),
      status: DesktopBridgeRecoveryView(
        bridge: bridge,
        onStartBridge: context.read<BridgeControlCubit>().recoverConnection,
        onOpenAccountSettings: onOpenAccountSettings,
      ),
    );
  }

  static void _switchComputer({required String bridgeId, required ComputerSwitchSource source}) =>
      unawaited(getIt<ComputerSwitchDispatcher>().switchTo(bridgeId: bridgeId, source: source));
}

/// Under the loader: once a launch of this computer's bridge has gone on for
/// [delay] without the app reaching it (a registration retry, say), a line
/// fades in to say it is still under way. A normal start connects well before
/// then, so it never shows.
class const _SlowStartLine() extends StatefulWidget {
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
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.x2l, PregoSpacing.lg, PregoSpacing.x2l, 0),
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
/// by name and when it was last seen, then the account's other online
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
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(PregoSpacing.x2l),
          child: Column(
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
        reason: loc.desktopBridgeTakenOver,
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
                      onPressed: () => unawaited(controls.openLogs()),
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
