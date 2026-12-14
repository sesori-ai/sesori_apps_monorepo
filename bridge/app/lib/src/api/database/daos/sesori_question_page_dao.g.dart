// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_question_page_dao.dart';

// ignore_for_file: type=lint
mixin _$SesoriQuestionPageDaoMixin on DatabaseAccessor<AppDatabase> {
  $SesoriProfilesTableTable get sesoriProfilesTable =>
      attachedDatabase.sesoriProfilesTable;
  $ProjectsTableTable get projectsTable => attachedDatabase.projectsTable;
  $HarnessAccountsTableTable get harnessAccountsTable =>
      attachedDatabase.harnessAccountsTable;
  $ScheduledTasksTableTable get scheduledTasksTable =>
      attachedDatabase.scheduledTasksTable;
  $SessionTableTable get sessionTable => attachedDatabase.sessionTable;
  $SesoriAgentsTableTable get sesoriAgentsTable =>
      attachedDatabase.sesoriAgentsTable;
  $SesoriQuestionPagesTableTable get sesoriQuestionPagesTable =>
      attachedDatabase.sesoriQuestionPagesTable;
  SesoriQuestionPageDaoManager get managers =>
      SesoriQuestionPageDaoManager(this);
}

class SesoriQuestionPageDaoManager {
  final _$SesoriQuestionPageDaoMixin _db;
  SesoriQuestionPageDaoManager(this._db);
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable =>
      $$SesoriProfilesTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriProfilesTable,
      );
  $$ProjectsTableTableTableManager get projectsTable =>
      $$ProjectsTableTableTableManager(_db.attachedDatabase, _db.projectsTable);
  $$HarnessAccountsTableTableTableManager get harnessAccountsTable =>
      $$HarnessAccountsTableTableTableManager(
        _db.attachedDatabase,
        _db.harnessAccountsTable,
      );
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
  $$SesoriQuestionPagesTableTableTableManager get sesoriQuestionPagesTable =>
      $$SesoriQuestionPagesTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriQuestionPagesTable,
      );
}
