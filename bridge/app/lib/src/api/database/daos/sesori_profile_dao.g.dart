// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sesori_profile_dao.dart';

// ignore_for_file: type=lint
mixin _$SesoriProfileDaoMixin on DatabaseAccessor<AppDatabase> {
  $SesoriProfilesTableTable get sesoriProfilesTable =>
      attachedDatabase.sesoriProfilesTable;
  SesoriProfileDaoManager get managers => SesoriProfileDaoManager(this);
}

class SesoriProfileDaoManager {
  final _$SesoriProfileDaoMixin _db;
  SesoriProfileDaoManager(this._db);
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable =>
      $$SesoriProfilesTableTableTableManager(
        _db.attachedDatabase,
        _db.sesoriProfilesTable,
      );
}
