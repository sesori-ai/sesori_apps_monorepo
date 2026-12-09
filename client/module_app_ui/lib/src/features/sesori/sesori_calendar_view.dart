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
          if (state.labels.isNotEmpty)
            SliverToBoxAdapter(
              child: _LabelChips(
                labels: state.labels,
                selected: state.label,
                onSelect: cubit.selectLabel,
              ),
            ),
          // A label change fades the agenda in again rather than reflowing it.
          SesoriSliverFadeIn(
            key: ValueKey(state.label),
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

class const _LabelChips({
  required final List<String> labels,
  required final String? selected,
  required final void Function({required String? label}) onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(PregoSpacing.xl, PregoSpacing.md, PregoSpacing.xl, 0),
      child: Row(
        spacing: PregoSpacing.md,
        children: [
          _LabelChip(
            key: const Key("sesori-calendar-label-all"),
            text: context.loc.sesoriCalendarAll,
            isSelected: selected == null,
            onTap: () => onSelect(label: null),
          ),
          for (final label in labels)
            _LabelChip(
              key: Key("sesori-calendar-label-$label"),
              text: label,
              isSelected: selected == label,
              onTap: () => onSelect(label: label),
            ),
        ],
      ),
    );
  }
}

class const _LabelChip({
  super.key,
  required final String text,
  required final bool isSelected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200);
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
                style: prego.textTheme.textSm.medium.copyWith(
                  color: isSelected ? prego.colors.textWhite : prego.colors.textPrimary,
                ),
                child: Text(text),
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
                  key: Key("sesori-calendar-fire-${duty.id}-${at.millisecondsSinceEpoch}"),
                  title: Text(duty.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    "${ownerOf(duty)} · ${context.formatTimeOfDay(at.millisecondsSinceEpoch)}",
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
                  key: Key("sesori-calendar-check-${duty.id}"),
                  icon: TablerRegular.repeat,
                  title: Text(duty.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    "${ownerOf(duty)} · ${sesoriDutyCadenceText(loc: loc, duty: duty)}",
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
