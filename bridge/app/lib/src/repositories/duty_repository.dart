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
    required String? label,
    required DutyCadence cadence,
    required WorkTemplate template,
    required bool enabled,
    required DateTime? nextDueAt,
    required DateTime now,
  }) async {
    final duty = SesoriDuty(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "duty-", byteLength: 8),
      profileId: profileId,
      ownerAgentId: ownerAgentId,
      name: name,
      label: label,
      cadence: cadence,
      template: template,
      enabled: enabled,
      nextDueAt: nextDueAt,
      needsReassignment: false,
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

  /// The enabled duties due at or before [now], earliest first, each with
  /// the time it fell due.
  Future<List<({SesoriDuty duty, DateTime dueAt})>> due({required DateTime now}) async {
    return [
      for (final row in await _dao.listDue(now: now.millisecondsSinceEpoch))
        if (row.nextDueAt case final dueAt?) (duty: _fromRow(row: row), dueAt: _utc(milliseconds: dueAt)),
    ];
  }

  /// Stores [duty] in place of its older self.
  Future<void> save({required SesoriDuty duty}) => _dao.replaceDuty(row: _toRow(duty: duty));

  /// Moves the due [duty] on to [nextDueAt], as a fire does. False when the
  /// duty was edited, deleted or moved since [duty] was read, so the fire is
  /// left to the next pass, which reads it again.
  Future<bool> advance({required SesoriDuty duty, required DateTime dueAt, required DateTime? nextDueAt}) {
    return _dao.advanceNextDue(
      id: duty.id,
      expectedNextDueAt: dueAt.millisecondsSinceEpoch,
      expectedUpdatedAt: duty.updatedAt.millisecondsSinceEpoch,
      nextDueAt: nextDueAt?.millisecondsSinceEpoch,
    );
  }

  /// True when the duty existed.
  Future<bool> delete({required String dutyId}) => _dao.deleteDuty(id: dutyId);

  static SesoriDutyDto _toRow({required SesoriDuty duty}) => SesoriDutyDto(
    id: duty.id,
    profileId: duty.profileId,
    ownerAgentId: duty.ownerAgentId,
    name: duty.name,
    label: duty.label,
    cadenceJson: jsonEncode(duty.cadence.toJson()),
    workTemplateJson: jsonEncode(duty.template.toJson()),
    enabled: duty.enabled,
    nextDueAt: duty.nextDueAt?.millisecondsSinceEpoch,
    needsReassignment: duty.needsReassignment,
    createdAt: duty.createdAt.millisecondsSinceEpoch,
    updatedAt: duty.updatedAt.millisecondsSinceEpoch,
  );

  static SesoriDuty _fromRow({required SesoriDutyDto row}) => SesoriDuty(
    id: row.id,
    profileId: row.profileId,
    ownerAgentId: row.ownerAgentId,
    name: row.name,
    label: row.label,
    cadence: DutyCadence.fromJson(jsonDecodeMap(row.cadenceJson)),
    template: WorkTemplate.fromJson(jsonDecodeMap(row.workTemplateJson)),
    enabled: row.enabled,
    nextDueAt: switch (row.nextDueAt) {
      final nextDueAt? => _utc(milliseconds: nextDueAt),
      null => null,
    },
    needsReassignment: row.needsReassignment,
    createdAt: _utc(milliseconds: row.createdAt),
    updatedAt: _utc(milliseconds: row.updatedAt),
  );

  static DateTime _utc({required int milliseconds}) => DateTime.fromMillisecondsSinceEpoch(milliseconds, isUtc: true);
}
