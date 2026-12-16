import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../extensions/build_context_x.dart";
import "../session_list/session_list_headings.dart";
import "sesori_agent_parts.dart";
import "sesori_status_view.dart";

/// The open profile's calendar, read-only: when its duties fire over the next
/// two weeks, day by day, and the checks that run on a short interval.
/// Agents manage it; the user asks Sesori to change it.
class const SesoriCalendarView({super.key, required final CalendarCubit Function() createCubit})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => createCubit(), child: const _CalendarPage());
}

class const _CalendarPage() extends StatelessWidget {
  /// A pull to refresh that fails while the page shows says so, and why.
  Future<void> _refresh({required BuildContext context}) async {
    final presenter = PregoPopupAlertPresenter.of(context);
    final loc = context.loc;
    if (await context.read<CalendarCubit>().refresh()) return;
    presenter.show(
      title: loc.sesoriCalendarRefreshFailed,
      content: PregoPopupAlertContent(message: loc.sesoriRefreshFailedReason),
      variant: PregoPopupAlertsNotificationsVariant.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final cubit = context.read<CalendarCubit>();
    final state = context.watch<CalendarCubit>().state;
    return PregoGlassScaffold(
      title: loc.sesoriCalendar,
      titleKeptSuffix: null,
      onRefresh: () => _refresh(context: context),
      slivers: switch (state) {
        CalendarLoading() => const [
          SliverFillRemaining(hasScrollBody: false, child: Center(child: PregoActivityIndicator(color: null))),
        ],
        CalendarLoadFailed() => [
          SliverFillRemaining(
            hasScrollBody: false,
            child: SesoriStatusView(
              leading: null,
              title: loc.sesoriCalendarLoadFailed,
              body: null,
              actions: [
                PregoButtonsSolid(
                  label: loc.sesoriRetry,
                  hierarchy: PregoButtonsSolidHierarchy.primaryAlt,
                  size: PregoButtonsSolidSize.md,
                  onPressed: () => unawaited(cubit.refresh()),
                ),
              ],
            ),
          ),
        ],
        final CalendarLoaded state => [
          if (state.categories.isNotEmpty || state.projects.isNotEmpty)
            SliverToBoxAdapter(
              child: _FilterChips(loaded: state, cubit: cubit),
            ),
          // A filter change fades the agenda in again rather than reflowing it.
          SesoriSliverFadeIn(
            key: ValueKey((state.category, state.project)),
            sliver: SliverPadding(
              padding: EdgeInsets.fromLTRB(
                PregoSpacing.xl,
                0,
                PregoSpacing.xl,
                PregoSpacing.xl + MediaQuery.paddingOf(context).bottom,
              ),
              sliver: SliverToBoxAdapter(child: _Agenda(loaded: state)),
            ),
          ),
        ],
      },
    );
  }
}

/// "All", then a chip per category and per project. A category and a project
/// can both be chosen; tapping a chosen chip clears it.
class const _FilterChips({required final CalendarLoaded loaded, required final CalendarCubit cubit})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final CalendarLoaded(:categories, :category, :projects, :project) = loaded;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.md, PregoSpacing.xl, 0),
      child: Row(
        spacing: PregoSpacing.md,
        children: [
          _FilterChip(
            key: const Key("sesori-calendar-filter-all"),
            icon: null,
            text: loc.sesoriCalendarAll,
            semanticsLabel: null,
            isSelected: category == null && project == null,
            onTap: cubit.showAll,
          ),
          for (final each in categories)
            _FilterChip(
              key: Key("sesori-calendar-category-$each"),
              icon: null,
              text: each,
              semanticsLabel: loc.sesoriCalendarCategoryFilter(each),
              isSelected: category == each,
              onTap: () => cubit.selectCategory(category: category == each ? null : each),
            ),
          for (final each in projects)
            _FilterChip(
              key: Key("sesori-calendar-project-$each"),
              icon: TablerRegular.folder,
              text: hostPathBasename(path: each),
              semanticsLabel: loc.sesoriCalendarProjectFilter(hostPathBasename(path: each)),
              isSelected: project == each,
              onTap: () => cubit.selectProject(project: project == each ? null : each),
            ),
        ],
      ),
    );
  }
}

