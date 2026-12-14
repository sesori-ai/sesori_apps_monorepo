import "package:sesori_shared/sesori_shared.dart";

import "ephemeral_secret_repository.dart";
import "models/stored_secret.dart";
import "persistent_secret_repository.dart";
import "secret_store.dart";

/// Every secret users gave on secret questions, kept by the store of its
/// retention: ephemeral ones in memory, persistent ones in the operating
/// system's secret store.
class SecretRepository({
  required final EphemeralSecretRepository _ephemeral,
  required final PersistentSecretRepository _persistent,
}) {
  /// Whether pages may ask for persistent secrets on this start.
  bool get canPersist => _persistent.available;

  /// The id of each ephemeral secret as it expires.
  Stream<String> get expired => _ephemeral.expired;

  Future<void> save({required StoredSecret secret}) => _store(retention: secret.retention).save(secret: secret);

  StoredSecret? find({required String id}) => _ephemeral.find(id: id) ?? _persistent.find(id: id);

  /// The persistent secret [id] when it is kept but its store did not open
  /// on this start.
  LockedSecret? findLocked({required String id}) => _persistent.findLocked(id: id);

  /// A persistent secret [sessionId] received on a question titled [title],
  /// kept but unusable on this start; asking for it again would make the
  /// user enter it twice.
  LockedSecret? findLockedTitled({required String title, required String sessionId}) => _persistent
      .locked()
      .where((secret) => secret.title == title && secret.receiverSessionIds.contains(sessionId))
      .firstOrNull;

  List<StoredSecret> all() => [..._ephemeral.all(), ..._persistent.all()];

  Future<void> update({required StoredSecret secret}) => _store(retention: secret.retention).update(secret: secret);

  /// Does nothing when no usable secret of [id] is kept.
  Future<void> delete({required String id}) async {
    if (find(id: id) case final secret?) await _store(retention: secret.retention).delete(id: id);
  }

  /// Every usable secret, newest first, as Settings › Secrets lists it: no
  /// value, only what the user needs to recognise it. [askedBy] holds the
  /// name of each secret's asker by secret id.
  List<SesoriSecretSummary> summaries({required Map<String, String?> askedBy}) => [
    for (final secret in all()..sort((a, b) => b.receivedAt.compareTo(a.receivedAt)))
      SesoriSecretSummary(
        id: secret.id,
        title: secret.title,
        form: secret.value.form,
        retention: secret.retention,
        askedBy: askedBy[secret.id],
        receivedAt: secret.receivedAt.millisecondsSinceEpoch,
        expiresAt: switch (secret.retention) {
          PageSecretRetention.persistent => null,
          PageSecretRetention.ephemeral || PageSecretRetention.unknown =>
            secret.receivedAt.add(EphemeralSecretRepository.lifetime).millisecondsSinceEpoch,
        },
        lastUsedAt: secret.lastUsedAt?.millisecondsSinceEpoch,
        alwaysAllowed: secret.alwaysAllowed,
      ),
  ];

  /// Drops the ephemeral secrets; persistent ones stay in their store.
  void dispose() => _ephemeral.dispose();

  SecretStore _store({required PageSecretRetention retention}) => switch (retention) {
    PageSecretRetention.persistent => _persistent,
    PageSecretRetention.ephemeral || PageSecretRetention.unknown => _ephemeral,
  };
}
