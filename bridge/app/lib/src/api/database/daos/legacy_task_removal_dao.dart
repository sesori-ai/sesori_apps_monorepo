import "package:drift/drift.dart";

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
}
