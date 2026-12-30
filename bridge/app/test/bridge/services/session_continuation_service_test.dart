import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_question_page_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_todo_dao.dart";
import "package:sesori_bridge/src/api/database/daos/sesori_tool_record_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_continuation_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_wake_up_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/models/kept_notice.dart";
import "package:sesori_bridge/src/repositories/models/prompt_acceptance.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_continuation_record.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/session_readiness.dart";
import "package:sesori_bridge/src/repositories/question_page_repository.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_message_repository.dart";
import "package:sesori_bridge/src/repositories/session_continuation_repository.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_wake_up_repository.dart";
import "package:sesori_bridge/src/repositories/todo_repository.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_bridge/src/repositories/work_list_repository.dart";
import "package:sesori_bridge/src/routing/set_session_auto_continuation_handler.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/chat_history_service.dart";
import "package:sesori_bridge/src/services/check_in_service.dart";
import "package:sesori_bridge/src/services/kept_notice_service.dart";
import "package:sesori_bridge/src/services/session_continuation_service.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_bridge/src/services/session_view_service.dart";
import "package:sesori_bridge/src/services/waiting_answer_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginOperationException;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/in_memory_bridge_settings_api.dart";
import "../../helpers/kept_notice_test_support.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/scripted_session_notices.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart" show RequestHandlerTestMatching, makeRequest;

