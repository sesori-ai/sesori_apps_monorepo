import "dart:convert";

import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("a calendar round-trips, and a cadence from a newer bridge decodes as unknown", () {
    const calendar = SesoriCalendar(
      from: 1,
      until: 2,
      duties: [
        SesoriCalendarDuty(
          id: "duty-1",
          name: "Daily audit",
          category: "Maintenance",
          projects: ["/projects/site", "/projects/app"],
          ownerAgentId: null,
          cadence: SesoriDutyCadence.scheduled(
            schedule: TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0)),
            timeZone: "Europe/Bucharest",
          ),
          itemName: "Audit pricing",
          enabled: true,
          nextDueAt: 1,
        ),
        SesoriCalendarDuty(
          id: "duty-2",
          name: "Price watch",
          category: null,
          projects: [],
          ownerAgentId: "agent-1",
          cadence: SesoriDutyCadence.script(everyMinutes: 5),
          itemName: "Check the new prices",
          enabled: true,
          nextDueAt: 1,
        ),
      ],
      occurrences: [SesoriDutyOccurrence(dutyId: "duty-1", at: 1)],
    );
    final json = jsonDecode(jsonEncode(calendar)) as Map<String, dynamic>;
    expect(SesoriCalendar.fromJson(json), calendar);

    final duty = (json["duties"] as List<dynamic>).first as Map<String, dynamic>;
    expect((duty["cadence"] as Map<String, dynamic>)["kind"], "scheduled");
    duty["cadence"] = {"kind": "fromANewerBridge", "everyMinutes": 5};
    expect(SesoriCalendar.fromJson(json).duties.first.cadence, const SesoriDutyCadence.unknown());
  });
}
