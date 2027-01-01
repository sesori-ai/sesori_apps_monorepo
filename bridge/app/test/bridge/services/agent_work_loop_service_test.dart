import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/one_off_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/models/one_off_task.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_continuation_record.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/network_reachability_repository.dart";
import "package:sesori_bridge/src/repositories/one_off_task_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_continuation_repository.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/agent_work_loop_service.dart";
import "package:sesori_bridge/src/services/check_in_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_network_reachability.dart";
import "../../helpers/in_memory_bridge_settings_api.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late BridgeSettingsRepository settings;
  late WorkListRepository work;
  late SessionInterruptionRepository interruptions;
  late _Continuations continuations;
  late OneOffTaskRepository oneOffTasks;
  late _Notices notices;
  late FakeNetworkReachability network;
  late AgentWorkLoopService loop;
  late String profileId;
  late SesoriAgent sesori;
  late DateTime now;

  /// Local time, so quiet hours and the daily count follow the clock.
  DateTime at(int minutes) => DateTime(2026, 12, 8, 9).add(Duration(minutes: minutes));

  Future<SesoriAgent> addMember({required String sessionId, required SesoriAgentRole role}) async {
    await insertTestSession(
      db: db,
      sessionId: sessionId,
      backendSessionId: "backend-$sessionId",
      pluginId: "fake",
      projectId: "/scratch",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    return await agents.addAgent(
      profileId: profileId,
      role: role,
      name: sessionId,
      label: null,
      sessionId: sessionId,
      pluginId: "fake",
    );
  }

  Future<WorkItem> addWork({required SesoriAgent agent, String name = "Ship the fix"}) => work.add(
    sessionId: agent.sessionId,
    draft: WorkItemDraft(name: name, summary: null, details: null, subtasks: const [], dutyId: null, inboxItemId: null),
    now: now,
  );

  Future<void> useSettings({CheckInQuietHours? quietHours, int dailyCheckInCap = 24}) => settings.updateCheckIns(
    checkIns: CheckInSettings(cadenceMinutes: 60, quietHours: quietHours, dailyCheckInCap: dailyCheckInCap),
  );

  /// Runs a pass at minute [minutes] and lets its deliveries finish.
  Future<void> passAt(int minutes) async {
    now = at(minutes);
    await loop.runDue();
    await pumpEventQueue();
  }

  /// Runs a pass every minute from [from] through [to].
  Future<void> passesFrom(int from, {required int to}) async {
    for (var minute = from; minute <= to; minute++) {
      await passAt(minute);
    }
  }

  List<String> woken() => [
    for (final sent in notices.sent)
      if (sent.notice.detail is SesoriNoticeContinueWork) sent.sessionId,
  ];

  List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> stalls() => [
    for (final sent in notices.sent)
      if (sent.notice.detail is SesoriNoticeAgentStalled) sent,
  ];

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    now = at(0);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    settings = await loadTestBridgeSettings(config: null);
    addTearDown(settings.dispose);
    await useSettings();
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
    continuations = _Continuations();
    oneOffTasks = OneOffTaskRepository(dao: OneOffTaskDao(database: db));
    notices = _Notices();
    network = FakeNetworkReachability();
    final clock = Clock(() => now);
    loop = AgentWorkLoopService(
      profiles: profiles,
      agents: agents,
      work: work,
      interruptions: interruptions,
      continuations: continuations,
      oneOffTasks: oneOffTasks,
      checkIns: CheckInService(
        profiles: profiles,
        agents: agents,
        work: work,
        settings: settings,
        notices: notices,
        clock: clock,
      ),
      notices: notices,
      network: NetworkReachabilityRepository(api: network),
      clock: clock,
    );
    profileId = (await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null)).id;
    sesori = await addMember(sessionId: "sesori", role: SesoriAgentRole.orchestrator);
  });

  test("wakes an agent idle with open items after its turn, once it was idle for the grace", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    final open = await addWork(agent: seo, name: "Audit pricing");
    final blocked = await addWork(agent: seo, name: "Set up analytics");
    await work.put(
      sessionId: seo.sessionId,
      item: blocked.copyWith(
        state: WorkItemState.blocked(
          block: WorkBlock(reason: "Needs a key", blockedAt: now, until: const WorkUnblock.sesoriDecides()),
        ),
      ),
    );

    await passesFrom(0, to: 9);
    expect(woken(), isEmpty);

    await passAt(10);
    expect(woken(), ["seo"]);
    final sent = notices.sent.single;
    expect(sent.timing, SessionNoticeTiming.afterTurn);
    expect(sent.notice.summary, "Sesori woke seo to continue its open work:\n- Audit pricing");
    expect(sent.notice.guidance, contains("open and not blocked: “Audit pricing” (id: ${open.id}). Continue"));
    expect(sent.notice.guidance, contains("block_work_item"));
    expect(
      sent.notice.detail,
      SesoriNotice.continueWork(
        agentId: seo.id,
        agentName: "seo",
        items: [SesoriWorkItemRef(id: open.id, name: "Audit pricing")],
      ),
    );
  });

  test("a one-off task it waits for doesn't hold up an agent's open work, and the wake names it", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    await addWork(agent: seo);
    await insertTestSession(
      db: db,
      sessionId: "task",
      backendSessionId: "backend-task",
      pluginId: "fake",
      projectId: "/scratch",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    await oneOffTasks.add(
      task: OneOffTask(sessionId: "task", agentId: seo.id, name: "Check it", createdAt: now),
    );

    await passesFrom(0, to: 10);
    expect(woken(), ["seo"]);
    expect(
      notices.sent.single.notice.guidance,
      contains("still wait for the answer of your one-off task “Check it”. Don't start it again."),
    );

    await oneOffTasks.markReported(sessionId: "task", at: now);
    await passesFrom(11, to: 21);
    expect(woken(), ["seo", "seo"]);
    expect(notices.sent.last.notice.guidance, isNot(contains("one-off task")));
  });

  test("never wakes an agent whose items are all blocked or completed, nor the orchestrator", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    final blocked = await addWork(agent: seo);
    await work.put(
      sessionId: seo.sessionId,
      item: blocked.copyWith(
        state: WorkItemState.blocked(
          block: WorkBlock(reason: "Needs a key", blockedAt: now, until: const WorkUnblock.sesoriDecides()),
        ),
      ),
    );
    final done = await addWork(agent: seo);
    await work.put(
      sessionId: seo.sessionId,
      item: done.copyWith(
        state: WorkItemState.completed(completion: WorkCompletion(completedAt: now, note: null)),
      ),
    );
    await addWork(agent: sesori);

    await passesFrom(0, to: 30);

    expect(notices.sent, isEmpty);
  });

  test("skips paused, running and model-limited agents until that ends", () async {
    final paused = await addMember(sessionId: "paused", role: SesoriAgentRole.agent);
    final running = await addMember(sessionId: "running", role: SesoriAgentRole.agent);
    final resetKnown = await addMember(sessionId: "reset-known", role: SesoriAgentRole.agent);
    final recheck = await addMember(sessionId: "recheck", role: SesoriAgentRole.agent);
    final resetUnknown = await addMember(sessionId: "reset-unknown", role: SesoriAgentRole.agent);
    for (final agent in [paused, running, resetKnown, recheck, resetUnknown]) {
      await addWork(agent: agent);
    }
    await agents.setPause(
      agentId: paused.id,
      pause: SesoriAgentPause(pausedAt: now, reason: "Waiting on the user", pausedBy: SesoriAgentPauser.self),
    );
    await interruptions.markRunning(sessionId: running.sessionId, at: now);
    continuations.outcomes[resetKnown.sessionId] = SessionContinuationOutcome.resetKnown(
      errorMessageId: "error-1",
      observedAt: now,
      resetAt: at(20),
      heldUntil: null,
    );
    continuations.outcomes[recheck.sessionId] = SessionContinuationOutcome.paused(
      errorMessageId: "error-2",
      observedAt: now,
      resetAt: at(5),
      reason: AutoContinuationPauseReason.busy,
      recheckAt: at(25),
    );
    continuations.outcomes[resetUnknown.sessionId] = SessionContinuationOutcome.resetUnknown(
      errorMessageId: "error-3",
      observedAt: now,
    );

    await passesFrom(0, to: 19);
    expect(woken(), isEmpty);

    // Idle counts from the first pass after each wait ended.
    await agents.setPause(agentId: paused.id, pause: null);
    await interruptions.clearRunning(sessionId: running.sessionId);
    await passesFrom(20, to: 30);
    expect(woken(), unorderedEquals(["paused", "running", "reset-known"]));

    await passesFrom(31, to: 35);
    expect(woken(), hasLength(4));
    expect(woken().last, "recheck");
    expect(woken(), isNot(contains("reset-unknown")));
  });

  test("after a restart, an agent whose leftover turn is converted is woken once idle for the grace", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    await addWork(agent: seo);
    // A running row the earlier bridge run left behind.
    await interruptions.markRunning(sessionId: seo.sessionId, at: at(-30));

    await passesFrom(0, to: 15);
    expect(woken(), isEmpty);

    final leftover = (await interruptions.readLeftovers(pluginId: "fake", startedBefore: at(0))).single;
    expect(await interruptions.convertLeftover(leftover: leftover, afterMessageId: null), isFalse);
    await passesFrom(16, to: 25);
    expect(woken(), isEmpty);
    await passAt(26);
    expect(woken(), ["seo"]);
  });

  test("quiet hours and the daily cap hold wakes; there is no per-agent wait", () async {
    for (final sessionId in ["seo", "billing"]) {
      await addWork(
        agent: await addMember(sessionId: sessionId, role: SesoriAgentRole.agent),
      );
    }
    await useSettings(
      quietHours: const CheckInQuietHours(startMinute: 8 * 60, endMinute: 9 * 60 + 30),
      dailyCheckInCap: 1,
    );

    await passesFrom(0, to: 29);
    expect(woken(), isEmpty);

    await passesFrom(30, to: 45);
    expect(woken(), hasLength(1));

    // With room in the cap again, the woken agent is woken again after only
    // the grace, well within the 60-minute check-in cadence.
    await useSettings(dailyCheckInCap: 24);
    final first = woken().single;
    await passesFrom(46, to: 70);
    expect(woken().where((sessionId) => sessionId == first), hasLength(2));
  });

  test("an agent paused while its wake waited gets nothing, and the wake uses no cap", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    await addWork(agent: seo);
    final billing = await addMember(sessionId: "billing", role: SesoriAgentRole.agent);
    await useSettings(dailyCheckInCap: 1);
    notices.beforeBuild = (sessionId) async {
      if (sessionId != seo.sessionId) return;
      notices.beforeBuild = null;
      await agents.setPause(
        agentId: seo.id,
        pause: SesoriAgentPause(pausedAt: now, reason: "Paused itself", pausedBy: SesoriAgentPauser.self),
      );
    };

    await passesFrom(0, to: 10);
    expect(notices.sent, isEmpty);

    await addWork(agent: billing);
    await passesFrom(11, to: 21);
    expect(woken(), ["billing"]);
  });

  test("stops after two wakes without progress, tells Sesori once, and starts again when the list changes", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    final item = await addWork(agent: seo, name: "Audit pricing");

    await passesFrom(0, to: 60);
    expect(woken(), ["seo", "seo"]);
    final stall = stalls().single;
    expect(stall.sessionId, "sesori");
    expect(stall.timing, SessionNoticeTiming.afterTurn);
    expect(stall.notice.summary, "seo made no progress on its open work");
    expect(stall.notice.guidance, contains("“Audit pricing” (id: ${item.id})"));
    expect(
      stall.notice.detail,
      SesoriNotice.agentStalled(
        agentId: seo.id,
        agentName: "seo",
        items: [SesoriWorkItemRef(id: item.id, name: "Audit pricing")],
      ),
    );

    // Any change to the list starts the count over.
    await work.put(
      sessionId: seo.sessionId,
      item: item.copyWith(details: "Check the EU prices too", updatedAt: at(61)),
    );
    await passesFrom(61, to: 120);
    expect(woken(), hasLength(4));
    expect(stalls(), hasLength(2));
  });

  test(
    "offline, wakes without progress raise no stall notice: the agent gets one more wake, then Sesori hears",
    () async {
      final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
      await addWork(agent: seo);
      network.online = false;

      await passesFrom(0, to: 32);
      expect(woken(), ["seo", "seo"]);
      expect(stalls(), isEmpty);
      expect(network.checks, 1, reason: "checked only once the wakes made no progress");

      network.online = true;
      await passesFrom(33, to: 60);
      expect(woken(), ["seo", "seo", "seo"]);
      expect(stalls(), hasLength(1));
    },
  );

  test("a wake that fails to send gives its turn back to the daily cap", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    await addWork(agent: seo);
    await useSettings(dailyCheckInCap: 1);
    notices.failing.add(seo.sessionId);

    await passesFrom(0, to: 10);
    expect(notices.started, ["seo"]);
    expect(woken(), isEmpty);

    final billing = await addMember(sessionId: "billing", role: SesoriAgentRole.agent);
    await addWork(agent: billing);
    await passesFrom(11, to: 21);
    expect(woken(), ["billing"]);
  });

  test("an agent has at most one wake waiting to be sent", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    await addWork(agent: seo);
    final ready = Completer<void>();
    notices.beforeBuild = (sessionId) => ready.future;

    await passesFrom(0, to: 60);
    expect(notices.started, ["seo"]);

    ready.complete();
    await passAt(61);
    expect(woken(), ["seo"]);
    await passesFrom(62, to: 72);
    expect(woken(), ["seo", "seo"]);
  });

  test("a stall notice that fails to reach Sesori is tried again one grace later", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    await addWork(agent: seo);
    notices.failing.add(sesori.sessionId);

    await passesFrom(0, to: 32);
    expect(woken(), ["seo", "seo"]);
    expect(notices.started.where((sessionId) => sessionId == "sesori"), hasLength(1));
    expect(stalls(), isEmpty);

    notices.failing.clear();
    await passesFrom(33, to: 41);
    expect(stalls(), isEmpty);
    await passAt(42);
    expect(stalls(), hasLength(1));
    await passesFrom(43, to: 80);
    expect(stalls(), hasLength(1));
    expect(woken(), hasLength(2));
  });

  test("a wake held until the agent hits a model limit is not sent", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    await addWork(agent: seo);
    final ready = Completer<void>();
    notices.beforeBuild = (sessionId) => ready.future;

    await passesFrom(0, to: 10);
    continuations.outcomes[seo.sessionId] = SessionContinuationOutcome.resetKnown(
      errorMessageId: "error-1",
      observedAt: now,
      resetAt: at(120),
      heldUntil: null,
    );
    ready.complete();
    await pumpEventQueue();

    expect(notices.started, ["seo"]);
    expect(woken(), isEmpty);
  });

  test("a stall notice is not sent once the agent's list moved or it left the profile while it waited", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    final item = await addWork(agent: seo);
    final billing = await addMember(sessionId: "billing", role: SesoriAgentRole.agent);
    await addWork(agent: billing);
    final ready = Completer<void>();
    notices.beforeBuild = (sessionId) => sessionId == sesori.sessionId ? ready.future : Future<void>.value();

    await passesFrom(0, to: 32);
    expect(notices.started.where((sessionId) => sessionId == "sesori"), hasLength(2));
    await work.put(
      sessionId: seo.sessionId,
      item: item.copyWith(
        state: WorkItemState.completed(completion: WorkCompletion(completedAt: now, note: null)),
        updatedAt: now,
      ),
    );
    final other = await loadTestSesoriProfiles(database: db).then(
      (profiles) => profiles.createProfile(name: "B", orchestratorPluginId: "fake", orchestratorAccountId: null),
    );
    await agents.moveToProfile(agentId: billing.id, toProfileId: other.id);
    ready.complete();
    await pumpEventQueue();

    expect(stalls(), isEmpty);
  });

  test("one wake with progress after it keeps the agent going", () async {
    final seo = await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    final item = await addWork(agent: seo);

    await passesFrom(0, to: 10);
    expect(woken(), hasLength(1));
    await addWork(agent: seo, name: "Follow-up");
    await passesFrom(11, to: 21);
    expect(woken(), hasLength(2));
    await work.put(
      sessionId: seo.sessionId,
      item: item.copyWith(name: "Ship the fix today", updatedAt: at(22)),
    );
    await passesFrom(22, to: 45);

    expect(woken(), hasLength(4));
    expect(stalls(), isEmpty);
  });
}

class _Continuations() implements SessionContinuationRepository {
  final Map<String, SessionContinuationOutcome> outcomes = {};

  @override
  Future<SessionContinuationRecord> read({required String sessionId}) async => SessionContinuationRecord(
    sessionId: sessionId,
    enabled: false,
    outcome: outcomes[sessionId] ?? const SessionContinuationOutcome.none(),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  Future<void> Function(String sessionId)? beforeBuild;

  /// The sessions whose sends fail after their notice was built.
  final Set<String> failing = {};

  /// Every delivery started, by session id.
  final List<String> started = [];

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    started.add(sessionId);
    await beforeBuild?.call(sessionId);
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    if (failing.contains(sessionId)) return SessionNoticeOutcome.dropped;
    sent.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
