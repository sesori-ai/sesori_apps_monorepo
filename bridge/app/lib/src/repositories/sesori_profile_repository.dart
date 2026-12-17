import "dart:math";

import "package:clock/clock.dart";

import "../api/database/daos/sesori_profile_dao.dart";
import "../api/database/database.dart";
import "models/sesori_profile.dart";
import "random_hex_id.dart";

/// The Sesori profiles on this computer. [hasProfiles] answers synchronously,
/// for minting tool grants, from a snapshot [load] reads once and
/// [createProfile] keeps current.
class SesoriProfileRepository._({
  required final SesoriProfileDao _dao,
  required final Clock _clock,
  required bool hasProfiles,
}) {
  static final Random _secureRandom = Random.secure();

  bool _hasProfiles = hasProfiles;

  static Future<SesoriProfileRepository> load({required SesoriProfileDao dao, required Clock clock}) async {
    return SesoriProfileRepository._(dao: dao, clock: clock, hasProfiles: await dao.hasProfiles());
  }

  /// Whether any profile exists, archived ones included.
  bool get hasProfiles => _hasProfiles;

  Future<SesoriProfile> createProfile({
    required String name,
    required String orchestratorPluginId,
    required String? orchestratorAccountId,
  }) async {
    final profile = SesoriProfile(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "profile-", byteLength: 8),
      name: name,
      orchestratorPluginId: orchestratorPluginId,
      orchestratorAccountId: orchestratorAccountId,
      createdAt: DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true),
      archivedAt: null,
    );
    await _dao.insertProfile(
      row: SesoriProfileDto(
        id: profile.id,
        name: name,
        orchestratorPluginId: orchestratorPluginId,
        orchestratorAccountId: orchestratorAccountId,
        createdAt: profile.createdAt.millisecondsSinceEpoch,
        archivedAt: null,
      ),
    );
    _hasProfiles = true;
    return profile;
  }

  /// Every profile, archived ones included, oldest first.
  Future<List<SesoriProfile>> listProfiles() async {
    return [for (final row in await _dao.listProfiles()) _fromRow(row: row)];
  }

  Future<SesoriProfile?> profileById({required String id}) async {
    final row = await _dao.getProfile(id: id);
    return row == null ? null : _fromRow(row: row);
  }

  /// Puts the orchestrator [profileId] recreates on the account [accountId]
  /// (null: the computer's own login).
  Future<void> setOrchestratorAccount({required String profileId, required String? accountId}) =>
      _dao.setOrchestratorAccount(id: profileId, accountId: accountId);

  /// Puts the orchestrator [profileId] recreates on the harness [pluginId]
  /// and its account [accountId] (null: the computer's own login).
  Future<void> setOrchestratorHarness({
    required String profileId,
    required String pluginId,
    required String? accountId,
  }) => _dao.setOrchestratorHarness(id: profileId, pluginId: pluginId, accountId: accountId);

  static SesoriProfile _fromRow({required SesoriProfileDto row}) {
    return SesoriProfile(
      id: row.id,
      name: row.name,
      orchestratorPluginId: row.orchestratorPluginId,
      orchestratorAccountId: row.orchestratorAccountId,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
      archivedAt: switch (row.archivedAt) {
        final archivedAt? => DateTime.fromMillisecondsSinceEpoch(archivedAt, isUtc: true),
        null => null,
      },
    );
  }
}
