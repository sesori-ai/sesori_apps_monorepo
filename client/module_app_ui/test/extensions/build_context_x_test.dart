import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:theme_prego/module_prego.dart";

Future<BuildContext> _pumpContext(
  WidgetTester tester, {
  Locale platformLocale = const Locale("en", "US"),
}) async {
  tester.platformDispatcher.localeTestValue = platformLocale;
  addTearDown(tester.platformDispatcher.clearLocaleTestValue);

  late BuildContext captured;
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale("en"),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          captured = context;
          return const SizedBox.shrink();
        },
      ),
    ),
  );
  return captured;
}

void main() {
  testWidgets("formatTimestamp names the month past a month ago", (tester) async {
    final lastYear = DateTime(DateTime.now().year - 1, 8, 15);

    final context = await _pumpContext(tester, platformLocale: const Locale("en", "GB"));

    expect(context.formatTimestamp(lastYear.millisecondsSinceEpoch), "15 Aug ${lastYear.year}");
    final past = DateTime.now().subtract(const Duration(days: 40));
    final label = context.formatTimestamp(past.millisecondsSinceEpoch);
    expect(label, past.year == DateTime.now().year ? isNot(contains("${past.year}")) : contains("${past.year}"));
    expect(label, isNot(contains("ago")));
  });

  for (final (locale, weekdayAndDate, date, time) in [
    (const Locale("en", "US"), "Thu, Dec 17", "Dec 17", "3:05 PM"),
    (const Locale("en", "GB"), "Thu 17 Dec", "17 Dec", "15:05"),
    (const Locale("de", "DE"), "Thu 17 Dec", "17 Dec", "15:05"),
    (const Locale("pt", "BR"), "Thu 17 Dec", "17 Dec", "15:05"),
    (const Locale("he", "IL"), "Thu 17 Dec", "17 Dec", "15:05"),
    (const Locale("ko", "KR"), "Thu, Dec 17", "Dec 17", "3:05 PM"),
    (const Locale("ja", "JP"), "Thu, Dec 17", "Dec 17", "15:05"),
  ]) {
    testWidgets("a $locale device sets only the date order and the clock of English dates", (tester) async {
      final context = await _pumpContext(tester, platformLocale: locale);
      final day = DateTime(2026, 12, 17, 15, 5);

      expect(context.dateFormatFor(skeleton: "MMMEd").format(day), weekdayAndDate);
      expect(context.dateFormatFor(skeleton: "MMMd").format(day), date);
      expect(context.formatTimeOfDay(day.millisecondsSinceEpoch).replaceAll("\u202f", " "), time);
    });
  }

  testWidgets("a device language without date data gets American English dates", (tester) async {
    final context = await _pumpContext(tester, platformLocale: const Locale("lb", "LU"));
    final day = DateTime(2026, 12, 17, 15, 5);

    expect(context.dateFormatFor(skeleton: "MMMEd").format(day), "Thu, Dec 17");
    expect(context.dateFormatFor(skeleton: "yMd").format(day), "12/17/2026");
    expect(context.formatTimeOfDay(day.millisecondsSinceEpoch).replaceAll("\u202f", " "), "3:05 PM");
  });

  group("formatTimestampCompact", () {
    testWidgets("uses the user's full platform locale for old session dates", (tester) async {
      final date = DateTime(DateTime.now().year - 1, 7, 8);

      final britishContext = await _pumpContext(tester, platformLocale: const Locale("en", "GB"));
      final britishLabel = britishContext.formatTimestampCompact(ms: date.millisecondsSinceEpoch);

      expect(britishLabel, "08/07/${date.year}");

      final americanContext = await _pumpContext(tester);
      final americanLabel = americanContext.formatTimestampCompact(ms: date.millisecondsSinceEpoch);

      expect(americanLabel, "7/8/${date.year}");

      final swedishContext = await _pumpContext(tester, platformLocale: const Locale("sv", "SE"));
      final swedishLabel = swedishContext.formatTimestampCompact(ms: date.millisecondsSinceEpoch);

      expect(swedishLabel, "${date.year}-07-08");
    });

    testWidgets("follows the OS short date where the platform locale misses the region", (tester) async {
      PregoSystemDatePatterns.debugSetPatterns({"yMd": "d/M/yy"});
      addTearDown(() => PregoSystemDatePatterns.debugSetPatterns(const {}));
      final now = DateTime.now();
      final lastYear = DateTime(now.year - 1, 6, 29);
      final older = now.subtract(const Duration(days: 40));
      final olderYear = older.year == now.year ? "" : "/${older.year % 100}";

      final context = await _pumpContext(tester);

      expect(context.formatTimestampCompact(ms: lastYear.millisecondsSinceEpoch), "29/6/${(now.year - 1) % 100}");
      expect(context.formatTimestampCompact(ms: older.millisecondsSinceEpoch), "${older.day}/${older.month}$olderYear");
    });
  });

  test("the yearless OS pattern drops a leading or trailing year only", () {
    String? monthDay(String shortDate) {
      PregoSystemDatePatterns.debugSetPatterns({"yMd": shortDate});
      return PregoSystemDatePatterns.patterns["Md"];
    }

    addTearDown(() => PregoSystemDatePatterns.debugSetPatterns(const {}));
    expect(monthDay("d/M/yy"), "d/M");
    expect(monthDay("y. MM. dd."), "MM. dd.");
    expect(monthDay("d.MM.yy 'г'."), isNull);
  });

  group("formatMessageTimestamp", () {
    testWidgets("shows time only for messages from today", (tester) async {
      final context = await _pumpContext(tester);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 9, 41);

      final label = context.formatMessageTimestamp(today.millisecondsSinceEpoch);

      // "9:41 AM" — a bare time, with no date prefix.
      expect(label, isNot(contains(",")));
      expect(label, isNot(contains("${now.year}")));
    });

    testWidgets("shows the date without the year for earlier days this year", (tester) async {
      final context = await _pumpContext(tester);
      final now = DateTime.now();
      // A different day in the same year (guaranteed not today).
      final otherDay = now.day == 1 ? DateTime(now.year, now.month, 2, 9, 41) : DateTime(now.year, now.month, 1, 9, 41);

      final label = context.formatMessageTimestamp(otherDay.millisecondsSinceEpoch);

      expect(label, contains(","), reason: "non-today dates carry a date prefix");
      expect(label, isNot(contains("${now.year}")), reason: "this-year dates omit the year");
    });

    testWidgets("includes the year for messages from previous years", (tester) async {
      final context = await _pumpContext(tester);
      final now = DateTime.now();
      final lastYear = DateTime(now.year - 1, 6, 14, 9, 41);

      final label = context.formatMessageTimestamp(lastYear.millisecondsSinceEpoch);

      expect(label, contains("${now.year - 1}"), reason: "cross-year dates must be unambiguous");
    });
  });
}
