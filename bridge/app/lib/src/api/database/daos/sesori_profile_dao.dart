import "package:drift/drift.dart";

import "../database.dart";
import "../tables/sesori_profiles_table.dart";

part "sesori_profile_dao.g.dart";

@DriftAccessor(tables: [SesoriProfilesTable])
class SesoriProfileDao({required AppDatabase database})
    extends DatabaseAccessor<AppDatabase>
    with _$SesoriProfileDaoMixin {
  this : super(database);

  Future<void> insertProfile({required SesoriProfileDto row}) async {
    await into(sesoriProfilesTable).insert(row);
  }

  /// Every profile, archived ones included, oldest first.
  Future<List<SesoriProfileDto>> listProfiles() {
    return (select(
      sesoriProfilesTable,
    )..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)])).get();
  }

  Future<SesoriProfileDto?> getProfile({required String id}) {
    return (select(sesoriProfilesTable)..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  Future<void> setOrchestratorAccount({required String id, required String? accountId}) async {
    await (update(sesoriProfilesTable)..where((row) => row.id.equals(id))).write(
      SesoriProfilesTableCompanion(orchestratorAccountId: Value(accountId)),
    );
  }

  Future<void> setOrchestratorHarness({
    required String id,
    required String pluginId,
    required String? accountId,
  }) async {
    await (update(sesoriProfilesTable)..where((row) => row.id.equals(id))).write(
      SesoriProfilesTableCompanion(orchestratorPluginId: Value(pluginId), orchestratorAccountId: Value(accountId)),
    );
  }

  Future<bool> hasProfiles() async {
    final query = selectOnly(sesoriProfilesTable)
      ..addColumns([sesoriProfilesTable.id])
      ..limit(1);
    return await query.getSingleOrNull() != null;
  }
}
