import "dart:async";

import "package:drift/drift.dart" show Value;
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/work_item.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/restart_notice_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        BridgePluginApi,
        PluginRestartImpact,
        PluginRestartStops,
        PluginRunningCommand,
        RestartImpactPluginApi,
        SubAgentResumePluginApi;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late WorkListRepository work;
  late _Notices notices;
  late RecordingInterruptionMutations mutations;
  late RestartNoticeService service;
  late RestartNoticeService Function(BridgePluginApi plugin) serviceOn;
  late String profileId;
  late SesoriAgent sesori;

  Future<SesoriAgent> addMember({
    required String sessionId,
    required SesoriAgentRole role,
    String pluginId = "fake",
  }) async {
    await insertTestSession(
      db: db,
      sessionId: sessionId,
      backendSessionId: "backend-$sessionId",
      pluginId: pluginId,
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
      pluginId: pluginId,
    );
  }

  Future<WorkItem> addWork({required SesoriAgent agent}) => work.add(
    sessionId: agent.sessionId,
    draft: const WorkItemDraft(
      name: "Ship the fix",
      summary: null,
      details: null,
      subtasks: [],
      dutyId: null,
      inboxItemId: null,
    ),
    now: DateTime.utc(2026, 12, 11),
  );

  Future<void> notify({required Set<String> cutOff, String pluginId = "fake"}) async {
    await service.notify(pluginId: pluginId, cutOffSessionIds: cutOff);
    await pumpEventQueue();
  }

  List<String> told() => [for (final sent in notices.sent) sent.sessionId];

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    work = WorkListRepository(dao: SesoriToolRecordDao(database: db));
    notices = _Notices();
    mutations = RecordingInterruptionMutations();
    serviceOn = (plugin) => RestartNoticeService(
      profiles: profiles,
      agents: agents,
      work: work,
      sessions: singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      ),
      interruptions: SessionInterruptionRepository(dao: SessionInterruptionDao(database: db)),
      notices: notices,
      mutations: mutations,
    );
    service = serviceOn(FakeBridgePlugin());
    profileId = (await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null)).id;
    sesori = await addMember(sessionId: "sesori", role: SesoriAgentRole.orchestrator);
  });

  test("leaves idle members without open work alone", () async {
    await addMember(sessionId: "idle", role: SesoriAgentRole.agent);

    await notify(cutOff: const {});

    expect(told(), isEmpty);
  });

  Future<void> addSubAgent({required String id, required String parent, required String? title}) async {
    await recordSessionBinding(
      database: db,
      sessionId: id,
      backendSessionId: "backend-$id",
      pluginId: "fake",
      projectId: "/scratch",
      parentSessionId: parent,
    );
    await (db.update(db.sessionTable)..where((row) => row.sessionId.equals(id))).write(
      SessionTableCompanion(catalogTitle: Value(title)),
    );
  }

  test("tells an idle member which of its own sub-agents the restart cut off and how to resume them", () async {
    service = serviceOn(_ResumingPlugin());
    await addMember(sessionId: "other", role: SesoriAgentRole.agent);
    await addSubAgent(id: "child", parent: "sesori", title: "Fix the\nlogin test");
    await addSubAgent(id: "untitled", parent: "sesori", title: null);
    await addSubAgent(id: "finished", parent: "sesori", title: "Finished before");
    await addSubAgent(id: "grandchild", parent: "child", title: "Started by the child");
    await addSubAgent(id: "elsewhere", parent: "other", title: "Of another agent");

    await notify(cutOff: const {"child", "untitled", "grandchild", "elsewhere"});

    final byId = {for (final sent in notices.sent) sent.sessionId: sent.notice.guidance};
    expect(byId, {
      "sesori":
          "${RestartNoticeService.guidance}\n\nSub-agents the restart stopped:\n"
          '- "Fix the login test": resume backend-child.\n'
          "- Unnamed sub-agent: resume backend-untitled.",
      "other":
          "${RestartNoticeService.guidance}\n\nSub-agents the restart stopped:\n"
          '- "Of another agent": resume backend-elsewhere.',
    });
    expect(mutations.cleared, isEmpty);
  });

  test("names the commands the stop ended once, never their text, and tells an idle member about them", () async {
    service = serviceOn(
      _CommandsPlugin([
        (sessionId: "backend-sesori", command: "TOKEN=madeupkey npm run dev"),
        (sessionId: "backend-child", command: "flutter test --x"),
        (sessionId: "backend-sesori", command: null),
        (sessionId: "backend-agent", command: "sk-madeup-a1b2c3d4e5f6"),
        (sessionId: "backend-agent", command: null),
        (sessionId: "backend-unknown", command: "make"),
      ]),
    );
    await addMember(sessionId: "agent", role: SesoriAgentRole.agent);
    await addMember(sessionId: "idle", role: SesoriAgentRole.agent);
    await addSubAgent(id: "child", parent: "sesori", title: null);

    await service.recordStoppedCommands();
    final stored = await db.select(db.sessionStoppedCommandsTable).get();
    expect(stored.toString(), isNot(contains("madeup")));

    await notify(cutOff: const {});
    await notify(cutOff: const {});

    const header =
        "${RestartNoticeService.guidance}\n\nThe restart stopped commands you left running in the background:";
    const footer = "They don't start again by themselves. Start only the ones you still need.";
    expect(
      {for (final sent in notices.sent) sent.sessionId: sent.notice.guidance},
      {
        "sesori":
            "$header\n- npm run dev\n- flutter test\n- 1 more that Sesori can't name; your chat shows it\n$footer",
        "agent": "$header\n- 2 that Sesori can't name; your chat shows them\n$footer",
      },
    );
    expect(notices.sent, hasLength(2));
  });

  test("names a command once to a member that gets the notice for its work and its cut-off turn too", () async {
    service = serviceOn(_CommandsPlugin([(sessionId: "backend-sesori", command: "npm run dev")]));
    await addWork(agent: sesori);

    await service.recordStoppedCommands();
    await notify(cutOff: const {"sesori"});

    expect(told(), ["sesori"]);
    expect("npm run dev".allMatches(notices.sent.single.notice.guidance), hasLength(1));
  });

  test("says nothing of a command stopped on purpose before the restart", () async {
    final running = <PluginRunningCommand>[(sessionId: "backend-sesori", command: "npm run dev")];
    service = serviceOn(_CommandsPlugin(running));
    running.clear();

    await service.recordStoppedCommands();
    await notify(cutOff: const {});

    expect(told(), isEmpty);
  });

  test("a stop goes on when a harness can't list its commands", () async {
    service = serviceOn(_CommandsPlugin(null));

    await service.recordStoppedCommands();
    await notify(cutOff: const {});

    expect(told(), isEmpty);
  });

  test("a cut-off member also hears which sub-agents stopped", () async {
    service = serviceOn(_ResumingPlugin());
    await addSubAgent(id: "child", parent: "sesori", title: "x" * 100);

    await notify(cutOff: const {"sesori", "child"});

    expect(
      notices.sent.single.notice.guidance,
      '${RestartNoticeService.cutOffGuidance}\n\nSub-agents the restart stopped:\n'
      '- "${"x" * 80}…": resume backend-child.',
    );
  });

  test("a sub-agent whose id isn't known is started again, never looked for in the folder", () async {
    await addSubAgent(id: "child", parent: "sesori", title: "Fix the login test");

    await notify(cutOff: const {"child"});

    expect(
      notices.sent.single.notice.guidance,
      endsWith("- \"Fix the login test\": Sesori doesn't know its id, so start it again."),
    );
    for (final guidance in [RestartNoticeService.guidance, RestartNoticeService.cutOffGuidance]) {
      expect(guidance, contains("Never write to another session you find in this folder"));
      expect(guidance, contains("don't start another one for the same work"));
    }
  });

  test("tells Sesori and each active agent with open work, after its turn", () async {
    await addWork(agent: sesori);
    await addWork(
      agent: await addMember(sessionId: "busy", role: SesoriAgentRole.agent),
    );
    await addMember(sessionId: "idle", role: SesoriAgentRole.agent);
    final done = await addMember(sessionId: "done", role: SesoriAgentRole.agent);
    final item = await addWork(agent: done);
    await work.put(
      sessionId: done.sessionId,
      item: item.copyWith(
        state: WorkItemState.completed(completion: WorkCompletion(completedAt: DateTime.utc(2026, 12, 11), note: null)),
      ),
    );

    await notify(cutOff: const {});

    expect(told(), unorderedEquals(["sesori", "busy"]));
    final sent = notices.sent.first;
    expect(sent.timing, SessionNoticeTiming.afterTurn);
    expect(sent.notice.guidance, RestartNoticeService.guidance);
    expect(sent.notice.detail, const SesoriNotice.bridgeRestarted());
  });

  test("tells a paused or retired agent nothing", () async {
    final paused = await addMember(sessionId: "paused", role: SesoriAgentRole.agent);
    await addWork(agent: paused);
    await agents.setPause(
      agentId: paused.id,
      pause: SesoriAgentPause(
        pausedAt: DateTime.utc(2026, 12, 11),
        reason: "Waiting on the user",
        pausedBy: SesoriAgentPauser.self,
      ),
    );
    final retired = await addMember(sessionId: "retired", role: SesoriAgentRole.agent);
    await addWork(agent: retired);
    await agents.retire(agentId: retired.id);

    await notify(cutOff: const {"paused", "retired"});

    expect(told(), isEmpty);
  });

  test("tells an agent whose turn was cut off exactly once, with or without open work", () async {
    await addMember(sessionId: "cut", role: SesoriAgentRole.agent);
    await addWork(
      agent: await addMember(sessionId: "cut-with-work", role: SesoriAgentRole.agent),
    );

    await notify(cutOff: const {"cut", "cut-with-work", "sesori"});

    expect(told(), unorderedEquals(["sesori", "cut", "cut-with-work"]));
  });

  test("tells a cut-off member its interruption came from the restart, and others the usual guidance", () async {
    await addWork(agent: sesori);
    await addWork(
      agent: await addMember(sessionId: "busy", role: SesoriAgentRole.agent),
    );
    await addMember(sessionId: "cut", role: SesoriAgentRole.agent);

    await notify(cutOff: const {"cut"});

    final byId = {for (final sent in notices.sent) sent.sessionId: sent.notice};
    expect(byId.keys, unorderedEquals(["sesori", "busy", "cut"]));
    expect(byId["cut"]?.guidance, RestartNoticeService.cutOffGuidance);
    expect(
      RestartNoticeService.cutOffGuidance,
      allOf(contains("last tool call"), contains("still stand"), contains("grants no permission")),
    );
    expect(RestartNoticeService.cutOffGuidance, isNot(contains("last turn")));
    expect(byId["cut"]?.summary, "Sesori restarted · continuing the cut-off turn");
    expect(byId["cut"]?.detail, const SesoriNotice.bridgeRestarted());
    for (final id in ["sesori", "busy"]) {
      expect(byId[id]?.guidance, RestartNoticeService.guidance);
      expect(byId[id]?.summary, "Sesori restarted");
    }
  });

  test("a sent cut-off notice continues the turn, so it clears that turn's interruption", () async {
    await addWork(
      agent: await addMember(sessionId: "busy", role: SesoriAgentRole.agent),
    );
    await addMember(sessionId: "cut", role: SesoriAgentRole.agent);

    await notify(cutOff: const {"cut", "sesori"});

    expect(mutations.cleared, unorderedEquals(["cut", "sesori"]));
  });

  test("a cut-off turn that no notice continues keeps its interruption and Continue", () async {
    final paused = await addMember(sessionId: "paused", role: SesoriAgentRole.agent);
    await agents.setPause(
      agentId: paused.id,
      pause: SesoriAgentPause(
        pausedAt: DateTime.utc(2026, 12, 11),
        reason: "Waiting on the user",
        pausedBy: SesoriAgentPauser.self,
      ),
    );
    final pausedWhileWaiting = await addMember(sessionId: "paused-later", role: SesoriAgentRole.agent);
    notices.beforeBuild = (sessionId) async {
      if (sessionId != pausedWhileWaiting.sessionId) return;
      await agents.setPause(
        agentId: pausedWhileWaiting.id,
        pause: SesoriAgentPause(
          pausedAt: DateTime.utc(2026, 12, 11),
          reason: "Paused itself",
          pausedBy: SesoriAgentPauser.self,
        ),
      );
    };
    notices.failFor = {"sesori"};

    // "outside" is a cut-off session of no Sesori member, as after a crash
    // in a plain session.
    await notify(cutOff: const {"paused", "paused-later", "sesori", "outside"});

    expect(mutations.cleared, isEmpty);
  });

  test("tells only the members on the plugin that became ready", () async {
    await addWork(agent: sesori);
    await addWork(
      agent: await addMember(sessionId: "other", role: SesoriAgentRole.agent, pluginId: "codex"),
    );

    await notify(cutOff: const {});
    expect(told(), ["sesori"]);

    await notify(cutOff: const {}, pluginId: "codex");
    expect(told(), ["sesori", "other"]);
  });

  test("sends nothing to an agent paused while the notice waited", () async {
    await addWork(agent: sesori);
    final agent = await addMember(sessionId: "agent", role: SesoriAgentRole.agent);
    await addWork(agent: agent);
    notices.beforeBuild = (sessionId) async {
      if (sessionId != agent.sessionId) return;
      await agents.setPause(
        agentId: agent.id,
        pause: SesoriAgentPause(
          pausedAt: DateTime.utc(2026, 12, 11),
          reason: "Paused itself",
          pausedBy: SesoriAgentPauser.self,
        ),
      );
    };

    await notify(cutOff: const {});

    expect(told(), ["sesori"]);
  });
}

class _ResumingPlugin() extends FakeBridgePlugin implements SubAgentResumePluginApi {
  @override
  String? subAgentResumeStep({required String sessionId}) => "resume $sessionId";
}

class _CommandsPlugin(final List<PluginRunningCommand>? _commands)
    extends FakeBridgePlugin
    implements RestartImpactPluginApi {
  @override
  Future<PluginRestartImpact> restartImpact() async => switch (_commands) {
    final commands? => PluginRestartStops(backgroundCommands: commands),
    null => throw StateError("no list"),
  };
}

class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  Future<void> Function(String sessionId)? beforeBuild;

  /// Sessions whose send fails, so [deliver] runs no onSent for them.
  Set<String> failFor = const {};

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    await beforeBuild?.call(sessionId);
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    if (failFor.contains(sessionId)) return SessionNoticeOutcome.dropped;
    sent.add((sessionId: sessionId, notice: notice, timing: timing));
    await onSent?.call();
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
