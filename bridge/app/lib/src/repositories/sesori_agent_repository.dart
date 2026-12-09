import "dart:math";

import "package:clock/clock.dart";

import "../api/database/daos/sesori_agent_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/sesori_agents_table.dart";
import "models/sesori_agent.dart";
import "random_hex_id.dart";

/// The orchestrator and agents of every profile. [isPivotSession] and
/// [roleOfSession] answer synchronously, for tool-grant, guard and push
/// checks, from the role of each of their sessions that [load] reads once
/// and [addAgent] adds to.
class SesoriAgentRepository._({
  required final SesoriAgentDao _dao,
  required final Clock _clock,
  required Map<String, SesoriAgentRole> rolesBySession,
}) {
  static final Random _secureRandom = Random.secure();

  final Map<String, SesoriAgentRole> _rolesBySession = rolesBySession;

  static Future<SesoriAgentRepository> load({required SesoriAgentDao dao, required Clock clock}) async {
    return SesoriAgentRepository._(
      dao: dao,
      clock: clock,
      rolesBySession: {
        for (final (:sessionId, :kind) in await dao.listSessionKinds()) sessionId: _roleOf(kind: kind),
      },
    );
  }

  /// Whether [sessionId] is an orchestrator's or an agent's session.
  bool isPivotSession({required String sessionId}) => _rolesBySession.containsKey(sessionId);

  /// The role of the orchestrator or agent whose session is [sessionId]; null
  /// for any other session.
  SesoriAgentRole? roleOfSession({required String sessionId}) => _rolesBySession[sessionId];

  /// The orchestrator or agent whose session is [sessionId], with its role,
  /// profile and pause; null for any other session.
  Future<SesoriAgent?> agentForSession({required String sessionId}) async {
    final row = await _dao.getBySession(sessionId: sessionId);
    return row == null ? null : _fromRow(row: row);
  }

  Future<SesoriAgent?> agentById({required String agentId}) async {
    final row = await _dao.getById(id: agentId);
    return row == null ? null : _fromRow(row: row);
  }

  /// The orchestrator and agents of [profileId], oldest first.
  Future<List<SesoriAgent>> membersOfProfile({required String profileId}) async {
    return [for (final row in await _dao.listByProfile(profileId: profileId)) _fromRow(row: row)];
  }

  /// The orchestrator of [profileId], or null while it has none.
  Future<SesoriAgent?> orchestratorOf({required String profileId}) async {
    final members = await membersOfProfile(profileId: profileId);
    return members.where((member) => member.role == SesoriAgentRole.orchestrator).firstOrNull;
  }

  /// Runs [action] in one database transaction, so a roster change commits
  /// together with the session writes it depends on.
  Future<T> transaction<T>({required Future<T> Function() action}) => _dao.transaction(action);

  /// Pauses the agent [agentId], or with a null [pause] resumes it.
  Future<void> setPause({required String agentId, required SesoriAgentPause? pause}) async {
    await _dao.updatePause(
      id: agentId,
      pausedAt: pause?.pausedAt.millisecondsSinceEpoch,
      pauseReason: pause?.reason,
    );
  }

  /// Every profile's orchestrator, by profile id. A profile without one is
  /// absent.
  Future<Map<String, SesoriAgent>> orchestratorsByProfile() async => {
    for (final row in await _dao.listOrchestrators()) row.profileId: _fromRow(row: row),
  };

  /// Stores a new, running roster member of [profileId] on [sessionId]. The
  /// profile and session rows must exist, the session must have no other
  /// member, and a profile has at most one [SesoriAgentRole.orchestrator].
  Future<SesoriAgent> addAgent({
    required String profileId,
    required SesoriAgentRole role,
    required String name,
    required String? label,
    required String sessionId,
    required String pluginId,
  }) async {
    final agent = SesoriAgent(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "agent-", byteLength: 8),
      profileId: profileId,
      role: role,
      name: name,
      label: label,
      sessionId: sessionId,
      pluginId: pluginId,
      pause: null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true),
    );
    await _dao.insertAgent(
      row: SesoriAgentDto(
        id: agent.id,
        profileId: profileId,
        kind: switch (role) {
          SesoriAgentRole.orchestrator => SesoriAgentKind.orchestrator,
          SesoriAgentRole.agent => SesoriAgentKind.agent,
        },
        name: name,
        label: label,
        sessionId: sessionId,
        pluginId: pluginId,
        pausedAt: null,
        pauseReason: null,
        createdAt: agent.createdAt.millisecondsSinceEpoch,
      ),
    );
    _rolesBySession[sessionId] = role;
    return agent;
  }

  SesoriAgent _fromRow({required SesoriAgentDto row}) => SesoriAgent(
    id: row.id,
    profileId: row.profileId,
    role: _roleOf(kind: row.kind),
    name: row.name,
    label: row.label,
    sessionId: row.sessionId,
    pluginId: row.pluginId,
    // The table holds both or neither.
    pause: switch ((row.pausedAt, row.pauseReason)) {
      (final int pausedAt, final String reason) => SesoriAgentPause(
        pausedAt: DateTime.fromMillisecondsSinceEpoch(pausedAt, isUtc: true),
        reason: reason,
      ),
      _ => null,
    },
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
  );

  static SesoriAgentRole _roleOf({required SesoriAgentKind kind}) => switch (kind) {
    SesoriAgentKind.orchestrator => SesoriAgentRole.orchestrator,
    SesoriAgentKind.agent => SesoriAgentRole.agent,
  };
}
