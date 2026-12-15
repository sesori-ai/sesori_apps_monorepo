// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_duty_dao.dart';

// ignore_for_file: type=lint
mixin _$SesoriDutyDaoMixin on DatabaseAccessor<AppDatabase> {
  $HarnessAccountsTableTable get harnessAccountsTable =>
      attachedDatabase.harnessAccountsTable;
  $SesoriProfilesTableTable get sesoriProfilesTable =>
      attachedDatabase.sesoriProfilesTable;
  $ProjectsTableTable get projectsTable => attachedDatabase.projectsTable;
  $ScheduledTasksTableTable get scheduledTasksTable =>
      attachedDatabase.scheduledTasksTable;
  $SessionTableTable get sessionTable => attachedDatabase.sessionTable;
  $SesoriAgentsTableTable get sesoriAgentsTable =>
      attachedDatabase.sesoriAgentsTable;
  $SesoriDutiesTableTable get sesoriDutiesTable =>
      attachedDatabase.sesoriDutiesTable;
  SesoriDutyDaoManager get managers => SesoriDutyDaoManager(this);
}

class SesoriDutyDaoManager {
  final _$SesoriDutyDaoMixin _db;
  SesoriDutyDaoManager(this._db);
  $$HarnessAccountsTableTableTableManager get harnessAccountsTable =>
      $$HarnessAccountsTableTableTableManager(
        _db.attachedDatabase,
        _db.harnessAccountsTable,
      );
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable =>
      $$SesoriProfilesTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriProfilesTable,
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
  $$SesoriAgentsTableTableTableManager get sesoriAgentsTable =>
      $$SesoriAgentsTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriAgentsTable,
      );
  $$SesoriDutiesTableTableTableManager get sesoriDutiesTable =>
      $$SesoriDutiesTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriDutiesTable,
      );
}
