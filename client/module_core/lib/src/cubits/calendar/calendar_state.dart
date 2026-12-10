import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "calendar_state.freezed.dart";

/// The open profile's duties, day by day.
@Freezed()
sealed class CalendarState with _$CalendarState {
  const factory loading() = CalendarLoading;

  /// The first load failed; a calendar already shown stays through later
  /// failures.
  const factory loadFailed() = CalendarLoadFailed;

  const factory loaded({
    /// The days with fires from now on, soonest first, each listing only the
    /// duties that match [category] and [project] when they are chosen.
    required List<CalendarDay> days,

    /// The script duties that are on: they fire whenever their script
    /// reports something, so they have no times to list.
    required List<SesoriCalendarDuty> checks,

    /// The names of the agents that own duties, by agent id. A duty owned by
    /// no agent is Sesori's.
    required Map<String, String> agentNames,

    /// Every category the profile's duties carry, in the order they first
    /// appear.
    required List<String> categories,

    /// The category shown; null shows every category.
    required String? category,

    /// Every project folder the profile's duties target, in the order they
    /// first appear.
    required List<String> projects,

    /// The project shown; null shows every project.
    required String? project,
  }) = CalendarLoaded;
}

/// The fires of one local day.
@Freezed()
sealed class CalendarDay with _$CalendarDay {
  const factory({
    /// Local midnight of the day.
    required DateTime date,

    /// Soonest first.
    required List<CalendarFire> fires,
  }) = _CalendarDay;
}

/// One time a duty fires.
@Freezed()
sealed class CalendarFire with _$CalendarFire {
  const factory({required SesoriCalendarDuty duty, required DateTime at}) = _CalendarFire;
}
