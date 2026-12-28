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
/// two weeks, day by day, the checks that run on a short interval, and the
/// duties that are off.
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
      titleLeading: null,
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
          // With no agents every duty is Sesori's, so there is nothing to
          // filter.
          if (state.agentNames.isNotEmpty)
            SliverToBoxAdapter(
              child: _OwnerChips(loaded: state, cubit: cubit),
            ),
          // A filter change fades the agenda in again rather than reflowing it.
          SesoriSliverFadeIn(
            key: ValueKey(state.owner),
            sliver: SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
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

/// "All", "Sesori", then a chip per agent, oldest first. Tapping the chosen
/// chip shows everyone's duties again.
class const _OwnerChips({required final CalendarLoaded loaded, required final CalendarCubit cubit})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final CalendarLoaded(:agentNames, :owner) = loaded;
    _FilterChip chip({required Key key, required String text, required CalendarOwner? value}) => _FilterChip(
      key: key,
      text: text,
      isSelected: owner == value,
      onTap: () => cubit.selectOwner(owner: owner == value ? null : value),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(PregoSpacing.xl, PregoSpacing.md, PregoSpacing.xl, 0),
      child: Row(
        spacing: PregoSpacing.md,
        children: [
          chip(key: const Key("sesori-calendar-filter-all"), text: context.loc.sesoriCalendarAll, value: null),
          chip(key: const Key("sesori-calendar-owner-sesori"), text: sesoriName, value: const CalendarOwner.sesori()),
          for (final MapEntry(key: agentId, value: name) in agentNames.entries)
            chip(
              key: Key("sesori-calendar-owner-$agentId"),
              text: name,
              value: CalendarOwner.agent(agentId: agentId),
            ),
        ],
      ),
    );
  }
}

/// The least height a chip answers taps in, the platforms' minimum touch target.
const double _chipTapHeight = 44;

class const _FilterChip({
  super.key,
  required final String text,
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
        // The tap target is taller than the chip, so a tap just above or
        // below it still lands.
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _chipTapHeight),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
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
                        border: Border.all(
                          color: isSelected ? prego.colors.bgBrandSolid : prego.colors.borderSecondary,
                        ),
                      ),
                      child: AnimatedDefaultTextStyle(
                        duration: duration,
                        style: prego.textTheme.textSm.medium.copyWith(color: foreground),
                        child: Text(text),
                      ),
                    ),
                  ),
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
    final CalendarLoaded(:days, :checks, :off, :agentNames) = loaded;
    String ownerOf(SesoriCalendarDuty duty) => agentNames[duty.ownerAgentId] ?? sesoriName;
    final secondary = prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (days.isEmpty && checks.isEmpty && off.isEmpty)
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
        if (off.isNotEmpty) ...[
          SessionListHeading(
            heading: loc.sesoriCalendarOff,
            isFirst: days.isEmpty && checks.isEmpty,
            action: null,
            accent: null,
          ),
          PregoGroupedRows(
            children: [
              for (final duty in off)
                PregoGroupedRow(
                  iconDot: null,
                  key: Key("sesori-calendar-off-${duty.id}"),
                  icon: sesoriDutyIcon(cadence: duty.cadence),
                  title: Text(duty.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: SesoriDutySubtitle(
                    text: "${ownerOf(duty)} · ${sesoriDutyCadenceText(loc: loc, duty: duty)} · ${loc.sesoriDutyOff}",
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
