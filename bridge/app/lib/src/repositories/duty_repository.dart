import "dart:convert";
import "dart:math";

import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../api/database/daos/sesori_duty_dao.dart";
import "../api/database/database.dart";
import "models/sesori_duty.dart";
import "random_hex_id.dart";

/// The duties of every profile.
class DutyRepository({required final SesoriDutyDao _dao}) {
  static final Random _secureRandom = Random.secure();

  /// Runs [action] in one database transaction, so an edit's read and write
  /// see no other edit between them.
  Future<T> transaction<T>({required Future<T> Function() action}) => _dao.transaction(action);

  /// Stores a new duty of [profileId], made and last edited at [now].
  Future<SesoriDuty> create({
    required String profileId,
    required String? ownerAgentId,
    required String name,
    required String? category,
    required List<String> projects,
    required DutyCadence cadence,
    required WorkTemplate template,
    required bool enabled,
    required DateTime? nextDueAt,
    required bool needsReassignment,
    required String? secretId,
    required DateTime now,
  }) async {
    final duty = SesoriDuty(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "duty-", byteLength: 8),
      profileId: profileId,
      ownerAgentId: ownerAgentId,
      name: name,
      category: category,
      projects: projects,
      cadence: cadence,
      template: template,
      enabled: enabled,
      nextDueAt: nextDueAt,
      needsReassignment: needsReassignment,
      secretId: secretId,
      secretApproval: const DutySecretApprovalNone(),
      createdAt: now,
      updatedAt: now,
    );
    await _dao.insertDuty(row: _toRow(duty: duty));
    return duty;
  }

  Future<SesoriDuty?> get({required String dutyId}) async {
    final row = await _dao.getById(id: dutyId);
    return row == null ? null : _fromRow(row: row);
  }

  /// The duties of [profileId], oldest first.
  Future<List<SesoriDuty>> ofProfile({required String profileId}) async {
    return [for (final row in await _dao.listByProfile(profileId: profileId)) _fromRow(row: row)];
  }

  /// The enabled duties due at or before [now], earliest first.
  Future<List<SesoriDuty>> due({required DateTime now}) async {
    return [for (final row in await _dao.listDue(now: now.millisecondsSinceEpoch)) _fromRow(row: row)];
  }

  /// The enabled duties with no next fire.
  Future<List<SesoriDuty>> enabledWithoutNextDue() async {
    return [for (final row in await _dao.listEnabledWithoutNextDue()) _fromRow(row: row)];
  }

  /// Stores [duty] in place of its older self.
  Future<void> save({required SesoriDuty duty}) => _dao.replaceDuty(row: _toRow(duty: duty));

  /// Moves the duty [dutyId] on to [nextDueAt], as a fire does.
  Future<void> advance({required String dutyId, required DateTime? nextDueAt}) {
    return _dao.setNextDue(id: dutyId, nextDueAt: nextDueAt?.millisecondsSinceEpoch);
  }

  /// Records the open approval To-do [todoId] the duty [dutyId] asked the
  /// user for a run with its secret.
  Future<void> setSecretTodo({required String dutyId, required String todoId}) =>
      _dao.setSecretTodo(id: dutyId, todoId: todoId);

  /// Records that the approval To-do [todoId] of the duty [dutyId] is no
  /// longer open, [denied] or not. Returns false, writing nothing, when the
  /// duty no longer waits on that To-do: it is gone, or an edit changed its
  /// script or secret meanwhile.
  Future<bool> settleSecretTodo({required String dutyId, required String todoId, required bool denied}) =>
      _dao.settleSecretTodo(id: dutyId, todoId: todoId, denied: denied);

  /// The duties waiting on an approval To-do, as a restart leaves them.
  Future<List<SesoriDuty>> waitingOnSecretTodo() async {
    return [for (final row in await _dao.listWithSecretTodo()) _fromRow(row: row)];
  }

  /// The duties of every profile that Sesori is still to be told to give an
  /// owner, oldest first.
  Future<List<SesoriDuty>> needingReassignment() async {
    return [for (final row in await _dao.listNeedingReassignment()) _fromRow(row: row)];
  }

  /// Records that Sesori was told to give the duties [dutyIds] an owner.
  Future<void> clearReassignment({required Set<String> dutyIds}) => _dao.clearNeedsReassignment(ids: dutyIds);

  /// True when the duty existed.
  Future<bool> delete({required String dutyId}) => _dao.deleteDuty(id: dutyId);

  /// Deletes the duty [dutyId] only while it is still of [profileId] and,
  /// given [onlyOwnedBy], still that agent's, checked in the delete itself.
  /// True when it did.
  Future<bool> deleteEditable({required String dutyId, required String profileId, required String? onlyOwnedBy}) =>
      _dao.deleteDutyOf(id: dutyId, profileId: profileId, onlyOwnedBy: onlyOwnedBy);

  /// Deletes [duty] only while it still has no next fire, is enabled and
  /// keeps its cadence, checked in the delete itself. True when it did.
  Future<bool> deleteFiredOneOff({required SesoriDuty duty}) => _dao.deleteDutyWithoutNextDue(
    id: duty.id,
    cadenceJson: _toRow(duty: duty).cadenceJson,
  );

  /// The duties of the agent [agentId], oldest first.
  Future<List<SesoriDuty>> ownedBy({required String agentId}) async {
    return [for (final row in await _dao.listOwnedBy(ownerAgentId: agentId)) _fromRow(row: row)];
  }

  /// Stores [handed], duties given to new owners, each in place of its
  /// older self.
  Future<void> reassign({required List<SesoriDuty> handed}) async {
    for (final duty in handed) {
      await save(duty: duty);
    }
  }

  /// Moves every duty of the agent [agentId] to the profile [toProfileId],
  /// edited [now], and returns them, oldest first.
  Future<List<SesoriDuty>> moveOwnedBy({
    required String agentId,
    required String toProfileId,
    required DateTime now,
  }) async {
    final rows = await _dao.moveOwnedBy(
      ownerAgentId: agentId,
      profileId: toProfileId,
      updatedAt: now.millisecondsSinceEpoch,
    );
    return [for (final row in rows) _fromRow(row: row)];
  }

  static SesoriDutyDto _toRow({required SesoriDuty duty}) => SesoriDutyDto(
    id: duty.id,
    profileId: duty.profileId,
    ownerAgentId: duty.ownerAgentId,
    name: duty.name,
    category: duty.category,
    projectsJson: jsonEncode(duty.projects),
    cadenceJson: jsonEncode(duty.cadence.toJson()),
    workTemplateJson: jsonEncode(duty.template.toJson()),
    enabled: duty.enabled,
    nextDueAt: duty.nextDueAt?.millisecondsSinceEpoch,
    needsReassignment: duty.needsReassignment,
    secretId: duty.secretId,
    secretTodoId: switch (duty.secretApproval) {
      DutySecretApprovalWaiting(:final todoId) => todoId,
      DutySecretApprovalNone() || DutySecretApprovalDenied() => null,
    },
    secretDenied: duty.secretApproval is DutySecretApprovalDenied,
    createdAt: duty.createdAt.millisecondsSinceEpoch,
    updatedAt: duty.updatedAt.millisecondsSinceEpoch,
  );

  static SesoriDuty _fromRow({required SesoriDutyDto row}) => SesoriDuty(
    id: row.id,
    profileId: row.profileId,
    ownerAgentId: row.ownerAgentId,
    name: row.name,
    category: row.category,
    projects: switch (jsonDecode(row.projectsJson)) {
      final List<Object?> projects => [
        for (final project in projects)
          project is String ? project : throw FormatException("A duty's project is not a string: ${row.projectsJson}"),
      ],
      _ => throw FormatException("A duty's projects are not a JSON list: ${row.projectsJson}"),
    },
    cadence: DutyCadence.fromJson(jsonDecodeMap(row.cadenceJson)),
    template: WorkTemplate.fromJson(jsonDecodeMap(row.workTemplateJson)),
    enabled: row.enabled,
    nextDueAt: switch (row.nextDueAt) {
      final nextDueAt? => _utc(milliseconds: nextDueAt),
      null => null,
    },
    needsReassignment: row.needsReassignment,
    secretId: row.secretId,
    secretApproval: switch ((row.secretTodoId, row.secretDenied)) {
      (final todoId?, _) => DutySecretApprovalWaiting(todoId: todoId),
      (null, true) => const DutySecretApprovalDenied(),
      (null, false) => const DutySecretApprovalNone(),
    },
    createdAt: _utc(milliseconds: row.createdAt),
    updatedAt: _utc(milliseconds: row.updatedAt),
  );

  static DateTime _utc({required int milliseconds}) => DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
}
