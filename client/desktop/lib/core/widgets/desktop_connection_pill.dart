import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:theme_prego/module_prego.dart";

/// Desktop presentation of the shared connection state; owns no reconnect timer.
class const DesktopConnectionPill({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final overlay = context.watch<ConnectionOverlayCubit>();
    final wanted = context.select((BridgeControlCubit cubit) => cubit.state.desiredState);
    final starting = context.select(
      (LocalBridgeStartupCubit cubit) => cubit.state == LocalBridgeStartupState.starting,
    );
    final state = overlay.state;
    final title = switch (state) {
      ConnectionOverlayHidden() => null,
      // Off is quiet regardless of origin, including the cold-start/default value.
      ConnectionOverlayBridgeOffline() when wanted == BridgeProcessDesiredState.off => null,
      // This computer's bridge is still coming up: a load, not a disconnection.
      ConnectionOverlayBridgeOffline() when starting => null,
      ConnectionOverlayBridgeOffline() => context.loc.bridgeDisconnectedTitle,
      // Relay recovery can still be needed when using another bridge.
      ConnectionOverlayReconnecting() => context.loc.connectionReconnectingTitle,
      ConnectionOverlayConnectionLost(:final reason) => switch (reason) {
        ConnectionLostReason.dropped => context.loc.connectionLostTitle,
        // A refusal says why in the pill's one line; Reconnect runs the handshake again.
        ConnectionLostReason.secureConnectionRefused => context.loc.connectionRefusedUnverified,
        ConnectionLostReason.computerNeedsUpdate => context.loc.connectionRefusedComputerNeedsUpdate,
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
      child: title == null || (stopped && state is ConnectionOverlayBridgeOffline)
          ? const SizedBox.shrink()
          : Semantics(
              key: ValueKey(state.runtimeType),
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
                        Icon(
                          state is ConnectionOverlayBridgeOffline
                              ? TablerRegular.broadcast_off
                              : TablerRegular.cloud_off,
                          size: PregoIconSize.md,
                          color: foreground,
                        ),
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
    );
  }
}

/// Sized down from the side-chat panel's lift. The theme's own shadows are
/// clear in dark mode, so dark lifts on black.
const List<BoxShadow> _liftDark = [BoxShadow(color: Color(0x80000000), offset: Offset(0, 4), blurRadius: 12)];

const List<BoxShadow> _liftLight = [BoxShadow(color: Color(0x29000000), offset: Offset(0, 4), blurRadius: 12)];
