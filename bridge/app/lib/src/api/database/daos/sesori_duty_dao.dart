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

  /// Gives every duty of the agent [ownerAgentId] to [newOwnerAgentId], or
  /// with null to its profile's orchestrator, edited at [updatedAt], and
  /// returns them as they are now, oldest first. A waiting approval To-do
  /// was for the old owner, so the duties no longer wait on it.
  Future<List<SesoriDutyDto>> reassignOwnedBy({
    required String ownerAgentId,
    required String? newOwnerAgentId,
    required int updatedAt,
  }) {
    return transaction(() async {
      final owned = (select(sesoriDutiesTable)
        ..where((row) => row.ownerAgentId.equals(ownerAgentId))
        ..orderBy([(row) => OrderingTerm.asc(row.createdAt), (row) => OrderingTerm.asc(row.id)]));
      final rows = await owned.get();
      await (update(sesoriDutiesTable)..where((row) => row.ownerAgentId.equals(ownerAgentId))).write(
        SesoriDutiesTableCompanion(
          ownerAgentId: Value(newOwnerAgentId),
          updatedAt: Value(updatedAt),
          secretTodoId: const Value(null),
        ),
      );
      return [
        for (final row in rows)
          row.copyWith(ownerAgentId: Value(newOwnerAgentId), updatedAt: updatedAt, secretTodoId: const Value(null)),
      ];
    });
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

  /// True when the duty existed.
  Future<bool> deleteDuty({required String id}) async {
    final count = await (delete(sesoriDutiesTable)..where((row) => row.id.equals(id))).go();
    return count == 1;
  }
}
