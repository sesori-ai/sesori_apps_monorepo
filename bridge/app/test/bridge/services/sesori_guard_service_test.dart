import "dart:async";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/agent_question_guard_listener.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/question_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/sesori_guard_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/stored_as_plain_notices.dart";
import "../../helpers/test_database.dart";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late _Questions questions;
  late _Notices notices;
  late StreamController<NormalizedSourcedBridgeEvent> events;
  late AgentQuestionGuardListener listener;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profile = await (await loadTestSesoriProfiles(
      database: db,
    )).createProfile(name: "Main", orchestratorPluginId: "fake", orchestratorAccountId: null);
    agents = await loadTestSesoriAgents(database: db);
    for (final (sessionId, role) in [("sesori", SesoriAgentRole.orchestrator), ("agent", SesoriAgentRole.agent)]) {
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
      await agents.addAgent(
        profileId: profile.id,
        role: role,
        name: sessionId,
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
    }
    questions = _Questions();
    notices = _Notices();
    events = StreamController<NormalizedSourcedBridgeEvent>.broadcast(sync: true);
    addTearDown(events.close);
    listener = AgentQuestionGuardListener(
      source: events.stream,
      guard: SesoriGuardService(
        agents: agents,
        questions: questions,
        notices: testKeptNotices(notices: notices, database: db),
      ),
    );
    addTearDown(listener.dispose);
    listener.start();
  });

  void ask({required String id, required String sessionId, required String? displaySessionId}) => events.add((
    pluginId: "fake",
    generation: 1,
    event: NormalizedOtherEvent(
      event: BridgeSseQuestionAsked(
        interactionKind: PluginQuestionInteractionKind.question,
        id: id,
        sessionID: sessionId,
        displaySessionId: displaySessionId,
        questions: const [],
      ),
    ),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  test("refuses an agent's question, its sub-agent's too, and sends the agent guidance after its turn", () async {
    ask(id: "q-agent", sessionId: "agent", displaySessionId: null);
    ask(id: "q-child", sessionId: "agent-child", displaySessionId: "agent");
    await pumpEventQueue();

    expect(questions.rejected, [("q-agent", "agent"), ("q-child", "agent-child")]);
    expect(notices.delivered, hasLength(2));
    for (final (:sessionId, :notice, :timing) in notices.delivered) {
      expect((sessionId, timing), ("agent", SessionNoticeTiming.afterTurn));
      expect(notice.detail, const SesoriNotice.questionGuidance());
      expect(notice.guidance, contains("message_sesori"));
    }
  });

  test("leaves Sesori's own questions and other sessions' questions to the user", () async {
    ask(id: "q-sesori", sessionId: "sesori", displaySessionId: null);
    ask(id: "q-other", sessionId: "other", displaySessionId: null);
    await pumpEventQueue();

    expect(questions.rejected, isEmpty);
    expect(notices.delivered, isEmpty);
  });

  test("still sends the guidance when the refusal fails", () async {
    questions.failure = StateError("harness gone");

    ask(id: "q-agent", sessionId: "agent", displaySessionId: null);
    await pumpEventQueue();

    expect(notices.delivered.single.notice.detail, const SesoriNotice.questionGuidance());
  });
}

class _Questions() implements QuestionRepository {
  final List<(String, String)> rejected = [];
  Object? failure;

  @override
  Future<void> rejectQuestion({required String questionId, required String sessionId}) async {
    if (failure case final failure?) throw failure;
    rejected.add((questionId, sessionId));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notices() with StoredAsPlainNotices implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> delivered = [];

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required FutureOr<SessionNotice?> Function() build,
    required SessionNoticeTiming timing,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build() ?? fail("The guard always has a notice to send");
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
