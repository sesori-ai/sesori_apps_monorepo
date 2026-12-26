import "package:sesori_shared/sesori_shared.dart" show PageSecretRetention, SesoriSecretSummary;

import "../ephemeral_secret_repository.dart";
import "../models/stored_secret.dart";

extension StoredSecretMapper on StoredSecret {
  /// The secret as Settings › Secrets lists it: no value, only what the user
  /// needs to recognise it; times in UTC milliseconds.
  SesoriSecretSummary toSummary({required String? askedBy}) => SesoriSecretSummary(
    id: id,
    title: title,
    note: note,
    form: value.form,
    retention: retention,
    askedBy: askedBy,
    receivedAt: receivedAt.millisecondsSinceEpoch,
    expiresAt: switch (retention) {
      PageSecretRetention.persistent => null,
      PageSecretRetention.ephemeral ||
      PageSecretRetention.unknown => receivedAt.add(EphemeralSecretRepository.lifetime).millisecondsSinceEpoch,
    },
    lastUsedAt: lastUsedAt?.millisecondsSinceEpoch,
    alwaysAllowed: alwaysAllowed,
  );
}
