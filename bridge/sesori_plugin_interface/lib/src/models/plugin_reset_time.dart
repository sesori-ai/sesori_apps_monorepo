/// The longest a reset can be away: a monthly limit's, and a day of slack.
const _maxResetDistance = Duration(days: 32);

/// The UTC time a harness means by a limit's reset in Unix [seconds], which may
/// have passed. Null for a damaged value and one further ahead of [now] than any
/// limit's reset, such as one in milliseconds: `DateTime` would refuse or misread it.
DateTime? resetTimeFromUnixSeconds({required num? seconds, required DateTime now}) {
  if (seconds == null || !seconds.isFinite || seconds <= 0) return null;
  if (seconds > now.add(_maxResetDistance).millisecondsSinceEpoch / 1000) return null;
  return DateTime.fromMillisecondsSinceEpoch(seconds.toInt() * 1000, isUtc: true);
}
