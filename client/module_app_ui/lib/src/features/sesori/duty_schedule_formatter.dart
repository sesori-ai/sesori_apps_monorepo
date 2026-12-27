import "dart:ui" as ui;

import "package:intl/intl.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../extensions/device_date_format.dart";
import "../../l10n/app_localizations.dart";

/// The words the Agents page and Calendar use for a duty's schedule.
class DutyScheduleFormatter({required final AppLocalizations loc, required final DateTime Function() now}) {
  late final DateFormat _time = _format(skeleton: "jm");
  late final DateFormat _date = _format(skeleton: "MMMd");
  late final DateFormat _dateWithYear = _format(skeleton: "yMMMd");
  late final DateFormat _weekday = _format(skeleton: "E");

  static DateFormat _format({required String skeleton}) =>
      deviceDateFormat(skeleton: skeleton, deviceLocale: ui.PlatformDispatcher.instance.locale);

  /// A duty's [schedule] in [timeZone], naming the zone when the duty's next
  /// fire, [nextDueAt], does not land on the schedule's time of day on this
  /// device's clock. A duty with no next fire reads without its zone.
  String dutySchedule({required TaskSchedule schedule, required String timeZone, required int? nextDueAt}) {
    final next = nextDueAt == null ? null : DateTime.fromMillisecondsSinceEpoch(nextDueAt);
    final (hour, minute) = switch (schedule) {
      TaskScheduleOnce(:final at) => (at.hour, at.minute),
      TaskScheduleDaily(:final time) || TaskScheduleWeekdays(:final time) || TaskScheduleWeekly(:final time) => (
        time.hour,
        time.minute,
      ),
      TaskScheduleEveryHours() || TaskScheduleUnknown() => (null, null),
    };
    final isDeviceClock = next == null || hour == null || (next.hour == hour && next.minute == minute);
    String inZone(String text) => isDeviceClock ? text : loc.scheduledTaskInZone(text, _cityOf(timeZone: timeZone));
    return switch (schedule) {
      TaskScheduleOnce(:final at) => inZone(_localDateTime(at: at)),
      TaskScheduleDaily(:final time) => loc.scheduledTaskDaily(inZone(_timeOfDay(time: time))),
      TaskScheduleWeekdays(:final time) => loc.scheduledTaskWeekdays(inZone(_timeOfDay(time: time))),
      TaskScheduleWeekly(:final days, :final time) => loc.scheduledTaskWeekly(
        _weekdays(days: days),
        inZone(_timeOfDay(time: time)),
      ),
      TaskScheduleEveryHours(:final hours) => loc.scheduledTaskEveryHours(hours),
      TaskScheduleUnknown() => loc.scheduledTaskNewerApp,
    };
  }

  /// A wall-clock date and time with no known offset, so its date is written
  /// out rather than judged against today.
  String _localDateTime({required TaskLocalDateTime at}) {
    final wall = DateTime.utc(at.year, at.month, at.day, at.hour, at.minute);
    return loc.scheduledTaskDayAndTime(
      (wall.year == now().year ? _date : _dateWithYear).format(wall),
      _time.format(wall),
    );
  }

  String _timeOfDay({required TaskTimeOfDay time}) => _time.format(DateTime.utc(2000, 1, 1, time.hour, time.minute));

  /// Short weekday names in week order, whatever order the set holds.
  String _weekdays({required Set<TaskWeekday> days}) => [
    // 2024-01-01 was a Monday.
    for (final day in TaskWeekday.values)
      if (days.contains(day)) _weekday.format(DateTime.utc(2024, 1, day.isoWeekday)),
  ].join(", ");

  /// The city of an IANA zone name: "Europe/Bucharest" reads "Bucharest",
  /// "America/New_York" reads "New York".
  static String _cityOf({required String timeZone}) => timeZone.split("/").last.replaceAll("_", " ");
}
