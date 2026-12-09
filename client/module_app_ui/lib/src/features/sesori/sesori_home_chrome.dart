import "dart:math" as math;

import "package:flutter/foundation.dart";
import "package:liquid_glass_widgets/liquid_glass_widgets.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../../l10n/app_localizations.dart";
import "../../widgets/computer_menu.dart";
import "../../widgets/home_computer_button.dart";
import "../../widgets/regroup_hold.dart";
import "../../widgets/settings_gear_button.dart";
import "../pull_request_watches/pull_request_watches_button.dart";

/// The tabs of Sesori's home.
enum SesoriTab() {
  chat,
  questions,
  todos,

  /// Shows only once the profile has watched a pull request, so people who
  /// don't use Sesori for code never see it.
  pullRequests,
}

/// The header above every tab of Sesori's home: the open profile, which
/// opens the profile sheet, the pages beside the chat, the computer's pull
/// requests, the computer and Settings.
class const SesoriHomeHeader({
  super.key,
  required final String profileName,
  required final bool othersWaiting,
  required final VoidCallback onProfiles,
  required final VoidCallback onAgents,
  required final VoidCallback onCalendar,
  required final VoidCallback onPullRequests,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
  required final VoidCallback onSettings,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return ColoredBox(
      color: prego.colors.bgSurface1,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.sm, PregoSpacing.lg, PregoSpacing.sm),
          child: Row(
            spacing: PregoSpacing.sm,
            children: [
              Expanded(
                child: _ProfileTitle(profileName: profileName, othersWaiting: othersWaiting, onPressed: onProfiles),
              ),
              PregoButtonsIconGlass(
                key: const Key("sesori-header-agents"),
                icon: TablerRegular.users,
                semanticLabel: loc.sesoriAgents,
                onPressed: onAgents,
              ),
              PregoButtonsIconGlass(
                key: const Key("sesori-header-calendar"),
                icon: TablerRegular.calendar,
                semanticLabel: loc.sesoriCalendar,
                onPressed: onCalendar,
              ),
              // The computer's watched pull requests; hidden while it has none.
              PullRequestWatchesButton(size: PregoButtonsIconGlassSize.lg, onPressed: onPullRequests),
              HomeComputerButton(onSwitchComputer: onSwitchComputer, onManageComputers: onManageComputers),
              SettingsGearButton(
                key: const Key("sesori-header-settings"),
                size: PregoButtonsIconGlassSize.lg,
                onPressed: onSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Sesori · `profile` ▾", cross-fading to the next profile's name on a
/// switch. A dot on the ▾ says another profile has something waiting.
class const _ProfileTitle({
  required final String profileName,
  required final bool othersWaiting,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        button: true,
        hint: othersWaiting ? context.loc.sesoriProfilesOthersWaiting : context.loc.sesoriProfilesSwitchHint,
        child: SelectionContainer.disabled(
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            key: const Key("sesori-header-profiles"),
            borderRadius: BorderRadius.circular(PregoRadius.md),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: PregoSpacing.xs,
                children: [
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220),
                      layoutBuilder: (current, previous) => Stack(
                        alignment: AlignmentDirectional.centerStart,
                        children: [...previous, ?current],
                      ),
                      child: Text(
                        context.loc.sesoriHomeTitle(profileName),
                        key: ValueKey(profileName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary),
                      ),
                    ),
                  ),
                  // The dot floats over the ▾, so it never moves the title.
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(TablerRegular.chevron_down, size: PregoIconSize.sm, color: prego.colors.textTertiary),
                      PositionedDirectional(
                        top: -2,
                        end: -4,
                        child: AnimatedScale(
                          key: const Key("sesori-header-others-waiting"),
                          scale: othersWaiting ? 1 : 0,
                          duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
                          curve: Curves.easeOutBack,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: prego.colors.textPrimary,
                              shape: BoxShape.circle,
                              border: Border.all(color: prego.colors.bgSurface1, width: 1.5),
                            ),
                          ),
                        ),
                      ),
                    ],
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

/// The floating glass tab bar of Sesori's home. Questions and To-dos carry a
/// badge with how many wait for the user; the badge floats over its icon, so
/// it never moves the labels as it comes, goes or grows. Pull requests is a
/// tab only with [showsPullRequests]; the tab comes and goes only once
/// nothing has touched the screen for a moment, so the tabs never shift
/// under a finger.
///
/// On iOS the pill floats over the home indicator, as the system's own tab
/// bars do; on Android it sits above the navigation bar.
class const SesoriTabBar({
  super.key,
  required final SesoriTab selected,
  required final InboxCounts? counts,
  required final bool showsPullRequests,
  required final ValueChanged<SesoriTab> onSelect,
}) extends StatefulWidget {
  static const double _barHeight = 62;
  static const double _margin = 20;

  static bool get _aboveSystemNavigation => defaultTargetPlatform == TargetPlatform.android;

  /// How far the bar, its margins included, reaches up from the bottom edge.
  static double extentOf({required MediaQueryData media}) =>
      _barHeight + 2 * _margin + (_aboveSystemNavigation ? media.viewPadding.bottom : 0);

  @override
  State<SesoriTabBar> createState() => _SesoriTabBarState();
}

class _SesoriTabBarState() extends State<SesoriTabBar> with RegroupHold<SesoriTabBar> {
  /// Whether the bar last showed the Pull requests tab.
  bool? _showsPullRequests;

  @override
  void regroup() => _showsPullRequests = null;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final colors = prego.colors;
    final loc = context.loc;
    final showsPullRequests = _showsPullRequests ?? widget.showsPullRequests;
    _showsPullRequests = showsPullRequests;
    noteMisgrouped(misgrouped: showsPullRequests != widget.showsPullRequests);
    final tabs = [
      for (final tab in SesoriTab.values)
        if (tab != SesoriTab.pullRequests || showsPullRequests) tab,
    ];
    return SafeArea(
      top: false,
      bottom: SesoriTabBar._aboveSystemNavigation,
      child: GlassTabBar.bottom(
        barHeight: SesoriTabBar._barHeight,
        verticalPadding: SesoriTabBar._margin,
        selectedIndex: math.max(0, tabs.indexOf(widget.selected)),
        onTabSelected: (index) => widget.onSelect(tabs[index]),
        settings: LiquidGlassSettings(glassColor: colors.buttonGlassPrimaryBackground),
        iconSize: 24,
        selectedIconColor: colors.textPrimary,
        unselectedIconColor: colors.textTertiary,
        textStyle: prego.textTheme.textXs.medium,
        selectedLabelColor: colors.textPrimary,
        unselectedLabelColor: colors.textTertiary,
        tabs: [
          for (final tab in tabs)
            _tab(
              loc: loc,
              tab: tab,
              count: switch (tab) {
                SesoriTab.chat || SesoriTab.pullRequests => 0,
                SesoriTab.questions => widget.counts?.questions ?? 0,
                SesoriTab.todos => widget.counts?.todos ?? 0,
              },
            ),
        ],
      ),
    );
  }

  static GlassTab _tab({required AppLocalizations loc, required SesoriTab tab, required int count}) {
    final label = switch (tab) {
      SesoriTab.chat => loc.sesoriTabChat,
      SesoriTab.questions => loc.sesoriTabQuestions,
      SesoriTab.todos => loc.sesoriTabTodos,
      SesoriTab.pullRequests => loc.sesoriTabPullRequests,
    };
    return GlassTab(
      label: label,
      semanticLabel: count > 0 ? loc.sesoriTabWaiting(label, count) : label,
      icon: _TabIcon(
        key: Key("sesori-tab-${tab.name}"),
        icon: switch (tab) {
          SesoriTab.chat => TablerRegular.message_circle,
          SesoriTab.questions => TablerRegular.help,
          SesoriTab.todos => TablerRegular.checklist,
          SesoriTab.pullRequests => TablerRegular.git_pull_request,
        },
        count: count,
      ),
    );
  }
}

/// A tab's icon, with its badge anchored at the icon's top right and growing
/// rightwards, outside the layout.
class const _TabIcon({super.key, required final IconData icon, required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        PositionedDirectional(
          top: -4,
          start: 14,
          child: AnimatedSwitcher(
            duration: duration,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            ),
            child: count > 0 ? SesoriCountBadge(key: ValueKey(count), count: count) : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

/// How many items wait, as a small dark pill.
class const SesoriCountBadge({super.key, required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: prego.colors.textPrimary,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: prego.colors.bgSurface1, width: 1.5),
      ),
      child: Text(
        count > 99 ? "99+" : "$count",
        style: prego.textTheme.textXs.bold.copyWith(color: prego.colors.bgSurface1, fontSize: 10, height: 1.2),
      ),
    );
  }
}
