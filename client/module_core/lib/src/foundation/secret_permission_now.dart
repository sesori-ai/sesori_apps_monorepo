import "package:sesori_shared/sesori_shared.dart";

/// Which runs with a secret go ahead without asking the user at a moment.
sealed class const SecretPermissionNow();

/// None. [endedAt] is when the last time they were allowed for ended, in UTC
/// milliseconds; null when there was none.
final class const SecretAsksNow({required final int? endedAt}) extends SecretPermissionNow;

/// Those of the agents in [times], never empty, until their time is up.
final class const SecretAllowedForTimeNow({
  required final List<SesoriSecretTime> times,

  /// When one end counts for every agent that may use the secret, that end.
  required final int? untilForAll,
}) extends SecretPermissionNow {
  /// When the last of [times] is up, in UTC milliseconds.
  int get lastUntil => times.map((time) => time.until).reduce((a, b) => a > b ? a : b);
}

final class const SecretAlwaysAllowedNow() extends SecretPermissionNow;

/// A newer bridge's permission. Never shown as allowed.
final class const SecretPermissionUnknownNow() extends SecretPermissionNow;

/// What [secret]'s permission allows at [now], where a time that is up counts
/// as asking, also before the bridge says so.
SecretPermissionNow secretPermissionNow({required SesoriSecretSummary secret, required DateTime now}) {
  switch (secret.permission) {
    case null:
      return secret.alwaysAllowed ? const SecretAlwaysAllowedNow() : const SecretAsksNow(endedAt: null);
    case SesoriSecretPermissionUnknown():
      return const SecretPermissionUnknownNow();
    case SesoriSecretAsks(:final endedAt):
      return SecretAsksNow(endedAt: endedAt);
    case SesoriSecretAlwaysAllowed():
      return const SecretAlwaysAllowedNow();
    case SesoriSecretAllowedForTime(:final times):
      final left = [
        for (final time in times)
          if (time.until > now.millisecondsSinceEpoch) time,
      ];
      if (left.isEmpty) {
        return SecretAsksNow(
          endedAt: times.fold(null, (last, time) => last == null || time.until > last ? time.until : last),
        );
      }
      final untils = {for (final time in left) time.until};
      return SecretAllowedForTimeNow(
        times: left,
        untilForAll: untils.length == 1 && left.length == secret.usableBy?.length ? untils.first : null,
      );
  }
}
