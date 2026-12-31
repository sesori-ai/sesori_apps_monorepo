import "package:intl/intl.dart";
import "package:material_ui/material_ui.dart";
import "package:theme_prego/module_prego.dart";

import "../l10n/app_localizations.dart";
import "device_date_format.dart";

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

  /// Closes the sheet, dialog or transient page this context belongs to and
  /// hands [result] to whoever opened it.
  ///
  /// go_router's `context.pop()` acts on the router's own navigators instead.
  /// Over the desktop settings or side panel, which have their own navigator,
  /// it could close what is underneath rather than the sheet.
  @optionalTypeArgs
  void popModal<T>([T? result]) {
    // ignore: no_slop_linter/avoid_navigator_of, the one place that closes a pageless route by its own context
    Navigator.of(this).pop(result);
  }

  AppLocalizations get loc {
    final localizations = AppLocalizations.of(this);
    if (localizations == null) {
      throw StateError("AppLocalizations not found in BuildContext");
    }
    return localizations;
  }

  /// The device's locale rather than the app's: the app resolves every
  /// English-speaking user to the generic `en`, which loses the region.
  DateFormat _dateFormat(String skeleton) =>
      deviceDateFormat(skeleton: skeleton, deviceLocale: View.of(this).platformDispatcher.locale);

  /// [skeleton] as this extension formats every date (see [deviceDateFormat]).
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

  /// The time of day for today, else the date alone in
  /// [formatMessageTimestamp]'s patterns, for a list row's edge.
  String formatTimeOrDate(int ms) {
    final date = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (DateUtils.isSameDay(date, now)) return formatTimeOfDay(ms);
    return _dateFormat(date.year == now.year ? "MMMd" : "yMMMd").format(date);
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

  /// Whether the text is so large that a screen lists under each other what
  /// else stands side by side.
  bool get hasLargeText => MediaQuery.textScalerOf(this).scale(10) > 13;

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
