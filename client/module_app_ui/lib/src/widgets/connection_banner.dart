import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "computer_restart_status.dart";

/// The inline connection-status alert hosted in the top navigation.
///
/// [maybeFor] is the single decision point mapping [ConnectionOverlayCubit]
/// state to a screen's [PregoGlassScaffold.banner] slot; screens that own a
/// dedicated offline design (the project list's full-screen flows) simply
/// don't pass it while that design is showing.
///
/// Four variants:
/// - the default [ConnectionBanner] is the *bridge-offline* alert — purely
///   informational, because the relay connection stays alive and reconnects on
///   its own the moment the bridge is back;
/// - [ConnectionBanner.restarting] replaces it while the computer restarts into
///   an update this app asked for: a loading alert, then a warning once it
///   takes longer than usual, and another once it hasn't come back;
/// - [ConnectionBanner.reconnecting] is the *relay-interrupted* alert — the
///   relay socket dropped and auto-reconnect is still running, so it is
///   informational too;
/// - [ConnectionBanner.connectionLost] is the *relay-unreachable* alert, whose
///   auto-reconnect has stopped, so it carries a Retry action. A refused
///   handshake adds one sentence saying why; Retry runs the handshake again.
class ConnectionBanner extends StatelessWidget {
  /// The bridge-offline banner: informational only. The relay connection stays
  /// alive and `ConnectionService` reconnects the moment the bridge is back, so
  /// there is no action to offer.
  const new({super.key}) : _kind = const _Offline();

  /// The reconnecting banner: the relay socket dropped and auto-reconnect is
  /// in progress, so there is no action to offer. Only surfaced once the
  /// reconnect outlasts [ConnectionOverlayCubit]'s grace window.
  const new reconnecting({super.key}) : _kind = const _Reconnecting();

  /// The restarting banner: [computerName] restarts [app] into an update this
  /// app asked for; [step] says how long that has taken.
  new restarting({
    super.key,
    required String computerName,
    required RestartingApp app,
    required BridgeRestartStep step,
  }) : _kind = _Restarting(computerName: computerName, app: app, step: step);

  /// The connection-lost banner: the relay itself is unreachable and
  /// auto-reconnect has given up, so this variant carries a Retry action that
  /// re-triggers a relay reconnect via [onRetry]. [reason] adds the refusal
  /// sentence when the computer failed the verified handshake.
  new connectionLost({super.key, required VoidCallback onRetry, required ConnectionLostReason reason})
    : _kind = _Lost(onRetry: onRetry, reason: reason);

  /// Which banner this is; only the connection-lost variant carries a retry
  /// callback and a reason.
  final _Kind _kind;

  /// Returns the banner for [PregoGlassScaffold.banner], or `null` when nothing
  /// should be shown. Watches [ConnectionOverlayCubit] (provided app-wide above
  /// the router), so the calling build re-runs on connection changes.
  ///
  /// The connection-lost variant captures the cubit's `reconnect` tear-off here
  /// rather than reading the cubit from the banner itself (see [build]).
  static Widget? maybeFor(BuildContext context) {
    final cubit = context.watch<ConnectionOverlayCubit>();
    return switch (cubit.state) {
      ConnectionOverlayBridgeOffline() => const ConnectionBanner(),
      ConnectionOverlayReconnecting() => const ConnectionBanner.reconnecting(),
      ConnectionOverlayBridgeRestarting(:final computerName, :final app, :final step) => ConnectionBanner.restarting(
        computerName: computerName,
        app: app,
        step: step,
      ),
      ConnectionOverlayConnectionLost(:final reason) => ConnectionBanner.connectionLost(
        onRetry: cubit.reconnect,
        reason: reason,
      ),
      ConnectionOverlayHidden() => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    // Deliberately does not read the cubit here: the nav banner slot keeps
    // rendering a retained copy of this widget while animating the banner away,
    // and that copy must keep showing stable content. State is resolved once in
    // [maybeFor]; the retry action arrives as a pre-captured callback, never a
    // live cubit read.
    //
    // Wrapped in a live region so VoiceOver/TalkBack announce the status when
    // the banner appears, even though focus doesn't move to it — the same
    // treatment (container + liveRegion, keeping the child's own text semantics)
    // Flutter's own SnackBar uses, so the title stays navigable as well as
    // announced. The nav slot excludes the departing retained copy from
    // semantics, so recovery doesn't re-announce.
    return Semantics(
      container: true,
      liveRegion: true,
      child: switch (_kind) {
        _Offline() => PregoInlineAlertsNotifications(
          type: PregoInlineAlertsNotificationsType.warning,
          title: context.loc.bridgeDisconnectedTitle,
          icon: TablerRegular.broadcast_off,
        ),
        _Restarting(:final computerName, :final app, :final step) => PregoInlineAlertsNotifications(
          type: switch (step) {
            BridgeRestartStep.restarting => PregoInlineAlertsNotificationsType.loading,
            BridgeRestartStep.slow || BridgeRestartStep.notBack => PregoInlineAlertsNotificationsType.warning,
          },
          title: context.loc.computerRestartTitle(computerName: computerName, step: step),
          supportingText: context.loc.computerRestartAdvice(computerName: computerName, app: app, step: step),
        ),
        _Reconnecting() => PregoInlineAlertsNotifications(
          type: PregoInlineAlertsNotificationsType.warning,
          title: context.loc.connectionReconnectingTitle,
          icon: TablerRegular.cloud_off,
        ),
        _Lost(:final onRetry, :final reason) => PregoInlineAlertsNotifications(
          type: PregoInlineAlertsNotificationsType.error,
          title: context.loc.connectionLostTitle,
          supportingText: switch (reason) {
            ConnectionLostReason.dropped => null,
            ConnectionLostReason.secureConnectionRefused => context.loc.connectionRefused,
            ConnectionLostReason.computerNeedsUpdate => context.loc.connectionRefusedNeedsUpdate,
          },
          icon: TablerRegular.cloud_off,
          primaryAction: PregoInlineAlertsNotificationsAction(
            label: context.loc.connectionLostReconnect,
            icon: TablerRegular.rotate_clockwise,
            onPressed: onRetry,
          ),
        ),
      },
    );
  }
}

sealed class const _Kind();

final class const _Offline() extends _Kind;

final class const _Reconnecting() extends _Kind;

final class const _Restarting({
  required final String computerName,
  required final RestartingApp app,
  required final BridgeRestartStep step,
}) extends _Kind;

final class const _Lost({required final VoidCallback onRetry, required final ConnectionLostReason reason})
    extends _Kind;