void main() {
  late AppDatabase db;
  late PluginRuntime runtime;
  late _OutcomeRepository records;
  late _Sessions sessions;
  late _History history;
  late SessionOperationDispatcher operations;
  late _Prompts prompts;
  late _Mutations mutations;
  late SessionViewService views;
  late SessionContinuationService service;
  late DateTime now;
  late BridgeSettingsRepository bridgeSettings;
  late CheckInService checkIns;
  late SesoriAgentRepository roster;
  late KeptNoticeService keptNotices;
  late SesoriMessageRepository messages;
  late QuestionPageRepository pages;
  late TodoRepository todos;
  final roles = <String, SesoriAgentRole>{};
  final retired = <String>{};
  final observed = DateTime.utc(2026, 9, 24, 9);
  final reset = observed.add(const Duration(days: 3));

  /// Starts the services as a bridge does, from what is stored.
  void start({required SessionNoticeService notices}) {
    keptNotices = testKeptNotices(notices: notices, database: db);
    service = SessionContinuationService(
      continuations: records,
      sessions: sessions,
      history: history,
      views: views,
      operations: operations,
      prompts: prompts,
      mutations: mutations,
      settings: bridgeSettings,
      checkIns: checkIns,
      waiting: WaitingAnswerService(
        agents: roster,
        keptNotices: keptNotices,
        messages: messages,
        pages: pages,
        todos: todos,
      ),
      resetBuffer: const Duration(minutes: 2),
      pauseRecheckDelay: const Duration(minutes: 5),
      clock: Clock(() => now),
    );
  }

  setUp(() async {
    db = createTestDatabase();
    runtime = createAlwaysCurrentTestPluginRuntime();
    roles.clear();
    retired.clear();
    bridgeSettings = await loadTestBridgeSettings(config: null);
    records = _OutcomeRepository(
      dao: SessionContinuationDao(database: db),
      runtime: runtime,
    );
    sessions = _Sessions();
    history = _History();
    operations = SessionOperationDispatcher(sessionRepository: sessions);
    prompts = _Prompts(records: records);
    mutations = _Mutations();
    views = SessionViewService(
      wakeUps: SessionWakeUpRepository(dao: SessionWakeUpDao(database: db)),
      sessions: sessions,
      scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: db)),
      continuations: records,
      interruptions: const NoSessionInterruptions(),
      pullRequestWatches: createTestPullRequestWatches(database: db),
      settings: bridgeSettings,
      agents: FakeSesoriAgents(roles: roles, retired: retired),
      resetBuffer: const Duration(minutes: 2),
    );
    now = observed;
    roster = await loadTestSesoriAgents(database: db);
    messages = SesoriMessageRepository(
      dao: SesoriToolRecordDao(database: db),
      clock: Clock(() => now),
    );
    pages = QuestionPageRepository(
      dao: SesoriQuestionPageDao(database: db),
      clock: Clock(() => now),
    );
    todos = TodoRepository(
      dao: SesoriTodoDao(database: db),
      clock: Clock(() => now),
    );
    checkIns = CheckInService(
      profiles: await loadTestSesoriProfiles(database: db),
      agents: FakeSesoriAgents(roles: roles),
      work: WorkListRepository(dao: SesoriToolRecordDao(database: db)),
      settings: bridgeSettings,
      notices: const _UnusedNotices(),
      clock: Clock(() => now),
    );
    start(notices: const _UnusedNotices());
    await insertTestSession(
      db: db,
      sessionId: "session",
      backendSessionId: "backend",
      pluginId: "plugin",
      projectId: "/fixture",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
  });
  tearDown(() async {
    await operations.dispose();
    await runtime.dispose();
    await db.close();
  });

  Future<void> observe({required DateTime? resetAt}) => service.observeQuota(
    sessionId: "session",
    pluginId: "plugin",
    generation: 1,
    errorMessageId: "quota-error",
    observedAt: observed,
    resetAt: resetAt,
  );
  Future<void> arm() async {
    await observe(resetAt: reset);
    await service.setEnabled(sessionId: "session", enabled: true);
  }

  test("known reset remains visible while off; unsupported enable fails but disable succeeds", () async {
    await observe(resetAt: reset);
    final view = (await views.get(sessionId: "session")).autoContinuation ?? fail("missing auto-continuation");
    expect(view.enabled, isFalse);
    expect(
      view.status,
      SessionAutoContinuationStatus.resetKnown(
        resetAt: reset.millisecondsSinceEpoch,
        continueAt: reset.add(const Duration(minutes: 2)).millisecondsSinceEpoch,
      ),
    );
    await service.setEnabled(sessionId: "session", enabled: true);
    sessions.availability = AutoContinuationAvailability.unavailable;
    final publications = mutations.sessions.length;
    expect((await service.setEnabled(sessionId: "session", enabled: true)).autoContinuation?.enabled, isTrue);
    expect(mutations.sessions.length, publications);
    expect((await service.setEnabled(sessionId: "session", enabled: false)).autoContinuation?.enabled, isFalse);
    await expectLater(
      service.setEnabled(sessionId: "session", enabled: true),
      throwsA(isA<SessionAutoContinuationUnavailableException>()),
    );
  });

  test("Sesori's sessions continue by default and follow the computer's one switch", () async {
    roles["session"] = SesoriAgentRole.agent;
    await observe(resetAt: reset);
    expect((await records.read(sessionId: "session")).enabled, isFalse);
    expect((await views.get(sessionId: "session")).autoContinuation?.enabled, isTrue);
    expect((await views.get(sessionId: "session")).autoContinuation?.followsComputerSetting, isTrue);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));

    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false));
    sessions.errorId = "next-quota-error";
    await service.observeQuota(
      sessionId: "session",
      pluginId: "plugin",
      generation: 1,
      errorMessageId: sessions.errorId,
      observedAt: now,
      resetAt: now.add(const Duration(hours: 1)),
    );
    expect((await views.get(sessionId: "session")).autoContinuation?.enabled, isFalse);
    now = now.add(const Duration(hours: 1, minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
  });

  Future<void> observeNext({required String errorId}) async {
    sessions.errorId = errorId;
    await service.observeQuota(
      sessionId: "session",
      pluginId: "plugin",
      generation: 1,
      errorMessageId: errorId,
      observedAt: now,
      resetAt: now.add(const Duration(hours: 1)),
    );
    now = now.add(const Duration(hours: 1, minutes: 2));
  }

  test("Sesori's continuations count toward the daily cap and wait for the next day once it is used up", () async {
    roles["session"] = SesoriAgentRole.agent;
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(dailyCheckInCap: 1));
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));

    await observeNext(errorId: "next-quota-error");
    final nextReset = now.subtract(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1), reason: "the day's one proactive turn is used up");
    final midnight = DateTime(now.year, now.month, now.day + 1);
    final status = (await views.get(sessionId: "session")).autoContinuation?.status;
    expect(
      status,
      SessionAutoContinuationStatus.resetKnown(
        resetAt: nextReset.millisecondsSinceEpoch,
        continueAt: midnight.millisecondsSinceEpoch,
      ),
      reason: "the real reset stays, and the cap's next attempt shows as the continuation time",
    );
    expect(mutations.sessions.last.autoContinuation?.status, status, reason: "the new time is published");

    now = midnight.subtract(const Duration(seconds: 1));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
    now = midnight;
    await service.runDue();
    expect(prompts.sent, hasLength(2));
  });

  test("raising the daily cap lets a held continuation go on the next pass", () async {
    roles["session"] = SesoriAgentRole.agent;
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(dailyCheckInCap: 1));
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    await observeNext(errorId: "next-quota-error");
    await service.runDue();
    expect(prompts.sent, hasLength(1));
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(dailyCheckInCap: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(2));
  });

  test("quiet hours do not hold Sesori's continuations", () async {
    roles["session"] = SesoriAgentRole.orchestrator;
    expect(CheckInService.quotaContinuationWaitsOutQuietHours, isFalse);
    await bridgeSettings.updateCheckIns(
      checkIns: CheckInSettings.defaults.copyWith(
        quietHours: const CheckInQuietHours(startMinute: 0, endMinute: 24 * 60 - 1),
      ),
    );
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
  });

  test("a failed write before sending gives the daily slot back", () async {
    roles["session"] = SesoriAgentRole.agent;
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(dailyCheckInCap: 1));
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    records.failConsumedOnce = true;
    await service.runDue();
    expect(prompts.sent, isEmpty);
    await service.runDue();
    expect(prompts.sent, hasLength(1));
  });

  test("a failed write that crosses midnight never frees a slot of the new day", () async {
    roles["session"] = SesoriAgentRole.agent;
    // No quiet hours, so the new day's wake below is held only by the cap.
    await bridgeSettings.updateCheckIns(
      checkIns: CheckInSettings.defaults.copyWith(dailyCheckInCap: 1, quietHours: null),
    );
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    final midnight = DateTime(now.year, now.month, now.day + 1);
    records.failConsumedOnce = true;
    bool? newDayWake;
    records.beforeConsumedFails = () {
      now = midnight;
      newDayWake = checkIns.allowAutoWake();
    };
    await service.runDue();
    expect(newDayWake, isTrue, reason: "the new day's only slot");
    expect(prompts.sent, isEmpty);
    expect(checkIns.allowAutoWake(), isFalse, reason: "yesterday's slot was not given back to today");
  });

  test("a plain session's continuation is not limited by the daily cap", () async {
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(dailyCheckInCap: 0));
    await arm();
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
  });

  test("a plain session keeps its own switch whatever the computer's switch says", () async {
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false));
    await arm();
    expect((await views.get(sessionId: "session")).autoContinuation?.enabled, isTrue);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
  });

  test("the computer's switch turning off while history is read stops the send", () async {
    roles["session"] = SesoriAgentRole.agent;
    await observe(resetAt: reset);
    sessions.onHistory = () =>
        bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false));
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, isEmpty);
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationResetKnown>());
  });

  test("changing the computer's switch republishes Sesori's sessions only", () async {
    roles["session"] = SesoriAgentRole.agent;
    await observe(resetAt: reset);
    await insertTestSession(
      db: db,
      sessionId: "plain",
      backendSessionId: "plain-backend",
      pluginId: "plugin",
      projectId: "/fixture",
      isDedicated: false,
      createdAt: 1,
      worktreePath: null,
      baseBranch: null,
      baseCommit: null,
      agent: null,
      agentModel: null,
    );
    await service.setEnabled(sessionId: "plain", enabled: true);
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false));
    mutations.sessions.clear();
    await service.publishComputerSwitchChange();
    expect(mutations.sessions.map((session) => (session.id, session.autoContinuation?.enabled)), [
      ("session", false),
    ]);
  });

  test("a late switch change never brings back a cancelled continuation", () async {
    roles["session"] = SesoriAgentRole.agent;
    await observe(resetAt: reset);
    await records.cancelCurrentObservationAlreadyReserved(sessionId: "session");
    mutations.sessions.clear();
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false));
    await service.publishComputerSwitchChange();
    expect(mutations.sessions, isEmpty);
  });

  test("turning the switch off updates the card of a rejected or unconfirmed send", () async {
    roles["session"] = SesoriAgentRole.agent;
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    prompts.error = StateError("fixture rejected");
    await service.runDue();
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationSubmissionFailed>());
    mutations.sessions.clear();
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false));
    await service.publishComputerSwitchChange();
    expect(mutations.sessions.map((session) => (session.id, session.autoContinuation?.enabled)), [
      ("session", false),
    ]);
    expect(prompts.sent, hasLength(1));
  });

  test("the switch's changes reach the triggers", () async {
    final changed = service.watchTriggers().firstWhere(
      (trigger) => trigger == SessionContinuationTrigger.computerSwitchChanged,
    );
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(dailyCheckInCap: 3));
    await bridgeSettings.updateCheckIns(checkIns: CheckInSettings.defaults.copyWith(autoContinueAfterQuota: false));
    expect(await changed, SessionContinuationTrigger.computerSwitchChanged);
  });

  test("a retired agent's session keeps its own switch, which retiring turned off", () async {
    roles["session"] = SesoriAgentRole.agent;
    retired.add("session");
    await observe(resetAt: reset);
    final view = (await views.get(sessionId: "session")).autoContinuation;
    expect(view?.followsComputerSetting, isFalse);
    expect(view?.enabled, isFalse);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, isEmpty);
  });

  test("a used-up quota on a harness that cannot continue shows no continuation", () async {
    Future<SessionAutoContinuationStatus?> observe() async {
      await service.observeQuota(
        sessionId: "session",
        pluginId: "fake",
        generation: 1,
        errorMessageId: "error",
        observedAt: DateTime.utc(2026, 12, 29, 18),
        resetAt: DateTime.utc(2026, 12, 29, 20),
      );
      final session = await SetSessionAutoContinuationHandler(service: service).handle(
        request: makeRequest("PATCH", "/session/auto-continuation"),
        body: const SetSessionAutoContinuationRequest(sessionId: "session", enabled: false),
      );
      return session.autoContinuation?.status;
    }

    sessions.availability = AutoContinuationAvailability.unavailable;
    expect(await observe(), const SessionAutoContinuationStatus.idle());
    sessions.availability = AutoContinuationAvailability.conditional;
    expect(await observe(), isA<SessionAutoContinuationResetKnown>());
  });

  test("toggle route returns durable state and explicitly rejects unavailable enabling", () async {
    final handler = SetSessionAutoContinuationHandler(service: service);
    final request = makeRequest("PATCH", "/session/auto-continuation");
    expect(handler.canHandle(request), isTrue);
    final enabled = await handler.handle(
      request: request,
      body: const SetSessionAutoContinuationRequest(sessionId: "session", enabled: true),
    );
    expect(enabled.autoContinuation?.enabled, isTrue);
    expect((await records.read(sessionId: "session")).enabled, isTrue);
    sessions.availability = AutoContinuationAvailability.unavailable;
    final disabled = await handler.handle(
      request: request,
      body: const SetSessionAutoContinuationRequest(sessionId: "session", enabled: false),
    );
    expect(disabled.autoContinuation?.enabled, isFalse);
    expect((await records.read(sessionId: "session")).enabled, isFalse);
    await expectLater(
      handler.handle(
        request: request,
        body: const SetSessionAutoContinuationRequest(sessionId: "session", enabled: true),
      ),
      throwsA(isA<RelayResponse>().having((response) => response.status, "status", 501)),
    );
  });

  test("disable prevents the due send; re-enable and future interruptions retain the preference", () async {
    await arm();
    await service.setEnabled(sessionId: "session", enabled: false);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, isEmpty);
    await service.setEnabled(sessionId: "session", enabled: true);
    await service.runDue();
    expect(prompts.sent, hasLength(1));
    sessions.errorId = "next-quota-error";
    await service.observeQuota(
      sessionId: "session",
      pluginId: "plugin",
      generation: 1,
      errorMessageId: sessions.errorId,
      observedAt: now,
      resetAt: now.add(const Duration(hours: 1)),
    );
    now = now.add(const Duration(hours: 1, minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(2));
    expect((await records.read(sessionId: "session")).enabled, isTrue);
  });

  test("cancelPending drops the due send and keeps the preference", () async {
    await arm();
    await service.cancelPending(sessionId: "session");
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, isEmpty);
    expect((await records.read(sessionId: "session")).enabled, isTrue);
  });

  test("uses reset plus buffer, preserves prompt selection, and consumes before one ordinary send", () async {
    await arm();
    now = observed.add(const Duration(minutes: 3));
    await service.runDue();
    expect(sessions.readinessCalls, 0);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
    expect(prompts.sent.single.parts, const [PromptPart.text(text: "Continue.")]);
    expect(prompts.sent.single.model, const PromptModel(providerID: "provider", modelID: "model"));
    expect(prompts.sent.single.variant, const SessionVariant(id: "high"));
    expect(prompts.sent.single.agent, "agent");
    expect(prompts.sent.single.fastMode, isTrue);
    expect(sessions.readinessCalls, 2);
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationSubmitted>());
    await observe(resetAt: reset.add(const Duration(days: 1)));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
    final reloaded = SessionContinuationRepository(
      dao: SessionContinuationDao(database: db),
      runtime: runtime,
    );
    expect((await reloaded.read(sessionId: "session")).outcome, isA<SessionContinuationSubmitted>());
  });

  test("sends the model the history service keeps over the imported one", () async {
    history.kept = const SessionPromptDefaults(
      agent: "agent",
      model: AgentModel(providerID: "provider", modelID: "stored", variant: "low"),
      fastMode: true,
    );
    await arm();
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent.single.model, const PromptModel(providerID: "provider", modelID: "stored"));
    expect(prompts.sent.single.variant, const SessionVariant(id: "low"));
    expect(
      history.imported.single?.model,
      const AgentModel(providerID: "provider", modelID: "model", variant: "high"),
    );
  });

  Future<String> addMember({required String sessionId, required SesoriAgentRole role}) async {
    final profiles = await loadTestSesoriProfiles(database: db);
    final profile = await profiles.createProfile(
      name: "A",
      orchestratorPluginId: "plugin",
      orchestratorAccountId: null,
    );
    await roster.addAgent(
      profileId: profile.id,
      role: role,
      name: "SEO",
      label: null,
      sessionId: sessionId,
      pluginId: "plugin",
    );
    roles[sessionId] = role;
    return profile.id;
  }

  Future<void> storeNotice({required String sessionId}) => keptNotices.store(
    sessionId: sessionId,
    timing: SessionNoticeTiming.derived,
    kind: KeptNoticeKind.page,
    notice: const SessionNotice(summary: "Answered", guidance: "Yes", reference: null, detail: null),
    secretId: null,
  );

  Future<String> answerPage({required String profileId}) async {
    final page = (await pages.add(
      profileId: profileId,
      sessionId: "session",
      title: "Page",
      intro: null,
      sections: const [],
      priority: SesoriInboxPriority.normal,
      forAgentId: null,
      action: null,
      opening: null,
    )).page;
    await pages.answer(id: page.id, revision: 0, answers: const [], note: "Yes");
    return page.id;
  }

  // Each stores what waits, and returns how it stops waiting.
  for (final (what, role, store) in [
    (
      "a stored notice",
      SesoriAgentRole.agent,
      ({required String profileId}) async {
        await storeNotice(sessionId: "session");
        return () => keptNotices.removeOfSession(sessionId: "session");
      },
    ),
    (
      "a message to an agent",
      SesoriAgentRole.agent,
      ({required String profileId}) async {
        final message = await messages.add(
          agentSessionId: "session",
          direction: SesoriMessageDirection.toAgent,
          text: "The user answered",
        );
        return () => messages.markSent(messages: [message]);
      },
    ),
    (
      "the answer on Sesori's own page",
      SesoriAgentRole.orchestrator,
      ({required String profileId}) async {
        final id = await answerPage(profileId: profileId);
        return () => pages.markNotified(ids: [id], pending: false);
      },
    ),
  ]) {
    Future<Future<void> Function()> holdBack() async {
      final stopsWaiting = await store(
        profileId: await addMember(sessionId: "session", role: role),
      );
      await observe(resetAt: reset);
      now = reset.add(const Duration(minutes: 2));
      await service.runDue();
      expect(prompts.sent, isEmpty);
      expect(
        (await records.read(sessionId: "session")).outcome,
        isA<SessionContinuationPaused>().having((value) => value.reason, "reason", AutoContinuationPauseReason.queued),
      );
      return stopsWaiting;
    }

    test("$what goes out after the reset without a Continue.", () async {
      final sent = await holdBack();
      await sent();
      sessions.errorId = "newer-message";
      now = now.add(const Duration(minutes: 5));
      await service.runDue();
      expect(prompts.sent, isEmpty);
      expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationCancelled>());
    });

    test("$what that never reached the chat leaves the Continue. to a later pass", () async {
      final dropped = await holdBack();
      now = now.add(const Duration(minutes: 5));
      await service.runDue();
      expect(prompts.sent, isEmpty);

      await dropped();
      now = now.add(const Duration(minutes: 5));
      await service.runDue();
      expect(prompts.sent, hasLength(1));
    });
  }

  test(
    "an answer whose handoff failed before the bridge ended goes out after the restart without a Continue.",
    () async {
      await addMember(sessionId: "session", role: SesoriAgentRole.agent);
      await observe(resetAt: reset);
      final refusing = ScriptedSessionNotices()..mode = ScriptedNoticeMode.drop;
      start(notices: refusing);
      await storeNotice(sessionId: "session");
      await keptNotices.resume(sessionId: "session");
      await pumpEventQueue();
      expect(refusing.outcomes, [SessionNoticeOutcome.dropped]);

      now = reset.add(const Duration(minutes: 2));
      final harness = ScriptedSessionNotices();
      start(notices: harness);
      await service.runDue();
      expect(prompts.sent, isEmpty);

      await keptNotices.resumePending();
      await pumpEventQueue();
      expect(harness.sent, hasLength(1));
      sessions.errorId = "newer-message";
      now = now.add(const Duration(minutes: 5));
      await service.runDue();
      expect(prompts.sent, isEmpty);
    },
  );

  test("an agent nothing waits for still gets its Continue.", () async {
    final profileId = await addMember(sessionId: "session", role: SesoriAgentRole.agent);
    // This waits for Sesori.
    await answerPage(profileId: profileId);
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent.single.parts, const [PromptPart.text(text: "Continue.")]);
  });

  test("a plain session gets its Continue. even while a notice waits for it", () async {
    await storeNotice(sessionId: "session");
    await arm();
    now = reset.add(const Duration(minutes: 2));
    await service.runDue();
    expect(prompts.sent, hasLength(1));
  });

  test("what waits can't be read: no Continue. goes out until it can", () async {
    await addMember(sessionId: "session", role: SesoriAgentRole.orchestrator);
    await observe(resetAt: reset);
    now = reset.add(const Duration(minutes: 2));
    await db.customStatement("ALTER TABLE sesori_todos RENAME TO unreadable");
    await service.runDue();
    expect(prompts.sent, isEmpty);

    await db.customStatement("ALTER TABLE unreadable RENAME TO sesori_todos");
    await service.runDue();
    expect(prompts.sent, hasLength(1));
  });

  test("paused deadline survives repository recreation and suppresses premature reads", () async {
    await arm();
    now = reset.add(const Duration(minutes: 2));
    sessions.readiness = SessionReadiness.awaitingInput;
    await service.runDue();
    expect(sessions.historyCalls, 0);
    final reloaded = SessionContinuationRepository(
      dao: SessionContinuationDao(database: db),
      runtime: runtime,
    );
    final paused = (await reloaded.read(sessionId: "session")).outcome as SessionContinuationPaused;
    expect(paused.recheckAt, now.add(const Duration(minutes: 5)));
    final published = mutations.sessions.length;
    for (var tick = 0; tick < 9; tick++) {
      now = now.add(const Duration(seconds: 30));
      await service.runDue();
    }
    expect(sessions.readinessCalls, 1);
    expect(sessions.historyCalls, 0);
    now = paused.recheckAt;
    await service.runDue();
    expect(sessions.readinessCalls, 2);
    expect(sessions.historyCalls, 0);
    expect(mutations.sessions.length, published);
    expect(await reloaded.readReadyToCheck(sessionId: "session", resetCutoff: now, pausedRecheckCutoff: now), isNull);
  });

  test("native work starting during history pauses without consuming", () async {
    await arm();
    now = reset.add(const Duration(minutes: 2));
    sessions.onHistory = () {
      sessions.readiness = SessionReadiness.busy;
    };
    await service.runDue();
    expect(prompts.sent, isEmpty);
    expect(
      (await records.read(sessionId: "session")).outcome,
      isA<SessionContinuationPaused>().having((value) => value.reason, "reason", AutoContinuationPauseReason.busy),
    );
  });

  test("new history cancels only this observation and leaves session preference enabled", () async {
    await arm();
    now = reset.add(const Duration(minutes: 2));
    sessions.errorId = "newer-message";
    await service.runDue();
    final record = await records.read(sessionId: "session");
    expect(record.enabled, isTrue);
    expect(record.outcome, isA<SessionContinuationCancelled>());
    await observe(resetAt: reset);
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationCancelled>());
    expect(prompts.sent, isEmpty);
  });

  test("unknown or invalid resets never reach the plugin", () async {
    for (final resetAt in [null, observed, observed.subtract(const Duration(minutes: 1))]) {
      await service.observeQuota(
        sessionId: "session",
        pluginId: "plugin",
        generation: 1,
        errorMessageId: "error-$resetAt",
        observedAt: observed,
        resetAt: resetAt,
      );
      await service.setEnabled(sessionId: "session", enabled: true);
      now = reset.add(const Duration(days: 10));
      await service.runDue();
      expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationResetUnknown>());
    }
    expect(sessions.readinessCalls, 0);
  });

  test("history failure persists a bounded pause", () async {
    await arm();
    now = reset.add(const Duration(minutes: 2));
    sessions.historyError = StateError("fixture history failed");
    await service.runDue();
    expect(
      (await records.read(sessionId: "session")).outcome,
      isA<SessionContinuationPaused>().having(
        (value) => value.reason,
        "reason",
        AutoContinuationPauseReason.historyUnavailable,
      ),
    );
    expect(prompts.sent, isEmpty);
  });

  test("submission rejection is durable and never retried", () async {
    await arm();
    now = reset.add(const Duration(minutes: 2));
    prompts.error = StateError("fixture rejected");
    await service.runDue();
    await service.runDue();
    expect(prompts.sent, hasLength(1));
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationSubmissionFailed>());
  });

  test("post-acceptance write failure leaves unconfirmed consumption and never resends", () async {
    await arm();
    now = reset.add(const Duration(minutes: 2));
    records.failSubmitted = true;
    await service.runDue();
    await service.runDue();
    expect(prompts.sent, hasLength(1));
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationConsumed>());
    expect(
      (await views.get(sessionId: "session")).autoContinuation?.status,
      const SessionAutoContinuationStatus.attemptUnconfirmed(),
    );
  });

  test("generation rejection before admission does not persist an observation", () async {
    await expectLater(
      service.observeQuota(
        sessionId: "session",
        pluginId: "plugin",
        generation: 2,
        errorMessageId: "quota-error",
        observedAt: observed,
        resetAt: reset,
      ),
      throwsA(isA<PluginOperationException>()),
    );
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationNone>());
  });

  test("queued observation waits for the existing session lane", () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final manual = operations.dispatch(
      sessionId: "session",
      operation: SessionOperation.sendPrompt,
      body: () async {
        started.complete();
        await release.future;
      },
    );
    await started.future;
    final observation = observe(resetAt: reset);
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationNone>());
    release.complete();
    await manual;
    await observation;
    expect((await records.read(sessionId: "session")).outcome, isA<SessionContinuationResetKnown>());
  });

  test("deleting the named session cascades its continuation record", () async {
    await arm();
    await db.customStatement("DELETE FROM sessions_table WHERE session_id = ?", ["session"]);
    expect(await SessionContinuationDao(database: db).read(sessionId: "session"), isNull);
  });

  test("the session view projects each session's interruption", () async {
    final interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
    await interruptions.markRunning(sessionId: "session", at: observed);
    final leftover = (await interruptions.readLeftovers(pluginId: "plugin", startedBefore: reset)).single;
    await interruptions.convertLeftover(leftover: leftover, afterMessageId: "m1");
    final projecting = SessionViewService(
      wakeUps: SessionWakeUpRepository(dao: SessionWakeUpDao(database: db)),
      sessions: sessions,
      scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: db)),
      continuations: records,
      interruptions: interruptions,
      pullRequestWatches: createTestPullRequestWatches(database: db),
      settings: await loadTestBridgeSettings(config: null),
      agents: await loadTestSesoriAgents(database: db),
      resetBuffer: const Duration(minutes: 2),
    );
    Future<List<SessionInterruption?>> project() async {
      final catalog = [
        for (final sessionId in ["session", "other"]) await sessions.getCatalogSession(sessionId: sessionId),
      ].nonNulls.toList();
      return [for (final session in await projecting.enrichMany(sessions: catalog)) session.interruption];
    }

    expect(await project(), [const SessionInterruption(afterMessageId: "m1", unacknowledged: true), null]);
    await interruptions.acknowledge(sessionId: "session");
    expect(await project(), [const SessionInterruption(afterMessageId: "m1", unacknowledged: false), null]);
  });
}

