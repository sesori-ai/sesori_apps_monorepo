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

  /// The enabled duties with no next fire.
  Future<List<SesoriDutyDto>> listEnabledWithoutNextDue() {
    return (select(sesoriDutiesTable)..where((row) => row.enabled.equals(true) & row.nextDueAt.isNull())).get();
  }

  /// Replaces the stored duty of [row]'s id.
  Future<void> replaceDuty({required SesoriDutyDto row}) async {
    await update(sesoriDutiesTable).replace(row);
  }

  Future<void> setNextDue({required String id, required int? nextDueAt}) async {
    await (update(
      sesoriDutiesTable,
    )..where((row) => row.id.equals(id))).write(SesoriDutiesTableCompanion(nextDueAt: Value(nextDueAt)));
  }

  Future<void> setSecretTodo({required String id, required String todoId}) async {
    await (update(
      sesoriDutiesTable,
    )..where((row) => row.id.equals(id))).write(SesoriDutiesTableCompanion(secretTodoId: Value(todoId)));
  }

  /// Clears the duty [id]'s approval To-do and sets [denied], only while
  /// that To-do is [todoId]. True when it did.
  Future<bool> settleSecretTodo({required String id, required String todoId, required bool denied}) async {
    final count = await (update(sesoriDutiesTable)..where((row) => row.id.equals(id) & row.secretTodoId.equals(todoId)))
        .write(SesoriDutiesTableCompanion(secretTodoId: const Value(null), secretDenied: Value(denied)));
    return count == 1;
  }

  Future<List<SesoriDutyDto>> listWithSecretTodo() {
    return (select(sesoriDutiesTable)..where((row) => row.secretTodoId.isNotNull())).get();
  }

  /// The duties Sesori is still to be told to give an owner, oldest first.
  Future<List<SesoriDutyDto>> listNeedingReassignment() {
    return (select(sesoriDutiesTable)
          ..where((row) => row.needsReassignment.equals(true))
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  Future<void> clearNeedsReassignment({required Set<String> ids}) async {
    await (update(sesoriDutiesTable)..where((row) => row.id.isIn(ids))).write(
      const SesoriDutiesTableCompanion(needsReassignment: Value(false)),
    );
  }

  /// The duties of the agent [ownerAgentId], oldest first.
  Future<List<SesoriDutyDto>> listOwnedBy({required String ownerAgentId}) {
    return (select(sesoriDutiesTable)
          ..where((row) => row.ownerAgentId.equals(ownerAgentId))
          ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]))
        .get();
  }

  /// Moves every duty of the agent [ownerAgentId] to the profile
  /// [profileId], edited at [updatedAt], and returns them as they are now,
  /// oldest first.
  Future<List<SesoriDutyDto>> moveOwnedBy({
    required String ownerAgentId,
    required String profileId,
    required int updatedAt,
  }) {
    return transaction(() async {
      final owned = (select(sesoriDutiesTable)
        ..where((row) => row.ownerAgentId.equals(ownerAgentId))
        ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]));
      final rows = await owned.get();
      await (update(sesoriDutiesTable)..where((row) => row.ownerAgentId.equals(ownerAgentId))).write(
        SesoriDutiesTableCompanion(profileId: Value(profileId), updatedAt: Value(updatedAt)),
      );
      return [for (final row in rows) row.copyWith(profileId: profileId, updatedAt: updatedAt)];
    });
  }

  /// Deletes the duty [id] while it is still of [profileId] and, given
  /// [onlyOwnedBy], still that agent's; null leaves the owner unchecked.
  /// True when it did.
  Future<bool> deleteDutyOf({required String id, required String profileId, required String? onlyOwnedBy}) async {
    final count =
        await (delete(sesoriDutiesTable)..where((row) {
              final ofProfile = row.id.equals(id) & row.profileId.equals(profileId);
              return switch (onlyOwnedBy) {
                final agentId? => ofProfile & row.ownerAgentId.equals(agentId),
                null => ofProfile,
              };
            }))
            .go();
    return count == 1;
  }

  /// Deletes the duty [id] while it is still enabled, has no next fire and
  /// keeps the cadence [cadenceJson]. True when it did.
  Future<bool> deleteDutyWithoutNextDue({required String id, required String cadenceJson}) async {
    final count =
        await (delete(sesoriDutiesTable)..where(
              (row) =>
                  row.id.equals(id) &
                  row.enabled.equals(true) &
                  row.nextDueAt.isNull() &
                  row.cadenceJson.equals(cadenceJson),
            ))
            .go();
    return count == 1;
  }

  /// True when the duty existed.
  Future<bool> deleteDuty({required String id}) async {
    final count = await (delete(sesoriDutiesTable)..where((row) => row.id.equals(id))).go();
    return count == 1;
  }
}
