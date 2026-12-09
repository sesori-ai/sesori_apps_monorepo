import "package:drift/drift.dart";

import "sesori_profiles_table.dart";

/// The 1.x scheduled tasks the v40 migration deleted, once per profile that
/// is still to be told. A profile's rows go once its orchestrator has the
/// notice. The schedule is JSON of the shared `TaskSchedule`.
@DataClassName("LegacyTaskRemovalDto")
class LegacyTaskRemovalsTable() extends Table {
  @override
  String get tableName => "legacy_task_removals";

  TextColumn get profileId => text().references(SesoriProfilesTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get taskId => text()();
  TextColumn get name => text()();
  TextColumn get scheduleJson => text()();
  TextColumn get timeZone => text()();

  @override
  Set<Column<Object>> get primaryKey => {profileId, taskId};
}
