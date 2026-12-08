import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../extensions/build_context_x.dart";
import "computer_menu.dart";

typedef HomeAction = void Function({required BuildContext context});

/// The paired computer's status as its dot reports it: the disconnected pages
/// carry the error dot, every other state plain reachability, green only while
/// the relay-to-bridge chain is fully connected.
PregoNavStatus _computerStatus({required BuildContext context}) {
  final overlay = context.watch<ConnectionOverlayCubit>().state;
  final online = overlay is ConnectionOverlayHidden && overlay.connected;
  return switch (context.watch<ProjectListCubit>().state) {
    ProjectListBridgeDisconnected() => PregoNavStatus.error,
    ProjectListLoading() ||
    ProjectListLoaded() ||
    ProjectListFailed() => online ? PregoNavStatus.online : PregoNavStatus.offline,
  };
}

/// Opens the Computers page from the computer menu, which with one computer
/// leaves management to Settings (plan decision D7).
VoidCallback? _manageComputersFrom({required BuildContext context, required HomeAction onManageComputers}) =>
    context.watch<ComputerSwitcherCubit>().state.computers.length > 1
    ? () => onManageComputers(context: context)
    : null;

/// The computer this account is paired with, in a single line, and the
/// trigger of the computer menu, in the wide sidebar's footer (D10). Only the
/// status dot changes with the state. Before any bridge is registered there is
/// no computer to name, so the line says what setup is waiting for.
///
/// While the computer's name is unknown the line holds its place with a
/// skeleton, so nothing moves when the name lands.
Widget? homeComputerSubtitle({
  required BuildContext context,
  required ComputerSwitchCallback onSwitchComputer,
  required HomeAction onManageComputers,
}) {
  if (context.watch<ProjectListCubit>().state case ProjectListBridgeDisconnected(hasRegisteredBridges: false)) {
    return PregoNavSubtitle(
      text: context.loc.projectsOnboardingWaitingForComputer,
      icon: TablerRegular.broadcast_off,
      status: PregoNavStatus.error,
    );
  }
  final status = _computerStatus(context: context);
  return switch (context.watch<BridgeIdentityCubit>().state) {
    BridgeIdentityPending() => const PregoNavSubtitleSkeleton(),
    BridgeIdentityNamed(:final bridge) => ComputerMenu(
      onSelect: ({required bridgeId}) => onSwitchComputer(bridgeId: bridgeId, source: ComputerSwitchSource.menu),
      onManageComputers: _manageComputersFrom(context: context, onManageComputers: onManageComputers),
      currentFirst: false,
      triggerBuilder: (context, toggle) => PregoNavSubtitle(
        text: bridge.name,
        icon: TablerRegular.device_laptop,
        status: status,
        action: PregoNavSubtitleAction(onTap: toggle, semanticsHint: context.loc.computerMenuSwitchHint),
      ),
    ),
    BridgeIdentityUnnamed() => null,
  };
}

/// The phone bar's computer: a glyph whose corner dot reports the computer's
/// status, crossfading as it changes, and which opens the computer menu with
/// the current computer first, since the button does not name it.
///
/// It holds its place in every state, so the bar never shifts. Until a
/// computer is named it takes no taps and shows no dot: while the lookup runs
/// it looks as it will once named, and with no computer to name it looks
/// disabled.
class const HomeComputerButton({
  super.key,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
}) extends StatelessWidget {
  /// The dot's diameter, ring included.
  static const double _dotSize = 10;
  static const double _ringWidth = 2;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final identity = context.watch<BridgeIdentityCubit>().state;
    final status = _computerStatus(context: context);
    final name = switch (identity) {
      BridgeIdentityNamed(:final bridge) => bridge.name,
      BridgeIdentityPending() || BridgeIdentityUnnamed() => null,
    };
    final label = name == null
        ? loc.homeComputerButtonUnnamed
        : switch (status) {
            PregoNavStatus.online => loc.homeComputerButtonOnline(name),
            PregoNavStatus.offline => loc.homeComputerButtonConnecting(name),
            PregoNavStatus.error => loc.homeComputerButtonOffline(name),
          };
    return ComputerMenu(
      onSelect: ({required bridgeId}) => onSwitchComputer(bridgeId: bridgeId, source: ComputerSwitchSource.menu),
      onManageComputers: _manageComputersFrom(context: context, onManageComputers: onManageComputers),
      currentFirst: true,
      triggerBuilder: (context, toggle) {
        return Stack(
          clipBehavior: Clip.none,
          children: [
            PregoButtonsIconGlass(
              key: const Key("home-computer"),
              icon: TablerRegular.device_laptop,
              semanticLabel: label,
              iconColor: identity is BridgeIdentityPending ? prego.colors.textPrimary : null,
              onPressed: name == null ? null : toggle,
            ),
            PositionedDirectional(
              end: 1,
              bottom: 1,
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  width: _dotSize,
                  height: _dotSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: name == null ? Colors.transparent : status.dotColor(colors: prego.colors),
                    // Cut out of the button by the page's colour.
                    border: Border.all(
                      color: name == null ? Colors.transparent : prego.colors.bgSurface1,
                      width: _ringWidth,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
