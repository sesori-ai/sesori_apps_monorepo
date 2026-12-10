import "package:freezed_annotation/freezed_annotation.dart";

import "scheduled_task.dart";

part "sesori_calendar.freezed.dart";
part "sesori_calendar.g.dart";

/// `GET /calendar?profile=<id>`: a Sesori profile's duties and every time
/// they fire from now until 14 days from now.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriCalendar with _$SesoriCalendar {
  const factory({
    /// The window [occurrences] cover, from `from` (inclusive) to `until`
    /// (exclusive), in UTC milliseconds.
    required int from,
    required int until,

    /// Every duty of the profile, oldest first, including those turned off.
    required List<SesoriCalendarDuty> duties,

    /// Soonest first. A duty overdue by a few seconds, before the bridge's
    /// next pass fires it, lists its due time even though it is before
    /// `from`.
    required List<SesoriDutyOccurrence> occurrences,
  }) = _SesoriCalendar;

  factory fromJson(Map<String, dynamic> json) => _$SesoriCalendarFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriCalendarDuty with _$SesoriCalendarDuty {
  const factory({
    required String id,
    required String name,

    /// The generic kind of work the duty is, such as Maintenance or SEO.
    required String? category,

    /// The project folders the duty targets; possibly empty.
    required List<String> projects,

    /// The agent the duty's work goes to; null for Sesori, the profile's
    /// orchestrator.
    required String? ownerAgentId,
    required SesoriDutyCadence cadence,

    /// The name of the work item each fire adds.
    required String itemName,
    required bool enabled,

    /// UTC milliseconds; null once a one-off duty has fired or while the
    /// duty is off.
    required int? nextDueAt,
  }) = _SesoriCalendarDuty;

  factory fromJson(Map<String, dynamic> json) => _$SesoriCalendarDutyFromJson(json);
}

/// When a duty fires.
@Freezed(unionKey: "kind", fallbackUnion: "unknown", fromJson: true, toJson: true, copyWith: false)
sealed class SesoriDutyCadence with _$SesoriDutyCadence {
  /// On [schedule], whose times are wall-clock times in [timeZone].
  const factory scheduled({required TaskSchedule schedule, required String timeZone}) = SesoriDutyCadenceScheduled;

  /// Whenever a script, run every [everyMinutes] minutes, reports something;
  /// its fires are not known ahead, so none are listed.
  const factory script({required int everyMinutes}) = SesoriDutyCadenceScript;

  /// A cadence from a newer bridge.
  const factory unknown() = SesoriDutyCadenceUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SesoriDutyCadenceFromJson(json);
}

/// One time a duty fires.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriDutyOccurrence with _$SesoriDutyOccurrence {
  const factory({
    required String dutyId,

    /// UTC milliseconds.
    required int at,
  }) = _SesoriDutyOccurrence;

  factory fromJson(Map<String, dynamic> json) => _$SesoriDutyOccurrenceFromJson(json);
}
