import "dart:ui" show Locale;

import "package:intl/intl.dart";
import "package:theme_prego/module_prego.dart";

/// How the English-only app writes [skeleton] on a device set to
/// [deviceLocale]. A date with a weekday or month name is English, American
/// ("Thu, Dec 17") where the device puts the month first and British
/// ("Thu 17 Dec") elsewhere. The clock ("jm") is the device's 24 or 12-hour one.
/// A purely numeric date has no words to translate, so it keeps the device's
/// own format. A language intl has no dates for, such as Luxembourgish, gets
/// American English.
DateFormat deviceDateFormat({required String skeleton, required Locale deviceLocale}) {
  final locale = Intl.verifiedLocale(deviceLocale.toString(), DateFormat.localeExists, onFailure: (_) => "en_US");
  // The OS pattern where the locale misses the region (see [PregoSystemDatePatterns]).
  DateFormat deviceFormat(String skeleton) =>
      DateFormat(PregoSystemDatePatterns.patterns[skeleton] ?? skeleton, locale);
  // Without the words some languages put in it, such as Portuguese "d 'de' MMM".
  String fieldsOf(String skeleton) => (deviceFormat(skeleton).pattern ?? "").replaceAll(RegExp("'[^']*'"), "");

  if (skeleton == "jm") {
    final is24Hour = fieldsOf("jm").contains(RegExp("[Hk]"));
    return is24Hour ? DateFormat("HH:mm", "en_GB") : DateFormat.jm("en_US");
  }
  if (!skeleton.contains(RegExp("E|MMM"))) return deviceFormat(skeleton);
  final monthDay = fieldsOf("MMMd");
  final isMonthFirst = monthDay.indexOf(RegExp("[ML]")) < monthDay.indexOf("d");
  return DateFormat(skeleton, isMonthFirst ? "en_US" : "en_GB");
}