class _OutcomeRepository({
  required super.dao,
  required super.runtime,
}) extends SessionContinuationRepository {
  bool failSubmitted = false;
  bool failConsumedOnce = false;
  void Function()? beforeConsumedFails;
  @override
  Future<void> writeOutcomeAlreadyReserved({
    required SessionContinuationRecord record,
    required SessionContinuationOutcome outcome,
  }) {
    if (failSubmitted && outcome is SessionContinuationSubmitted) throw StateError("fixture outcome write failed");
    if (failConsumedOnce && outcome is SessionContinuationConsumed) {
      failConsumedOnce = false;
      beforeConsumedFails?.call();
      throw StateError("fixture consumed write failed");
    }
    return super.writeOutcomeAlreadyReserved(record: record, outcome: outcome);
  }
}

class _Sessions() implements SessionRepository {
  AutoContinuationAvailability availability = AutoContinuationAvailability.conditional;
  SessionReadiness readiness = SessionReadiness.idle;
  int readinessCalls = 0;
  int historyCalls = 0;
  String errorId = "quota-error";
  Object? historyError;
  FutureOr<void> Function()? onHistory;
  @override
  AutoContinuationAvailability quotaReportingAvailability({required String pluginId}) => availability;
  @override
  Future<SessionReadiness> getSessionReadiness({required String sessionId}) async {
    readinessCalls++;
    return readiness;
  }

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async => (pluginId: "plugin", rootSessionId: sessionId);
  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => Session(
    approvalOverride: null,
    id: sessionId,
    pluginId: "plugin",
    projectID: "/fixture",
    directory: "/fixture",
    parentID: null,
    title: null,
    branchName: null,
    time: null,
    promptDefaults: null,
    hasWorktree: false,
    unseen: false,
    lastUserActivityAt: null,
    autoContinuation: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );
  @override
  Future<SessionMessagesSnapshot> getSessionMessages({required String sessionId}) async {
    historyCalls++;
    await onHistory?.call();
    if (historyError case final error?) throw error;
    return (
      messages: [
        MessageWithParts(
          info: Message.error(
            id: errorId,
            sessionID: sessionId,
            agent: null,
            modelID: null,
            providerID: null,
            errorName: "quota",
            errorMessage: "fixture limit",
            time: null,
          ),
          parts: const [],
        ),
      ],
      promptDefaults: const SessionPromptDefaults(
        agent: "agent",
        model: AgentModel(providerID: "provider", modelID: "model", variant: "high"),
        fastMode: true,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Keeps [kept] in place of the imported defaults when set, else passes them through.
class _History() implements ChatHistoryService {
  SessionPromptDefaults? kept;
  final List<SessionPromptDefaults?> imported = [];

  @override
  Future<SessionPromptDefaults?> keepingStoredModel({
    required String sessionId,
    required SessionPromptDefaults? imported,
  }) async {
    this.imported.add(imported);
    return kept ?? imported;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

typedef _Sent = ({List<PromptPart> parts, PromptModel? model, SessionVariant? variant, String? agent, bool fastMode});

class _Prompts({required final SessionContinuationRepository records}) implements SessionPromptService {
  final List<_Sent> sent = [];
  Object? error;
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
    expect(mark, isNull);
    expect(
      (await records.read(sessionId: sessionId)).outcome,
      isA<SessionContinuationConsumed>().having((value) => value.promptId, "promptId", promptId),
    );
    sent.add((parts: parts, model: model, variant: variant, agent: agent, fastMode: fastMode));
    if (error case final error?) throw error;
    return const PromptAcceptance(reachesAgent: null);
  }

  @override
  Future<T> sendWithDefaults<T>({
    required String sessionId,
    required SessionPromptDefaults? defaults,
    required Future<T> Function(PromptSettings settings) send,
  }) => send(SessionPromptService.settingsFrom(defaults: defaults));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Mutations() implements SessionMutationDispatcher {
  final List<Session> sessions = [];
  @override
  void continuationUpdated({required Session session}) => sessions.add(session);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class const _UnusedNotices() implements SessionNoticeService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
