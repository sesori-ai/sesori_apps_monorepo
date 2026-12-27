import "dart:ui" show Locale;

import "package:intl/intl.dart";
import "package:theme_prego/module_prego.dart";

/// How the English-only app writes [skeleton] on a device set to
/// [deviceLocale]: English words, with two things from the device. A device
/// that puts the month first gets American dates ("Thu, Dec 17"), any other
/// British ones ("Thu 17 Dec"), and the clock ("jm") is its 24 or 12-hour one.
DateFormat deviceDateFormat({required String skeleton, required Locale deviceLocale}) {
  // The OS pattern where the locale misses the region, without the words some
  // languages put in it, such as Portuguese "d 'de' MMM".
  String patternOf(String skeleton) =>
      (PregoSystemDatePatterns.patterns[skeleton] ?? DateFormat(skeleton, deviceLocale.toString()).pattern ?? "")
          .replaceAll(RegExp("'[^']*'"), "");

  if (skeleton == "jm") {
    final is24Hour = patternOf("jm").contains(RegExp("[Hk]"));
    return is24Hour ? DateFormat("HH:mm", "en_GB") : DateFormat.jm("en_US");
  }
  final monthDay = patternOf("MMMd");
  final isMonthFirst = monthDay.indexOf(RegExp("[ML]")) < monthDay.indexOf("d");
  return DateFormat(skeleton, isMonthFirst ? "en_US" : "en_GB");
}
