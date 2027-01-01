import "dart:async";
import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "desktop_bridge_popover.dart";
import "desktop_restart_locked_reason.dart";

/// Keeps a page's top-start corner clear for what the cockpit draws on the
/// title line there: the traffic lights on macOS, then [DesktopTitleLineControls].
class const DesktopTitleLineInset({super.key, required final Widget child}) extends StatelessWidget {
  static const double buttonSize = 28;

  /// The title line's middle, down from the window's top: on macOS, the middle of
  /// the traffic lights for the window `MainFlutterWindow.swift` sets up. AppKit
  /// places them, so what shares their line follows this.
  static const double titleLineCentre = 26;

  /// Where the traffic lights end, down from the window's top: they are 14 high.
  static const double trafficLightsBottom = titleLineCentre + 7;

  /// The gap between the title line's controls, and after the last one.
  static const double _gap = PregoSpacing.xs;

  /// Where the controls start: past the traffic lights on macOS.
  static double get controlsStart => defaultTargetPlatform == TargetPlatform.macOS ? 84 : 6;

  /// What a page's top-start corner keeps clear: the controls, as wide as the
  /// computer's name makes them, "Restart to update" while an update waits,
  /// and a gap after them. Needs the [DesktopTitleLineScope] the cockpit puts
  /// above its pages.
  static double clearanceOf(BuildContext context) {
    final extent = _TitleLineExtent.of(context);
    return controlsStart +
        _ComputerButton.width(nameWidth: extent.nameWidth) +
        _gap +
        buttonSize +
        _gap +
        (extent.restart?.extent ?? 0);
  }

  /// Starts [child] past the traffic lights, for a route over the whole
  /// window, which the title line's controls never cover.
  static Widget clearTrafficLights({required Widget child}) => Padding(
    padding: EdgeInsetsDirectional.only(start: controlsStart),
    child: child,
  );

  /// Starts the leading button of a [PregoTopNavigation] in [child] past the
  /// title line's controls, for a phone-style page pushed inside the cockpit.
  static Widget clearPregoBar({required Widget child}) => Builder(
    builder: (context) => PregoTopNavigationShellLeading(
      // The bar already pads its leading by PregoSpacing.xl.
      leading: SizedBox(width: clearanceOf(context) - PregoSpacing.xl),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(start: clearanceOf(context)),
    child: child,
  );
}

/// The computer the title line shows, and how wide its name is drawn there,
/// for the controls and for the pages that keep clear of them. The cockpit puts
/// it above both.
class const DesktopTitleLineScope({super.key, required final Widget child}) extends StatefulWidget {
  /// How long the controls and the pages' clearance take to follow a new name
  /// together, as the title line's status dot fades.
  static const Duration resize = Duration(milliseconds: 220);

  @override
  State<DesktopTitleLineScope> createState() => _DesktopTitleLineScopeState();
}

class _DesktopTitleLineScopeState() extends State<DesktopTitleLineScope> {
  /// The name the last build measured, to tell a new name from a new cap or
  /// text scale.
  String? _measuredName;

  /// The update the restart button offers, kept while it slides away.
  DesktopUpdateReady? _shownReady;

