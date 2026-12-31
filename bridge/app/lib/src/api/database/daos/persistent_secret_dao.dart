import "package:drift/drift.dart";

import "../database.dart";
import "../tables/persistent_secrets_table.dart";

part "persistent_secret_dao.g.dart";

@DriftAccessor(tables: [PersistentSecretsTable])
class PersistentSecretDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$PersistentSecretDaoMixin {
  this : super(database);

  Future<List<PersistentSecretDto>> getSecrets() => select(persistentSecretsTable).get();

  Future<PersistentSecretDto?> getSecret({required String id}) =>
      (select(persistentSecretsTable)..where((table) => table.id.equals(id))).getSingleOrNull();

  /// Inserts [secret], or replaces the row of its id.
  Future<void> upsertSecret({required PersistentSecretDto secret}) async {
    await into(persistentSecretsTable).insertOnConflictUpdate(secret);
  }

  /// Sets only when the secret [id] last ran, so it never undoes a permission
  /// change saved meanwhile.
  Future<void> setLastUsedAt({required String id, required int lastUsedAt}) async {
    await (update(persistentSecretsTable)..where((table) => table.id.equals(id))).write(
      PersistentSecretsTableCompanion(lastUsedAt: Value(lastUsedAt)),
    );
  }

  /// Sets only which runs with the secret [id] go ahead without asking.
  Future<void> setPermission({
    required String id,
    required bool alwaysAllowed,
    required String? timePermissionsJson,
  }) async {
    await (update(persistentSecretsTable)..where((table) => table.id.equals(id))).write(
      PersistentSecretsTableCompanion(
        alwaysAllowed: Value(alwaysAllowed),
        timePermissionsJson: Value(timePermissionsJson),
      ),
    );
  }

  /// Sets only the name, note and former names of the secret [id].
  Future<void> setLabel({
    required String id,
    required String title,
    required String? note,
    required Set<String> formerNames,
  }) async {
    await (update(persistentSecretsTable)..where((table) => table.id.equals(id))).write(
      PersistentSecretsTableCompanion(title: Value(title), note: Value(note), formerNames: Value(formerNames)),
    );
  }

  /// Sets only the sessions that may use the secret [id].
  Future<void> setReceivers({required String id, required Set<String> receiverSessionIds}) async {
    await (update(persistentSecretsTable)..where((table) => table.id.equals(id))).write(
      PersistentSecretsTableCompanion(receiverSessionIds: Value(receiverSessionIds)),
    );
  }

  Future<void> deleteSecret({required String id}) async {
    await (delete(persistentSecretsTable)..where((table) => table.id.equals(id))).go();
  }
}
