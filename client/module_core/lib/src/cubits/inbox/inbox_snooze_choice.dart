/// When the user asked a waiting Inbox item to come back, in local time.
enum InboxSnoozeChoice() {
  inAnHour,

  /// 9:00 the next day.
  tomorrow,

  /// 9:00 next Monday, a week on when today is Monday.
  nextWeek;

  /// The time this choice brings an item back, made at [now].
  DateTime until({required DateTime now}) => switch (this) {
    InboxSnoozeChoice.inAnHour => now.add(const Duration(hours: 1)),
    // The local constructor rolls the day over months and keeps 9:00 across DST changes.
    InboxSnoozeChoice.tomorrow => DateTime(now.year, now.month, now.day + 1, 9),
    InboxSnoozeChoice.nextWeek => DateTime(now.year, now.month, now.day + 8 - now.weekday, 9),
  };
}
