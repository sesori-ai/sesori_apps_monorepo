// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_agent_dao.dart';

// ignore_for_file: type=lint
mixin _$SesoriAgentDaoMixin on DatabaseAccessor<AppDatabase> {
  $SesoriProfilesTableTable get sesoriProfilesTable =>
      attachedDatabase.sesoriProfilesTable;
  $ProjectsTableTable get projectsTable => attachedDatabase.projectsTable;
  $ScheduledTasksTableTable get scheduledTasksTable =>
      attachedDatabase.scheduledTasksTable;
  $SessionTableTable get sessionTable => attachedDatabase.sessionTable;
  $SesoriAgentsTableTable get sesoriAgentsTable =>
      attachedDatabase.sesoriAgentsTable;
  SesoriAgentDaoManager get managers => SesoriAgentDaoManager(this);
}

class SesoriAgentDaoManager {
  final _$SesoriAgentDaoMixin _db;
  SesoriAgentDaoManager(this._db);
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
}
