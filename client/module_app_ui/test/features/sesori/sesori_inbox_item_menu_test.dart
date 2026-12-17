import "package:flutter_test/flutter_test.dart";
import "package:intl/date_symbol_data_local.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/sesori/sesori_inbox_item_menu.dart";

void main() {
  setUpAll(() => initializeDateFormatting("en"));

  test("a snoozed item says it is back today, tomorrow, on a weekday or on a date", () {
    // A Wednesday.
    final now = DateTime(2026, 12, 16, 14, 30);
    String back(DateTime until) =>
        sesoriInboxBackLabel(snoozedUntil: until.millisecondsSinceEpoch, now: now, loc: AppLocalizationsEn())
        // intl puts a narrow no-break space before AM and PM.
        .replaceAll("\u202f", " ");
    expect(back(DateTime(2026, 12, 16, 15, 30)), "Back at 3:30 PM");
    expect(back(DateTime(2026, 12, 17, 9)), "Back tomorrow 9:00 AM");
    expect(back(DateTime(2026, 12, 21, 9)), "Back Mon 9:00 AM");
    expect(back(DateTime(2027, 1, 4, 9)), "Back Jan 4 9:00 AM");
  });
}
