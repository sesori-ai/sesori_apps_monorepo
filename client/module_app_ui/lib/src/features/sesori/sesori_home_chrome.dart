import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";

/// The tabs of Sesori's home.
enum SesoriTab() {
  chat,
  questions,
  todos,
}

/// The header above every tab of Sesori's home: the open profile and the
/// pages beside the chat.
class const SesoriHomeHeader({
  super.key,
  required final String profileName,
  required final VoidCallback onAgents,
  required final VoidCallback onCalendar,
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
            children: [
              Expanded(
                child: Text(
                  loc.sesoriHomeTitle(profileName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: prego.textTheme.textLg.bold.copyWith(color: prego.colors.textPrimary),
                ),
              ),
              PregoButtonsIconGlass(
                key: const Key("sesori-header-agents"),
                icon: TablerRegular.users,
                semanticLabel: loc.sesoriAgents,
                onPressed: onAgents,
              ),
              const SizedBox(width: PregoSpacing.sm),
              PregoButtonsIconGlass(
                key: const Key("sesori-header-calendar"),
                icon: TablerRegular.calendar,
                semanticLabel: loc.sesoriCalendar,
                onPressed: onCalendar,
              ),
              const SizedBox(width: PregoSpacing.sm),
              PregoButtonsIconGlass(
                key: const Key("sesori-header-settings"),
                icon: TablerRegular.settings,
                semanticLabel: loc.settingsTitle,
                onPressed: onSettings,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tab bar of Sesori's home. Questions and To-dos carry a badge with how
/// many wait for the user; the badge floats over its icon, so it never moves
/// the labels as it comes, goes or grows.
class const SesoriTabBar({
  super.key,
  required final SesoriTab selected,
  required final InboxCounts? counts,
  required final ValueChanged<SesoriTab> onSelect,
}) extends StatelessWidget {
  /// The bar's height above the bottom safe area.
  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final loc = context.loc;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: prego.colors.bgSurface1,
        border: Border(top: BorderSide(color: prego.colors.borderSecondary)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              for (final tab in SesoriTab.values)
                Expanded(
                  child: _TabItem(
                    tab: tab,
                    label: switch (tab) {
                      SesoriTab.chat => loc.sesoriTabChat,
                      SesoriTab.questions => loc.sesoriTabQuestions,
                      SesoriTab.todos => loc.sesoriTabTodos,
                    },
                    icon: switch (tab) {
                      SesoriTab.chat => TablerRegular.message_circle,
                      SesoriTab.questions => TablerRegular.help,
                      SesoriTab.todos => TablerRegular.checklist,
                    },
                    count: switch (tab) {
                      SesoriTab.chat => 0,
                      SesoriTab.questions => counts?.questions ?? 0,
                      SesoriTab.todos => counts?.todos ?? 0,
                    },
                    isSelected: tab == selected,
                    onTap: () => onSelect(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _TabItem({
  required final SesoriTab tab,
  required final String label,
  required final IconData icon,
  required final int count,
  required final bool isSelected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    final color = isSelected ? prego.colors.textPrimary : prego.colors.textTertiary;
    return Semantics(
      button: true,
      selected: isSelected,
      label: count > 0 ? context.loc.sesoriTabWaiting(label, count) : label,
      excludeSemantics: true,
      // The excluded gesture's tap, so screen readers can switch tabs.
      onTap: onTap,
      child: GestureDetector(
        key: Key("sesori-tab-${tab.name}"),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: color),
          duration: duration,
          builder: (context, color, _) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 24, color: color),
                  // Anchored at the icon's top right and growing rightwards,
                  // outside the layout.
                  PositionedDirectional(
                    top: -4,
                    start: 14,
                    child: AnimatedSwitcher(
                      duration: duration,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(scale: animation, child: child),
                      ),
                      child: count > 0 ? _Badge(key: ValueKey(count), count: count) : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: PregoSpacing.xxs),
              Text(label, style: prego.textTheme.textXs.medium.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Badge({super.key, required final int count}) extends StatelessWidget {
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
