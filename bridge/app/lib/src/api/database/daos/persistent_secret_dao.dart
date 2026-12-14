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

  /// Inserts [secret], or replaces the row of its id.
  Future<void> upsertSecret({required PersistentSecretDto secret}) async {
    await into(persistentSecretsTable).insertOnConflictUpdate(secret);
  }

  Future<void> deleteSecret({required String id}) async {
    await (delete(persistentSecretsTable)..where((table) => table.id.equals(id))).go();
  }
}
