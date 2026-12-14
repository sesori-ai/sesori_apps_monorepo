// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'persistent_secret_dao.dart';

// ignore_for_file: type=lint
mixin _$PersistentSecretDaoMixin on DatabaseAccessor<AppDatabase> {
  $PersistentSecretsTableTable get persistentSecretsTable =>
      attachedDatabase.persistentSecretsTable;
  PersistentSecretDaoManager get managers => PersistentSecretDaoManager(this);
}

class PersistentSecretDaoManager {
  final _$PersistentSecretDaoMixin _db;
  PersistentSecretDaoManager(this._db);
  $$PersistentSecretsTableTableTableManager get persistentSecretsTable =>
      $$PersistentSecretsTableTableTableManager(
        _db.attachedDatabase,
        _db.persistentSecretsTable,
      );
}
