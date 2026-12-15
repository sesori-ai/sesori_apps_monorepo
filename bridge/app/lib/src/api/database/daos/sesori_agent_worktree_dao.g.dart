// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_agent_worktree_dao.dart';

// ignore_for_file: type=lint
mixin _$SesoriAgentWorktreeDaoMixin on DatabaseAccessor<AppDatabase> {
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
  $SesoriAgentWorktreesTableTable get sesoriAgentWorktreesTable =>
      attachedDatabase.sesoriAgentWorktreesTable;
  SesoriAgentWorktreeDaoManager get managers =>
      SesoriAgentWorktreeDaoManager(this);
}

class SesoriAgentWorktreeDaoManager {
  final _$SesoriAgentWorktreeDaoMixin _db;
  SesoriAgentWorktreeDaoManager(this._db);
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
  $$SesoriAgentWorktreesTableTableTableManager get sesoriAgentWorktreesTable =>
      $$SesoriAgentWorktreesTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriAgentWorktreesTable,
      );
}
