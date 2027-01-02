import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/one_off_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/interrupted_turn_listener.dart";
import "package:sesori_bridge/src/listeners/running_turn_listener.dart";
import "package:sesori_bridge/src/repositories/agent_approval_repository.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/one_off_task_repository.dart";
import "package:sesori_bridge/src/repositories/permission_repository.dart";
import "package:sesori_bridge/src/repositories/question_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/desktop_update_restart_service.dart";
import "package:sesori_bridge/src/services/duty_script_service.dart";
import "package:sesori_bridge/src/services/interrupted_turn_service.dart";
import "package:sesori_bridge/src/services/restart_impact_service.dart";
import "package:sesori_bridge/src/services/restart_notice_service.dart";
import "package:sesori_bridge/src/services/secret_run_service.dart";
import "package:sesori_bridge/src/services/secret_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        BridgeSseSessionIdle,
        PluginActiveSession,
        PluginProjectActivitySummary,
        PluginRestartImpact,
        PluginRestartStops,
        RestartImpactPluginApi;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_control_channel_client.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

/// One bridge run that Desktop restarts, then the next one, over the same
/// database: which turns the next run takes for cut off.
void main() {
  late AppDatabase db;
  late _Interruptions interruptions;
  late RecordingInterruptionMutations mutations;
  late TestChatHistory history;
  late SesoriAgentRepository agents;
  late _Notices notices;
  late StreamController<NormalizedSourcedBridgeEvent> events;
  late _Plugin plugin;
  late _StoppingDesktop desktop;
  late RunningTurnListener runningTurns;
  late DesktopUpdateRestartService restarts;
  late Future<void> Function() startNextRun;

  /// Called at each look at what a restart would stop.
  late void Function() onLook;

  setUp(() async {
    onLook = () {};
    db = createTestDatabase();
    addTearDown(db.close);
    interruptions = _Interruptions(dao: SessionInterruptionDao(database: db));
    mutations = RecordingInterruptionMutations();
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    notices = _Notices();
    for (final sessionId in ["chat", "agent", "working"]) {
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
    }
    final profile = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    for (final sessionId in ["agent", "working"]) {
      await agents.addAgent(
        profileId: profile.id,
        role: SesoriAgentRole.agent,
        name: sessionId,
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
    }

    SessionRepository sessionsOn({required _Plugin plugin}) => singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
    );

    plugin = _Plugin();
    events = StreamController();
    addTearDown(events.close);
    runningTurns = RunningTurnListener(source: events.stream, interruptions: interruptions, clock: const Clock())
      ..start();
    addTearDown(runningTurns.dispose);
    desktop = _StoppingDesktop(runningTurns: runningTurns);
    final impact = RestartImpactService(
      sessions: sessionsOn(plugin: plugin),
      agents: agents,
      oneOffTasks: OneOffTaskRepository(dao: OneOffTaskDao(database: db)),
      permissions: _Permissions(),
      questions: _Questions(),
      agentApprovals: _Approvals(),
      secrets: _Secrets(),
      secretRuns: _SecretRuns(),
      dutyScripts: _Scripts(),
      interruptions: interruptions,
    );
    restarts = DesktopUpdateRestartService(client: desktop)
      ..provideRestartHold(
        hold: () {
          onLook();
          return impact.hold();
        },
      )
      ..handleUpdateAvailability(ready: const DesktopUpdateVersion(version: "2.0.5", internalBuildNumber: null));
    addTearDown(restarts.dispose);

    history = createTestChatHistory(interruptions: interruptions, mutations: mutations);
    await history.service.captureMessage(
      sessionId: "chat",
      message: const Message.user(
        invocation: null,
        handoff: null,
        promptId: null,
        id: "question",
        sessionID: "chat",
        agent: null,
        time: MessageTime(created: 1, completed: null),
      ),
    );

    startNextRun = () async {
      await runningTurns.dispose();
      final sessions = sessionsOn(plugin: _Plugin());
      final ready = StreamController<List<String>>();
      final listener = InterruptedTurnListener(
        readyPluginIds: ready.stream,
        service: InterruptedTurnService(
          interruptions: interruptions,
          sessions: sessions,
          chatHistory: history.service,
          mutations: mutations,
          clock: Clock.fixed(DateTime.now().add(const Duration(minutes: 1))),
        ),
        restartNotices: RestartNoticeService(
          profiles: profiles,
          agents: agents,
          work: WorkListRepository(dao: SesoriToolRecordDao(database: db)),
          sessions: sessions,
          interruptions: interruptions,
          notices: notices,
          mutations: mutations,
        ),
      )..start();
      ready.add(["fake"]);
      await pumpEventQueue();
      await listener.dispose();
      await ready.close();
      await pumpEventQueue();
    };
  });

  void emit({required NormalizedBridgeEvent event}) => events.add((
    pluginId: "fake",
    generation: null,
    event: event,
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  Future<void> startTurn({required String sessionId}) async {
    plugin.working.add("backend-$sessionId");
    emit(
      event: NormalizedStatusEvent(sessionId: sessionId, status: const SessionStatus.busy(since: 1)),
    );
    await pumpEventQueue();
    expect(await interruptions.hasRunningTurn(sessionId: sessionId), isTrue);
  }

  /// Ends turns as Claude Code does: they stop counting as working and the
  /// summary that looks at a waiting restart goes out first, the idles follow.
  /// What is [pending] stays so until Desktop stopped the bridge or a second
  /// look was needed, whichever comes first, so no test depends on timing.
  Future<void> endTurns({required Set<String> sessionIds, required _Pending pending}) async {
    final secondLook = Completer<void>();
    var looks = 0;
    onLook = () {
      if (++looks == 2) secondLook.complete();
    };
    final settled = Future.any([desktop.stopped.future, secondLook.future]);
    for (final sessionId in sessionIds) {
      plugin.working.remove("backend-$sessionId");
    }
    switch (pending) {
      case _Pending.idleEvent:
        unawaited(settled.then((_) => _emitIdles(emit: emit, sessionIds: sessionIds)));
      case _Pending.write:
        // A process that is gone writes nothing any more.
        interruptions.beforeClear = settled.then((_) => !desktop.stopped.isCompleted);
        _emitIdles(emit: emit, sessionIds: sessionIds);
        await pumpEventQueue();
    }
    restarts.handleActivityChanged();
  }

  Future<List<String>> interrupted() async => [
    ...(await interruptions.readMany(sessionIds: {"chat", "agent", "working"})).keys,
  ];

  for (final pending in _Pending.values) {
    test("a chat that ends right before the idle restart is not interrupted, its ${pending.name} pending", () async {
      await startTurn(sessionId: "chat");
      await restarts.requestRestart(timing: DesktopRestartTiming.whenIdle);
      expect(desktop.stopped.isCompleted, isFalse);

      await endTurns(sessionIds: {"chat"}, pending: pending);
      await desktop.stopped.future;
      await startNextRun();

      expect(await interrupted(), isEmpty);
    });

    test(
      "an agent whose turn ended before the idle restart is not told of a cut-off, its ${pending.name} pending",
      () async {
        await startTurn(sessionId: "chat");
        await startTurn(sessionId: "agent");
        await startTurn(sessionId: "working");
        await restarts.requestRestart(timing: DesktopRestartTiming.whenIdle);

        await endTurns(sessionIds: {"chat", "agent"}, pending: pending);
        await desktop.stopped.future;
        await startNextRun();

        // The one at work goes on after the restart, so it doesn't hold it up.
        expect(notices.sent, [(sessionId: "working", guidance: RestartNoticeService.cutOffGuidance)]);
      },
    );
  }

  test("turns that run at Restart now are cut off", () async {
    await startTurn(sessionId: "chat");
    await startTurn(sessionId: "agent");

    await restarts.requestRestart(timing: DesktopRestartTiming.now);
    expect(desktop.stopped.isCompleted, isTrue);
    await endTurns(sessionIds: {"chat", "agent"}, pending: _Pending.idleEvent);
    await pumpEventQueue();
    await startNextRun();

    expect(await interrupted(), ["chat"]);
    expect(notices.sent, [(sessionId: "agent", guidance: RestartNoticeService.cutOffGuidance)]);
  });
}

/// What the bridge still has to do about an ended turn as the restart looks.
enum _Pending() {
  idleEvent,
  write,
}

void _emitIdles({
  required void Function({required NormalizedBridgeEvent event}) emit,
  required Set<String> sessionIds,
}) {
  for (final sessionId in sessionIds) {
    emit(
      event: NormalizedOtherEvent(event: BridgeSseSessionIdle(sessionID: sessionId)),
    );
  }
}

/// Real storage whose clears wait for [beforeClear], and are lost when it says
/// that the process is gone.
class _Interruptions({required super.dao}) extends SessionInterruptionRepository {
  Future<bool> beforeClear = Future.value(true);

  @override
  Future<void> clearRunning({required String sessionId}) async {
    if (await beforeClear) await super.clearRunning(sessionId: sessionId);
  }
}

/// Stops the bridge the moment it asks for the restart.
class _StoppingDesktop({required final RunningTurnListener _runningTurns}) extends FakeControlChannelClient {
  final Completer<void> stopped = Completer();

  @override
  void send({required String frame}) {
    super.send(frame: frame);
    _runningTurns.beginShutdown();
    stopped.complete();
  }
}

class _Plugin() extends FakeBridgePlugin implements RestartImpactPluginApi {
  final Set<String> working = {};

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => [
    PluginProjectActivitySummary(
      id: "/scratch",
      activeSessions: [for (final id in working) PluginActiveSession(id: id, mainAgentRunning: true)],
    ),
  ];

  @override
  Future<PluginRestartImpact> restartImpact() async => const PluginRestartStops(backgroundCommands: []);
}

class _Fake() {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Permissions() extends _Fake implements PermissionRepository;

class _Questions() extends _Fake implements QuestionRepository;

class _Approvals() extends _Fake implements AgentApprovalRepository {
  @override
  int get pendingCount => 0;
}

class _Secrets() extends _Fake implements SecretService {
  @override
  int get memoryOnlyCount => 0;
}

class _SecretRuns() extends _Fake implements SecretRunService {
  @override
  List<String> get runningCommands => const [];
}

class _Scripts() extends _Fake implements DutyScriptService {
  @override
  List<String> get runningNames => const [];
}

class _Notices() extends _Fake implements SessionNoticeService {
  final List<({String sessionId, String guidance})> sent = [];

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    sent.add((sessionId: sessionId, guidance: notice.guidance));
    await onSent?.call();
    return SessionNoticeOutcome.sent;
  }
}
