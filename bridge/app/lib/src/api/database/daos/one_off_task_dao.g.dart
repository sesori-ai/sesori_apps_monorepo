// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'one_off_task_dao.dart';

// ignore_for_file: type=lint
mixin _$OneOffTaskDaoMixin on DatabaseAccessor<AppDatabase> {
  $ProjectsTableTable get projectsTable => attachedDatabase.projectsTable;
  $HarnessAccountsTableTable get harnessAccountsTable => attachedDatabase.harnessAccountsTable;
  $ScheduledTasksTableTable get scheduledTasksTable => attachedDatabase.scheduledTasksTable;
  $SessionTableTable get sessionTable => attachedDatabase.sessionTable;
  $SesoriProfilesTableTable get sesoriProfilesTable => attachedDatabase.sesoriProfilesTable;
  $SesoriAgentsTableTable get sesoriAgentsTable => attachedDatabase.sesoriAgentsTable;
  $OneOffTasksTableTable get oneOffTasksTable => attachedDatabase.oneOffTasksTable;
  OneOffTaskDaoManager get managers => OneOffTaskDaoManager(this);
}

class OneOffTaskDaoManager {
  final _$OneOffTaskDaoMixin _db;
  OneOffTaskDaoManager(this._db);
  $$ProjectsTableTableTableManager get projectsTable =>
      $$ProjectsTableTableTableManager(_db.attachedDatabase, _db.projectsTable);
  $$HarnessAccountsTableTableTableManager get harnessAccountsTable => $$HarnessAccountsTableTableTableManager(
    _db.attachedDatabase,
    _db.harnessAccountsTable,
  );
  $$ScheduledTasksTableTableTableManager get scheduledTasksTable => $$ScheduledTasksTableTableTableManager(
    _db.attachedDatabase,
    _db.scheduledTasksTable,
  );
  $$SessionTableTableTableManager get sessionTable =>
      $$SessionTableTableTableManager(_db.attachedDatabase, _db.sessionTable);
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable => $$SesoriProfilesTableTableTableManager(
    _db.attachedDatabase,
    _db.sesoriProfilesTable,
  );
  $$SesoriAgentsTableTableTableManager get sesoriAgentsTable => $$SesoriAgentsTableTableTableManager(
    _db.attachedDatabase,
    _db.sesoriAgentsTable,
  );
  $$OneOffTasksTableTableTableManager get oneOffTasksTable => $$OneOffTasksTableTableTableManager(
    _db.attachedDatabase,
    _db.oneOffTasksTable,
  );
}
