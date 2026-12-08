import "package:drift/drift.dart";

import "../database.dart";
import "../tables/sesori_duties_table.dart";

part "sesori_duty_dao.g.dart";

@DriftAccessor(tables: [SesoriDutiesTable])
class SesoriDutyDao({required AppDatabase database}) extends DatabaseAccessor<AppDatabase> with _$SesoriDutyDaoMixin {
  this : super(database);

  Future<void> insertDuty({required SesoriDutyDto row}) async {
    await into(sesoriDutiesTable).insert(row);
  }

  Future<SesoriDutyDto?> getById({required String id}) {
    return (select(sesoriDutiesTable)..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  /// The duties of [profileId], oldest first.
  Future<List<SesoriDutyDto>> listByProfile({required String profileId}) {
    return (select(sesoriDutiesTable)
          ..where((row) => row.profileId.equals(profileId))
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// The enabled duties due at or before [now], earliest first.
  Future<List<SesoriDutyDto>> listDue({required int now}) {
    return (select(sesoriDutiesTable)
          ..where((row) => row.enabled.equals(true) & row.nextDueAt.isSmallerOrEqualValue(now))
          ..orderBy([(row) => OrderingTerm.asc(row.nextDueAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// Replaces the stored duty of [row]'s id.
  Future<void> replaceDuty({required SesoriDutyDto row}) async {
    await update(sesoriDutiesTable).replace(row);
  }

  /// Moves the duty [id] to [nextDueAt] when it is still due at
  /// [expectedNextDueAt] and unedited since [expectedUpdatedAt]. False when
  /// it changed meanwhile.
  Future<bool> advanceNextDue({
    required String id,
    required int expectedNextDueAt,
    required int expectedUpdatedAt,
    required int? nextDueAt,
  }) async {
    final count =
        await (update(sesoriDutiesTable)..where(
              (row) =>
                  row.id.equals(id) & row.nextDueAt.equals(expectedNextDueAt) & row.updatedAt.equals(expectedUpdatedAt),
            ))
            .write(SesoriDutiesTableCompanion(nextDueAt: Value(nextDueAt)));
    return count == 1;
  }

  /// True when the duty existed.
  Future<bool> deleteDuty({required String id}) async {
    final count = await (delete(sesoriDutiesTable)..where((row) => row.id.equals(id))).go();
    return count == 1;
  }
}
