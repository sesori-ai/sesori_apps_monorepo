import "package:flutter_test/flutter_test.dart";
import "package:intl/date_symbol_data_local.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/sesori/duty_schedule_formatter.dart";
import "package:sesori_shared/sesori_shared.dart";

void main() {
  setUpAll(() => initializeDateFormatting("en"));

  final now = DateTime(2026, 11, 15, 12);
  final formatter = DutyScheduleFormatter(loc: AppLocalizationsEn(), now: () => now);
  final at = DateTime(2026, 11, 14, 9).millisecondsSinceEpoch;

  test("a duty names its zone only when its next fire is off the schedule's time on this device", () {
    const daily = TaskSchedule.daily(time: TaskTimeOfDay(hour: 9, minute: 0));
    String text({required int? nextDueAt}) =>
        formatter.dutySchedule(schedule: daily, timeZone: "America/New_York", nextDueAt: nextDueAt);
    expect(text(nextDueAt: at), "Every day at 9:00 AM");
    expect(text(nextDueAt: DateTime(2026, 11, 14, 16).millisecondsSinceEpoch), "Every day at 9:00 AM (New York)");
    expect(text(nextDueAt: null), "Every day at 9:00 AM");
  });

  test("a weekly duty lists its days in week order", () {
    const weekly = TaskSchedule.weekly(
      days: {TaskWeekday.thursday, TaskWeekday.monday},
      time: TaskTimeOfDay(hour: 18, minute: 30),
    );
    expect(
      formatter.dutySchedule(schedule: weekly, timeZone: "Europe/Bucharest", nextDueAt: null),
      "Mon, Thu at 6:30 PM",
    );
  });

  test("a one-off duty writes out its date", () {
    const once = TaskSchedule.once(at: TaskLocalDateTime(year: 2027, month: 1, day: 2, hour: 9, minute: 0));
    expect(
      formatter.dutySchedule(schedule: once, timeZone: "Europe/Bucharest", nextDueAt: null),
      "Jan 2, 2027, 9:00 AM",
    );
  });
}
