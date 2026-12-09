import "package:sesori_shared/sesori_shared.dart" show TaskSchedule, jsonDecodeMap;

import "../api/database/daos/legacy_task_removal_dao.dart";
import "models/removed_legacy_task.dart";

/// The 1.x scheduled tasks the update deleted, kept until each profile is
/// told.
class LegacyTaskRemovalRepository({required final LegacyTaskRemovalDao _dao}) {
  /// Every removal still to be told, by name within each profile.
  Future<List<RemovedLegacyTask>> pending() async => [
    for (final row in await _dao.listAll())
      RemovedLegacyTask(
        profileId: row.profileId,
        name: row.name,
        schedule: TaskSchedule.fromJson(jsonDecodeMap(row.scheduleJson)),
        timeZone: row.timeZone,
      ),
  ];

  /// Records that [profileId] was told, or never will be.
  Future<void> clear({required String profileId}) => _dao.deleteForProfile(profileId: profileId);
}
