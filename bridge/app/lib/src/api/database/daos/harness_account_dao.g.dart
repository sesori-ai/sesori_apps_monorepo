// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'harness_account_dao.dart';

// ignore_for_file: type=lint
mixin _$HarnessAccountDaoMixin on DatabaseAccessor<AppDatabase> {
  $HarnessAccountsTableTable get harnessAccountsTable =>
      attachedDatabase.harnessAccountsTable;
  $ProjectsTableTable get projectsTable => attachedDatabase.projectsTable;
  $ScheduledTasksTableTable get scheduledTasksTable =>
      attachedDatabase.scheduledTasksTable;
  $SessionTableTable get sessionTable => attachedDatabase.sessionTable;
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
  $$ProjectsTableTableTableManager get projectsTable =>
      $$ProjectsTableTableTableManager(_db.attachedDatabase, _db.projectsTable);
  $$ScheduledTasksTableTableTableManager get scheduledTasksTable =>
      $$ScheduledTasksTableTableTableManager(
        _db.attachedDatabase,
        _db.scheduledTasksTable,
      );
  $$SessionTableTableTableManager get sessionTable =>
      $$SessionTableTableTableManager(_db.attachedDatabase, _db.sessionTable);
}
