// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'added_mcp_server_dao.dart';

// ignore_for_file: type=lint
mixin _$AddedMcpServerDaoMixin on DatabaseAccessor<AppDatabase> {
  $HarnessAccountsTableTable get harnessAccountsTable => attachedDatabase.harnessAccountsTable;
  $SesoriProfilesTableTable get sesoriProfilesTable => attachedDatabase.sesoriProfilesTable;
  $AddedMcpServersTableTable get addedMcpServersTable => attachedDatabase.addedMcpServersTable;
  $ProjectsTableTable get projectsTable => attachedDatabase.projectsTable;
  $ScheduledTasksTableTable get scheduledTasksTable => attachedDatabase.scheduledTasksTable;
  $SessionTableTable get sessionTable => attachedDatabase.sessionTable;
  $SesoriAgentsTableTable get sesoriAgentsTable => attachedDatabase.sesoriAgentsTable;
  $AddedMcpServerAgentsTableTable get addedMcpServerAgentsTable => attachedDatabase.addedMcpServerAgentsTable;
  $AddedMcpToolSettingsTableTable get addedMcpToolSettingsTable => attachedDatabase.addedMcpToolSettingsTable;
  $SesoriTodosTableTable get sesoriTodosTable => attachedDatabase.sesoriTodosTable;
  $AddedMcpSignInsTableTable get addedMcpSignInsTable => attachedDatabase.addedMcpSignInsTable;
  AddedMcpServerDaoManager get managers => AddedMcpServerDaoManager(this);
}

class AddedMcpServerDaoManager {
  final _$AddedMcpServerDaoMixin _db;
  AddedMcpServerDaoManager(this._db);
  $$HarnessAccountsTableTableTableManager get harnessAccountsTable => $$HarnessAccountsTableTableTableManager(
    _db.attachedDatabase,
    _db.harnessAccountsTable,
  );
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable => $$SesoriProfilesTableTableTableManager(
    _db.attachedDatabase,
    _db.sesoriProfilesTable,
  );
  $$AddedMcpServersTableTableTableManager get addedMcpServersTable => $$AddedMcpServersTableTableTableManager(
    _db.attachedDatabase,
    _db.addedMcpServersTable,
  );
  $$ProjectsTableTableTableManager get projectsTable =>
      $$ProjectsTableTableTableManager(_db.attachedDatabase, _db.projectsTable);
  $$ScheduledTasksTableTableTableManager get scheduledTasksTable => $$ScheduledTasksTableTableTableManager(
    _db.attachedDatabase,
    _db.scheduledTasksTable,
  );
  $$SessionTableTableTableManager get sessionTable =>
      $$SessionTableTableTableManager(_db.attachedDatabase, _db.sessionTable);
  $$SesoriAgentsTableTableTableManager get sesoriAgentsTable => $$SesoriAgentsTableTableTableManager(
    _db.attachedDatabase,
    _db.sesoriAgentsTable,
  );
  $$AddedMcpServerAgentsTableTableTableManager get addedMcpServerAgentsTable =>
      $$AddedMcpServerAgentsTableTableTableManager(
        _db.attachedDatabase,
        _db.addedMcpServerAgentsTable,
      );
  $$AddedMcpToolSettingsTableTableTableManager get addedMcpToolSettingsTable =>
      $$AddedMcpToolSettingsTableTableTableManager(
        _db.attachedDatabase,
        _db.addedMcpToolSettingsTable,
      );
  $$SesoriTodosTableTableTableManager get sesoriTodosTable => $$SesoriTodosTableTableTableManager(
    _db.attachedDatabase,
    _db.sesoriTodosTable,
  );
  $$AddedMcpSignInsTableTableTableManager get addedMcpSignInsTable => $$AddedMcpSignInsTableTableTableManager(
    _db.attachedDatabase,
    _db.addedMcpSignInsTable,
  );
}
