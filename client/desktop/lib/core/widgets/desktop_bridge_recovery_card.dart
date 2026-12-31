import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../open_on_computer.dart";
import "desktop_transcript_width.dart";
import "other_bridge_message.dart";

typedef _RecoveryAction = ({String label, VoidCallback onPressed});

typedef _RecoveryNotice = ({
  IconData icon,
  String message,
  _RecoveryAction primary,
  _RecoveryAction? secondary,
  bool isError,
});

/// Exceptional supervision of this computer's bridge.
class const DesktopBridgeRecoveryCard({
  super.key,

  /// Whether the page wants recovery docked now; the card shows only when the
  /// bridge also needs a hand.
  required final bool shown,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      _DockedCard(underComposer: false, notice: shown ? _notice(context: context) : null);

  /// What the bridge needs, or null when it needs nothing.
  _RecoveryNotice? _notice({required BuildContext context}) {
    final state = context.watch<BridgeControlCubit>().state;
    final controls = context.read<BridgeControlCubit>();
    final loc = context.loc;
    if (state.canTakeOver) {
      return (
        icon: TablerRegular.arrows_exchange,
        message: otherBridgeMessage(loc: loc, state: state),
        primary: (label: loc.desktopBridgeTakeOver, onPressed: () => unawaited(controls.takeOver())),
        secondary: null,
        isError: false,
      );
    }
    return switch (state.processState) {
      BridgeProcessLoginRequired() => (
        icon: TablerRegular.user_exclamation,
        message: loc.desktopBridgeLoginRequired,
        primary: (label: loc.desktopBridgeStart, onPressed: () => unawaited(controls.recoverConnection())),
        secondary: null,
        isError: false,
      ),
      BridgeProcessStartFailed(:final message) => (
        icon: TablerRegular.alert_triangle,
        message: message,
        primary: (label: loc.projectListRetry, onPressed: () => unawaited(controls.startBridge())),
        secondary: null,
        isError: true,
      ),
      BridgeProcessCrashGiveUp() => (
        icon: TablerRegular.alert_triangle,
        message: loc.desktopBridgeCrashGiveUp,
        primary: (label: loc.projectListRetry, onPressed: () => unawaited(controls.recoverConnection())),
        secondary: (label: loc.desktopBridgeOpenLogs, onPressed: () => unawaited(openLogsFolder(context: context))),
        isError: true,
      ),
      BridgeProcessContention() ||
      BridgeProcessStopped() ||
      BridgeProcessStarting() ||
      BridgeProcessRunning() ||
      BridgeProcessStopping() ||
      BridgeProcessCrashRetryScheduled() => null,
    };
  }
}

/// Offers to start this computer's bridge under a chat whose message waits for
/// it. A bridge the user turned off is otherwise left alone, without a card.
class const DesktopWaitingMessageBridgeCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final messageWaits = context.select((SessionDetailCubit cubit) => cubit.state.hasWaitingMessage);
    // Holds back every later message too, until the user retries it.
    final sendFailed = context.select(
      (SessionDetailCubit cubit) => switch (cubit.state) {
        SessionDetailLoaded(:final localSend) => localSend is LocalSendFailed,
        SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => false,
      },
    );
    final bridgeOffline = context.select(
      (ConnectionOverlayCubit cubit) => cubit.state is ConnectionOverlayBridgeOffline,
    );
    final viewsAnotherComputer = context.select((ComputerSwitcherCubit cubit) => cubit.state.viewsAnotherComputer);
    final stopped = context.select(
      (BridgeControlCubit cubit) => cubit.state.processState is BridgeProcessStopped && !cubit.state.canTakeOver,
    );
    final loc = context.loc;
    return _DockedCard(
      underComposer: true,
      notice: messageWaits && bridgeOffline && stopped && !viewsAnotherComputer
          ? (
              icon: TablerRegular.broadcast_off,
              message: sendFailed ? loc.desktopBridgeOffMessageFailed : loc.desktopBridgeOffMessageWaits,
              primary: (
                label: loc.desktopBridgeStart,
                onPressed: () => unawaited(context.read<BridgeControlCubit>().recoverConnection()),
              ),
              secondary: null,
              isError: false,
            )
          : null,
    );
  }
}

