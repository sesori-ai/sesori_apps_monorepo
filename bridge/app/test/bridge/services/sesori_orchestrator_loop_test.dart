import "dart:async";

import "package:clock/clock.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/listeners/sesori_delivery_listener.dart";
import "package:sesori_bridge/src/repositories/agent_outage_repository.dart";
import "package:sesori_bridge/src/repositories/models/normalized_bridge_event.dart";
import "package:sesori_bridge/src/repositories/models/prompt_acceptance.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/sesori_message.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/session_quietness.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_bridge/src/repositories/trackers/sesori_message_hold_tracker.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/services/inbox_service.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/legacy_task_adoption_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/sesori_agent_service.dart";
import "package:sesori_bridge/src/services/sesori_message_service.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_event_dispatcher.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/work_list_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show parseSessionNotice;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginBusyPromptHandling, PluginOperationException, PluginPromptDeferredException;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/fake_pull_request_watch_service.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

/// The orchestrator loop end to end inside the bridge: Sesori's
/// `message_agent` and an agent's `message_sesori` through the outbox and the
/// real [SessionNoticeService], on a fake harness that steers and one that
/// stops its turn. Only the harness edges (prompts, quietness, idle events
/// and each plugin's busy handling) are fakes.
void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late _Sessions sessions;
  late _Prompts prompts;
  late _Events events;
  late SesoriMessageService messages;
  late SesoriAgent coder;

  SesoriMessageService buildService() {
    final operations = SessionOperationDispatcher(sessionRepository: sessions);
    addTearDown(operations.dispose);
    final clock = Clock.fixed(DateTime.utc(2026, 12, 10, 9));
    final notices = SessionNoticeService(
      sessions: sessions,
      operations: operations,
      prompts: prompts,
      events: events,
      plugins: _Plugins(),
      tasks: _Tasks(),
      agents: agents,
      mutations: _Mutations(),
      aborts: _Aborts(),
      outages: AgentOutageRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: clock,
      ),
    );
    return SesoriMessageService(
      agents: agents,
      messages: SesoriMessageRepository(
        dao: SesoriToolRecordDao(database: db),
        clock: clock,
      ),
      notices: notices,
      work: WorkListService(
        agents: agents,
        work: WorkListRepository(dao: SesoriToolRecordDao(database: db)),
        pages: QuestionPageRepository(
          dao: SesoriQuestionPageDao(database: db),
          clock: clock,
        ),
        todos: TodoRepository(
          dao: SesoriTodoDao(database: db),
          clock: clock,
        ),
        pullRequests: FakePullRequestWatchService(),
        notices: notices,
        clock: clock,
      ),
      holds: SesoriMessageHoldTracker(),
    );
  }

  /// Sets up one profile whose orchestrator runs on [sesoriPlugin] and whose
  /// agent "Coder" runs on [coderPlugin].
  Future<void> setUpProfile({required String sesoriPlugin, required String coderPlugin}) async {
    sessions.plugins = {"sesori": sesoriPlugin, "coder": coderPlugin};
    final profiles = await loadTestSesoriProfiles(database: db);
    final profile = await profiles.createProfile(
      name: "Main",
      orchestratorPluginId: sesoriPlugin,
      orchestratorAccountId: null,
    );
    for (final (sessionId, pluginId) in [("sesori", sesoriPlugin), ("coder", coderPlugin)]) {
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
    }
    await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.orchestrator,
      name: "Sesori",
      label: null,
      sessionId: "sesori",
      pluginId: sesoriPlugin,
    );
    coder = await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.agent,
      name: "Coder",
      label: null,
      sessionId: "coder",
      pluginId: coderPlugin,
    );
    await agents.markOpeningNoticeSent(agentId: coder.id, sessionId: coder.sessionId);
  }

  Future<void> messageCoder({required String text}) async {
    await messages.messageAgent(
      caller: const SesoriToolCaller(sessionId: "sesori"),
      agentId: coder.id,
      text: text,
      workItem: null,
    );
    await pumpEventQueue();
  }

  Future<void> messageSesori({required String text}) async {
    await messages.messageSesori(
      caller: const SesoriToolCaller(sessionId: "coder"),
      text: text,
    );
    await pumpEventQueue();
  }

  Future<void> endTurn({required String sessionId}) async {
    sessions.quietness[sessionId] = SessionQuietness.quiet;
    events.idle(sessionId: sessionId);
    await pumpEventQueue();
  }

  Future<List<SesoriMessage>> conversation() => SesoriMessageRepository(
    dao: SesoriToolRecordDao(database: db),
    clock: clock,
  ).messagesOf(agentSessionId: coder.sessionId);

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    agents = await loadTestSesoriAgents(database: db);
    sessions = _Sessions();
    prompts = _Prompts();
    events = _Events();
    messages = buildService();
  });

  test("a working agent on a steering harness takes Sesori's message into its turn", () async {
    await setUpProfile(sesoriPlugin: _steering, coderPlugin: _steering);
    sessions.quietness["coder"] = SessionQuietness.working;

    await messageCoder(text: "Fix the login bug.");

    final sent = prompts.sent.single;
    expect(sent.sessionId, "coder");
    expect(parseSessionNotice(text: sent.text)?.summary, "Fix the login bug.");
    expect(
      sent.mark,
      isA<PromptStampNotice>().having((mark) => mark.detail, "detail", isA<SesoriNoticeAgentMessage>()),
    );
    expect((await conversation()).single.sentAt, isNotNull);
  });

  test(
    "a working agent on a harness that stops its turn hears Sesori's messages together once the turn ends",
    () async {
      await setUpProfile(sesoriPlugin: _steering, coderPlugin: _stopping);
      sessions.quietness["coder"] = SessionQuietness.working;

      await messageCoder(text: "Fix the login bug.");
      await messageCoder(text: "Then run the tests.");

      expect(prompts.sent, isEmpty);
      expect([for (final message in await conversation()) message.sentAt], [null, null]);

      await endTurn(sessionId: "coder");

      final sent = prompts.sent.single;
      expect(sent.sessionId, "coder");
      expect(parseSessionNotice(text: sent.text)?.summary, contains("Fix the login bug."));
      expect(parseSessionNotice(text: sent.text)?.summary, contains("Then run the tests."));
      expect([for (final message in await conversation()) message.sentAt != null], [true, true]);
    },
  );

  for (final (name, sesoriPlugin, coderPlugin) in [
    ("Sesori steers and the agent stops its turn", _steering, _stopping),
    ("Sesori stops its turn and the agent steers", _stopping, _steering),
  ]) {
    test("a full round trip while both are working: $name", () async {
      await setUpProfile(sesoriPlugin: sesoriPlugin, coderPlugin: coderPlugin);
      sessions.quietness["sesori"] = SessionQuietness.working;
      sessions.quietness["coder"] = SessionQuietness.working;

      // Sesori asks from inside its own turn.
      await messageCoder(text: "Audit the pricing page.");
      final coderSteers = coderPlugin == _steering;
      expect([for (final sent in prompts.sent) sent.sessionId], coderSteers ? ["coder"] : isEmpty);
      if (!coderSteers) await endTurn(sessionId: "coder");
      expect([for (final sent in prompts.sent) sent.sessionId], ["coder"]);

      // The agent answers from its turn.
      sessions.quietness["coder"] = SessionQuietness.working;
      await messageSesori(text: "Done: 3 fixes.");
      final sesoriSteers = sesoriPlugin == _steering;
      expect([for (final sent in prompts.sent) sent.sessionId], sesoriSteers ? ["coder", "sesori"] : ["coder"]);
      if (!sesoriSteers) await endTurn(sessionId: "sesori");

      expect([for (final sent in prompts.sent) sent.sessionId], ["coder", "sesori"]);
      final reply = parseSessionNotice(text: prompts.sent.last.text);
      expect(reply?.summary, "Done: 3 fixes.");
      expect(reply?.frame?.kind, "agentMessage");
      expect(
        [for (final message in await conversation()) (message.direction, message.sentAt != null)],
        unorderedEquals([(SesoriMessageDirection.toAgent, true), (SesoriMessageDirection.toSesori, true)]),
      );
    });
  }

  test("a message still waiting on a turn when the bridge stops arrives after the restart, once", () async {
    await setUpProfile(sesoriPlugin: _steering, coderPlugin: _stopping);
    sessions.quietness["coder"] = SessionQuietness.working;
    await messageCoder(text: "Fix the login bug.");

    await events.close();
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);
    expect((await conversation()).single.sentAt, isNull);

    // The restarted bridge resumes the outbox while the agent is still busy.
    events = _Events();
    messages = buildService();
    final resumed = messages.resumePending(agentId: null);
    await pumpEventQueue();
    expect(prompts.sent, isEmpty);

    await endTurn(sessionId: "coder");
    await resumed;
    expect(prompts.sent.single.sessionId, "coder");
    expect((await conversation()).single.sentAt, isNotNull);

    await messages.resumePending(agentId: null);
    expect(prompts.sent, hasLength(1));
  });

  test("a message sent after a deferred one never overtakes it, though the harness could steer it", () async {
    await setUpProfile(sesoriPlugin: _steering, coderPlugin: _steering);
    sessions.quietness["coder"] = SessionQuietness.working;
    prompts.deferNext = 1;
    await messageCoder(text: "First.");
    await messageCoder(text: "Second.");
    expect(prompts.sent, isEmpty, reason: "the second waits behind the deferred first");

    await endTurn(sessionId: "coder");
    await pumpEventQueue();
    final summaries = [for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary ?? ""];
    final heard = summaries.join("\n");
    expect(heard.indexOf("First."), lessThan(heard.indexOf("Second.")));
    expect(heard.indexOf("First."), isNonNegative);
    expect([for (final message in await conversation()) message.sentAt != null], [true, true]);
  });

  test("a message behind a deferred one is not sent before it, and a restart keeps their order", () async {
    await setUpProfile(sesoriPlugin: _steering, coderPlugin: _steering);
    sessions.quietness["coder"] = SessionQuietness.working;
    prompts.deferNext = 1;
    await messageCoder(text: "First.");
    await messageCoder(text: "Second.");
    expect([for (final message in await conversation()) message.sentAt], [null, null]);

    await events.close();
    await pumpEventQueue();
    events = _Events();
    messages = buildService();
    final resumed = messages.resumePending(agentId: null);
    await pumpEventQueue();
    await endTurn(sessionId: "coder");
    await resumed;

    final heard = [for (final sent in prompts.sent) parseSessionNotice(text: sent.text)?.summary ?? ""].join("\n");
    expect(heard.indexOf("First."), isNonNegative);
    expect(heard.indexOf("First."), lessThan(heard.indexOf("Second.")));
    expect([for (final message in await conversation()) message.text], ["First.", "Second."]);
    expect([for (final message in await conversation()) message.sentAt != null], [true, true]);
  });

  test("a message a steering harness defers stays unsent through a restart and arrives once at the idle", () async {
    await setUpProfile(sesoriPlugin: _steering, coderPlugin: _steering);
    sessions.quietness["coder"] = SessionQuietness.working;
    prompts.deferring.add("coder");
    await messageCoder(text: "Fix the login bug.");
    expect(prompts.attempts, 1);
    expect(prompts.sent, isEmpty);
    expect((await conversation()).single.sentAt, isNull);

    await events.close();
    await pumpEventQueue();
    events = _Events();
    messages = buildService();
    final resumed = messages.resumePending(agentId: null);
    await pumpEventQueue();
    expect(prompts.attempts, 2, reason: "the restarted bridge tries the unsent message again");
    expect(prompts.sent, isEmpty);

    // The user stops the turn; the idle it ends with lets the message out.
    prompts.deferring.clear();
    await endTurn(sessionId: "coder");
    await resumed;
    expect(prompts.sent.single.sessionId, "coder");
    expect((await conversation()).single.sentAt, isNotNull);
  });

  group("messages to a harness that could not start", () {
    late BehaviorSubject<List<String>> ready;

    /// Starts the listener on what is ready now, as the bridge's start does.
    void startDeliveries() {
      final listener = SesoriDeliveryListener(
        readyPluginIds: ready.stream,
        agents: _NoOpeningNotices(),
        messages: messages,
        work: _NoWorkChanges(),
        inbox: _NoAnswers(),
        legacyTasks: _NoAdoptedDuties(),
        keptNotices: _NoKeptNotices(),
      )..start();
      addTearDown(listener.dispose);
    }

    setUp(() async {
      ready = BehaviorSubject.seeded([_steering]);
      addTearDown(ready.close);
      await setUpProfile(sesoriPlugin: _steering, coderPlugin: _stopping);
      prompts.signedOut.add("coder");
    });

    test("go out once, together, when it can start again", () async {
      startDeliveries();
      await messageCoder(text: "Fix the login bug.");
      await messageCoder(text: "Then run the tests.");
      expect(prompts.sent, isEmpty);
      expect([for (final message in await conversation()) message.sentAt], [null, null]);

      prompts.signedOut.clear();
      ready.add([_steering, _stopping]);
      await pumpEventQueue();

      final sent = prompts.sent.single;
      expect(sent.sessionId, "coder");
      expect(parseSessionNotice(text: sent.text)?.summary, contains("Fix the login bug."));
      expect(parseSessionNotice(text: sent.text)?.summary, contains("Then run the tests."));
      expect([for (final message in await conversation()) message.sentAt != null], [true, true]);
    });

    test("go out once when it turns ready during the startup delivery and then flips", () async {
      await messageCoder(text: "Fix the login bug.");
      prompts.signedOut.clear();
      // Every run below waits for this turn, so they all overlap.
      sessions.quietness["coder"] = SessionQuietness.working;

      startDeliveries();
      for (var flip = 0; flip < 3; flip++) {
        ready.add([_steering, _stopping]);
        ready.add([_steering]);
      }
      ready.add([_steering, _stopping]);
      await pumpEventQueue();
      expect(prompts.sent, isEmpty);

      await endTurn(sessionId: "coder");
      await endTurn(sessionId: "coder");

      expect(prompts.sent.single.sessionId, "coder");
      expect((await conversation()).single.sentAt, isNotNull);
    });
  });
}

