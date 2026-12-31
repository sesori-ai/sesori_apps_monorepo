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
import "sesori_agent_parts.dart" show sesoriName;
import "sesori_ring_host.dart";

/// The tabs of Sesori's home.
enum SesoriTab() {
  chat,

  /// The question pages and To-dos that wait on the user.
  inbox,

  /// Shows only once the profile has watched a pull request, so people who
  /// don't use Sesori for code never see it.
  pullRequests,
}

/// The header above every tab of Sesori's home: the open profile, which
/// opens the profile sheet, the computer, and a menu of the pages beside the
/// chat and Settings.
class const SesoriHomeHeader({
  super.key,

  /// Null until the computer names the open profile; the title is then
  /// Sesori's alone.
  required final String? profileName,
  required final bool othersWaiting,
  required final VoidCallback onProfiles,
  required final VoidCallback onAgents,
  required final VoidCallback onCalendar,
  required final ComputerSwitchCallback onSwitchComputer,
  required final HomeAction onManageComputers,
  required final VoidCallback onSettings,

  /// Opens a voice conversation about the chat; null hides its row.
  required final VoidCallback? onVoice,

  /// Shows the Chat tab, which the chat's search then opens over.
  required final VoidCallback onShowChat,

  /// A full-width line under the title and buttons, such as the weekly
  /// allowance left. The header grows by its height.
  required final Widget? subtitle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // Transparent: the page's scroll-edge fade shows behind it.
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          PregoSpacing.xl,
          PregoSpacing.sm,
          PregoSpacing.lg,
          PregoSpacing.sm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: PregoSpacing.sm,
              children: [
                // Where Sesori's ring docks, on every tab; empty until it does.
                const SesoriRingDock(),
                Expanded(
                  child: _ProfileTitle(profileName: profileName, othersWaiting: othersWaiting, onPressed: onProfiles),
                ),
                HomeComputerButton(onSwitchComputer: onSwitchComputer, onManageComputers: onManageComputers),
                HomeMoreButton(
                  key: const Key("sesori-header-more"),
                  onAgents: onAgents,
                  onCalendar: onCalendar,
                  onSettings: onSettings,
                  onVoice: onVoice,
                  onShowChat: onShowChat,
                ),
              ],
            ),
            ?subtitle,
          ],
        ),
      ),
    );
  }
}

