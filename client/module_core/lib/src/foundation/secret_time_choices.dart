/// [wanted] as long as a secret deleted at [deletedAt] (UTC milliseconds; null
/// for one kept until the user removes it) still lives at [now]: cut to its
/// whole hours, or minutes under an hour. Null when under a minute is left.
Duration? cutSecretTime({required Duration wanted, required int? deletedAt, required DateTime now}) {
  if (deletedAt == null) return wanted;
  final left = Duration(milliseconds: deletedAt - now.millisecondsSinceEpoch);
  if (wanted <= left) return wanted;
  if (left.inHours > 0) return Duration(hours: left.inHours);
  return left.inMinutes > 0 ? Duration(minutes: left.inMinutes) : null;
}

/// The times the user can allow a secret for, shortest first, each cut to its
/// life as [cutSecretTime] does; empty when it is about to be deleted.
List<Duration> secretTimeChoices({required int? deletedAt, required DateTime now}) => {
  for (final hours in const [1, 4, 24, 7 * 24])
    ?cutSecretTime(
      wanted: Duration(hours: hours),
      deletedAt: deletedAt,
      now: now,
    ),
}.toList();
