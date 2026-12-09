import "package:drift/drift.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../database.dart";
import "../tables/legacy_task_removals_table.dart";

part "legacy_task_removal_dao.g.dart";

@DriftAccessor(tables: [LegacyTaskRemovalsTable])
class LegacyTaskRemovalDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$LegacyTaskRemovalDaoMixin {
  this : super(database);

  /// Every removal still to be told, by name within each profile.
  Future<List<LegacyTaskRemovalDto>> listAll() {
    return (select(
      legacyTaskRemovalsTable,
    )..orderBy([(row) => OrderingTerm.asc(row.profileId), (row) => OrderingTerm.asc(row.name)])).get();
  }

  Future<void> deleteForProfile({required String profileId}) async {
    await (delete(legacyTaskRemovalsTable)..where((row) => row.profileId.equals(profileId))).go();
  }

  /// Deletes every 1.x scheduled task, its runs and its sessions' links, and
  /// every duty with a command (only adoption made those), recording for each
  /// active profile the ones it is to be told about. A task is not recorded
  /// where a duty of the same name survives, nor a command duty whose task is
  /// already recorded under its name. Raw SQL with foreign keys handled by
  /// hand, so the v40 migration can call it; run it in a transaction.
  Future<void> removeLegacyTasks() async {
    await customStatement(r"""
        INSERT OR IGNORE INTO legacy_task_removals (profile_id, task_id, name, schedule_json, time_zone)
        SELECT p.id, t.id, t.name, t.schedule_json, t.time_zone
        FROM scheduled_tasks t CROSS JOIN sesori_profiles p
        WHERE t.completed_at IS NULL AND p.archived_at IS NULL
          AND NOT EXISTS (
            SELECT 1 FROM sesori_duties d
            WHERE d.profile_id = p.id AND d.name = t.name AND json_extract(d.work_template_json, '$.command') IS NULL
          )
      """);
    final untold = await customSelect(
      "SELECT COUNT(*) AS c FROM scheduled_tasks WHERE completed_at IS NULL "
      "AND NOT EXISTS (SELECT 1 FROM sesori_profiles WHERE archived_at IS NULL)",
    ).getSingle();
    if (untold.read<int>("c") case final count when count > 0) {
      Log.i("Deleted $count 1.x scheduled tasks with no Sesori profile to tell");
    }
    await customStatement(r"""
        INSERT OR IGNORE INTO legacy_task_removals (profile_id, task_id, name, schedule_json, time_zone)
        SELECT d.profile_id, d.id, d.name, json_extract(d.cadence_json, '$.schedule'),
          json_extract(d.cadence_json, '$.timeZone')
        FROM sesori_duties d JOIN sesori_profiles p ON p.id = d.profile_id
        WHERE json_extract(d.work_template_json, '$.command') IS NOT NULL
          AND json_extract(d.cadence_json, '$.schedule') IS NOT NULL
          AND p.archived_at IS NULL
          AND NOT EXISTS (
            SELECT 1 FROM legacy_task_removals r WHERE r.profile_id = d.profile_id AND r.name = d.name
          )
      """);
    await customStatement(
      r"DELETE FROM sesori_duties WHERE json_extract(work_template_json, '$.command') IS NOT NULL",
    );
    await customStatement("UPDATE sessions_table SET scheduled_task_id = NULL WHERE scheduled_task_id IS NOT NULL");
    await customStatement("DELETE FROM scheduled_task_runs");
    await customStatement("DELETE FROM scheduled_tasks");
  }
}