/// "Sesori · `profile` ▾", or "Sesori ▾" before the profile is known, cross-fading to the next profile's name on a
/// switch. Where the title would lose the profile's name, as on a 320 px phone with large text, the name stands alone. A
/// dot on the ▾ says another profile has something waiting. Where the buttons leave no room for the words, as
/// in a narrow split-screen window, the ▾ stands alone and screen readers still hear them.
class const _ProfileTitle({
  required final String? profileName,
  required final bool othersWaiting,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  /// Room for about three letters at normal text size. Fewer say nothing, so the words then go as a whole.
  static const double _minWordsWidth = 36;

  static const double _minTapWidth = 44;

  /// The [title], or the profile's name alone where the title would be cut before about three letters of the name.
  String _wordsFor({
    required BuildContext context,
    required String title,
    required TextStyle style,
    required double room,
  }) {
    final name = profileName;
    if (name == null) return title;
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf({required String text}) => TextPainter.computeWidth(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    );
    final titleWidth = widthOf(text: title);
    if (titleWidth <= room) return title;
    final roomForName = room - (titleWidth - widthOf(text: name));
    return roomForName < _minWordsWidth * scaler.growthOf(style: style) ? name : title;
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final titleStyle = prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary);
    final title = switch (profileName) {
      final name? => context.loc.sesoriHomeTitle(name),
      null => sesoriName,
    };
    // The dot floats over the ▾, so it never moves the title.
    final chevron = Stack(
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
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wordsRoom = constraints.maxWidth - PregoSpacing.xs - PregoIconSize.sm;
        final showsWords = wordsRoom >= _minWordsWidth * MediaQuery.textScalerOf(context).growthOf(style: titleStyle);
        final words = _wordsFor(context: context, title: title, style: titleStyle, room: wordsRoom);
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            button: true,
            label: showsWords ? null : title,
            hint: othersWaiting ? context.loc.sesoriProfilesOthersWaiting : context.loc.sesoriProfilesSwitchHint,
            child: SelectionContainer.disabled(
              child: InkWell(
                mouseCursor: WidgetStateMouseCursor.clickable,
                key: const Key("sesori-header-profiles"),
                borderRadius: BorderRadius.circular(PregoRadius.md),
                onTap: onPressed,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xs),
                  child: showsWords
                      ? Row(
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
                                  words,
                                  key: ValueKey(words),
                                  semanticsLabel: title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: titleStyle,
                                ),
                              ),
                            ),
                            chevron,
                          ],
                        )
                      // As tall as the buttons beside it, and as wide as them where they leave the room. The ▾ keeps
                      // its start, so the wider tap area moves nothing.
                      : SizedBox(
                          width: math.min(_minTapWidth, constraints.maxWidth),
                          height: 36,
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FittedBox(fit: BoxFit.scaleDown, child: chevron),
                          ),
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The floating glass tab bar of Sesori's home. Inbox carries a badge with
/// how many pages and To-dos wait for the user; the badge floats over its icon, so
/// it never moves the labels as it comes, goes or grows. Pull requests is a
/// tab only with [showsPullRequests]; the tab comes and goes only once
/// nothing has touched the screen for a moment, so the tabs never shift
/// under a finger.
///
/// On iOS the pill floats over the home indicator, as the system's own tab
/// bars do; on Android it sits above the navigation bar. With a [strip] it is
/// a column of icons in there instead, and needs the page's full height.
class const SesoriTabBar({
  super.key,

  /// Where the system keeps a strip beside the page, from [stripOf].
  required final GlassVerticalBarData? strip,
  required final SesoriTab selected,
  required final InboxCounts? counts,
  required final bool showsPullRequests,
  required final ValueChanged<SesoriTab> onSelect,
}) extends StatefulWidget {
  static const double _barHeight = 62;
  static const double _margin = 20;

  static bool get _aboveSystemNavigation => defaultTargetPlatform == TargetPlatform.android;

  /// The strip the system reserves beside the page for its clock and the app's
  /// bars, as on a foldable iPhone; null everywhere else. [context] must still
  /// have the window's own insets.
  static GlassVerticalBarData? stripOf(BuildContext context) => GlassVerticalBar.resolve(
    viewPadding: MediaQuery.viewPaddingOf(context),
    size: MediaQuery.sizeOf(context),
    platform: defaultTargetPlatform,
    textDirection: Directionality.of(context),
    displayFeatures: MediaQuery.displayFeaturesOf(context),
    // The tabs have the strip to themselves, so they never need to collapse.
    compression: GlassVerticalBarCompression.prefersTabBar,
  );

  /// How far the bottom bar, its margins included, reaches up from the edge.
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
    final strip = widget.strip;
    return SafeArea(
      top: false,
      left: strip == null,
      right: strip == null,
      bottom: SesoriTabBar._aboveSystemNavigation,
      child: GlassVerticalBar(
        data: strip,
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
                  SesoriTab.inbox => switch (widget.counts) {
                    final counts? => counts.badge,
                    null => 0,
                  },
                },
                countsUnread: tab == SesoriTab.inbox && widget.counts?.unread != null,
              ),
          ],
        ),
      ),
    );
  }

  /// [countsUnread] says the badge counts unread items rather than every
  /// waiting one, as with a bridge that keeps read state.
  static GlassTab _tab({
    required AppLocalizations loc,
    required SesoriTab tab,
    required int count,
    required bool countsUnread,
  }) {
    final label = switch (tab) {
      SesoriTab.chat => loc.sesoriTabChat,
      SesoriTab.inbox => loc.sesoriTabInbox,
      SesoriTab.pullRequests => loc.sesoriTabPullRequests,
    };
    return GlassTab(
      label: label,
      semanticLabel: switch ((count > 0, countsUnread)) {
        (false, _) => label,
        (true, true) => loc.sesoriTabUnread(label, count),
        (true, false) => loc.sesoriTabWaiting(label, count),
      },
      icon: _TabIcon(
        key: Key("sesori-tab-${tab.name}"),
        icon: switch (tab) {
          SesoriTab.chat => TablerRegular.message_circle,
          SesoriTab.inbox => TablerRegular.inbox,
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
            // The tab's name already says the count.
            child: count > 0
                ? ExcludeSemantics(
                    key: ValueKey(count),
                    child: SesoriCountBadge(count: count),
                  )
                : const SizedBox.shrink(),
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