class const _FilterChip({
  super.key,
  required final IconData? icon,
  required final String text,

  /// What a screen reader says instead of [text]; null reads [text].
  required final String? semanticsLabel,
  required final bool isSelected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
    final foreground = isSelected ? prego.colors.textWhite : prego.colors.textPrimary;
    // A chip is a control: a drag over the page selects around its label.
    return SelectionContainer.disabled(
      child: Semantics(
        selected: isSelected,
        button: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            mouseCursor: WidgetStateMouseCursor.clickable,
            onTap: onTap,
            borderRadius: BorderRadius.circular(PregoRadius.full),
            child: AnimatedContainer(
              duration: duration,
              padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.xl, vertical: PregoSpacing.sm),
              decoration: BoxDecoration(
                color: isSelected ? prego.colors.bgBrandSolid : prego.colors.bgSurface3,
                borderRadius: BorderRadius.circular(PregoRadius.full),
                border: Border.all(color: isSelected ? prego.colors.bgBrandSolid : prego.colors.borderSecondary),
              ),
              child: AnimatedDefaultTextStyle(
                duration: duration,
                style: prego.textTheme.textSm.medium.copyWith(color: foreground),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: PregoSpacing.xs,
                  children: [
                    if (icon case final icon?) Icon(icon, size: PregoIconSize.sm, color: foreground),
                    Text(text, semanticsLabel: semanticsLabel),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Agenda({required final CalendarLoaded loaded}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final prego = context.prego;
    final CalendarLoaded(:days, :checks, :agentNames) = loaded;
    String ownerOf(SesoriCalendarDuty duty) => agentNames[duty.ownerAgentId] ?? sesoriName;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (days.isEmpty && checks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: PregoSpacing.x3l),
            child: Text(loc.sesoriCalendarEmpty, textAlign: TextAlign.center, style: secondary),
          ),
        for (final (index, CalendarDay(:date, :fires)) in days.indexed) ...[
          SessionListHeading(
            heading: _dayHeading(context: context, date: date),
            isFirst: index == 0,
            action: null,
            accent: null,
          ),
          PregoGroupedRows(
            children: [
              for (final CalendarFire(:duty, :at) in fires)
                PregoGroupedRow(
                  iconDot: null,
                  key: Key("sesori-calendar-fire-${duty.id}-${at.millisecondsSinceEpoch}"),
                  title: Text(duty.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: SesoriDutySubtitle(
                    text: "${ownerOf(duty)} · ${context.formatTimeOfDay(at.millisecondsSinceEpoch)}",
                    duty: duty,
                  ),
                  trailing: switch (sesoriDutyCadenceShort(loc: loc, cadence: duty.cadence)) {
                    final cadence? => Text(cadence, style: secondary),
                    null => null,
                  },
                ),
            ],
          ),
        ],
        if (checks.isNotEmpty) ...[
          SessionListHeading(heading: loc.sesoriCalendarChecks, isFirst: days.isEmpty, action: null, accent: null),
          PregoGroupedRows(
            children: [
              for (final duty in checks)
                PregoGroupedRow(
                  iconDot: null,
                  key: Key("sesori-calendar-check-${duty.id}"),
                  icon: TablerRegular.repeat,
                  title: Text(duty.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: SesoriDutySubtitle(
                    text: "${ownerOf(duty)} · ${sesoriDutyCadenceText(loc: loc, duty: duty)}",
                    duty: duty,
                  ),
                ),
            ],
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: PregoSpacing.md, vertical: PregoSpacing.lg),
          child: Text(loc.sesoriCalendarFooter, style: secondary),
        ),
      ],
    );
  }
}

/// "Today · Mon, Dec 8", "Tomorrow · Tue, Dec 9", else "Sun, Dec 14".
String _dayHeading({required BuildContext context, required DateTime date}) {
  final loc = context.loc;
  final day = context.dateFormatFor(skeleton: "MMMEd").format(date);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (date == today) return loc.sesoriCalendarToday(day);
  if (date == DateTime(today.year, today.month, today.day + 1)) return loc.sesoriCalendarTomorrow(day);
  return day;
}
