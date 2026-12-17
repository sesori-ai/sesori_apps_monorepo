import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:test/test.dart";

void main() {
  test("each choice brings an item back at its local time", () {
    DateTime until(InboxSnoozeChoice choice, DateTime now) => choice.until(now: now);
    // 2026-12-16 is a Wednesday; 2026-12-21 a Monday.
    final wednesday = DateTime(2026, 12, 16, 14, 30);
    expect(until(InboxSnoozeChoice.inAnHour, wednesday), DateTime(2026, 12, 16, 15, 30));
    expect(until(InboxSnoozeChoice.tomorrow, wednesday), DateTime(2026, 12, 17, 9));
    expect(until(InboxSnoozeChoice.nextWeek, wednesday), DateTime(2026, 12, 21, 9));
    expect(until(InboxSnoozeChoice.tomorrow, DateTime(2026, 12, 31, 23)), DateTime(2027, 1, 1, 9));
    expect(until(InboxSnoozeChoice.nextWeek, DateTime(2026, 12, 21, 8)), DateTime(2026, 12, 28, 9), reason: "Monday");
    expect(until(InboxSnoozeChoice.nextWeek, DateTime(2026, 12, 27, 20)), DateTime(2026, 12, 28, 9), reason: "Sunday");
  });
}
