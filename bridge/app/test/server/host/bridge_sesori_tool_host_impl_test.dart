import "dart:async";

import "dart:math";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/agent_approval_repository.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_tool_group_ids.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_tool_record_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/server/host/bridge_sesori_tool_host_impl.dart";
import "package:sesori_bridge/src/server/host/bridge_sesori_tool_store_impl.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/tool_group_approval_service.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/fakes/wake_up_command_fakes.dart";
import "../../helpers/in_memory_bridge_settings_api.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

const _monitor = SesoriToolGroupId("pr_monitor");
const _other = SesoriToolGroupId("other");

void main() {
  late AppDatabase db;
  late SessionRepository sessions;
  late BridgeSettingsRepository settings;
  late _Notices notices;
  late AgentApprovalRepository approvals;
  late SesoriAgentRepository agents;

  BridgeSesoriToolHostImpl hostFor({required SesoriToolGroupId groupId}) => BridgeSesoriToolHostImpl(
    groupId: groupId,
    store: BridgeSesoriToolStoreImpl(
      groupId: groupId,
      records: SesoriToolRecordRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: const Clock(),
      ),
    ),
    notices: notices,
    sessions: sessions,
    settings: settings,
    approvals: ToolGroupApprovalService(
      approvals: approvals,
      sessions: sessions,
      autoApproval: FakeAutoApproval(),
      agents: agents,
    ),
    agents: agents,
  );

  Future<void> insertSession({required String sessionId, required String? worktreePath}) => insertTestSession(
    db: db,
    sessionId: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "fake",
    projectId: "/repo",
    isDedicated: worktreePath != null,
    createdAt: 1,
    worktreePath: worktreePath,
    baseBranch: null,
    baseCommit: null,
    agent: null,
    agentModel: null,
  );

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    sessions = singlePluginSessionRepository(
      plugin: FakeBridgePlugin(),
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
    );
    settings = BridgeSettingsRepository(defaultEditorApi: null, api: InMemoryBridgeSettingsApi(config: "{}"));
    await settings.loadSettings();
    addTearDown(settings.dispose);
    notices = _Notices();
    approvals = AgentApprovalRepository(random: Random(1));
    addTearDown(approvals.dispose);
    agents = await loadTestSesoriAgents(database: db);
    await insertSession(sessionId: "root", worktreePath: null);
  });

  group("deliverNotice", () {
    test("hands the notice and its claim to the session's delivery", () async {
      final host = hostFor(groupId: _monitor);
      var claims = 0;

      final outcome = await host.deliverNotice(
        sessionId: "root",
        summary: "PR monitor: a/b#1 — CI failing",
        guidance: "The report.",
        failed: false,
        waitingAs: "a/b#1 (PR report)",
        timing: SesoriToolNoticeTiming.derived,
        claim: () async {
          claims++;
          await host.store.putSessionRecord(sessionId: "root", key: "a/b#1", value: {"reported": true});
          return true;
        },
      );

      expect(outcome, SesoriToolNoticeOutcome.sent);
      expect(claims, 1);
      final sent = notices.delivered.single;
      expect(sent.sessionId, "root");
      expect(sent.timing, SessionNoticeTiming.derived);
      expect(sent.notice.summary, "PR monitor: a/b#1 — CI failing");
      expect(sent.notice.guidance, "The report.");
      expect((sent.notice.reference, sent.notice.detail), (null, null));
      expect(
        sent.notice,
        isA<NamedSessionNotice>().having((notice) => notice.waitingAs, "name", "a/b#1 (PR report)"),
      );
      expect(await host.store.getSessionRecord(sessionId: "root", key: "a/b#1"), {"reported": true});
    });

    test("a lost claim sends nothing", () async {
      final outcome = await hostFor(groupId: _monitor).deliverNotice(
        sessionId: "root",
        summary: "s",
        guidance: "g",
        failed: false,
        waitingAs: null,
        timing: SesoriToolNoticeTiming.afterTurn,
        claim: () async => false,
      );

      expect(outcome, SesoriToolNoticeOutcome.claimLost);
      expect(notices.delivered, isEmpty);
    });

    test("reports a skipped and a dropped delivery as such", () async {
      final host = hostFor(groupId: _monitor);
      for (final (delivered, expected) in [
        (SessionNoticeOutcome.skippedInactive, SesoriToolNoticeOutcome.skippedInactive),
        (SessionNoticeOutcome.dropped, SesoriToolNoticeOutcome.dropped),
      ]) {
        notices.forced = delivered;
        expect(
          await host.deliverNotice(
            sessionId: "root",
            summary: "s",
            guidance: "g",
            failed: true,
            waitingAs: null,
            timing: SesoriToolNoticeTiming.afterTurn,
            claim: null,
          ),
          expected,
        );
      }
      expect(notices.timings, everyElement(SessionNoticeTiming.afterTurn));
    });
  });

  test("sessions resolves each stored session's root, folder and archive state", () async {
    await insertSession(sessionId: "child", worktreePath: "/worktrees/child");
    await db.customStatement("UPDATE sessions_table SET parent_session_id = 'root' WHERE session_id = 'child'");
    await insertSession(sessionId: "archived", worktreePath: null);
    await db.customStatement("UPDATE sessions_table SET archived_at = 300 WHERE session_id = 'archived'");

    final found = await hostFor(groupId: _monitor).sessions(sessionIds: {"root", "child", "archived", "gone"});

    expect(found.keys, unorderedEquals(["root", "child", "archived"]));
    expect(found["root"]?.rootSessionId, "root");
    expect(found["root"]?.workingDirectory, "/repo");
    expect(found["root"]?.ended, isFalse);
    expect(found["child"]?.rootSessionId, "root");
    expect(found["child"]?.workingDirectory, "/worktrees/child");
    expect(found["archived"]?.ended, isTrue);
  });

  test("sessions reports a retired agent's session as ended", () async {
    await insertSession(sessionId: "agent", worktreePath: null);
    final profile = await (await loadTestSesoriProfiles(
      database: db,
    )).createProfile(name: "Work", orchestratorPluginId: "fake", orchestratorAccountId: null);
    final agent = await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.agent,
      name: "Reviewer",
      label: null,
      sessionId: "agent",
      pluginId: "fake",
    );
    final host = hostFor(groupId: _monitor);
    expect((await host.sessions(sessionIds: {"agent"}))["agent"]?.ended, isFalse);

    await agents.retire(agentId: agent.id);

    expect((await host.sessions(sessionIds: {"agent"}))["agent"]?.ended, isTrue);
  });

  test("serves every session while the group's toggle and the master switch are on", () async {
    final host = hostFor(groupId: _monitor);
    final changes = <bool>[];
    final subscription = host.enabledChanges.listen(changes.add);
    addTearDown(subscription.cancel);
    expect(host.serves(sessionId: "root"), isTrue);

    await settings.updateToolGroup(id: _other, enabled: false);
    await settings.updateToolGroup(id: _monitor, enabled: false);
    expect(host.serves(sessionId: "root"), isFalse);
    await settings.updateToolGroup(id: _monitor, enabled: true);
    await settings.updateAgentTools(enabled: false);
    expect(host.serves(sessionId: "root"), isFalse);
    await pumpEventQueue();

    expect(changes, [false, true, false], reason: "the other group's toggle is not this group's change");
  });

  test("serves Sesori's own session a pivot group whatever the toggles say", () async {
    await insertSession(sessionId: "orchestrator", worktreePath: null);
    final profile = await (await loadTestSesoriProfiles(
      database: db,
    )).createProfile(name: "Work", orchestratorPluginId: "fake", orchestratorAccountId: null);
    await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: "orchestrator",
      pluginId: "fake",
    );
    await settings.updateAgentTools(enabled: false);

    expect(hostFor(groupId: SesoriToolGroupIds.prMonitor).serves(sessionId: "orchestrator"), isTrue);
    expect(hostFor(groupId: SesoriToolGroupIds.prMonitor).serves(sessionId: "root"), isFalse);
    expect(hostFor(groupId: SesoriToolGroupIds.tasks).serves(sessionId: "orchestrator"), isFalse);
  });

  test("each group's store sees only its own records", () async {
    final monitor = hostFor(groupId: _monitor);
    final other = hostFor(groupId: _other);

    await monitor.store.putSessionRecord(sessionId: "root", key: "k", value: {"group": "monitor"});
    await monitor.store.putRecord(key: "config", value: {"group": "monitor"});
    await other.store.putRecord(key: "config", value: {"group": "other"});

    expect(await other.store.getSessionRecord(sessionId: "root", key: "k"), isNull);
    expect(await other.store.listSessionRecords(), isEmpty);
    expect(await monitor.store.listRecordsOfSession(sessionId: "root"), {
      "k": {"group": "monitor"},
    });
    expect(await monitor.store.getRecord(key: "config"), {"group": "monitor"});
    expect(await other.store.listRecords(), {
      "config": {"group": "other"},
    });
    expect(await other.store.deleteSessionRecord(sessionId: "root", key: "k"), isFalse);
    expect(await monitor.store.deleteSessionRecord(sessionId: "root", key: "k"), isTrue);
    expect(await monitor.store.deleteRecord(key: "config"), isTrue);
  });
}

/// Runs the build as the real delivery does right before its send, unless
/// [forced] says the delivery ended before that.
class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> delivered = [];
  final List<SessionNoticeTiming> timings = [];
  SessionNoticeOutcome? forced;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    timings.add(timing);
    if (forced case final outcome?) return outcome;
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
