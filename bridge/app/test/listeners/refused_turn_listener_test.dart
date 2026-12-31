import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/refused_turn_listener.dart";
import "package:sesori_bridge/src/repositories/kept_notice_repository.dart";
import "package:sesori_bridge/src/repositories/models/kept_notice.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/question_page.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/todo.dart";
import "package:sesori_bridge/src/repositories/plugin_lifecycle_repository.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/refused_turn_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/unreachable_agent_service.dart";
import "package:sesori_bridge/src/services/waiting_answer_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPriority, SesoriMessageDirection, SessionStatus;
import "package:test/test.dart";

import "../helpers/kept_notice_test_support.dart";
import "../helpers/scripted_session_notices.dart";
import "../helpers/sesori_roster_test_support.dart";
import "../helpers/test_database.dart";
import "../helpers/test_helpers.dart";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late String profileId;
  late ScriptedSessionNotices answers;
  late KeptNoticeService keptNotices;
  late SesoriMessageRepository messages;
  late QuestionPageRepository pages;
  late TodoRepository todos;
  late _Rig rig;

  Future<SesoriAgent> addMember({required String sessionId, required SesoriAgentRole role}) async {
    await insertTestSession(
      db: db,
      sessionId: sessionId,
      backendSessionId: "backend-$sessionId",
      pluginId: "claude",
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
      pluginId: "claude",
    );
  }

  Future<void> pause({required SesoriAgent agent}) => agents.setPause(
    agentId: agent.id,
    pause: SesoriAgentPause(
      pausedAt: DateTime.utc(2026, 12, 29),
      reason: "Paused",
      pausedBy: SesoriAgentPauser.self,
    ),
  );

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    profileId = (await profiles.createProfile(
      name: "A",
      orchestratorPluginId: "claude",
      orchestratorAccountId: null,
    )).id;
    await addMember(sessionId: "sesori", role: SesoriAgentRole.orchestrator);
    await addMember(sessionId: "seo", role: SesoriAgentRole.agent);
    answers = ScriptedSessionNotices();
    keptNotices = KeptNoticeService(
      notices: answers,
      kept: KeptNoticeRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: const Clock(),
        failureReporter: FakeFailureReporter(),
      ),
      unreachable: const NoUnreachableAgents(),
    );
    messages = SesoriMessageRepository(
      dao: SesoriToolRecordDao(database: db),
      clock: const Clock(),
    );
    pages = QuestionPageRepository(
      dao: SesoriQuestionPageDao(database: db),
      clock: const Clock(),
    );
    todos = TodoRepository(
      dao: SesoriTodoDao(database: db),
      clock: const Clock(),
    );
    rig = _Rig(agents: agents, keptNotices: keptNotices, messages: messages, pages: pages, todos: todos);
    addTearDown(rig.dispose);
  });

  test("a refused turn goes on with one notice once the check finds the login fine", () async {
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.checking);
    expect(rig.notices.sent, isEmpty);

    await rig.plugin(state: _Login.fine);
    await rig.plugin(state: _Login.fine);

    final sent = rig.notices.sent.single;
    expect(sent.sessionId, "seo");
    expect(sent.timing, SessionNoticeTiming.afterTurn);
    expect(sent.notice.summary, "Sign-in works again · continuing");
    expect(sent.notice.guidance, RefusedTurnService.agentGuidance);
    expect(rig.unreachable.told, isEmpty);
  });

  test("Sesori's own notice doesn't tell it not to ask itself", () async {
    await rig.refusedTurn(sessionId: "sesori");
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent.single.notice.guidance, isNot(contains("Don't ask Sesori")));
    expect(RefusedTurnService.agentGuidance, endsWith("Don't ask Sesori first."));
  });

  test("a confirmed sign-out tells Sesori once, and the turn goes on after the sign-in", () async {
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.signedOut);
    expect(rig.unreachable.told, ["seo"]);
    expect(rig.unreachable.continues, [isTrue]);
    expect(rig.notices.sent, isEmpty);

    await rig.plugin(state: _Login.fine);
    expect([for (final sent in rig.notices.sent) sent.sessionId], ["seo"]);
  });

  test("a turn the stopped harness cut off goes on too, one that had ended does not", () async {
    await addMember(sessionId: "ops", role: SesoriAgentRole.agent);
    await rig.status(sessionId: "sesori", status: const SessionStatus.busy(since: null));
    await rig.status(sessionId: "ops", status: const SessionStatus.busy(since: null));
    await rig.status(sessionId: "ops", status: const SessionStatus.idle());
    await rig.status(sessionId: "chat", status: const SessionStatus.busy(since: null));
    await rig.refusedTurn(sessionId: "seo");

    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.fine);

    expect([for (final sent in rig.notices.sent) sent.sessionId], unorderedEquals(["seo", "sesori"]));
    // Only the refused agent is reported to Sesori.
    expect(rig.unreachable.told, ["seo"]);
  });

  test("a refusal still on its way when a check confirms it is told to Sesori too", () async {
    await rig.status(sessionId: "seo", status: const SessionStatus.busy(since: null));
    final waiting = Completer<void>();
    rig.events.settles = waiting.future;
    await rig.plugin(state: _Login.signedOut);
    await rig.refused(sessionId: "seo");
    waiting.complete();
    await rig.plugin(state: _Login.fine);

    expect(rig.unreachable.told, ["seo"]);
    expect([for (final sent in rig.notices.sent) sent.sessionId], ["seo"]);
  });

  test("a turn whose end arrives only after a check confirmed the refusal had ended", () async {
    await rig.status(sessionId: "sesori", status: const SessionStatus.busy(since: null));
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.status(sessionId: "sesori", status: const SessionStatus.idle());
    await rig.plugin(state: _Login.fine);

    expect([for (final sent in rig.notices.sent) sent.sessionId], ["seo"]);
  });

  test("a turn an earlier stop of the harness cut off isn't blamed on the refusal", () async {
    await rig.status(sessionId: "sesori", status: const SessionStatus.busy(since: null));
    rig.generation = 2;
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.fine);

    expect([for (final sent in rig.notices.sent) sent.sessionId], ["seo"]);
  });

  test("a healthy turn beside a refused one gets no notice", () async {
    await rig.status(sessionId: "sesori", status: const SessionStatus.busy(since: null));
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.fine);

    expect([for (final sent in rig.notices.sent) sent.sessionId], ["seo"]);
  });

  test("refused again right after going on, it gets no second notice", () async {
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.fine);
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.fine);
    expect(rig.notices.sent, hasLength(1));
    // So Sesori is told that it won't go on by itself.
    expect(rig.unreachable.continues, [isFalse]);

    // A turn that ends well begins anew.
    await rig.turn(sessionId: "seo");
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.checking);
    await rig.plugin(state: _Login.fine);
    expect(rig.notices.sent, hasLength(2));
  });

  test("a new message or a Retry before the check goes on by itself", () async {
    await rig.refusedTurn(sessionId: "seo");
    await rig.turn(sessionId: "seo");
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent, isEmpty);
  });

  test("a new message while the notice waits takes its place", () async {
    await rig.refusedTurn(sessionId: "seo");
    rig.notices.beforeBuild = () => rig.turn(sessionId: "seo");
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent, isEmpty);
  });

  Future<void> answerPage({required String sessionId}) => keptNotices.deliver(
    sessionId: sessionId,
    timing: SessionNoticeTiming.derived,
    kind: KeptNoticeKind.page,
    notice: const SessionNotice(summary: "answer", guidance: "answer", reference: null, detail: null),
    secretId: null,
  );

  test("an answer given while signed out goes on with the turn alone", () async {
    await rig.refusedTurn(sessionId: "seo");
    await rig.refusedTurn(sessionId: "sesori");
    await rig.plugin(state: _Login.signedOut);
    answers.mode = ScriptedNoticeMode.drop;
    await answerPage(sessionId: "seo");
    await pumpEventQueue();
    expect(answers.sent, isEmpty);

    // The stored answer goes out only after the check found the login fine.
    await rig.plugin(state: _Login.fine);
    answers.mode = ScriptedNoticeMode.send;
    await keptNotices.resumePending();
    await pumpEventQueue();

    expect([for (final sent in answers.sent) sent.sessionId], ["seo"]);
    expect(await keptNotices.hasPending(sessionId: "seo"), isFalse);
    // The other agent has no answer waiting, so it is continued.
    expect([for (final sent in rig.notices.sent) sent.sessionId], ["sesori"]);
  });

  test("an answer already on its way goes on with the turn alone", () async {
    await rig.refusedTurn(sessionId: "seo");
    final confirmed = Completer<PluginSesoriPromptReach>();
    answers.reaches.add(confirmed.future);
    await answerPage(sessionId: "seo");
    await pumpEventQueue();
    await rig.plugin(state: _Login.fine);

    expect(answers.sent, hasLength(1));
    expect(rig.notices.sent, isEmpty);
    confirmed.complete(PluginSesoriPromptReach.read);
    await pumpEventQueue();
    expect(await keptNotices.hasPending(sessionId: "seo"), isFalse);
  });

  Future<String> page({required QuestionPageAction? action}) async => (await pages.add(
    profileId: profileId,
    sessionId: "sesori",
    title: "Page",
    intro: null,
    sections: const [],
    priority: SesoriInboxPriority.normal,
    forAgentId: null,
    action: action,
    opening: null,
  )).page.id;

  Future<String> todo() async => (await todos.add(
    id: null,
    profileId: profileId,
    title: "To-do",
    details: "",
    summary: null,
    priority: SesoriInboxPriority.normal,
    forAgentId: null,
    kind: const TodoOrdinary(),
  )).id;

  // Each stores what the user did, and returns how the bridge records that the
  // session was told.
  for (final (what, waiting, other, store) in [
    (
      "the answer on a page filed for an agent",
      "seo",
      "sesori",
      () async {
        // Such an answer is relayed as a message.
        final message = await messages.add(
          agentSessionId: "seo",
          direction: SesoriMessageDirection.toAgent,
          text: "The user answered",
        );
        return () => messages.markSent(messages: [message]);
      },
    ),
    (
      "the answer on Sesori's own page",
      "sesori",
      "seo",
      () async {
        final id = await page(action: null);
        await pages.answer(id: id, revision: 0, answers: const [], note: "Yes");
        return () => pages.markNotified(ids: [id], pending: false);
      },
    ),
    (
      "a To-do marked done",
      "sesori",
      "seo",
      () async {
        final id = await todo();
        await todos.settle(id: id, outcome: const TodoOutcomeDone(note: null));
        return () => todos.markNotified(ids: [id]);
      },
    ),
    (
      "a question on a To-do",
      "sesori",
      "seo",
      () async {
        final id = await todo();
        await todos.ask(id: id, question: "How?");
        return () async {
          await todos.settle(id: id, outcome: const TodoOutcomeDone(note: null));
          await todos.markNotified(ids: [id]);
        };
      },
    ),
  ]) {
    test("$what goes on with the turn alone until it was told", () async {
      await rig.refusedTurn(sessionId: "seo");
      await rig.refusedTurn(sessionId: "sesori");
      await rig.plugin(state: _Login.signedOut);
      final told = await store();
      await rig.plugin(state: _Login.fine);
      expect([for (final sent in rig.notices.sent) sent.sessionId], [other]);

      await told();
      await rig.turn(sessionId: waiting);
      await rig.refusedTurn(sessionId: waiting);
      await rig.plugin(state: _Login.signedOut);
      await rig.plugin(state: _Login.fine);
      expect([for (final sent in rig.notices.sent) sent.sessionId], [other, waiting]);
    });
  }

  test(
    "a page or To-do that still waits for the user, or that Sesori withdrew, or an approval, holds nothing back",
    () async {
      await page(action: null);
      await todo();
      await pages.withdraw(id: await page(action: null), reason: "Stale");
      await todos.withdraw(id: await todo(), reason: "Stale");
      // The bridge itself carries out what the user approved.
      final approval = await page(
        action: const QuestionPageAction.moveAgent(agentId: "seo", toProfileId: "other"),
      );
      await pages.answer(id: approval, revision: 0, answers: const [], note: null);
      expect(await pages.unnotified(profileId: profileId), hasLength(1));
      await rig.refusedTurn(sessionId: "sesori");
      await rig.plugin(state: _Login.fine);

      expect(rig.notices.sent, hasLength(1));
    },
  );

  test("what waits can't be read: nothing goes out", () async {
    await rig.refusedTurn(sessionId: "sesori");
    await db.customStatement("DROP TABLE sesori_todos");
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent, isEmpty);
  });

  test("an answer whose send ended unclear doesn't hold back a later refused turn", () async {
    answers.reaches.add(Future.value(PluginSesoriPromptReach.uncertain));
    await answerPage(sessionId: "seo");
    await pumpEventQueue();
    await rig.turn(sessionId: "seo");

    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent, hasLength(1));
    // The old answer isn't sent again.
    await keptNotices.resumePending();
    await pumpEventQueue();
    expect(answers.sent, hasLength(1));
  });

  test("a turn the user stopped stays stopped", () async {
    await rig.status(sessionId: "sesori", status: const SessionStatus.busy(since: null));
    await rig.stop(sessionId: "sesori");
    await rig.refusedTurn(sessionId: "seo");
    await rig.stop(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent, isEmpty);
  });

  test("a refusal that arrives after the Stop continues nothing, and the next turn's does", () async {
    await rig.status(sessionId: "seo", status: const SessionStatus.busy(since: null));
    await rig.stop(sessionId: "seo", ends: false);
    await rig.refused(sessionId: "seo");
    await rig.status(sessionId: "seo", status: const SessionStatus.idle());
    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.fine);
    expect(rig.notices.sent, isEmpty);

    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.plugin(state: _Login.fine);
    expect(rig.notices.sent, hasLength(1));
  });

  test("a paused or retired agent gets nothing", () async {
    final paused = await addMember(sessionId: "paused", role: SesoriAgentRole.agent);
    final retired = await addMember(sessionId: "retired", role: SesoriAgentRole.agent);
    for (final agent in [paused, retired]) {
      await rig.refusedTurn(sessionId: agent.sessionId);
    }
    await pause(agent: paused);
    await agents.retire(agentId: retired.id);
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent, isEmpty);
  });

  test("a bridge restart before the sign-in leaves it to the restart notice", () async {
    await rig.refusedTurn(sessionId: "seo");
    await rig.plugin(state: _Login.signedOut);
    await rig.dispose();

    final next = _Rig(agents: agents, keptNotices: keptNotices, messages: messages, pages: pages, todos: todos);
    addTearDown(next.dispose);
    await next.plugin(state: _Login.signedOut);
    await next.plugin(state: _Login.fine);

    expect([...rig.notices.sent, ...next.notices.sent], isEmpty);
  });

  test("a chat outside Sesori is left alone", () async {
    await rig.refusedTurn(sessionId: "chat");
    await rig.plugin(state: _Login.fine);

    expect(rig.notices.sent, isEmpty);
  });
}

