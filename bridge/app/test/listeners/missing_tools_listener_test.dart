import "dart:async";
import "dart:math";

import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/missing_tools_listener.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_mcp_grant_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/missing_tools_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show BridgeSseSessionError;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/kept_notice_test_support.dart";
import "../helpers/scripted_session_notices.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late SesoriMcpGrantRepository grants;
  late _Sessions sessions;
  late ScriptedSessionNotices notices;
  late StreamController<NormalizedSourcedBridgeEvent> events;
  late StreamController<String> stops;
  late MissingToolsListener listener;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    final profile = await profiles.createProfile(name: "A", orchestratorPluginId: "fake", orchestratorAccountId: null);
    for (final (name, role) in [("Sesori", SesoriAgentRole.orchestrator), ("Juniper", SesoriAgentRole.agent)]) {
      await insertTestSession(
        db: db,
        sessionId: name,
        backendSessionId: "backend-$name",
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
      await agents.addAgent(
        profileId: profile.id,
        role: role,
        name: name,
        label: null,
        sessionId: name,
        pluginId: "fake",
      );
    }
    sessions = _Sessions();
  });

  void run(void Function(FakeAsync async) body) => fakeAsync((async) {
    // In the fake zone, where its lane's futures complete.
    notices = ScriptedSessionNotices();
    grants = SesoriMcpGrantRepository(random: Random(1));
    events = StreamController.broadcast(sync: true);
    stops = StreamController.broadcast(sync: true);
    listener = MissingToolsListener(
      events: events.stream,
      stoppedSessions: stops.stream,
      service: MissingToolsService(
        agents: agents,
        sessions: sessions,
        grants: grants,
        notices: notices,
        keptNotices: testKeptNotices(notices: notices, database: db),
      ),
    )..start();
    body(async);
  }, initialTime: DateTime(2026, 12, 29, 18));

  String launch({required String sessionId}) {
    final token = grants.mint(pluginId: "fake", groups: const {});
    grants.bind(token: token, backendSessionId: "backend-$sessionId");
    return token;
  }

  void event({required NormalizedBridgePayload event}) => events.add((
    pluginId: "fake",
    generation: null,
    event: event,
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  void reply({required String sessionId}) => event(
    event: NormalizedMessageEvent(
      message: Message.assistant(
        id: "reply",
        sessionID: sessionId,
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        notice: null,
      ),
    ),
  );

  void idle({required String sessionId}) => event(
    event: NormalizedStatusEvent(sessionId: sessionId, status: const SessionStatus.idle()),
  );

  void turn({required String sessionId}) {
    reply(sessionId: sessionId);
    idle(sessionId: sessionId);
  }

  List<(String, String)> told() => [for (final sent in notices.sent) (sent.sessionId, sent.notice.summary)];

  test("tells an agent's chat and Sesori once, a minute after its first turn", () {
    run((async) {
      launch(sessionId: "Juniper");
      turn(sessionId: "Juniper");
      async.elapse(MissingToolsService.connectBudget - const Duration(milliseconds: 1));
      expect(told(), isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      final both = [
        ("Sesori", "Sesori's tools aren't connected for Juniper."),
        ("Juniper", MissingToolsService.agentSummary),
      ];
      expect(told(), both);
      expect(notices.sent.map((sent) => sent.timing).toSet(), {SessionNoticeTiming.afterTurn});
      expect(notices.sent.map((sent) => sent.notice.detail).toSet(), {const SesoriNotice.failure()});

      // The turn that answers the notice, and a new launch after it.
      turn(sessionId: "Juniper");
      async.elapse(const Duration(minutes: 5));
      launch(sessionId: "Juniper");
      turn(sessionId: "Juniper");
      async.elapse(const Duration(minutes: 5));
      expect(told(), both);
    });
  });

  test("tells Sesori's own chat only its own line", () {
    run((async) {
      launch(sessionId: "Sesori");
      turn(sessionId: "Sesori");
      async.elapse(MissingToolsService.connectBudget);
      expect(told(), [("Sesori", MissingToolsService.orchestratorSummary)]);
    });
  });

  for (final (name, arrange) in <(String, void Function())>[
    ("the harness connected", () => grants.markReached(token: launch(sessionId: "Juniper"))),
    (
      "an earlier launch connected, and the resumed one did not",
      () {
        grants.markReached(token: launch(sessionId: "Juniper"));
        launch(sessionId: "Juniper");
      },
    ),
    ("the session got no tools", () {}),
    (
      "the harness connects only at the first call",
      () {
        sessions.connectsAtStart = false;
        launch(sessionId: "Juniper");
      },
    ),
  ]) {
    test("says nothing when $name", () {
      run((async) {
        arrange();
        turn(sessionId: "Juniper");
        async.elapse(const Duration(minutes: 5));
        expect(told(), isEmpty);
      });
    });
  }

  test("says nothing in a session that is neither Sesori's nor an agent's", () {
    run((async) {
      launch(sessionId: "other");
      turn(sessionId: "other");
      async.elapse(const Duration(minutes: 5));
      expect(told(), isEmpty);
    });
  });

  test("says nothing after a failed, a stopped or an empty turn", () {
    run((async) {
      launch(sessionId: "Juniper");
      reply(sessionId: "Juniper");
      event(
        event: const NormalizedOtherEvent(event: BridgeSseSessionError(sessionID: "Juniper")),
      );
      idle(sessionId: "Juniper");
      reply(sessionId: "Juniper");
      stops.add("Juniper");
      idle(sessionId: "Juniper");
      idle(sessionId: "Juniper");
      async.elapse(const Duration(minutes: 5));
      expect(told(), isEmpty);
    });
  });

  test("gives a launch younger than a minute its time, and is asked again by the next turn", () {
    run((async) {
      launch(sessionId: "Juniper");
      turn(sessionId: "Juniper");
      async.elapse(const Duration(seconds: 30));
      launch(sessionId: "Juniper");
      async.elapse(const Duration(minutes: 5));
      expect(told(), isEmpty);
      turn(sessionId: "Juniper");
      async.elapse(MissingToolsService.connectBudget);
      expect(told(), hasLength(2));
    });
  });

  test("drops the agent's line when its harness connects while the line waits", () {
    run((async) {
      final token = launch(sessionId: "Juniper");
      final turnEnds = Completer<void>();
      notices.turnEnds = turnEnds.future;
      turn(sessionId: "Juniper");
      async.elapse(MissingToolsService.connectBudget);
      expect(notices.waiting, greaterThan(0));
      grants.markReached(token: token);
      turnEnds.complete();
      async.flushMicrotasks();
      expect(told().map((line) => line.$1), isNot(contains("Juniper")));
    });
  });

  test("leaves no timer behind", () {
    run((async) {
      launch(sessionId: "Juniper");
      turn(sessionId: "Juniper");
      expect(async.pendingTimers, hasLength(1));
      unawaited(listener.dispose());
      async.flushMicrotasks();
      expect(async.pendingTimers, isEmpty);
    });
  });
}

final class _Sessions() implements SessionRepository {
  bool connectsAtStart = true;

  @override
  bool connectsSesoriToolsAtStart({required String pluginId}) => connectsAtStart;

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => StoredSession(
    id: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "fake",
    projectId: "/scratch",
    parentSessionId: null,
    directory: "/scratch",
    worktreePath: null,
    branchName: null,
    isDedicated: false,
    archivedAt: null,
    baseBranch: null,
    baseCommit: null,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
