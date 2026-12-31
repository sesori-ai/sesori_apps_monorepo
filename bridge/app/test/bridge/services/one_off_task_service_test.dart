import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/one_off_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_continuation_record.dart";
import "package:sesori_bridge/src/repositories/models/session_quietness.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/one_off_task_repository.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/session_continuation_repository.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/one_off_task_service.dart";
import "package:sesori_bridge/src/services/sesori_agent_service.dart";
import "package:sesori_bridge/src/services/session_creation_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart";
import "package:test/test.dart";

import "../../helpers/agent_page_test_support.dart";
import "../../helpers/in_memory_bridge_settings_api.dart";
import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late OneOffTaskRepository tasks;
  late SessionInterruptionRepository interruptions;
  late _Sessions sessions;
  late _Continuations continuations;
  late _Creation creation;
  late TestChatHistory history;
  late RecordingSessionNotices notices;
  late OneOffTaskService service;
  late SesoriAgent seo;
  late DateTime now;
  var messages = 0;

  Future<void> insertSession({required String id}) => insertTestSession(
    db: db,
    sessionId: id,
    backendSessionId: "backend-$id",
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

  Future<String> start({String name = "Check it", String caller = "seo"}) async {
    final session = await service.start(
      caller: SesoriToolCaller(sessionId: caller),
      name: name,
      prompt: "Look at the change.",
      pluginId: "codex",
      accountId: null,
      model: null,
      variant: null,
      folder: null,
    );
    return session.id;
  }

  Future<void> prompted({required String sessionId}) => history.service.captureMessage(
    sessionId: sessionId,
    message: Message.user(
      id: "m${messages++}",
      sessionID: sessionId,
      agent: null,
      time: null,
      promptId: null,
      invocation: null,
      handoff: null,
    ),
  );

  Future<void> replied({required String sessionId, required String text}) async {
    final id = "m${messages++}";
    await history.service.captureMessage(
      sessionId: sessionId,
      message: Message.assistant(
        id: id,
        sessionID: sessionId,
        agent: null,
        modelID: null,
        providerID: null,
        time: null,
        sender: MessageSender.agent,
        notice: null,
      ),
    );
    await history.service.capturePart(
      sessionId: sessionId,
      part: MessagePart.text(id: "$id-text", sessionID: sessionId, messageID: id, text: text),
    );
  }

  Future<void> failed({required String sessionId, required MessageErrorKind kind}) => history.service.captureMessage(
    sessionId: sessionId,
    message: Message.error(
      id: "m${messages++}",
      sessionID: sessionId,
      agent: null,
      modelID: null,
      providerID: null,
      errorName: "error",
      errorMessage: "The model is overloaded",
      kind: kind,
      time: null,
    ),
  );

  /// Lets the grace pass, checks twice, and returns what was told since.
  Future<List<({String sessionId, String summary, String guidance})>> report() async {
    now = now.add(OneOffTaskService.startupGrace);
    notices.delivered.clear();
    await service.reportFinished();
    await service.reportFinished();
    await pumpEventQueue();
    return [
      for (final sent in notices.delivered)
        (sessionId: sent.sessionId, summary: sent.notice.summary, guidance: sent.notice.guidance),
    ];
  }

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    now = DateTime.utc(2026, 12, 31, 9);
    final clock = Clock(() => now);
    final profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    tasks = OneOffTaskRepository(dao: OneOffTaskDao(database: db));
    interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
    sessions = _Sessions(db: db);
    continuations = _Continuations();
    creation = _Creation(insertSession: insertSession, db: db);
    history = createTestChatHistory();
    notices = RecordingSessionNotices();
    final settings = await loadTestBridgeSettings(config: null);
    addTearDown(settings.dispose);
    service = OneOffTaskService(
      tasks: tasks,
      agents: agents,
      sessions: sessions,
      interruptions: interruptions,
      continuations: continuations,
      agentService: _AgentService(),
      sessionCreation: creation,
      history: history.service,
      notices: testKeptNotices(notices: notices, database: db),
      settings: settings,
      projectIdentity: ProjectCatalogIdentityCalculator(
        scratchRoot: "/scratch",
        scratchRootRealPath: "/scratch",
        pathContext: p.context,
      ),
      clock: clock,
    );
    final profile = await profiles.createProfile(
      name: "A",
      orchestratorPluginId: "fake",
      orchestratorAccountId: null,
    );
    await insertSession(id: "seo");
    seo = await agents.addAgent(
      profileId: profile.id,
      role: SesoriAgentRole.agent,
      name: "SEO",
      label: null,
      sessionId: "seo",
      pluginId: "fake",
    );
  });

  test("starts a session in YOLO under the task's name, then tells its answer once", () async {
    final task = await start();

    expect(creation.requests.single.parts, [const PromptPart.text(text: "Look at the change.")]);
    expect(creation.requests.single.projectId, "/scratch");
    expect(creation.contexts.single, contains("ask nobody"));
    expect(sessions.approvals, {task: SessionApprovalMode.yolo});
    expect(sessions.titles, {task: "Check it"});
    expect(continuations.enabled, {task: true});

    await prompted(sessionId: task);
    await replied(sessionId: task, text: "Two bugs found.");
    await service.reportFinished();
    expect(notices.delivered, isEmpty, reason: "its turn may not show yet");

    final told = (await report()).single;
    expect(told.sessionId, "seo");
    expect(told.summary, "“Check it” is done");
    expect(told.guidance, allOf(contains("session_id: $task"), contains("Its answer"), endsWith("Two bugs found.")));
    expect(notices.delivered.single.timing, SessionNoticeTiming.derived);
    expect(
      notices.delivered.single.notice.detail,
      SesoriNotice.oneOffTaskEnded(
        sessionId: task,
        projectId: "/scratch",
        name: "Check it",
        harnessName: "Codex",
        done: true,
        preview: "Two bugs found.",
      ),
    );
    expect(await report(), isEmpty);
  });

  test("the card shows why a task has no answer, and only the start of a long one", () async {
    await start(name: "Silent");
    await report();
    expect(
      notices.delivered.single.notice.detail,
      isA<SesoriNoticeOneOffTaskEnded>()
          .having((detail) => detail.done, "done", isFalse)
          .having((detail) => detail.preview, "preview", "It ended without an answer."),
    );

    final long = await start(name: "Long");
    await prompted(sessionId: long);
    await replied(sessionId: long, text: "word " * 400);
    await report();
    expect(
      notices.delivered.single.notice.detail,
      isA<SesoriNoticeOneOffTaskEnded>().having(
        (detail) => detail.preview,
        "preview",
        allOf(endsWith("word word…"), hasLength(lessThanOrEqualTo(OneOffTaskService.previewLength + 1))),
      ),
    );
  });

  test("only Sesori and its agents start one", () async {
    await expectLater(
      start(caller: "plain"),
      throwsA(
        isA<SesoriAgentRefusedException>().having((error) => error.reason, "reason", SesoriAgentRefusal.notSesori),
      ),
    );
    expect(creation.requests, isEmpty);
  });

  test("waits while the task works, asks the user or waits out a usage limit", () async {
    final task = await start();
    await interruptions.markRunning(sessionId: task, at: now);
    expect(await report(), isEmpty);
    await interruptions.clearRunning(sessionId: task);

    for (final quietness in [SessionQuietness.working, SessionQuietness.awaitingUser]) {
      sessions.quietness = quietness;
      expect(await report(), isEmpty, reason: quietness.name);
    }
    sessions.quietness = SessionQuietness.quiet;
    continuations.outcome = SessionContinuationOutcome.resetKnown(
      errorMessageId: "e",
      observedAt: now,
      resetAt: now.add(const Duration(hours: 1)),
      heldUntil: null,
    );
    expect(await report(), isEmpty);

    // The continuation is being sent: idle at one check, running at the next.
    continuations.outcome = SessionContinuationOutcome.consumed(errorMessageId: "e", promptId: "p", attemptedAt: now);
    await service.reportFinished();
    await interruptions.markRunning(sessionId: task, at: now);
    expect(await report(), isEmpty);
    await interruptions.clearRunning(sessionId: task);
    await service.reportFinished();
    expect(notices.delivered, isEmpty);

    // Nothing moves it on by itself, so its asker must hear of it.
    continuations
      ..outcome = SessionContinuationOutcome.resetKnown(
        errorMessageId: "e",
        observedAt: now,
        resetAt: now.add(const Duration(hours: 1)),
        heldUntil: null,
      )
      ..enabled[task] = false;
    expect((await report()).single.summary, "“Check it” didn't finish");
  });

  test("says how a task ended that gave no answer, failed, was stopped or was cut off", () async {
    await start(name: "Silent");
    expect((await report()).single.guidance, endsWith("It ended without an answer."));

    final failing = await start(name: "Failing");
    await prompted(sessionId: failing);
    await replied(sessionId: failing, text: "Reading the files.");
    await failed(sessionId: failing, kind: MessageErrorKind.failure);
    final failure = (await report()).single;
    expect(failure.summary, "“Failing” didn't finish");
    expect(
      failure.guidance,
      allOf(
        contains("It ended with this error: The model is overloaded"),
        contains("The last thing it wrote"),
        endsWith("Reading the files."),
      ),
    );

    final stopped = await start(name: "Stopped");
    await prompted(sessionId: stopped);
    await failed(sessionId: stopped, kind: MessageErrorKind.stopped);
    expect((await report()).single.guidance, endsWith("The user stopped it."));

    final cut = await start(name: "Cut off");
    await SessionInterruptionDao(database: db).upsertInterruption(
      row: SessionInterruptionDto(sessionId: cut, afterMessageId: "m", acknowledged: false),
    );
    expect((await report()).single.guidance, contains("It was cut off when the bridge stopped."));
  });

  test("an error a later turn got past is not the task's end", () async {
    final task = await start();
    await prompted(sessionId: task);
    await failed(sessionId: task, kind: MessageErrorKind.failure);
    await prompted(sessionId: task);
    await replied(sessionId: task, text: "Done now.");
    expect((await report()).single.summary, "“Check it” is done");
  });

  test("an earlier turn's reply is not the answer of a turn that only failed", () async {
    final task = await start();
    await prompted(sessionId: task);
    await replied(sessionId: task, text: "First answer.");
    await prompted(sessionId: task);
    await failed(sessionId: task, kind: MessageErrorKind.failure);
    expect((await report()).single.guidance, isNot(contains("First answer.")));
  });

  test("runs at the model's own effort when none was asked for", () async {
    await start();
    expect(creation.requests.single.variant, const SessionVariant(id: "medium"));
  });

  test("cuts a very long answer", () async {
    final task = await start();
    await prompted(sessionId: task);
    await replied(sessionId: task, text: "a" * (OneOffTaskService.maxAnswerLength + 1));
    expect(
      (await report()).single.guidance,
      endsWith("${"a" * OneOffTaskService.maxAnswerLength}\n(Cut here; the session has the rest.)"),
    );
  });

  test("tells the asker in the session it moved to, and nobody once it retired", () async {
    await start();
    await insertSession(id: "seo-moved");
    await agents.moveSession(
      agent: seo,
      sessionId: "seo-moved",
      pluginId: "fake",
      movedImagePath: ({required path}) => path,
    );
    agents.publishSessionMove(agent: seo, sessionId: "seo-moved");
    expect((await report()).single.sessionId, "seo-moved");

    await start(caller: "seo-moved");
    await agents.retire(agentId: seo.id);
    expect(await report(), isEmpty);
    expect(await tasks.unreported(), isEmpty);
  });

  test("refuses a fourth task while three work, and counts none that waits for a limit", () async {
    for (final name in ["One", "Two", "Three"]) {
      await start(name: name);
    }
    await expectLater(
      start(name: "Four"),
      throwsA(isA<OneOffTaskLimitException>().having((error) => error.working, "working", ["One", "Two", "Three"])),
    );

    // Past the grace only a running turn counts.
    now = now.add(OneOffTaskService.startupGrace);
    final running = (await tasks.unreported()).first.sessionId;
    await interruptions.markRunning(sessionId: running, at: now);
    await start(name: "Four");
    await start(name: "Five");
    await expectLater(start(name: "Six"), throwsA(isA<OneOffTaskLimitException>()));
  });

  test("starts asked for at once never go past the limit", () async {
    final results = await Future.wait([
      for (var index = 0; index < 5; index++)
        start(name: "Task $index").then((_) => true, onError: (Object _) => false),
    ]);
    expect(results.where((started) => started), hasLength(OneOffTaskService.maxWorking));
  });

  test("one task that can't be read does not hold up the next", () async {
    final broken = await start(name: "Broken");
    await start(name: "Fine");
    sessions.unreadable.add(broken);
    expect((await report()).single.summary, "“Fine” didn't finish");
    expect((await tasks.unreported()).single.name, "Broken");
  });
}