enum _Login() {
  checking,
  fine,
  signedOut,
}

class _Rig({
  required final SesoriAgentRepository _agents,
  required final KeptNoticeService _keptNotices,
  required final SesoriMessageRepository _messages,
  required final QuestionPageRepository _pages,
  required final TodoRepository _todos,
}) {
  final _Events events = _Events();
  final StreamController<String> _stops = StreamController.broadcast(sync: true);
  final _Plugins _plugins = _Plugins();
  final _Notices notices = _Notices();
  final _Unreachable unreachable = _Unreachable();
  int generation = 1;
  late final RefusedTurnListener _listener = RefusedTurnListener(
    events: events,
    stoppedSessionIds: _stops.stream,
    plugins: _plugins,
    service: RefusedTurnService(
      agents: _agents,
      notices: notices,
      waiting: WaitingAnswerService(
        agents: _agents,
        keptNotices: _keptNotices,
        messages: _messages,
        pages: _pages,
        todos: _todos,
      ),
      unreachable: unreachable,
      events: events,
    ),
  );

  this {
    _listener.start();
  }

  Future<void> plugin({required _Login state}) async {
    _plugins.publish(login: state, generation: generation);
    await pumpEventQueue();
  }

  Future<void> _event({required NormalizedBridgeEvent event}) async {
    events.controller.add((
      pluginId: "claude",
      generation: generation,
      event: event,
      allowDuringStop: false,
      terminalHandoffConsumed: null,
    ));
    await pumpEventQueue();
  }

  Future<void> status({required String sessionId, required SessionStatus status}) => _event(
    event: NormalizedStatusEvent(sessionId: sessionId, status: status),
  );

  Future<void> stop({required String sessionId, bool ends = true}) async {
    _stops.add(sessionId);
    if (ends) await status(sessionId: sessionId, status: const SessionStatus.idle());
  }

  Future<void> turn({required String sessionId}) async {
    await status(sessionId: sessionId, status: const SessionStatus.busy(since: null));
    await status(sessionId: sessionId, status: const SessionStatus.idle());
  }

  Future<void> refusedTurn({required String sessionId}) async {
    await status(sessionId: sessionId, status: const SessionStatus.busy(since: null));
    await refused(sessionId: sessionId);
    await status(sessionId: sessionId, status: const SessionStatus.idle());
  }

  Future<void> refused({required String sessionId}) => _event(
    event: NormalizedOtherEvent(event: BridgeSseSessionSignInFailed(sessionID: sessionId, failsHarness: true)),
  );

  Future<void> dispose() => _listener.dispose();
}

