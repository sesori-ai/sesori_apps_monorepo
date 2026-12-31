import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

/// How the pill looks: its line, the glyph before it, and their colour.
typedef _PillLook = ({String title, Widget leading, Color foreground});

/// Desktop presentation of the shared connection state; owns no reconnect timer.
/// With the connection fine, it says the window relaunched into an update.
class const DesktopConnectionPill({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final overlay = context.watch<ConnectionOverlayCubit>();
    final wanted = context.select((BridgeControlCubit cubit) => cubit.state.desiredState);
    final starting = context.select(
      (LocalBridgeStartupCubit cubit) => cubit.state == LocalBridgeStartupState.starting,
    );
    final state = overlay.state;
    final loc = context.loc;
    final title = switch (state) {
      ConnectionOverlayHidden() => null,
      // One line, so the later steps say what to do.
      ConnectionOverlayBridgeRestarting(:final computerName, :final app, :final step) => switch ((step, app)) {
        (BridgeRestartStep.restarting, _) => loc.connectionRestartingTitle(computerName),
        (BridgeRestartStep.slow, RestartingApp.sesoriDesktop) => loc.connectionRestartSlowDesktop(computerName),
        (BridgeRestartStep.slow, RestartingApp.bridge) => loc.connectionRestartSlowBridge(computerName),
        (BridgeRestartStep.notBack, RestartingApp.sesoriDesktop) => loc.connectionRestartNotBackDesktopShort(
          computerName,
        ),
        (BridgeRestartStep.notBack, RestartingApp.bridge) => loc.connectionRestartNotBackBridgeShort(computerName),
      },
      // Off is quiet regardless of origin, including the cold-start/default value.
      ConnectionOverlayBridgeOffline() when wanted == BridgeProcessDesiredState.off => null,
      // This computer's bridge is still coming up: a load, not a disconnection.
      ConnectionOverlayBridgeOffline() when starting => null,
      ConnectionOverlayBridgeOffline() => context.loc.bridgeDisconnectedTitle,
      // Relay recovery can still be needed when using another bridge.
      ConnectionOverlayReconnecting() => context.loc.connectionReconnectingTitle,
      // A refusal says so in the pill's one line; Reconnect runs the handshake again.
      ConnectionOverlayConnectionLost(:final reason) => switch (reason) {
        ConnectionLostReason.dropped => context.loc.connectionLostTitle,
        ConnectionLostReason.secureConnectionRefused => context.loc.connectionRefused,
        ConnectionLostReason.computerNeedsUpdate => context.loc.connectionRefusedNeedsUpdate,
      },
    };
    final colors = context.prego.colors;
    // A stopped bridge is explained by the page and the recovery card; a pill would be
    // a third voice, in another colour.
    final stopped = context.select((BridgeControlCubit cubit) {
      final process = cubit.state.processState;
      return process is BridgeProcessCrashGiveUp || process is BridgeProcessStartFailed;
    });
    final failed = state is ConnectionOverlayConnectionLost;
    final foreground = failed ? colors.textErrorPrimary : colors.textWarningPrimary;
    final notice = context.watch<DesktopUpdatedNoticeCubit>().state;
    final _PillLook? look = switch (title) {
      _ when stopped && state is ConnectionOverlayBridgeOffline => null,
      final title? => (
        title: title,
        leading: switch (state) {
          ConnectionOverlayBridgeRestarting(step: BridgeRestartStep.restarting) => const _PillSpinner(),
          ConnectionOverlayBridgeOffline() => Icon(
            TablerRegular.broadcast_off,
            size: PregoIconSize.md,
            color: foreground,
          ),
          ConnectionOverlayBridgeRestarting() ||
          ConnectionOverlayReconnecting() ||
          ConnectionOverlayConnectionLost() ||
          ConnectionOverlayHidden() => Icon(TablerRegular.cloud_off, size: PregoIconSize.md, color: foreground),
        },
        foreground: switch (state) {
          ConnectionOverlayBridgeRestarting(step: BridgeRestartStep.restarting) => colors.textSecondary,
          ConnectionOverlayBridgeRestarting() ||
          ConnectionOverlayBridgeOffline() ||
          ConnectionOverlayReconnecting() ||
          ConnectionOverlayConnectionLost() ||
          ConnectionOverlayHidden() => foreground,
        },
      ),
      null => switch (notice) {
        DesktopUpdatedNoticeHidden() => null,
        DesktopUpdatedNoticeStartingBridge(:final version) => (
          title: loc.desktopUpdatedStartingBridge(_versionLabel(loc: loc, version: version)),
          leading: const _PillSpinner(),
          foreground: colors.textSecondary,
        ),
        DesktopUpdatedNoticeUpdated(:final version) => (
          title: loc.desktopUpdated(_versionLabel(loc: loc, version: version)),
          leading: Icon(TablerRegular.circle_check, size: PregoIconSize.md, color: colors.textSuccessPrimary),
          foreground: colors.textSecondary,
        ),
      },
    };
    return AnimatedSwitcher(
      duration: prefersReducedMotion(context) ? Duration.zero : pregoPointerEnterDuration,
      reverseDuration: prefersReducedMotion(context) ? Duration.zero : pregoPointerExitDuration,
      switchInCurve: pregoPointerEnterCurve,
      // Run backwards on the way out, so it starts fast.
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: animation.drive(Tween(begin: 0.98, end: 1)),
          alignment: AlignmentDirectional.topEnd.resolve(Directionality.of(context)),
          child: SlideTransition(
            position: animation.drive(Tween(begin: const Offset(0, -0.12), end: Offset.zero)),
            child: child,
          ),
        ),
      ),
      // Retained fade-out content must neither intercept clicks nor re-announce.
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topEnd,
        // Its shadow reaches past it.
        clipBehavior: Clip.none,
        children: [
          for (final child in previous) IgnorePointer(child: ExcludeSemantics(child: child)),
          ?current,
        ],
      ),
      child: switch (look) {
        null => const SizedBox.shrink(),
        (:final title, :final leading, :final foreground) => Semantics(
          key: ValueKey(title),
          container: true,
          liveRegion: true,
          // A layer floating over the page, so it reads on top of whatever
          // it crosses, such as a side panel's header buttons. It fades
          // and moves with the pill.
          child: DecoratedBox(
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              shadows: colors.brightness == .dark ? _liftDark : _liftLight,
            ),
            child: Material(
              key: const Key("desktop-connection-pill"),
              color: colors.bgSecondary,
              shape: StadiumBorder(side: BorderSide(color: colors.borderSecondary)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.lg, vertical: PregoSpacing.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    leading,
                    const SizedBox(width: PregoSpacing.sm),
                    Flexible(
                      child: Text(title, style: context.prego.textTheme.textSm.medium.copyWith(color: foreground)),
                    ),
                    if (failed) ...[
                      const SizedBox(width: PregoSpacing.sm),
                      TextButton(onPressed: overlay.reconnect, child: Text(context.loc.connectionLostReconnect)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      },
    );
  }
}

/// The pill's spinner, at its icon's size.
class const _PillSpinner() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: PregoIconSize.md, child: PregoActivityIndicator(color: null));
}

/// [version] as Settings names it, with the build number on internal builds.
String _versionLabel({required AppLocalizations loc, required DesktopUpdateVersion version}) =>
    switch (version.internalBuildNumber) {
      final int build => loc.desktopUpdatesInternalBuildVersion(version.version, build),
      null => version.version,
    };

/// Sized down from the side-chat panel's lift. The theme's own shadows are
/// clear in dark mode, so dark lifts on black.
const List<BoxShadow> _liftDark = [BoxShadow(color: Color(0x80000000), offset: Offset(0, 4), blurRadius: 12)];

const List<BoxShadow> _liftLight = [BoxShadow(color: Color(0x29000000), offset: Offset(0, 4), blurRadius: 12)];
