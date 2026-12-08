import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../l10n/app_localizations.dart";

extension BuildContextLocalization on BuildContext {
  bool get isDarkMode {
    return brightness == Brightness.dark;
  }

  Brightness get brightness {
    return Theme.of(this).brightness;
  }

  /// True when OS accessibility settings ask to minimize motion; used to
  /// skip decorative animations.
  ///
  /// Backed solely by the OS reduce-motion preference, through
  /// [prefersReducedMotion]: Android's "Remove animations" and iOS's "Reduce
  /// Motion" arrive through different sources. Screen-reader presence
  /// (`accessibleNavigation`) is intentionally excluded: it is a separate
  /// preference, and screen-reader users may rely on motion for spatial
  /// orientation.
  bool get isReducedMotion => prefersReducedMotion(this);

  AppLocalizations get loc {
    final localizations = AppLocalizations.of(this);
    if (localizations == null) {
      throw StateError("AppLocalizations not found in BuildContext");
    }
    return localizations;
  }

  /// The app currently resolves every English-speaking user to the generic
  /// `en` translation, which loses the device's region. Date formatting uses
  /// the full platform locale so, for example, `en_GB` does not inherit the
  /// generic English month/day order.
  String get _dateFormattingLocale => View.of(this).platformDispatcher.locale.toString();

  /// The OS pattern for [skeleton] where the platform locale misses the
  /// region (see [PregoSystemDatePatterns]), else intl's pattern for it.
  DateFormat _dateFormat(String skeleton) =>
      DateFormat(PregoSystemDatePatterns.patterns[skeleton] ?? skeleton, _dateFormattingLocale);

  /// [skeleton] in the device's region, as this extension formats every date.
  DateFormat dateFormatFor({required String skeleton}) => _dateFormat(skeleton);

  String formatTimestamp(int ms) {
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return loc.timestampJustNow;
    if (diff.inHours < 1) return loc.timestampMinutesAgo(diff.inMinutes);
    if (diff.inDays < 1) return loc.timestampHoursAgo(diff.inHours);
    if (diff.inDays < 30) return loc.timestampDaysAgo(diff.inDays);
    // "15 Aug" reads faster than "15/08/2026"; the year only when it differs.
    return (date.year == now.year ? _dateFormat("MMMd") : _dateFormat("yMMMd")).format(date);
  }

  /// The same instant as [formatTimestamp], shortened to what a list row's
  /// trailing slot can hold: "now", "5m", "3h", "2d". The slot is a few
  /// characters wide, so the phrasing drops rather than wraps.
  ///
  /// Past the relative window the date itself has to fit that slot, so it
  /// drops the year for dates in this one — the same split
  /// [formatMessageTimestamp] makes, for the same reason: a year is only worth
  /// the width when leaving it out would be ambiguous.
  ///
  /// Spoken output should still use [formatTimestamp] — "2d" is a glance mark,
  /// not a phrase.
  String formatTimestampCompact({required int ms}) {
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return loc.timestampCompactNow;
    if (diff.inHours < 1) return loc.timestampCompactMinutes(diff.inMinutes);
    if (diff.inDays < 1) return loc.timestampCompactHours(diff.inHours);
    if (diff.inDays < 30) return loc.timestampCompactDays(diff.inDays);

    final pattern = date.year == now.year ? _dateFormat("Md") : _dateFormat("yMd");
    return pattern.format(date);
  }

  /// A date and time with the year, in the viewer's zone and date patterns:
  /// "Sep 25, 2026 6:22 PM".
  String formatDateTime({required int ms}) {
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    return "${_dateFormat("yMMMd").format(date)} ${_dateFormat("jm").format(date)}";
  }

  /// Compact, glanceable timestamp for an individual chat message
  /// (revealed by swiping the transcript). Shows the localized
  /// time-of-day (e.g. "9:41 AM") for messages from today, prefixes the
  /// localized short date (e.g. "Jun 14, 9:41 AM") for earlier days this
  /// year, and includes the year (e.g. "Jun 14, 2025, 9:41 AM") for
  /// messages from previous years so the date is never ambiguous.
  String formatMessageTimestamp(int ms) {
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final time = formatTimeOfDay(ms);

    final isToday = date.year == now.year && date.month == now.month && date.day == now.day;
    if (isToday) return time;
    // Include the year for previous-year messages so "Jun 14" can't be
    // mistaken for the current year.
    final datePattern = date.year == now.year ? _dateFormat("MMMd") : _dateFormat("yMMMd");
    return "${datePattern.format(date)}, $time";
  }

  /// The localized time of day alone (e.g. "9:41 AM"), for a row that sits
  /// under a heading naming its day.
  String formatTimeOfDay(int ms) => _dateFormat("jm").format(DateTime.fromMillisecondsSinceEpoch(ms));

  /// The day [day] falls on, as a heading: "Today", "Yesterday", else the
  /// date in [formatMessageTimestamp]'s patterns without the time.
  String formatDayLabel({required DateTime day}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(day.year, day.month, day.day);
    if (date == today) return loc.archivedSessionsToday;
    if (date == DateTime(today.year, today.month, today.day - 1)) return loc.archivedSessionsYesterday;
    return (date.year == now.year ? _dateFormat("MMMd") : _dateFormat("yMMMd")).format(date);
  }

  /// The centre of this context's box in global coordinates; the top-left
  /// corner of the screen before it is laid out.
  Offset get globalCentre => switch (findRenderObject()) {
    final RenderBox box when box.hasSize => box.localToGlobal(box.size.center(Offset.zero)),
    _ => Offset.zero,
  };

  /// How tall a line of [style] lays out at the current text size, for a
  /// placeholder to stand as tall as the text it stands in for. A letter rather
  /// than an empty line, which the engine rounds differently.
  double lineHeightOf(TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(
        text: "A",
        style: resolveTextStyle(context: this, style: style),
      ),
      textDirection: Directionality.of(this),
      textScaler: MediaQuery.textScalerOf(this),
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }
}