class _Events() implements SessionEventDispatcher {
  final StreamController<NormalizedSourcedBridgeEvent> controller = StreamController.broadcast(sync: true);
  Future<void> settles = Future.value();

  @override
  Stream<NormalizedSourcedBridgeEvent> get events => controller.stream;

  @override
  Future<void> settled({required String pluginId}) => settles;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Plugins() implements PluginLifecycleRepository {
  final StreamController<List<PluginRuntimeSnapshot>> _snapshots = StreamController.broadcast();
  _Login _login = _Login.fine;
  int _generation = 1;

  void publish({required _Login login, required int generation}) {
    _login = login;
    _generation = generation;
    _snapshots.add(snapshot);
  }

  @override
  Stream<List<PluginRuntimeSnapshot>> get snapshots => _snapshots.stream;

  @override
  List<PluginRuntimeSnapshot> get snapshot {
    final signedOut = _login == _Login.signedOut;
    return [
      PluginRuntimeSnapshot(
        pluginId: "claude",
        projectOwnership: PluginProjectOwnership.native,
        setup: signedOut ? const PluginSetupAuthenticationRequired(actionHint: null) : const PluginSetupReady(),
        setupSource: signedOut ? PluginSetupSource.authenticationFailure : PluginSetupSource.inspection,
        accessGate: PluginRuntimeAccessGate.enabled,
        startAllowed: !signedOut,
        generation: _generation,
        state: signedOut ? const PluginRuntimeBlocked() : const PluginRuntimeActive(),
        workState: PluginWorkState.unknown,
        leaseCount: 0,
        transition: PluginRuntimeTransition.none,
        generationResidency: null,
        signInCheckDue: _login != _Login.fine,
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Unreachable() implements UnreachableAgentService {
  final List<String> told = [];
  final List<bool> continues = [];

  @override
  Future<void> tellSignInFailed({
    required String sessionId,
    required bool turnEnded,
    required bool continuesByItself,
  }) async {
    expect(turnEnded, isTrue);
    told.add(sessionId);
    continues.add(continuesByItself);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> sent = [];
  Future<void> Function()? beforeBuild;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    await beforeBuild?.call();
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    sent.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
