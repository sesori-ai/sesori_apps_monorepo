// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'harness_account_dao.dart';

// ignore_for_file: type=lint
mixin _$HarnessAccountDaoMixin on DatabaseAccessor<AppDatabase> {
  $HarnessAccountsTableTable get harnessAccountsTable =>
      attachedDatabase.harnessAccountsTable;
  HarnessAccountDaoManager get managers => HarnessAccountDaoManager(this);
}

class HarnessAccountDaoManager {
  final _$HarnessAccountDaoMixin _db;
  HarnessAccountDaoManager(this._db);
  $$HarnessAccountsTableTableTableManager get harnessAccountsTable =>
      $$HarnessAccountsTableTableTableManager(
        _db.attachedDatabase,
        _db.harnessAccountsTable,
      );
}