class _Creation({
  required final Future<void> Function({required String id}) insertSession,
  required final AppDatabase db,
}) implements SessionCreationService {
  final List<CreateSessionRequest> requests = [];
  final List<String> contexts = [];

  @override
  Future<Session> createOneOffTaskSession({
    required CreateSessionRequest request,
    required String taskContext,
    required Future<void> Function({required String sessionId}) register,
  }) async {
    requests.add(request);
    contexts.add(taskContext);
    final id = "task-${requests.length}";
    await db.transaction(() async {
      await insertSession(id: id);
      await register(sessionId: id);
    });
    return Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: id,
      pluginId: request.pluginId,
      projectID: request.projectId,
      directory: request.projectId,
      parentID: null,
      title: null,
      time: null,
      promptDefaults: null,
      lastUserActivityAt: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AgentService() implements SesoriAgentService {
  @override
  String harnessName({required String pluginId}) => "Codex";

  @override
  Future<({String? projectId, AgentModel? selection})> checkedStart({
    required String pluginId,
    required String? folder,
    required PromptModel? model,
    required SessionVariant? variant,
    required String context,
  }) async => (
    projectId: folder,
    selection: const AgentModel(providerID: "openai", modelID: "gpt", variant: "medium"),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sessions({required final AppDatabase db}) implements SessionRepository {
  final Map<String, SessionApprovalMode?> approvals = {};
  final Map<String, String?> titles = {};
  final Set<String> unreadable = {};
  SessionQuietness quietness = SessionQuietness.quiet;

  @override
  Future<Session?> setApprovalOverride({
    required String sessionId,
    required SessionApprovalMode? approvalOverride,
  }) async {
    approvals[sessionId] = approvalOverride;
    return null;
  }

  @override
  Future<bool> setSessionTitleIfStored({required String sessionId, required String? title}) async {
    titles[sessionId] = title;
    return true;
  }

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) => singlePluginSessionRepository(
    plugin: FakeBridgePlugin(),
    sessionDao: db.sessionDao,
    projectsDao: db.projectsDao,
    unseenCalculator: const SessionUnseenCalculator(),
  ).getStoredSession(sessionId: sessionId);

  @override
  Future<SessionQuietness> getSessionQuietness({required String sessionId}) async =>
      unreadable.contains(sessionId) ? throw StateError("unreadable") : quietness;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Continuations() implements SessionContinuationRepository {
  final Map<String, bool> enabled = {};
  SessionContinuationOutcome outcome = const SessionContinuationOutcome.none();

  @override
  Future<void> setEnabledAlreadyReserved({required String sessionId, required bool enabled}) async =>
      this.enabled[sessionId] = enabled;

  @override
  Future<SessionContinuationRecord> read({required String sessionId}) async =>
      SessionContinuationRecord(sessionId: sessionId, enabled: enabled[sessionId] ?? false, outcome: outcome);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
