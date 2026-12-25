import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_agent_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_profile_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sqlite3/sqlite3.dart" show SqliteException;
import "package:test/test.dart";

import "../../helpers/test_database.dart";

Matcher _violates(String constraint) =>
    throwsA(isA<SqliteException>().having((error) => error.message, "message", contains(constraint)));

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late String mainId;
  late String workId;
  // A local time with microseconds, which the database keeps as UTC milliseconds.
  final now = DateTime(2026, 12, 8, 9, 0, 0, 123, 456);
  final stored = DateTime.fromMillisecondsSinceEpoch(now.millisecondsSinceEpoch, isUtc: true);

  Future<SesoriAgentRepository> load() => SesoriAgentRepository.load(
    dao: SesoriAgentDao(database: db),
    clock: Clock.fixed(now),
  );

  Future<void> insertSession({required String sessionId}) => insertTestSession(
    db: db,
    sessionId: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "claude",
    projectId: "/repo",
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    agent: null,
    agentModel: null,
  );

  Future<SesoriAgent> add({
    required String profileId,
    required SesoriAgentRole role,
    required String sessionId,
  }) => agents.addAgent(
    profileId: profileId,
    role: role,
    name: "Fixture ${role.name}",
    label: null,
    sessionId: sessionId,
    pluginId: "claude",
  );

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await SesoriProfileRepository.load(
      dao: SesoriProfileDao(database: db),
      clock: Clock.fixed(now),
    );
    mainId = (await profiles.createProfile(
      name: "Main",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    )).id;
    workId = (await profiles.createProfile(
      name: "Work",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    )).id;
    for (final sessionId in ["s1", "s2", "s3", "s4"]) {
      await insertSession(sessionId: sessionId);
    }
    agents = await load();
  });

  test("knows the pivot sessions and their roles at once, after a reload, and until forgotten", () async {
    expect(agents.isPivotSession(sessionId: "s1"), isFalse);

    await add(profileId: mainId, role: SesoriAgentRole.orchestrator, sessionId: "s1");
    await add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s2");

    expect(agents.isPivotSession(sessionId: "s1"), isTrue);
    expect(agents.isPivotSession(sessionId: "s2"), isTrue);
    expect(agents.isPivotSession(sessionId: "s3"), isFalse);
    expect(agents.roleOfSession(sessionId: "s2"), SesoriAgentRole.agent);
    final reloaded = await load();
    expect(reloaded.isPivotSession(sessionId: "s1"), isTrue);
    expect(reloaded.isPivotSession(sessionId: "s3"), isFalse);
    expect(reloaded.roleOfSession(sessionId: "s1"), SesoriAgentRole.orchestrator);
    expect(reloaded.roleOfSession(sessionId: "s3"), isNull);
  });

  test("knows a retired agent's session at once and after a reload", () async {
    final agent = await add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s2");
    expect(agents.isRetiredPivotSession(sessionId: "s2"), isFalse);
    await agents.retire(agentId: agent.id);
    expect(agents.isRetiredPivotSession(sessionId: "s2"), isTrue);
    expect(agents.isPivotSession(sessionId: "s2"), isTrue);
    expect((await load()).isRetiredPivotSession(sessionId: "s2"), isTrue);
  });

  test("looks up the role, profile and pause of a session", () async {
    final added = await agents.addAgent(
      profileId: workId,
      role: SesoriAgentRole.agent,
      name: "Reviewer",
      label: "PRs",
      sessionId: "s2",
      pluginId: "codex",
    );

    final found = await agents.agentForSession(sessionId: "s2");
    expect(found?.id, added.id);
    expect(found?.role, SesoriAgentRole.agent);
    expect(found?.profileId, workId);
    expect((found?.name, found?.label, found?.pluginId), ("Reviewer", "PRs", "codex"));
    expect(found?.pause, isNull);
    expect((added.createdAt, found?.createdAt), (stored, stored));
    expect(await agents.agentForSession(sessionId: "s3"), isNull);

    await db.customStatement(
      "UPDATE sesori_agents SET paused_at = ?, pause_reason = ?, paused_by = ? WHERE id = ?",
      [now.millisecondsSinceEpoch, "Waiting on CI", "sesori", added.id],
    );
    final paused = await agents.agentForSession(sessionId: "s2");
    expect(
      (paused?.pause?.pausedAt, paused?.pause?.reason, paused?.pause?.pausedBy),
      (stored, "Waiting on CI", SesoriAgentPauser.sesori),
    );
  });

  test("a pause never replaces another, and answers the one that holds", () async {
    final added = await agents.addAgent(
      profileId: workId,
      role: SesoriAgentRole.agent,
      name: "Reviewer",
      label: null,
      sessionId: "s2",
      pluginId: "codex",
    );
    final first = SesoriAgentPause(pausedAt: stored, reason: "Paused from the app", pausedBy: SesoriAgentPauser.user);

    final held = isA<SesoriAgentPause>()
        .having((pause) => pause.reason, "reason", "Paused from the app")
        .having((pause) => pause.pausedBy, "pausedBy", SesoriAgentPauser.user);
    expect(await agents.setPause(agentId: added.id, pause: first), held);
    expect(
      await agents.setPause(
        agentId: added.id,
        pause: SesoriAgentPause(pausedAt: stored, reason: "Later", pausedBy: SesoriAgentPauser.sesori),
      ),
      held,
    );
    expect(await agents.setPause(agentId: added.id, pause: null), isNull);
  });

  test("a profile has at most one orchestrator, and each session at most one member", () async {
    await add(profileId: mainId, role: SesoriAgentRole.orchestrator, sessionId: "s1");

    await expectLater(
      add(profileId: mainId, role: SesoriAgentRole.orchestrator, sessionId: "s2"),
      _violates("UNIQUE constraint failed: sesori_agents.profile_id"),
    );
    expect(agents.isPivotSession(sessionId: "s2"), isFalse);

    await add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s2");
    await add(profileId: workId, role: SesoriAgentRole.orchestrator, sessionId: "s3");
    await expectLater(
      add(profileId: workId, role: SesoriAgentRole.agent, sessionId: "s1"),
      _violates("UNIQUE constraint failed: sesori_agents.session_id"),
    );
  });

  test("a pause needs both its time and its reason", () async {
    final added = await add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s2");

    await expectLater(
      db.customStatement("UPDATE sesori_agents SET paused_at = 1 WHERE id = ?", [added.id]),
      _violates("CHECK constraint failed"),
    );
  });

  test("announces an added, renamed, paused and retired agent", () async {
    var changes = 0;
    final subscription = agents.rosterChanges.listen((_) => changes++);
    addTearDown(subscription.cancel);

    Future<void> expectAnnounced(Future<Object?> Function() change) async {
      changes = 0;
      await change();
      await pumpEventQueue();
      expect(changes, 1);
    }

    await expectAnnounced(() => add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s1"));
    final id = (await agents.membersOfProfile(profileId: mainId)).single.id;
    await expectAnnounced(
      () => agents.updateNameAndLabel(agentId: id, name: "Search", label: null, beforeWrite: () async {}),
    );
    await expectAnnounced(
      () => agents.setPause(
        agentId: id,
        pause: SesoriAgentPause(pausedAt: now, reason: "later", pausedBy: SesoriAgentPauser.user),
      ),
    );
    await expectAnnounced(() async => await agents.retire(agentId: id));
  });

  test("announces nothing when a reached agent was never told unreachable", () async {
    await add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s1");
    var changes = 0;
    final subscription = agents.rosterChanges.listen((_) => changes++);
    addTearDown(subscription.cancel);

    await agents.setToldUnreachable(sessionId: "s1", told: false);
    await pumpEventQueue();
    expect(changes, 0);

    await agents.setToldUnreachable(sessionId: "s1", told: true);
    await agents.setToldUnreachable(sessionId: "s1", told: false);
    await pumpEventQueue();
    expect(changes, 2);
  });

  test("a member goes with its session and with its profile", () async {
    await add(profileId: mainId, role: SesoriAgentRole.orchestrator, sessionId: "s1");
    await add(profileId: workId, role: SesoriAgentRole.orchestrator, sessionId: "s3");
    await add(profileId: workId, role: SesoriAgentRole.agent, sessionId: "s4");

    await db.customStatement("DELETE FROM sessions_table WHERE session_id = ?", ["s1"]);
    await db.customStatement("DELETE FROM sesori_profiles WHERE id = ?", [workId]);

    final remaining = await db.select(db.sesoriAgentsTable).get();
    expect(remaining, isEmpty);
  });

  test("forgets the role of a member whose session or profile is deleted, also from outside Sesori", () async {
    await add(profileId: mainId, role: SesoriAgentRole.orchestrator, sessionId: "s1");
    await add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s2");
    await add(profileId: workId, role: SesoriAgentRole.orchestrator, sessionId: "s3");

    // As when the harness reports the session deleted.
    await db.sessionDao.deleteSession(sessionId: "s2");
    await pumpEventQueue();
    expect(agents.isPivotSession(sessionId: "s2"), isFalse);
    expect(agents.roleOfSession(sessionId: "s2"), isNull);

    await (db.delete(db.sesoriProfilesTable)..where((row) => row.id.equals(workId))).go();
    await pumpEventQueue();
    expect(agents.isPivotSession(sessionId: "s3"), isFalse);
    expect(agents.isPivotSession(sessionId: "s1"), isTrue);
  });

  test("records each new agent's opening notice until it is sent; an orchestrator has none", () async {
    final orchestrator = await add(profileId: mainId, role: SesoriAgentRole.orchestrator, sessionId: "s1");
    final started = await add(profileId: mainId, role: SesoriAgentRole.agent, sessionId: "s2");
    final (agent: takenOver, alongside: _) = await agents.adoptSession(
      profileId: mainId,
      name: "Docs",
      label: null,
      sessionId: "s3",
      pluginId: "claude",
      alongside: (_) async {},
    );

    expect(await agents.pendingOpeningNotice(agentId: orchestrator.id), isNull);
    expect(await agents.pendingOpeningNotice(agentId: started.id), SesoriOpeningNotice.started);
    expect(await agents.pendingOpeningNotice(agentId: takenOver.id), SesoriOpeningNotice.takenOver);
    expect(
      [for (final agent in await agents.agentsAwaitingOpeningNotice()) agent.id],
      unorderedEquals([
        started.id,
        takenOver.id,
      ]),
    );

    // A notice sent to a session the agent left keeps its current one pending.
    await agents.markOpeningNoticeSent(agentId: started.id, sessionId: takenOver.sessionId);
    expect(await agents.pendingOpeningNotice(agentId: started.id), SesoriOpeningNotice.started);

    await agents.markOpeningNoticeSent(agentId: started.id, sessionId: started.sessionId);
    expect(await agents.pendingOpeningNotice(agentId: started.id), isNull);
    expect([for (final agent in await agents.agentsAwaitingOpeningNotice()) agent.id], [takenOver.id]);
  });
}
