// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'legacy_task_removal_dao.dart';

// ignore_for_file: type=lint
mixin _$LegacyTaskRemovalDaoMixin on DatabaseAccessor<AppDatabase> {
  $SesoriProfilesTableTable get sesoriProfilesTable =>
      attachedDatabase.sesoriProfilesTable;
  $LegacyTaskRemovalsTableTable get legacyTaskRemovalsTable =>
      attachedDatabase.legacyTaskRemovalsTable;
  LegacyTaskRemovalDaoManager get managers => LegacyTaskRemovalDaoManager(this);
}

class LegacyTaskRemovalDaoManager {
  final _$LegacyTaskRemovalDaoMixin _db;
  LegacyTaskRemovalDaoManager(this._db);
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable =>
      $$SesoriProfilesTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriProfilesTable,
      );
  $$LegacyTaskRemovalsTableTableTableManager get legacyTaskRemovalsTable =>
      $$LegacyTaskRemovalsTableTableTableManager(
        _db.attachedDatabase,
        _db.legacyTaskRemovalsTable,
      );
}