/// Docks [notice] under the page rather than over it, so it never covers the
/// composer. It grows in and fades in, and back out, so the page above it eases
/// rather than jumps.
class const _DockedCard({
  required final _RecoveryNotice? notice,

  /// Whether the card sits right under the composer. It then takes the
  /// composer's edges, with its action beside the message when both fit.
  required final bool underComposer,
}) extends StatelessWidget {
  /// As wide as a short message and its actions need, not the window.
  static const double _maxWidth = 560;

  @override
  Widget build(BuildContext context) {
    final duration = context.isReducedMotion ? Duration.zero : PregoMotion.standard;
    final notice = this.notice;
    return AnimatedSize(
      duration: duration,
      curve: PregoMotion.standardCurve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration,
        transitionBuilder: (child, animation) => FadeTransition(opacity: animation, child: child),
        child: notice == null
            ? const SizedBox(key: ValueKey("none"), width: double.infinity)
            : _card(context: context, notice: notice),
      ),
    );
  }

  Widget _card({required BuildContext context, required _RecoveryNotice notice}) {
    final locked = context.select((BridgeControlCubit cubit) => cubit.state.activity.locksCommands);
    final colors = context.prego.colors;
    final foreground = notice.isError ? colors.textErrorPrimary : colors.textWarningPrimary;
    final onPrimary = locked ? null : notice.primary.onPressed;
    final messageStyle = context.prego.textTheme.textSm.regular.copyWith(color: colors.textPrimary);
    final firstLineHeight = switch (messageStyle) {
      TextStyle(:final fontSize?, :final height?) => MediaQuery.textScalerOf(context).scale(fontSize) * height,
      _ => null,
    };
    final message = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Centred on the first line, the 13px glyph's ink spans the
        // message's cap top to its baseline; a larger icon towers
        // over the text.
        SizedBox(
          height: firstLineHeight,
          child: Icon(notice.icon, size: 13, color: foreground),
        ),
        const SizedBox(width: PregoSpacing.sm),
        Flexible(child: Text(notice.message, style: messageStyle)),
      ],
    );
    final actions = Wrap(
      spacing: PregoSpacing.xs,
      runSpacing: PregoSpacing.sm,
      children: [
        PregoButtonsSolid(
          label: notice.primary.label,
          hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
          size: PregoButtonsSolidSize.xs,
          onPressed: onPrimary,
        ),
        if (notice.secondary case final action?)
          PregoButtonsSolid(
            label: action.label,
            hierarchy: PregoButtonsSolidHierarchy.tertiary,
            size: PregoButtonsSolidSize.xs,
            onPressed: action.onPressed,
          ),
      ],
    );
    final card = Padding(
      padding: underComposer
          ? const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, PregoSpacing.none, PregoSpacing.xl, PregoSpacing.md)
          : const EdgeInsetsDirectional.all(PregoSpacing.md),
      child: DecoratedBox(
        key: const Key("desktop-bridge-recovery"),
        // Neutral surface: only the icon and border carry the status colour, so
        // the message and actions stay legible in both themes.
        decoration: BoxDecoration(
          color: colors.bgSecondary,
          border: Border.all(color: notice.isError ? colors.borderErrorSubtle : colors.borderSecondary),
          borderRadius: BorderRadius.circular(PregoRadius.lg),
        ),
        // Long bundle-repair guidance stays usable at the 480px window minimum.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 180),
          // Keeps the overscroll stretch when the card lays out again
          // mid-scroll, as a button does when it slides under a resting
          // trackpad cursor.
          child: PregoSingleChildScrollView(
            controller: null,
            padding: const EdgeInsets.all(PregoSpacing.md),
            child: SizedBox(
              width: double.infinity,
              child: underComposer
                  ? Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: PregoSpacing.lg,
                      runSpacing: PregoSpacing.md,
                      children: [message, actions],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: PregoSpacing.lg,
                      children: [message, actions],
                    ),
            ),
          ),
        ),
      ),
    );
    return Center(
      key: ValueKey(notice.message),
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: underComposer ? desktopComposerWidth : _maxWidth),
        child: card,
      ),
    );
  }
}