const _steering = "fake-steer";
const _stopping = "fake-stop-turn";

final class _Sessions() implements SessionRepository {
  Map<String, String> plugins = {};
  final Map<String, SessionQuietness> quietness = {};

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => switch (plugins[sessionId]) {
    null => null,
    final pluginId => Session(
      id: sessionId,
      pluginId: pluginId,
      projectID: "/scratch",
      directory: "/scratch",
      parentID: null,
      title: null,
      time: const SessionTime(created: 1, updated: 2, archived: null),
      promptDefaults: null,
      branchName: null,
      lastUserActivityAt: null,
      autoContinuation: null,
      approvalOverride: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    ),
  };

  @override
  Future<SessionQuietness> getSessionQuietness({required String sessionId}) async =>
      quietness[sessionId] ?? SessionQuietness.quiet;

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async => (rootSessionId: sessionId, pluginId: plugins[sessionId] ?? _steering);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Prompts() implements SessionPromptService {
  final List<({String sessionId, String text, BridgePromptMark? mark})> sent = [];

  /// Sessions whose harness defers every send: it can neither send now nor
  /// steer into the running turn.
  final Set<String> deferring = {};

  /// How many sends the harness defers next, whatever the session.
  int deferNext = 0;
  int attempts = 0;

  /// Sessions whose harness cannot start, so every send is refused.
  final Set<String> signedOut = {};

  @override
  Future<T> sendWithDefaults<T>({
    required String sessionId,
    required SessionPromptDefaults? defaults,
    required Future<T> Function(PromptSettings settings) send,
  }) => send(SessionPromptService.settingsFrom(defaults: defaults));

  @override
  Future<PromptAcceptance> sendPromptAlreadyReserved({
    required String sessionId,
    required String promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required String? command,
    required CommandSource? commandSource,
    required BridgePromptMark? mark,
    required String? runContext,
  }) async {
    attempts++;
    if (signedOut.contains(sessionId)) {
      throw const PluginOperationException(operation: "sendPrompt", statusCode: 503, message: "signed out");
    }
    if (deferring.contains(sessionId)) throw const PluginPromptDeferredException(operation: "sendPrompt");
    if (deferNext > 0) {
      deferNext--;
      throw const PluginPromptDeferredException(operation: "sendPrompt");
    }
    sent.add((
      sessionId: sessionId,
      text: [
        for (final part in parts)
          if (part case PromptPartText(:final text)) text,
      ].join(),
      mark: mark,
    ));
    return const PromptAcceptance(reachesAgent: null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Events() implements SessionEventDispatcher {
  final StreamController<NormalizedSourcedBridgeEvent> _controller = StreamController.broadcast();

  void idle({required String sessionId}) => _controller.add((
    pluginId: _steering,
    generation: 1,
    event: NormalizedStatusEvent(sessionId: sessionId, status: const SessionStatus.idle()),
    allowDuringStop: false,
    terminalHandoffConsumed: null,
  ));

  Future<void> close() => _controller.close();

  @override
  Stream<NormalizedSourcedBridgeEvent> get events => _controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// [_steering] steers a prompt into a running turn; [_stopping] stops the
/// turn first, so notices wait for it to end.
final class _Plugins() implements PluginLifecycleService {
  @override
  Stream<String> get stoppedPluginIds => const Stream.empty();

  @override
  bool isStopping({required String pluginId}) => false;

  @override
  PluginBusyPromptHandling? busyPromptHandling({required String pluginId}) => switch (pluginId) {
    _steering => PluginBusyPromptHandling.steer,
    _stopping => PluginBusyPromptHandling.stopTurn,
    _ => null,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Tasks() implements ScheduledTaskRepository {
  @override
  Future<Map<String, SessionScheduledTaskMark>> marksOfSessions({required Set<String> sessionIds}) async => {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Mutations() implements SessionMutationDispatcher {
  @override
  Stream<LocalSessionMutation> get mutations => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Aborts() implements SessionAbortService {
  @override
  Stream<String> get abortStartedSessions => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NoOpeningNotices() implements SesoriAgentService {
  @override
  Future<void> resumeOpeningNotices({required String? agentId}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NoWorkChanges() implements WorkListService {
  @override
  Future<void> resumePending({required String? agentId}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NoAnswers() implements InboxService {
  @override
  Future<void> resumePending() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NoKeptNotices() implements KeptNoticeService {
  @override
  Future<void> resumePending() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NoAdoptedDuties() implements LegacyTaskAdoptionService {
  @override
  Future<void> resumePending() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
