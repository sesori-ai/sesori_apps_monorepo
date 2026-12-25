import "dart:async";
import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/database/daos/sesori_agent_dao.dart";
import "../api/database/database.dart";
import "../api/database/tables/sesori_agents_table.dart";
import "mappers/agent_page_mapper.dart";
import "models/sesori_agent.dart";
import "random_hex_id.dart";

/// The orchestrator and agents of every profile. [isPivotSession] and
/// [roleOfSession] answer synchronously, for tool-grant, guard and push
/// checks, from the role of each of their sessions that [load] reads once,
/// [addAgent] and [adoptSession] add to, and every deleted roster row, also
/// one its session's or profile's deletion took along, removes from.
///
/// Every new agent waits for its opening notice until
/// [markOpeningNoticeSent], so the notice survives a bridge restart.
///
/// A [retire]d agent leaves the roster: every lookup but the ones named
/// "including retired" leaves it out, so tools and outboxes treat it as gone,
/// while its row and session stay for its history. Its session stays one of
/// Sesori's for [isPivotSession].
class SesoriAgentRepository._({
  required final SesoriAgentDao _dao,
  required final Clock _clock,
  required Map<String, SesoriAgentRole> rolesBySession,
  required Set<String> retiredSessions,
}) {
  static final Random _secureRandom = Random.secure();

  final Map<String, SesoriAgentRole> _rolesBySession = rolesBySession;
  final Set<String> _retiredSessions = retiredSessions;

  final StreamController<({String from, String to})> _sessionMoves = StreamController.broadcast();

  /// Each agent [moveSession] moved to a new session, once it moved.
  Stream<({String from, String to})> get sessionMoves => _sessionMoves.stream;

  /// Fires once a stored change to any profile's roster committed, such as an
  /// agent created, renamed, paused, moved or retired.
  Stream<void> get rosterChanges => _dao.changes;

  /// Completes once the roles reflect the latest deletion seen.
  Future<void> _pruning = Future<void>.value();

  static Future<SesoriAgentRepository> load({required SesoriAgentDao dao, required Clock clock}) async {
    final kinds = await dao.listSessionKinds();
    final repository = SesoriAgentRepository._(
      dao: dao,
      clock: clock,
      rolesBySession: {for (final (:sessionId, :kind, retired: _) in kinds) sessionId: _roleOf(kind: kind)},
      retiredSessions: {
        for (final (:sessionId, kind: _, :retired) in kinds)
          if (retired) sessionId,
      },
    );
    // The stream ends when the database closes.
    dao.deletions.listen((_) => repository._pruning = repository._pruning.then((_) => repository._prune()));
    return repository;
  }

  /// Drops the role of every session whose roster row is gone. Only sessions
  /// known before the read can go, so a member added meanwhile stays.
  Future<void> _prune() async {
    final known = _rolesBySession.keys.toSet();
    try {
      final stored = {for (final (:sessionId, kind: _, retired: _) in await _dao.listSessionKinds()) sessionId};
      for (final gone in known.difference(stored)) {
        _rolesBySession.remove(gone);
        _retiredSessions.remove(gone);
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not drop the roles of deleted Sesori agents", error, stackTrace);
    }
  }

  /// Whether [sessionId] is an orchestrator's or an agent's session.
  bool isPivotSession({required String sessionId}) => _rolesBySession.containsKey(sessionId);

  /// Every orchestrator's and agent's session.
  Set<String> get pivotSessionIds => _rolesBySession.keys.toSet();

  /// Whether any orchestrator or agent has a session.
  bool get hasPivotSessions => _rolesBySession.isNotEmpty;

  /// The role of the orchestrator or agent whose session is [sessionId]; null
  /// for any other session.
  SesoriAgentRole? roleOfSession({required String sessionId}) => _rolesBySession[sessionId];

  /// The orchestrator or agent whose session is [sessionId], with its role,
  /// profile and pause; null for any other session and a retired agent's.
  Future<SesoriAgent?> agentForSession({required String sessionId}) async {
    final row = await _dao.getBySession(sessionId: sessionId);
    return row == null ? null : _fromRow(row: row);
  }

  /// Runs [action] in one database transaction, so what it reads of the
  /// roster and writes stays wholly before or after a session move's.
  Future<T> transaction<T>({required Future<T> Function() action}) => _dao.transaction(action);

  /// The roster member [agentId]; null once it is retired.
  Future<SesoriAgent?> agentById({required String agentId}) async {
    final row = await _dao.getById(id: agentId, includeRetired: false);
    return row == null ? null : _fromRow(row: row);
  }

  /// The member [agentId], retired or not, for reading its history.
  Future<SesoriAgent?> agentIncludingRetired({required String agentId}) async {
    final row = await _dao.getById(id: agentId, includeRetired: true);
    return row == null ? null : _fromRow(row: row);
  }

  /// The orchestrator and agents on [profileId]'s roster, oldest first.
  Future<List<SesoriAgent>> membersOfProfile({required String profileId}) async {
    return [
      for (final row in await _dao.listByProfile(profileId: profileId, includeRetired: false)) _fromRow(row: row),
    ];
  }

  /// The members on every profile's roster.
  Future<List<SesoriAgent>> activeMembers() async => [
    for (final row in await _dao.listActive()) _fromRow(row: row),
  ];

  /// [membersOfProfile] with its retired agents among them, for reading
  /// their history.
  Future<List<SesoriAgent>> membersIncludingRetired({required String profileId}) async {
    return [
      for (final row in await _dao.listByProfile(profileId: profileId, includeRetired: true)) _fromRow(row: row),
    ];
  }

  /// Whether [sessionId] is the session of a retired agent, from memory.
  bool isRetiredPivotSession({required String sessionId}) => _retiredSessions.contains(sessionId);

  /// Whether [sessionId] is the session of a retired agent.
  Future<bool> isRetiredSession({required String sessionId}) => _dao.isRetiredSession(sessionId: sessionId);

  /// Whether [sessionId] is the session of a paused agent.
  Future<bool> isPausedSession({required String sessionId}) async =>
      (await agentForSession(sessionId: sessionId))?.pause != null;

  /// Whether [sessionId] is the session of an agent that still waits for its
  /// opening notice.
  Future<bool> awaitsOpeningNotice({required String sessionId}) async {
    final agent = await agentForSession(sessionId: sessionId);
    return agent != null && await pendingOpeningNotice(agentId: agent.id) != null;
  }

  /// Takes the agent [agentId] off the roster now, for good. An opening
  /// notice it still waited for is never sent.
  Future<void> retire({required String agentId}) async {
    await _dao.retire(id: agentId, retiredAt: _clock.now().millisecondsSinceEpoch);
    if (await _dao.getById(id: agentId, includeRetired: true) case final row?) _retiredSessions.add(row.sessionId);
  }

  /// Reads [sessionId]'s retirement again, after a retirement rolled back.
  Future<void> reloadRetired({required String sessionId}) async {
    if (!await _dao.isRetiredSession(sessionId: sessionId)) _retiredSessions.remove(sessionId);
  }

  /// Moves [agent], an agent or an orchestrator, to the new session
  /// [sessionId] on [pluginId], with its wake-ups, work list, pull request
  /// watches and pages; it keeps its role. An agent's next opening notice
  /// tells it so; an orchestrator has no opening notice, so its caller sends
  /// its own. Each image path in its pages becomes what [movedImagePath] maps
  /// it to. It writes only the database, so it may run in a transaction that
  /// rolls back: once that commits, [publishSessionMove] makes the old session
  /// no longer Sesori's.
  Future<void> moveSession({
    required SesoriAgent agent,
    required String sessionId,
    required String pluginId,
    required String Function({required String path}) movedImagePath,
  }) async {
    await _dao.moveSession(
      id: agent.id,
      from: agent.sessionId,
      to: sessionId,
      pluginId: pluginId,
      notice: switch (agent.role) {
        SesoriAgentRole.agent => SesoriOpeningNoticeKind.harnessChanged,
        SesoriAgentRole.orchestrator => null,
      },
      // A page names its sessions inside its JSON too, which its lookups check.
      movePage: ({required page}) => page.movedSession(to: sessionId, movedImagePath: movedImagePath),
    );
  }

  /// Records in memory, and announces, the move of [agent] to [sessionId]
  /// that [moveSession] stored.
  void publishSessionMove({required SesoriAgent agent, required String sessionId}) {
    _rolesBySession
      ..remove(agent.sessionId)
      ..[sessionId] = agent.role;
    _sessionMoves.add((from: agent.sessionId, to: sessionId));
  }

  /// The paths of the images on the pages [agent] and its sub-agents wrote.
  Future<Set<String>> familyPageImagePaths({required SesoriAgent agent}) async => {
    for (final page in await _dao.familyPages(rootSessionId: agent.sessionId)) ...page.imagePaths,
  };

  /// Moves the agent [agentId] to the profile [toProfileId].
  Future<void> moveToProfile({required String agentId, required String toProfileId}) =>
      _dao.updateProfile(id: agentId, profileId: toProfileId);

  /// The orchestrator of [profileId], or null while it has none.
  Future<SesoriAgent?> orchestratorOf({required String profileId}) async {
    final members = await membersOfProfile(profileId: profileId);
    return members.where((member) => member.role == SesoriAgentRole.orchestrator).firstOrNull;
  }

  /// Sets the name and label of the agent [agentId], leaving a null one as it
  /// is, and answers the agent as it is now; null once it was retired. Runs
  /// [beforeWrite] first in the same transaction, so a check it makes holds
  /// for the write.
  Future<SesoriAgent?> updateNameAndLabel({
    required String agentId,
    required String? name,
    required String? label,
    required Future<void> Function() beforeWrite,
  }) => _dao.transaction(() async {
    await beforeWrite();
    await _dao.updateNameAndLabel(id: agentId, name: name, label: label);
    return await agentById(agentId: agentId);
  });

  /// Pauses the agent [agentId] unless it is paused already, or with a null
  /// [pause] resumes it. Answers the pause that holds now.
  Future<SesoriAgentPause?> setPause({required String agentId, required SesoriAgentPause? pause}) async {
    await _dao.updatePause(
      id: agentId,
      pausedAt: pause?.pausedAt.millisecondsSinceEpoch,
      pauseReason: pause?.reason,
      pausedBy: switch (pause?.pausedBy) {
        SesoriAgentPauser.user => SesoriAgentPauserKind.user,
        SesoriAgentPauser.sesori => SesoriAgentPauserKind.sesori,
        SesoriAgentPauser.self => SesoriAgentPauserKind.self,
        null => null,
      },
    );
    return (await agentById(agentId: agentId))?.pause;
  }

  /// The opening notice the agent [agentId] still waits for; null once it was
  /// sent, for an orchestrator and for an unknown agent.
  Future<SesoriOpeningNotice?> pendingOpeningNotice({required String agentId}) async {
    final kind = (await _dao.getById(id: agentId, includeRetired: false))?.pendingOpeningNotice;
    return kind == null ? null : _openingNoticeOf(kind: kind);
  }

  /// Every agent that still waits for its opening notice.
  Future<List<SesoriAgent>> agentsAwaitingOpeningNotice() async => [
    for (final row in await _dao.listWithPendingOpeningNotice()) _fromRow(row: row),
  ];

  /// Clears the opening notice the agent [agentId] waits for, only while it
  /// is still on [sessionId]: a newer session's notice stays pending.
  Future<void> markOpeningNoticeSent({required String agentId, required String sessionId}) =>
      _dao.clearPendingOpeningNotice(id: agentId, sessionId: sessionId);

  /// When Sesori was told that the agent in [sessionId] can't be reached; null
  /// when it was not, or something has reached the agent since.
  Future<DateTime?> toldUnreachableAt({required String sessionId}) async =>
      switch ((await _dao.getBySession(sessionId: sessionId))?.unreachableToldAt) {
        final toldAt? => DateTime.fromMillisecondsSinceEpoch(toldAt),
        null => null,
      };

  /// Records whether Sesori knows that the agent in [sessionId] can't be
  /// reached.
  Future<void> setToldUnreachable({required String sessionId, required bool told}) => _dao.updateUnreachableToldAt(
    sessionId: sessionId,
    toldAt: told ? _clock.now().millisecondsSinceEpoch : null,
  );

  /// Every profile's orchestrator, by profile id. A profile without one is
  /// absent.
  Future<Map<String, SesoriAgent>> orchestratorsByProfile() async => {
    for (final row in await _dao.listOrchestrators()) row.profileId: _fromRow(row: row),
  };

  /// Stores a new, running roster member of [profileId] on [sessionId]. The
  /// profile and session rows must exist, the session must have no other
  /// member, and a profile has at most one [SesoriAgentRole.orchestrator]. A
  /// new agent waits for its [SesoriOpeningNotice.started] notice.
  Future<SesoriAgent> addAgent({
    required String profileId,
    required SesoriAgentRole role,
    required String name,
    required String? label,
    required String sessionId,
    required String pluginId,
  }) async {
    final agent = await _insertAgent(
      profileId: profileId,
      role: role,
      name: name,
      label: label,
      sessionId: sessionId,
      pluginId: pluginId,
      openingNotice: switch (role) {
        SesoriAgentRole.orchestrator => null,
        SesoriAgentRole.agent => SesoriOpeningNoticeKind.started,
      },
    );
    _rolesBySession[sessionId] = role;
    return agent;
  }

  /// Stores a new, running [SesoriAgentRole.agent] of [profileId] that takes
  /// over the existing session [sessionId], as [addAgent] does, and runs
  /// [alongside] with it in the same transaction, so the session's other
  /// writes commit or fail with the row, and returns what [alongside]
  /// returned. [isPivotSession] answers for the session only once both
  /// committed. The agent waits for its [SesoriOpeningNotice.takenOver]
  /// notice.
  Future<({SesoriAgent agent, T alongside})> adoptSession<T>({
    required String profileId,
    required String name,
    required String? label,
    required String sessionId,
    required String pluginId,
    required Future<T> Function(SesoriAgent agent) alongside,
  }) async {
    final adopted = await _dao.transaction(() async {
      final agent = await _insertAgent(
        profileId: profileId,
        role: SesoriAgentRole.agent,
        name: name,
        label: label,
        sessionId: sessionId,
        pluginId: pluginId,
        openingNotice: SesoriOpeningNoticeKind.takenOver,
      );
      return (agent: agent, alongside: await alongside(agent));
    });
    _rolesBySession[sessionId] = SesoriAgentRole.agent;
    return adopted;
  }

  Future<SesoriAgent> _insertAgent({
    required String profileId,
    required SesoriAgentRole role,
    required String name,
    required String? label,
    required String sessionId,
    required String pluginId,
    required SesoriOpeningNoticeKind? openingNotice,
  }) async {
    final agent = SesoriAgent(
      id: generateRandomHexId(secureRandom: _secureRandom, prefix: "agent-", byteLength: 8),
      profileId: profileId,
      role: role,
      name: name,
      label: label,
      sessionId: sessionId,
      sessionNumber: 1,
      pluginId: pluginId,
      pause: null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true),
      retiredAt: null,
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
        sessionNumber: agent.sessionNumber,
        pluginId: pluginId,
        pausedAt: null,
        pauseReason: null,
        pausedBy: null,
        createdAt: agent.createdAt.millisecondsSinceEpoch,
        pendingOpeningNotice: openingNotice,
        unreachableToldAt: null,
        retiredAt: null,
      ),
    );
    return agent;
  }

  SesoriAgent _fromRow({required SesoriAgentDto row}) => SesoriAgent(
    id: row.id,
    profileId: row.profileId,
    role: _roleOf(kind: row.kind),
    name: row.name,
    label: row.label,
    sessionId: row.sessionId,
    sessionNumber: row.sessionNumber,
    pluginId: row.pluginId,
    // The table holds all three or none.
    pause: switch ((row.pausedAt, row.pauseReason, row.pausedBy)) {
      (final int pausedAt, final String reason, final SesoriAgentPauserKind pausedBy) => SesoriAgentPause(
        pausedAt: DateTime.fromMillisecondsSinceEpoch(pausedAt, isUtc: true),
        reason: reason,
        pausedBy: switch (pausedBy) {
          SesoriAgentPauserKind.user => SesoriAgentPauser.user,
          SesoriAgentPauserKind.sesori => SesoriAgentPauser.sesori,
          SesoriAgentPauserKind.self => SesoriAgentPauser.self,
        },
      ),
      _ => null,
    },
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
    retiredAt: switch (row.retiredAt) {
      final retiredAt? => DateTime.fromMillisecondsSinceEpoch(retiredAt, isUtc: true),
      null => null,
    },
  );

  static SesoriOpeningNotice _openingNoticeOf({required SesoriOpeningNoticeKind kind}) => switch (kind) {
    SesoriOpeningNoticeKind.started => SesoriOpeningNotice.started,
    SesoriOpeningNoticeKind.takenOver => SesoriOpeningNotice.takenOver,
    SesoriOpeningNoticeKind.harnessChanged => SesoriOpeningNotice.harnessChanged,
  };

  static SesoriAgentRole _roleOf({required SesoriAgentKind kind}) => switch (kind) {
    SesoriAgentKind.orchestrator => SesoriAgentRole.orchestrator,
    SesoriAgentKind.agent => SesoriAgentRole.agent,
  };
}