  @override
  Widget build(BuildContext context) {
    final computer = _titleLineComputer(context);
    final ready = switch (context.select((BridgeControlCubit cubit) => cubit.state.updateState)) {
      final DesktopUpdateReady ready => ready,
      DesktopUpdateIdle() || DesktopUpdateManagedBySystem() || DesktopUpdateUnavailable() => null,
    };
    if (ready != null) _shownReady = ready;
    final restartLabel = _RestartToUpdateButton.label(
      context: context,
      restart: context.select((BridgeControlCubit cubit) => _restartActivity(state: cubit.state)),
    );
    final restartWidth = _RestartToUpdateButton.width(context: context, label: restartLabel);
    // A new name (one arriving, a rename, a switch) slides; a width the window's
    // cap or the text scale changes follows at once, so a live resize never
    // trails the window's edge.
    final newName = _measuredName != null && _measuredName != computer.name;
    _measuredName = computer.name;
    // One animation that the controls and every page's clearance read, so they
    // always move together.
    return TweenAnimationBuilder<double>(
      tween: Tween(
        end: _ComputerButton.nameWidth(context: context, name: computer.name),
      ),
      duration: newName && !context.isReducedMotion ? DesktopTitleLineScope.resize : Duration.zero,
      curve: Curves.easeOut,
      // The restart button slides in and out with the pages' clearance, as a
      // new name does; a new text scale changes its width at once.
      builder: (context, nameWidth, _) => TweenAnimationBuilder<double>(
        tween: Tween(end: ready == null ? 0 : 1),
        duration: context.isReducedMotion ? Duration.zero : DesktopTitleLineScope.resize,
        curve: Curves.easeOut,
        // A new label after the click resizes the button and the clearance
        // together, as a new name does.
        builder: (context, shown, _) => TweenAnimationBuilder<double>(
          tween: Tween(end: restartWidth),
          duration: context.isReducedMotion ? Duration.zero : DesktopTitleLineScope.resize,
          curve: Curves.easeOut,
          builder: (context, restartWidth, _) => _TitleLineExtent(
            computer: computer,
            nameWidth: nameWidth,
            restart: switch (_shownReady) {
              final DesktopUpdateReady ready when shown > 0 => (
                ready: ready,
                width: restartWidth,
                extent: (restartWidth + DesktopTitleLineInset._gap) * shown,
              ),
              _ => null,
            },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// A staged update, how wide its "Restart to update" button is drawn, and how
/// much of the title line it takes with its gap as it slides in or out.
typedef _TitleLineRestart = ({DesktopUpdateReady ready, double width, double extent});

class const _TitleLineExtent({
  required final _TitleLineComputer computer,

  /// The name's drawn width, at most [_ComputerButton.maxNameWidth].
  required final double nameWidth,

  /// Null until an update is staged.
  required final _TitleLineRestart? restart,
  required super.child,
}) extends InheritedWidget {
  static _TitleLineExtent of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_TitleLineExtent>() ??
      (throw FlutterError("The desktop title line needs a DesktopTitleLineScope above it."));

  @override
  bool updateShouldNotify(_TitleLineExtent oldWidget) =>
      computer != oldWidget.computer || nameWidth != oldWidget.nameWidth || restart != oldWidget.restart;
}

/// The computer the app works on, as the title line shows it.
typedef _TitleLineComputer = ({String name, IconData icon, Color dot, String statusLabel});

_TitleLineComputer _titleLineComputer(BuildContext context) {
  final colors = context.prego.colors;
  final loc = context.loc;
  final bridge = context.watch<BridgeControlCubit>().state;
  final computers = context.watch<ComputerSwitcherCubit>().state;
  final current = computers.computers.where((computer) => computer.id == computers.currentId).firstOrNull;
  return switch ((computers.viewsAnotherComputer, current)) {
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
}

/// The cockpit's controls on the title line, after the traffic lights on macOS:
/// the computer the app works on, with its status, Settings, and "Restart to
/// update" once an update is staged. They stay put on every page. Needs a
/// [DesktopTitleLineScope] above it.
class const DesktopTitleLineControls({
  super.key,
  required final ComputerSwitchCallback onSwitchComputer,

  /// Opens the Computers page from the computer menu.
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
  required final VoidCallback onOpenSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    const size = DesktopTitleLineInset.buttonSize;
    return PositionedDirectional(
      top: DesktopTitleLineInset.titleLineCentre - size / 2,
      start: DesktopTitleLineInset.controlsStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DesktopTitleLineInset._gap,
            children: [
              SizedBox(
                height: size,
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
          // Revealed from its start as it slides in, at its full width.
          if (_TitleLineExtent.of(context).restart case (:final ready, :final width, :final extent))
            SizedBox(
              width: extent,
              height: size,
              child: ClipRect(
                child: OverflowBox(
                  alignment: AlignmentDirectional.centerStart,
                  minWidth: width + DesktopTitleLineInset._gap,
                  maxWidth: width + DesktopTitleLineInset._gap,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: DesktopTitleLineInset._gap),
                    child: _RestartToUpdateButton(ready: ready),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The computer the app works on, as its glyph with a status dot and its name,
/// cut short with an ellipsis on a narrow window; the tooltip adds its status.
/// It opens the menu to switch computers above this computer's own bridge
/// controls. The menu lists no computers while this one is the account's only one.
class const _ComputerButton({
  required final ComputerSwitchCallback onSwitchComputer,
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
}) extends StatelessWidget {
  static const Duration _statusFade = Duration(milliseconds: 220);
  static const double _iconSize = 16;

  /// Puts the glyph where a square title-line button would centre it.
  static const double _startPadding = (DesktopTitleLineInset.buttonSize - _iconSize) / 2;
  static const double _nameGap = PregoSpacing.sm;
  static const double _endPadding = PregoSpacing.sm;

  /// The button's width around a name drawn [nameWidth] wide.
  static double width({required double nameWidth}) => _startPadding + _iconSize + _nameGap + nameWidth + _endPadding;

  /// The widest the name gets in a window [windowWidth] wide: room for a short
  /// name such as "This computer" at the narrowest window, more as it grows.
  static double maxNameWidth({required double windowWidth}) => (windowWidth * 0.16).clamp(100, 200);

  static TextStyle _nameStyle(BuildContext context) =>
      context.prego.textTheme.textSm.medium.copyWith(color: context.prego.colors.textSecondary);

  /// The window's text scaling, up to the app's largest text size: the title
  /// line is fixed chrome on the traffic lights' line, so a larger system scale
  /// would clip the name in the [DesktopTitleLineInset.buttonSize]-high button.
  static TextScaler _nameScaler(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: DesktopTextSize.larger.scale);

  /// How wide [name] is drawn: its own width, capped by [maxNameWidth]. The
  /// pages' clearance follows it before the button is laid out, so it is
  /// measured here rather than read back from layout.
  static double nameWidth({required BuildContext context, required String name}) {
    final painter = TextPainter(
      // Resolved as the Text resolves it (bold text, spacing overrides), so
      // the measured width is the drawn one.
      text: TextSpan(
        text: name,
        style: resolveTextStyle(context: context, style: _nameStyle(context)),
      ),
      textDirection: Directionality.of(context),
      textScaler: _nameScaler(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return math.min(width, maxNameWidth(windowWidth: MediaQuery.sizeOf(context).width));
  }

  @override
  Widget build(BuildContext context) {
    final extent = _TitleLineExtent.of(context);
    final (:name, :icon, :dot, :statusLabel) = extent.computer;
    final computers = context.watch<ComputerSwitcherCubit>().state;
    final remote = computers.viewsAnotherComputer;
    final description = "$name, $statusLabel";
    return PregoAnchorMenu(
      flat: true,
      menuWidth: 264,
      onOpenChanged: (open) => ComputerMenu.refreshWaitingCountsOnOpen(context: context, open: open),
      triggerBuilder: (context, toggle) => SelectionContainer.disabled(
        child: Tooltip(
          message: description,
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            label: description,
            onTap: toggle,
            excludeSemantics: true,
            child: InkWell(
              key: const Key("desktop-title-computer"),
              mouseCursor: WidgetStateMouseCursor.clickable,
              onTap: toggle,
              borderRadius: BorderRadius.circular(PregoRadius.sm),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: _startPadding, end: _endPadding),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: _nameGap,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(icon, size: _iconSize),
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
                    // Exactly as wide as the pages' clearance counts it.
                    SizedBox(
                      width: extent.nameWidth,
                      child: Text(
                        name,
                        key: const Key("desktop-title-computer-name"),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textScaler: _nameScaler(context),
                        style: _nameStyle(context),
                      ),
                    ),
                  ],
                ),
              ),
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

/// "Restart to update" while an update is staged, so an app that never quits
/// still gets it. It exits as Settings' row does, through [BridgeControlCubit],
/// which keeps mid-turn agents' continuations and paused agents paused. While
/// another action locks the controls, a tap shows why instead of restarting.
/// What the restart button shows: offered, or after the click while Sesori
/// stops [agents] running agents and [commands] background commands.
typedef _RestartActivity = ({bool restarting, int agents, int commands});

_RestartActivity _restartActivity({required BridgeControlState state}) => (
  restarting: switch (state.activity) {
    BridgeControlActivity.restartingToUpdate => true,
    BridgeControlActivity.idle ||
    BridgeControlActivity.checkingRestart ||
    BridgeControlActivity.toggling ||
    BridgeControlActivity.signingOut ||
    BridgeControlActivity.configuringLaunchAtLogin ||
    BridgeControlActivity.quitting => false,
  },
  agents: state.controlStatus.activeSessionCount,
  commands: state.stoppingCommandCount,
);

class const _RestartToUpdateButton({required final DesktopUpdateReady ready}) extends StatefulWidget {
  static const double _iconSize = 16;

  static TextStyle _labelStyle({required BuildContext context, required bool locked, required bool restarting}) {
    final colors = context.prego.colors;
    return context.prego.textTheme.textSm.medium.copyWith(
      color: restarting
          ? colors.textTertiary
          : locked
          ? colors.textDisabled
          : colors.textBrandSecondary,
    );
  }

  /// "Restart to update", or after the click what Sesori is doing.
  static String label({required BuildContext context, required _RestartActivity restart}) => restart.restarting
      ? RestartImpactLines.stoppingLabel(
          loc: context.loc,
          agents: restart.agents,
          commands: restart.commands,
          withoutCommands: context.loc.desktopUpdatesRestartStopping(restart.agents),
        )
      : context.loc.desktopUpdatesRestart;

  /// How wide the button is drawn with [label], measured before layout for
  /// the pages' clearance, as [_ComputerButton.nameWidth] is.
  static double width({required BuildContext context, required String label}) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: resolveTextStyle(
          context: context,
          style: _labelStyle(context: context, locked: false, restarting: false),
        ),
      ),
      textDirection: Directionality.of(context),
      textScaler: _ComputerButton._nameScaler(context),
      maxLines: 1,
    )..layout();
    final labelWidth = painter.width.ceilToDouble();
    painter.dispose();
    return _ComputerButton._startPadding +
        _iconSize +
        _ComputerButton._nameGap +
        labelWidth +
        _ComputerButton._endPadding;
  }

  @override
  State<_RestartToUpdateButton> createState() => _RestartToUpdateButtonState();
}

class _RestartToUpdateButtonState() extends State<_RestartToUpdateButton> {
  final _tooltip = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final activity = context.select((BridgeControlCubit cubit) => cubit.state.activity);
    final restart = context.select((BridgeControlCubit cubit) => _restartActivity(state: cubit.state));
    final lockedReason = desktopRestartLockedReason(loc: loc, activity: activity);
    final label = _RestartToUpdateButton.label(context: context, restart: restart);
    final ready = widget.ready;
    final String version = switch (ready.internalBuildNumber) {
      final int build => loc.desktopUpdatesInternalBuildVersion(ready.version, build),
      null => ready.version,
    };
    final message = lockedReason ?? loc.desktopUpdatesRestartDescription(version);
    final style = _RestartToUpdateButton._labelStyle(
      context: context,
      locked: lockedReason != null,
      restarting: restart.restarting,
    );
    void onTap() => lockedReason == null
        ? unawaited(context.read<BridgeControlCubit>().askToRestartToUpdate())
        : _tooltip.currentState?.ensureTooltipVisible();
    return SelectionContainer.disabled(
      child: Tooltip(
        key: _tooltip,
        message: message,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          label: label,
          hint: message,
          onTap: onTap,
          excludeSemantics: true,
          child: InkWell(
            key: const Key("desktop-title-restart-to-update"),
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: onTap,
            borderRadius: BorderRadius.circular(PregoRadius.sm),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: _ComputerButton._startPadding,
                end: _ComputerButton._endPadding,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: _ComputerButton._nameGap,
                children: [
                  if (restart.restarting)
                    const SizedBox.square(
                      dimension: _RestartToUpdateButton._iconSize,
                      child: PregoActivityIndicator(color: null),
                    )
                  else
                    Icon(TablerLight.rotate_clockwise, size: _RestartToUpdateButton._iconSize, color: style.color),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      textScaler: _ComputerButton._nameScaler(context),
                      style: style,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
