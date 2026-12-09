import "package:flutter/foundation.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "desktop_bridge_popover.dart";

/// Keeps a page's top-start corner clear for what the cockpit draws on the
/// title line there: the traffic lights on macOS, then [DesktopTitleLineControls].
class const DesktopTitleLineInset({super.key, required final Widget child}) extends StatelessWidget {
  static const double buttonSize = 28;

  /// The title line's middle, down from the window's top: on macOS, the middle of
  /// the traffic lights for the window `MainFlutterWindow.swift` sets up. AppKit
  /// places them, so what shares their line follows this.
  static const double titleLineCentre = 26;

  /// The gap between the title line's controls, and after the last one.
  static const double _gap = PregoSpacing.xs;

  /// Where the controls start: past the traffic lights on macOS.
  static double get controlsStart => defaultTargetPlatform == TargetPlatform.macOS ? 84 : 6;

  /// What a page's top-start corner keeps clear: the controls and a gap after them.
  static double get clearance => controlsStart + DesktopTitleLineControls.count * (buttonSize + _gap);

  /// Starts [child] past the traffic lights, for a route over the whole
  /// window, which the title line's controls never cover.
  static Widget clearTrafficLights({required Widget child}) => Padding(
    padding: EdgeInsetsDirectional.only(start: controlsStart),
    child: child,
  );

  /// Starts the leading button of a [PregoTopNavigation] in [child] past the
  /// title line's controls, for a phone-style page pushed inside the cockpit.
  static Widget clearPregoBar({required Widget child}) => PregoTopNavigationShellLeading(
    // The bar already pads its leading by PregoSpacing.xl.
    leading: SizedBox(width: clearance - PregoSpacing.xl),
    child: child,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(start: clearance),
    child: child,
  );
}

/// The cockpit's controls on the title line, after the traffic lights on macOS:
/// the computer the app works on, with its status, and Settings. They stay put
/// on every page.
class const DesktopTitleLineControls({
  super.key,
  required final ComputerSwitchCallback onSwitchComputer,

  /// Opens the Computers page from the computer menu.
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
  required final VoidCallback onOpenSettings,
}) extends StatelessWidget {
  /// How many controls sit on the line, which [DesktopTitleLineInset] keeps clear.
  static const int count = 2;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    const size = DesktopTitleLineInset.buttonSize;
    return PositionedDirectional(
      top: DesktopTitleLineInset.titleLineCentre - size / 2,
      start: DesktopTitleLineInset.controlsStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DesktopTitleLineInset._gap,
        children: [
          SizedBox.square(
            dimension: size,
            child: _ComputerButton(
              onSwitchComputer: onSwitchComputer,
              onManageComputers: onManageComputers,
              onOpenBridgeSettings: onOpenBridgeSettings,
            ),
          ),
          SizedBox.square(
            dimension: size,
            child: IconButton(
              key: const Key("desktop-title-settings"),
              tooltip: loc.desktopShortcutHint(
                loc.settingsTitle,
                defaultTargetPlatform == TargetPlatform.macOS ? "⌘," : "Ctrl+,",
              ),
              padding: EdgeInsets.zero,
              onPressed: onOpenSettings,
              icon: const Icon(TablerLight.settings, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

/// The computer the app works on, as its glyph with a status dot; its name and
/// status are in the tooltip. It opens the menu to switch computers above this
/// computer's own bridge controls. The menu lists no computers while this one
/// is the account's only one.
class const _ComputerButton({
  required final ComputerSwitchCallback onSwitchComputer,
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
}) extends StatelessWidget {
  static const Duration _statusFade = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    final loc = context.loc;
    final bridge = context.watch<BridgeControlCubit>().state;
    final computers = context.watch<ComputerSwitcherCubit>().state;
    final remote = computers.viewsAnotherComputer;
    final current = computers.computers.where((computer) => computer.id == computers.currentId).firstOrNull;
    final (:name, :icon, :dot, :statusLabel) = switch ((remote, current)) {
      (false, _) => (
        name: loc.desktopSettingsThisComputer,
        icon: TablerLight.device_laptop,
        dot: desktopBridgeStatusColor(colors: colors, state: bridge),
        statusLabel: bridge.statusLabel,
      ),
      (true, final BridgeSummary current) => (
        name: current.name,
        icon: ComputerMenu.platformIcon(platform: current.platform),
        dot: ComputerMenu.presenceStatus(computer: current).dotColor(colors: colors),
        statusLabel: ComputerMenu.presenceLabel(context: context, computer: current),
      ),
      // Another computer, until the account's list names it.
      (true, null) => (
        name: loc.computersTitle,
        icon: TablerLight.device_laptop,
        dot: colors.textDisabled,
        statusLabel: loc.computerMenuSwitchHint,
      ),
    };
    final description = "$name, $statusLabel";
    return PregoAnchorMenu(
      flat: true,
      menuWidth: 264,
      triggerBuilder: (context, toggle) => Tooltip(
        message: description,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          label: description,
          onTap: toggle,
          excludeSemantics: true,
          child: IconButton(
            key: const Key("desktop-title-computer"),
            padding: EdgeInsets.zero,
            onPressed: toggle,
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 16),
                PositionedDirectional(
                  end: -2,
                  bottom: -2,
                  // Keyed so a change of colour crossfades.
                  child: AnimatedSwitcher(
                    duration: context.isReducedMotion ? Duration.zero : _statusFade,
                    child: DecoratedBox(
                      key: ValueKey(dot),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dot,
                        border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 1.5),
                      ),
                      child: const SizedBox.square(dimension: 8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      entriesBuilder: () => [
        if (remote || computers.computers.length > 1) ...[
          ...ComputerMenu.entries(
            context: context,
            state: computers,
            onSelect: ({required bridgeId}) => onSwitchComputer(bridgeId: bridgeId, source: ComputerSwitchSource.menu),
            onManageComputers: onManageComputers,
            currentFirst: false,
          ),
          const PregoMenuDivider(),
        ],
        PregoMenuCustom(
          // Only the glass menu reads the height; this one is flat.
          height: 0,
          builder: (context, close) => DesktopBridgePopover(close: close, onOpenSettings: onOpenBridgeSettings),
        ),
      ],
    );
  }
}
