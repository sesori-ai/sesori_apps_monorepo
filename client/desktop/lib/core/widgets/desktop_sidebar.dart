import "package:flutter/foundation.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "desktop_bridge_popover.dart";
import "desktop_bridge_recovery_card.dart";
import "desktop_window_drag_area.dart";

typedef SidebarSessionOpenedCallback = void Function({
  required BuildContext context,
  required ProjectSummary project,
  required String displayName,
  required Session session,
});

/// Desktop navigation frame: Sesori, Search, Scheduled and Pull requests,
/// above the computer and Settings.
class const DesktopSidebar({
  super.key,

  /// Set on macOS, where the traffic lights sit on this panel's top: it makes
  /// room for them there, and that room drags and zooms the window.
  required final WindowHost? windowHost,

  /// Whether Sesori's home is the page, which explains a lost bridge itself.
  required final bool onSesoriHome,

  /// Opens Sesori's chat, the app's home.
  required final VoidCallback onOpenSesori,
  required final VoidCallback onOpenSearch,
  required final VoidCallback onOpenScheduled,
  required final VoidCallback onOpenPullRequests,
  required final VoidCallback onToggleCollapsed,
  required final ComputerSwitchCallback onSwitchComputer,
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
  required final VoidCallback onOpenSettings,
}) extends StatelessWidget {
  /// The product's name, which is not translated.
  static const String _sesoriName = "Sesori";

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProjectListCubit>().state;
    final loc = context.loc;
    // The shell's panel paints the surface.
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        right: false,
        child: Column(
          children: [
            _TopStrip(windowHost: windowHost),
            _SidebarButton(
              key: const Key("desktop-sidebar-sesori"),
              label: _sesoriName,
              icon: const Icon(TablerLight.message_chatbot, size: _navIconSize),
              status: null,
              shortcut: null,
              onPressed: onOpenSesori,
            ),
            _SidebarButton(
              key: const Key("desktop-sidebar-search"),
              label: loc.desktopSearch,
              icon: const Icon(TablerLight.search, size: _navIconSize),
              status: null,
              shortcut: defaultTargetPlatform == TargetPlatform.macOS ? "⌘K" : "Ctrl+K",
              onPressed: onOpenSearch,
            ),
            _SidebarButton(
              key: const Key("desktop-sidebar-scheduled"),
              label: loc.scheduledTasksTitle,
              icon: const Icon(TablerLight.calendar_time, size: _navIconSize),
              status: null,
              shortcut: null,
              onPressed: onOpenScheduled,
            ),
            _PullRequestsButton(onPressed: onOpenPullRequests),
            const Spacer(),
            _SidebarFooter(
              // Sesori's home explains a lost bridge itself, in the centre;
              // every other page leaves it to this card.
              showsRecovery: state is! ProjectListBridgeDisconnected || !onSesoriHome,
              onToggleCollapsed: onToggleCollapsed,
              onSwitchComputer: onSwitchComputer,
              onManageComputers: onManageComputers,
              onOpenBridgeSettings: onOpenBridgeSettings,
              onOpenSettings: onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }
}

/// The room above the panel's first control, under the title line. It stands in
/// for the title bar: on macOS it drags the window and zooms it on a double click.
class const _TopStrip({required final WindowHost? windowHost}) extends StatelessWidget {
  static const double _height = 44;

  @override
  Widget build(BuildContext context) {
    final windowHost = this.windowHost;
    if (windowHost == null) return const SizedBox(height: _height);
    return DesktopWindowDragArea(
      windowHost: windowHost,
      height: _height,
      zoomOnDoubleClick: true,
      child: const SizedBox(height: _height, width: double.infinity),
    );
  }
}

class const _SidebarFooter({
  required final bool showsRecovery,
  required final VoidCallback onToggleCollapsed,
  required final ComputerSwitchCallback onSwitchComputer,
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
  required final VoidCallback onOpenSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    final macOS = defaultTargetPlatform == TargetPlatform.macOS;
    Widget control(Widget button) => SizedBox.square(dimension: 28, child: button);
    return Container(
      key: const Key("desktop-sidebar-footer"),
      decoration: BoxDecoration(
        color: prego.colors.pointerPanelFill,
        border: Border(top: BorderSide(color: prego.colors.borderSecondary)),
      ),
      child: Column(
        children: [
          if (showsRecovery) const DesktopBridgeRecoveryCard(compact: false),
          SizedBox(
            height: 40,
            child: Row(
              children: [
                Expanded(
                  child: _SidebarComputerRow(
                    onSwitchComputer: onSwitchComputer,
                    onManageComputers: onManageComputers,
                    onOpenBridgeSettings: onOpenBridgeSettings,
                  ),
                ),
                control(
                  IconButton(
                    key: const Key("desktop-sidebar-settings"),
                    tooltip: loc.desktopShortcutHint(loc.settingsTitle, macOS ? "⌘," : "Ctrl+,"),
                    padding: EdgeInsets.zero,
                    onPressed: onOpenSettings,
                    icon: const Icon(TablerLight.settings, size: _navIconSize),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Names the computer the app works on, with its status, and opens the menu
/// to switch computers above this computer's own bridge controls. The menu
/// lists no computers while this one is the account's only one.
class const _SidebarComputerRow({
  required final ComputerSwitchCallback onSwitchComputer,
  required final VoidCallback onManageComputers,
  required final VoidCallback onOpenBridgeSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.prego.colors;
    final loc = context.loc;
    final bridge = context.watch<BridgeControlCubit>().state;
    final computers = context.watch<ComputerSwitcherCubit>().state;
    final remote = computers.viewsAnotherComputer;
    final current = computers.computers.where((computer) => computer.id == computers.currentId).firstOrNull;
    final (:name, :dot, :statusLabel) = switch ((remote, current)) {
      (false, _) => (
        name: loc.desktopSettingsThisComputer,
        dot: desktopBridgeStatusColor(colors: colors, state: bridge),
        statusLabel: bridge.statusLabel,
      ),
      (true, final BridgeSummary current) => (
        name: current.name,
        dot: ComputerMenu.presenceStatus(computer: current).dotColor(colors: colors),
        statusLabel: ComputerMenu.presenceLabel(context: context, computer: current),
      ),
      // Another computer, until the account's list names it.
      (true, null) => (name: loc.computersTitle, dot: colors.textDisabled, statusLabel: loc.computerMenuSwitchHint),
    };
    return PregoAnchorMenu(
      flat: true,
      menuWidth: 264,
      triggerBuilder: (context, toggle) => _SidebarButton(
        key: const Key("desktop-sidebar-computer"),
        label: name,
        // A status dot, not a glyph: no icon token applies. Keyed so a change
        // of colour crossfades with the name.
        icon: AnimatedSwitcher(
          duration: _SidebarButton._statusFade,
          child: Icon(TablerSolid.circle, key: ValueKey(dot), size: 8, color: dot),
        ),
        status: statusLabel,
        shortcut: null,
        trailing: Icon(TablerLight.selector, size: PregoIconSize.sm, color: colors.textTertiary),
        onPressed: toggle,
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

/// Always shown, so the sidebar never shifts; a muted count trails it while
/// some watched pull requests wait for the user to merge them.
class const _PullRequestsButton({required final VoidCallback onPressed}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final toMerge = context.select(
      (PullRequestWatchListCubit cubit) => switch (cubit.state) {
        PullRequestWatchListLoaded(:final toMergeCount) => toMergeCount,
        PullRequestWatchListLoading() || PullRequestWatchListFailed() || PullRequestWatchListUnsupported() => 0,
      },
    );
    return _SidebarButton(
      key: const Key("desktop-sidebar-pull-requests"),
      label: context.loc.pullRequestWatchesTitle,
      icon: const Icon(TablerLight.git_pull_request, size: _navIconSize),
      status: toMerge > 0 ? context.loc.pullRequestWatchesToMergeStatus(toMerge) : null,
      shortcut: null,
      trailing: PullRequestWatchesCountBadge(count: toMerge),
      onPressed: onPressed,
    );
  }
}

class const _SidebarButton({
  super.key,
  required final String label,
  required final Widget icon,

  /// Joins the row's tooltip and spoken label.
  required final String? status,

  /// Shown at the row's end.
  required final String? shortcut,

  /// Shown at the row's end: what a press opens.
  final Widget? trailing,
  required final VoidCallback? onPressed,
}) extends StatelessWidget {
  static const Duration _statusFade = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final status = this.status;
    final description = status == null ? label : "$label, $status";
    final shortcut = this.shortcut;
    final color = onPressed == null ? prego.colors.textDisabled : prego.colors.textPrimary;
    final textStyle = prego.textTheme.textSm.regular.copyWith(color: color);
    final button = Semantics(
      button: true,
      enabled: onPressed != null,
      label: description,
      onTap: onPressed,
      excludeSemantics: true,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        onTap: onPressed,
        borderRadius: BorderRadius.circular(PregoRadius.sm),
        hoverDuration: Duration.zero,
        hoverColor: prego.colors.bgSecondaryHover.withValues(alpha: 0.5),
        focusColor: prego.colors.textBrandPrimary.withValues(alpha: 0.18),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.sm, 5, PregoSpacing.md, 5),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: Center(
                  child: IconTheme(
                    data: IconThemeData(color: onPressed == null ? color : prego.colors.textSecondary),
                    child: icon,
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: PregoSpacing.md),
                  child: status == null
                      ? _TooltipWhenTruncated(message: label, style: textStyle)
                      // A new computer's name crossfades in the same place.
                      : AnimatedSwitcher(
                          duration: _statusFade,
                          layoutBuilder: (current, previous) => Stack(
                            alignment: AlignmentDirectional.centerStart,
                            children: [...previous, ?current],
                          ),
                          child: Text(
                            label,
                            key: ValueKey(label),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle,
                          ),
                        ),
                ),
              ),
              if (shortcut != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: PregoSpacing.md),
                  child: ExcludeSemantics(
                    child: Text(
                      shortcut,
                      style: prego.textTheme.textXs.regular.copyWith(
                        color: onPressed == null ? prego.colors.textDisabled : prego.colors.textTertiary,
                      ),
                    ),
                  ),
                ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      // A status shows only its icon, so the tooltip names it.
      child: status == null
          ? button
          : Tooltip(
              message: shortcut == null ? description : context.loc.desktopShortcutHint(description, shortcut),
              excludeFromSemantics: true,
              child: button,
            ),
    );
  }
}

class const _TooltipWhenTruncated({
  required final String message,
  required final TextStyle style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final text = Text(message, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
      if (!constraints.maxWidth.isFinite) return text;
      final painter = TextPainter(
        text: TextSpan(text: message, style: style),
        maxLines: 1,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      return painter.didExceedMaxLines ? Tooltip(message: message, child: text) : text;
    },
  );
}

/// The size of the sidebar's navigation glyphs.
const double _navIconSize = 16;

/// A selected navigation row's fill.
Color desktopSidebarSelectedFill(PregoColors colors) => colors.pointerSelectionFill;

/// The sidebar's name for [project]: its stored name, else its directory.
String desktopProjectDisplayName({required BuildContext context, required ProjectSummary project}) {
  return projectDisplayName(loc: context.loc, project: project);
}
