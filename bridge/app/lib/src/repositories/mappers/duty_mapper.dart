import "package:sesori_shared/sesori_shared.dart"
    show SesoriCalendar, SesoriCalendarDuty, SesoriDutyCadence, SesoriDutyOccurrence;

import "../models/sesori_duty.dart";

/// One time a duty fires.
typedef DutyFire = ({String dutyId, DateTime at});

extension SesoriDutyMapper on SesoriDuty {
  /// The duty as `GET /calendar` lists it; times in UTC milliseconds.
  SesoriCalendarDuty toCalendarDuty() => SesoriCalendarDuty(
    id: id,
    name: name,
    category: category,
    projects: projects,
    ownerAgentId: ownerAgentId,
    cadence: switch (cadence) {
      DutyCadenceScheduled(:final schedule, :final timeZone) => SesoriDutyCadence.scheduled(
        schedule: schedule,
        timeZone: timeZone,
      ),
      DutyCadenceScript(:final everyMinutes) => SesoriDutyCadence.script(everyMinutes: everyMinutes),
    },
    itemName: template.name,
    enabled: enabled,
    nextDueAt: nextDueAt?.millisecondsSinceEpoch,
  );
}

extension SesoriCalendarMapper on List<SesoriDuty> {
  /// These duties and their [fires] between [from] and [until], as
  /// `GET /calendar` returns them; times in UTC milliseconds.
  SesoriCalendar toCalendar({required DateTime from, required DateTime until, required List<DutyFire> fires}) =>
      SesoriCalendar(
        from: from.millisecondsSinceEpoch,
        until: until.millisecondsSinceEpoch,
        occurrences: [
          for (final fire in fires) SesoriDutyOccurrence(dutyId: fire.dutyId, at: fire.at.millisecondsSinceEpoch),
        ],
        duties: [for (final duty in this) duty.toCalendarDuty()],
      );
}
