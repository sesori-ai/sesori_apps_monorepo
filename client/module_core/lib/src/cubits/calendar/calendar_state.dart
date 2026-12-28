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
    /// duties of [owner] when one is chosen.
    required List<CalendarDay> days,

    /// The script duties that are on: they fire whenever their script
    /// reports something, so they have no times to list.
    required List<SesoriCalendarDuty> checks,

    /// The duties that are off, of any cadence; none of them is in [days] or
    /// [checks].
    required List<SesoriCalendarDuty> off,

    /// The names of the profile's agents, by agent id, oldest first. A duty
    /// owned by none of them is Sesori's.
    required Map<String, String> agentNames,

    /// Whose duties are shown; null shows everyone's.
    required CalendarOwner? owner,
  }) = CalendarLoaded;
}

/// Who a duty's work goes to.
@Freezed()
sealed class CalendarOwner with _$CalendarOwner {
  /// Sesori, the profile's orchestrator.
  const factory sesori() = CalendarOwnerSesori;

  /// One of the profile's agents.
  const factory agent({required String agentId}) = CalendarOwnerAgent;
}

/// Who [duty]'s work goes to: its owner agent when it is one of
/// [agentNames]' agents, else Sesori.
CalendarOwner calendarOwnerOf({required SesoriCalendarDuty duty, required Map<String, String> agentNames}) =>
    switch (duty.ownerAgentId) {
      final agentId? when agentNames.containsKey(agentId) => CalendarOwner.agent(agentId: agentId),
      _ => const CalendarOwner.sesori(),
    };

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
