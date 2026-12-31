import "package:sesori_shared/sesori_shared.dart";

import "../ephemeral_secret_repository.dart";
import "../models/secret_permission.dart";
import "../models/sesori_agent.dart";
import "../models/stored_secret.dart";

extension StoredSecretMapper on StoredSecret {
  /// When the bridge deletes it; null for one kept until the user removes it.
  DateTime? get expiresAt => switch (retention) {
    PageSecretRetention.persistent => null,
    PageSecretRetention.ephemeral || PageSecretRetention.unknown => receivedAt.add(EphemeralSecretRepository.lifetime),
  };

  /// The time its approval can allow it for: [askedMinutes], null when the
  /// agent named none, and when the bridge deletes the secret.
  SesoriSecretTimeOffer toTimeOffer({required int? askedMinutes}) => SesoriSecretTimeOffer(
    askedMinutes: askedMinutes,
    secretExpiresAt: expiresAt?.millisecondsSinceEpoch,
  );

  /// The secret as Settings › Secrets lists it: no value, only what the user
  /// needs to recognise it; times in UTC milliseconds. [users] are the agents
  /// that may use it, the one that asked for it first.
  SesoriSecretSummary toSummary({required List<SesoriAgent> users}) => SesoriSecretSummary(
    id: id,
    title: title,
    note: note,
    form: value.form,
    retention: retention,
    askedBy: users.firstOrNull?.name,
    usableBy: [for (final agent in users) agent.name],
    receivedAt: receivedAt.millisecondsSinceEpoch,
    expiresAt: expiresAt?.millisecondsSinceEpoch,
    lastUsedAt: lastUsedAt?.millisecondsSinceEpoch,
    alwaysAllowed: permission is SecretAlwaysAllowed,
    permission: switch (permission) {
      SecretAlwaysAllowed() => const SesoriSecretPermission.always(),
      SecretAsks(:final times) => _asks(
        times: [
          for (final agent in users)
            if (times[agent.id] case final time?) (agentName: agent.name, time: time),
        ],
      ),
    },
  );

  static SesoriSecretPermission _asks({required List<({String agentName, SecretTimePermission time})> times}) {
    final running = [
      for (final (:agentName, :time) in times)
        if (time.endedAt == null) SesoriSecretTime(agentName: agentName, until: time.until),
    ];
    if (running.isNotEmpty) return SesoriSecretPermission.forTime(times: running);
    final ends = [for (final (agentName: _, :time) in times) ?time.endedAt]..sort();
    return SesoriSecretPermission.ask(endedAt: ends.lastOrNull);
  }
}
