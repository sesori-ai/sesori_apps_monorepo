// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_agent_dao.dart';

// ignore_for_file: type=lint
mixin _$SesoriAgentDaoMixin on DatabaseAccessor<AppDatabase> {
  $HarnessAccountsTableTable get harnessAccountsTable => attachedDatabase.harnessAccountsTable;
  $SesoriProfilesTableTable get sesoriProfilesTable => attachedDatabase.sesoriProfilesTable;
  $ProjectsTableTable get projectsTable => attachedDatabase.projectsTable;
  $ScheduledTasksTableTable get scheduledTasksTable => attachedDatabase.scheduledTasksTable;
  $SessionTableTable get sessionTable => attachedDatabase.sessionTable;
  $SesoriAgentsTableTable get sesoriAgentsTable => attachedDatabase.sesoriAgentsTable;
  $SessionWakeUpsTableTable get sessionWakeUpsTable => attachedDatabase.sessionWakeUpsTable;
  $SesoriToolSessionRecordsTableTable get sesoriToolSessionRecordsTable =>
      attachedDatabase.sesoriToolSessionRecordsTable;
  $AgentPagesTableTable get agentPagesTable => attachedDatabase.agentPagesTable;
  $AddedMcpServersTableTable get addedMcpServersTable => attachedDatabase.addedMcpServersTable;
  $AddedMcpServerAgentsTableTable get addedMcpServerAgentsTable => attachedDatabase.addedMcpServerAgentsTable;
  SesoriAgentDaoManager get managers => SesoriAgentDaoManager(this);
}

class SesoriAgentDaoManager {
  final _$SesoriAgentDaoMixin _db;
  SesoriAgentDaoManager(this._db);
  $$HarnessAccountsTableTableTableManager get harnessAccountsTable => $$HarnessAccountsTableTableTableManager(
    _db.attachedDatabase,
    _db.harnessAccountsTable,
  );
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable => $$SesoriProfilesTableTableTableManager(
    _db.attachedDatabase,
    _db.sesoriProfilesTable,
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
  $$SessionWakeUpsTableTableTableManager get sessionWakeUpsTable => $$SessionWakeUpsTableTableTableManager(
    _db.attachedDatabase,
    _db.sessionWakeUpsTable,
  );
  $$SesoriToolSessionRecordsTableTableTableManager get sesoriToolSessionRecordsTable =>
      $$SesoriToolSessionRecordsTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriToolSessionRecordsTable,
      );
  $$AgentPagesTableTableTableManager get agentPagesTable => $$AgentPagesTableTableTableManager(
    _db.attachedDatabase,
    _db.agentPagesTable,
  );
  $$AddedMcpServersTableTableTableManager get addedMcpServersTable => $$AddedMcpServersTableTableTableManager(
    _db.attachedDatabase,
    _db.addedMcpServersTable,
  );
  $$AddedMcpServerAgentsTableTableTableManager get addedMcpServerAgentsTable =>
      $$AddedMcpServerAgentsTableTableTableManager(
        _db.attachedDatabase,
        _db.addedMcpServerAgentsTable,
      );
}
