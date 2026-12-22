import "dart:convert";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/scheduled_task_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/accepted_prompts_repository.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/scheduled_task_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/routing/send_prompt_handler.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_prompt_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/fake_session_options_service.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

void main() {
  group("SendPromptHandler", () {
    late FakeBridgePlugin plugin;
    late FakeLeftBehindProcesses leftBehind;
    late AppDatabase db;
    late SessionRepository sessionRepository;
    late SendPromptHandler handler;

    setUp(() async {
      db = createTestDatabase();
      plugin = FakeBridgePlugin();
      leftBehind = FakeLeftBehindProcesses();
      sessionRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      handler = SendPromptHandler(
        sessionPromptService: _buildPromptService(sessionRepository, leftBehind: leftBehind),
      );
      for (final sessionId in ["s1", "s42", "s7", "s8", "s10", "s-update-fails", "s9"]) {
        await _insertStoredSession(
          db: db,
          sessionId: sessionId,
          backendSessionId: "backend-$sessionId",
          pluginId: "fake",
          agent: null,
          agentModel: null,
        );
      }
    });

    tearDown(() async {
      await plugin.close();
      await db.close();
    });

    test("canHandle POST /session/prompt_async", () {
      expect(
        handler.canHandle(makeRequest("POST", "/session/prompt_async")),
        isTrue,
      );
    });

    test("does not handle GET /session/prompt_async", () {
      expect(
        handler.canHandle(makeRequest("GET", "/session/prompt_async")),
        isFalse,
      );
    });

    test("extracts session id", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s1",
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: null,
          model: null,
          command: null,
        ),
      );

      expect(plugin.lastSendPromptSessionId, equals("backend-s1"));
    });

    test("parses parts", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s1",
          parts: [
            PromptPart.text(text: "Hello"),
            PromptPart.text(text: "World"),
          ],
          variant: SessionVariant(id: "low"),
          agent: null,
          model: null,
          command: null,
        ),
      );

      final promptParts = plugin.lastSendPromptParts ?? fail("sendPrompt received no parts");
      expect(promptParts, hasLength(2));
      expect(promptParts[0], equals(const PluginPromptPart.text(text: "Hello")));
      expect(promptParts[1], equals(const PluginPromptPart.text(text: "World")));
      expect(plugin.lastSendPromptVariant, equals("low"));
    });

    test("parses agent + model", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s1",
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: "planner",
          model: PromptModel(providerID: "openai", modelID: "gpt-4o"),
          command: null,
        ),
      );

      expect(plugin.lastSendPromptAgent, equals("planner"));
      expect(plugin.lastSendPromptModel?.providerID, equals("openai"));
      expect(plugin.lastSendPromptModel?.modelID, equals("gpt-4o"));
    });

    test("successful prompt send updates stored defaults", () async {
      await _insertStoredSession(
        db: db,
        sessionId: "s-defaults-prompt",
        backendSessionId: "backend-s-defaults-prompt",
        pluginId: "fake",
        agent: "old-agent",
        agentModel: const AgentModel(
          providerID: "old-provider",
          modelID: "old-model",
          variant: "old-variant",
        ),
      );

      final response = await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s-defaults-prompt",
          parts: [PromptPart.text(text: "Hello")],
          variant: SessionVariant(id: "xhigh"),
          agent: "planner",
          model: PromptModel(providerID: "openai", modelID: "gpt-5"),
          command: null,
        ),
      );

      expect(response, equals(const SuccessEmptyResponse()));
      expect(plugin.lastSendPromptSessionId, equals("backend-s-defaults-prompt"));
      final dbSession =
          await db.sessionDao.getSession(sessionId: "s-defaults-prompt") ??
          fail("session s-defaults-prompt is not stored");
      expect(dbSession.lastAgent, equals("planner"));
      expect(dbSession.lastAgentModel?.providerID, equals("openai"));
      expect(dbSession.lastAgentModel?.modelID, equals("gpt-5"));
      expect(dbSession.lastAgentModel?.variant, equals("xhigh"));
    });

    test("records correct args", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s42",
          parts: [PromptPart.text(text: "Ship it")],
          variant: null,
          agent: "coder",
          model: PromptModel(
            providerID: "anthropic",
            modelID: "claude-3-5-sonnet",
          ),
          command: null,
        ),
      );

      expect(plugin.lastSendPromptSessionId, equals("backend-s42"));
      final promptParts = plugin.lastSendPromptParts ?? fail("sendPrompt received no parts");
      expect(promptParts, hasLength(1));
      expect(promptParts[0], equals(const PluginPromptPart.text(text: "Ship it")));
      expect(plugin.lastSendPromptAgent, equals("coder"));
      expect(plugin.lastSendPromptModel?.providerID, equals("anthropic"));
      expect(plugin.lastSendPromptModel?.modelID, equals("claude-3-5-sonnet"));
    });

    test("returns 200", () async {
      final response = await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s1",
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: null,
          model: null,
          command: null,
        ),
      );

      expect(response, equals(const SuccessEmptyResponse()));
    });

    test("does not call sendCommand when command is null", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s1",
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: null,
          model: null,
          command: null,
        ),
      );

      expect(plugin.lastSendPromptSessionId, equals("backend-s1"));
      expect(plugin.lastSendCommandSessionId, isNull);
      expect(plugin.lastSendCommand, isNull);
    });

    test("calls sendCommand without sending prompt when command is present", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s7",
          parts: [PromptPart.text(text: "review this")],
          variant: SessionVariant(id: "xhigh"),
          agent: null,
          model: null,
          command: "review",
        ),
      );

      expect(plugin.lastSendPromptSessionId, isNull);
      expect(plugin.lastSendCommandSessionId, equals("backend-s7"));
      expect(plugin.lastSendCommand, equals("review"));
      expect(plugin.lastSendCommandArguments, equals("review this"));
      expect(plugin.lastSendCommandVariant, equals("xhigh"));
      expect(plugin.lastSendCommandAgent, isNull);
      expect(plugin.lastSendCommandModel, isNull);
    });

    test("passes no user-visible arguments when no text part is present", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s8",
          parts: [
            PromptPart.filePath(mime: "text/plain", path: "/tmp/f.txt", filename: null),
          ],
          variant: null,
          agent: null,
          model: null,
          command: "attach",
        ),
      );

      expect(plugin.lastSendCommandSessionId, equals("backend-s8"));
      expect(plugin.lastSendCommand, equals("attach"));
      expect(plugin.lastSendCommandArguments, equals(""));
      expect(plugin.lastSendCommandUserVisibleArguments, isNull);
    });

    test("treats whitespace-only user-visible arguments as absent", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s8",
          parts: [PromptPart.text(text: "   ")],
          variant: null,
          agent: null,
          model: null,
          command: "attach",
        ),
      );

      expect(plugin.lastSendCommandUserVisibleArguments, isNull);
    });

    test("passes agent and model when command is present", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s10",
          parts: [PromptPart.text(text: "review this")],
          variant: null,
          agent: "coder",
          model: PromptModel(providerID: "openai", modelID: "gpt-5.4"),
          command: "review",
        ),
      );

      expect(plugin.lastSendPromptSessionId, isNull);
      expect(plugin.lastSendCommandSessionId, equals("backend-s10"));
      expect(plugin.lastSendCommandAgent, equals("coder"));
      expect(plugin.lastSendCommandModel, equals((providerID: "openai", modelID: "gpt-5.4")));
    });

    test("successful command send updates stored defaults", () async {
      await _insertStoredSession(
        db: db,
        sessionId: "s-defaults-command",
        backendSessionId: "backend-s-defaults-command",
        pluginId: "fake",
        agent: "old-agent",
        agentModel: const AgentModel(
          providerID: "old-provider",
          modelID: "old-model",
          variant: "old-variant",
        ),
      );

      final response = await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s-defaults-command",
          parts: [PromptPart.text(text: "review this")],
          variant: SessionVariant(id: "high"),
          agent: "reviewer",
          model: PromptModel(providerID: "anthropic", modelID: "claude-sonnet"),
          command: "review",
        ),
      );

      expect(response, equals(const SuccessEmptyResponse()));
      expect(plugin.lastSendCommandSessionId, equals("backend-s-defaults-command"));
      final dbSession =
          await db.sessionDao.getSession(sessionId: "s-defaults-command") ??
          fail("session s-defaults-command is not stored");
      expect(dbSession.lastAgent, equals("reviewer"));
      expect(dbSession.lastAgentModel?.providerID, equals("anthropic"));
      expect(dbSession.lastAgentModel?.modelID, equals("claude-sonnet"));
      expect(dbSession.lastAgentModel?.variant, equals("high"));
    });

    test("plugin prompt failure leaves stored defaults unchanged", () async {
      await _insertStoredSession(
        db: db,
        sessionId: "s-failing-prompt",
        backendSessionId: "backend-s-failing-prompt",
        pluginId: "fake",
        agent: "old-agent",
        agentModel: const AgentModel(
          providerID: "old-provider",
          modelID: "old-model",
          variant: "old-variant",
        ),
      );
      final failingPlugin = _ThrowingSendPromptPlugin();
      final localRepository = singlePluginSessionRepository(
        plugin: failingPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final localHandler = SendPromptHandler(
        sessionPromptService: _buildPromptService(localRepository, leftBehind: leftBehind),
      );

      await expectLater(
        () => localHandler.handle(
          request: makeRequest("POST", "/session/prompt_async"),
          body: const SendPromptRequest(
            commandSource: null,
            promptId: null,
            sessionId: "s-failing-prompt",
            parts: [PromptPart.text(text: "Hello")],
            variant: SessionVariant(id: "new-variant"),
            agent: "new-agent",
            model: PromptModel(providerID: "new-provider", modelID: "new-model"),
            command: null,
          ),
        ),
        throwsA(isA<StateError>()),
      );

      final dbSession =
          await db.sessionDao.getSession(sessionId: "s-failing-prompt") ??
          fail("session s-failing-prompt is not stored");
      expect(dbSession.lastAgent, equals("old-agent"));
      expect(dbSession.lastAgentModel?.providerID, equals("old-provider"));
      expect(dbSession.lastAgentModel?.modelID, equals("old-model"));
      expect(dbSession.lastAgentModel?.variant, equals("old-variant"));
      await failingPlugin.close();
    });

    test("plugin command failure leaves stored defaults unchanged", () async {
      await _insertStoredSession(
        db: db,
        sessionId: "s-failing-command",
        backendSessionId: "backend-s-failing-command",
        pluginId: "fake",
        agent: "old-agent",
        agentModel: const AgentModel(
          providerID: "old-provider",
          modelID: "old-model",
          variant: "old-variant",
        ),
      );
      final failingPlugin = _ThrowingSendCommandPlugin();
      final localRepository = singlePluginSessionRepository(
        plugin: failingPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final localHandler = SendPromptHandler(
        sessionPromptService: _buildPromptService(localRepository, leftBehind: leftBehind),
      );

      await expectLater(
        () => localHandler.handle(
          request: makeRequest("POST", "/session/prompt_async"),
          body: const SendPromptRequest(
            commandSource: null,
            promptId: null,
            sessionId: "s-failing-command",
            parts: [PromptPart.text(text: "review this")],
            variant: SessionVariant(id: "new-variant"),
            agent: "new-agent",
            model: PromptModel(providerID: "new-provider", modelID: "new-model"),
            command: "review",
          ),
        ),
        throwsA(isA<StateError>()),
      );

      final dbSession =
          await db.sessionDao.getSession(sessionId: "s-failing-command") ??
          fail("session s-failing-command is not stored");
      expect(dbSession.lastAgent, equals("old-agent"));
      expect(dbSession.lastAgentModel?.providerID, equals("old-provider"));
      expect(dbSession.lastAgentModel?.modelID, equals("old-model"));
      expect(dbSession.lastAgentModel?.variant, equals("old-variant"));
      await failingPlugin.close();
    });

    test("prompt defaults update failure after plugin success still returns success", () async {
      final throwingRepository = _ThrowingUpdateSessionRepository(
        plugin: plugin,
        database: db,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final promptService = _buildPromptService(throwingRepository, leftBehind: leftBehind);
      final changes = <SessionPromptDefaultsChange>[];
      final subscription = promptService.promptDefaultsChanges.listen(changes.add);
      addTearDown(subscription.cancel);
      final localHandler = SendPromptHandler(
        sessionPromptService: promptService,
      );

      final response = await localHandler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s-update-fails",
          parts: [PromptPart.text(text: "Hello")],
          variant: SessionVariant(id: "xhigh"),
          agent: "planner",
          model: PromptModel(providerID: "openai", modelID: "gpt-5"),
          command: null,
        ),
      );

      expect(response, equals(const SuccessEmptyResponse()));
      expect(plugin.lastSendPromptSessionId, equals("backend-s-update-fails"));
      expect(throwingRepository.updatePromptDefaultsCallCount, equals(1));
      expect(changes, isEmpty);
    });

    test("treats blank command as no command", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/prompt_async"),
        body: const SendPromptRequest(
          commandSource: null,
          promptId: null,
          sessionId: "s9",
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: "coder",
          model: PromptModel(providerID: "openai", modelID: "gpt-5.4"),
          command: "   ",
        ),
      );

      expect(plugin.lastSendPromptSessionId, equals("backend-s9"));
      expect(plugin.lastSendPromptAgent, equals("coder"));
      expect(plugin.lastSendPromptModel?.providerID, equals("openai"));
      expect(plugin.lastSendPromptVariant, isNull);
      expect(plugin.lastSendCommandSessionId, isNull);
    });

    test("throws 400 on empty session id", () async {
      expect(
        () => handler.handle(
          request: makeRequest("POST", "/session/prompt_async"),
          body: const SendPromptRequest(
            commandSource: null,
            promptId: null,
            sessionId: "",
            parts: [PromptPart.text(text: "Hello")],
            variant: null,
            agent: null,
            model: null,
            command: null,
          ),
        ),
        throwsA(isA<RelayResponse>().having((r) => r.status, "status", equals(400))),
      );
    });

    test("missing binding returns 404 before plugin I/O", () async {
      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/prompt_async",
          body: jsonEncode(
            const SendPromptRequest(
              commandSource: null,
              promptId: null,
              sessionId: "missing",
              parts: [PromptPart.text(text: "Hello")],
              variant: null,
              agent: null,
              model: null,
              command: null,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 404);
      expect(plugin.lastSendPromptSessionId, isNull);
      expect(plugin.lastSendCommandSessionId, isNull);
    });

    test("stored plugin mismatch returns 503 before plugin I/O", () async {
      await _insertStoredSession(
        db: db,
        sessionId: "stale-plugin-session",
        backendSessionId: "backend-stale-plugin-session",
        pluginId: "stopped-plugin",
        agent: null,
        agentModel: null,
      );

      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/prompt_async",
          body: jsonEncode(
            const SendPromptRequest(
              commandSource: null,
              promptId: null,
              sessionId: "stale-plugin-session",
              parts: [PromptPart.text(text: "Hello")],
              variant: null,
              agent: null,
              model: null,
              command: null,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 503);
      expect(plugin.lastSendPromptSessionId, isNull);
      expect(plugin.lastSendCommandSessionId, isNull);
    });

    test("stale options rejection returns 409 with the recognizable error body", () async {
      plugin.sendPromptError = const PluginStaleOptionsException(
        operation: "sendPrompt",
        message: "unsupported Claude agent",
      );

      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/prompt_async",
          body: jsonEncode(
            const SendPromptRequest(
              commandSource: null,
              promptId: null,
              sessionId: "s1",
              parts: [PromptPart.text(text: "Hello")],
              variant: null,
              agent: "removed-agent",
              model: null,
              command: null,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 409);
      expect(response.headers["content-type"], "application/json");
      final parsed = SendPromptErrorResponse.fromJson(
        jsonDecode(response.body ?? fail("missing body")) as Map<String, dynamic>,
      );
      expect(parsed.code, SendPromptErrorCode.staleSessionOptions);
      expect(parsed.message, "unsupported Claude agent");
    });

    test("a refusal returns 409 carrying only the plugin's user-facing reason", () async {
      plugin.sendPromptError = PluginRefusalException(
        operation: "thread/resume",
        userFacingReason: "This session uses another provider. Switch back to continue it.",
        cause: StateError("raw backend text"),
      );

      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/prompt_async",
          body: jsonEncode(
            const SendPromptRequest(
              commandSource: null,
              promptId: null,
              sessionId: "s1",
              parts: [PromptPart.text(text: "Hello")],
              variant: null,
              agent: null,
              model: null,
              command: null,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 409);
      expect(response.headers["content-type"], "application/json");
      expect(response.body, isNot(contains("raw backend text")));
      final parsed = SendPromptErrorResponse.fromJson(
        jsonDecode(response.body ?? fail("missing body")) as Map<String, dynamic>,
      );
      expect(parsed.code, SendPromptErrorCode.refused);
      expect(parsed.message, "This session uses another provider. Switch back to continue it.");
      expect(parsed.refusalReason, isNull);
    });

    test("a harness left by an earlier bridge returns 409 with its text before the plugin sees the prompt", () async {
      const reason =
          "Claude Code is still running in this folder from before Sesori restarted, and it couldn't be stopped.";
      leftBehind.refusal = const PluginRefusalException(
        operation: "endLeftBehindProcess",
        userFacingReason: reason,
        cause: null,
      );

      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/prompt_async",
          body: jsonEncode(
            const SendPromptRequest(
              commandSource: null,
              promptId: "prompt-1",
              sessionId: "s1",
              parts: [PromptPart.text(text: "Hello")],
              variant: null,
              agent: null,
              model: null,
              command: null,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 409);
      expect(
        SendPromptErrorResponse.fromJson(
          jsonDecode(response.body ?? fail("missing body")) as Map<String, dynamic>,
        ),
        const SendPromptErrorResponse(code: SendPromptErrorCode.refused, message: reason, refusalReason: null),
      );
      expect(plugin.lastSendPromptSessionId, isNull);
    });

    test("a session open in another app is refused with its reason and sentence", () async {
      plugin.sendPromptError = PluginSessionOpenElsewhereException(
        operation: "thread/resume",
        userFacingReason: "This session is open in another app.",
        cause: StateError("raw backend text"),
      );

      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/prompt_async",
          body: jsonEncode(
            const SendPromptRequest(
              commandSource: null,
              promptId: null,
              sessionId: "s1",
              parts: [PromptPart.text(text: "Hello")],
              variant: null,
              agent: null,
              model: null,
              command: null,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 409);
      expect(response.body, isNot(contains("raw backend text")));
      final parsed = SendPromptErrorResponse.fromJson(
        jsonDecode(response.body ?? fail("missing body")) as Map<String, dynamic>,
      );
      expect(parsed.code, SendPromptErrorCode.refused);
      expect(parsed.message, "This session is open in another app.");
      expect(parsed.refusalReason, SendPromptRefusalReason.sessionOpenElsewhere);
    });
  });
}

SessionPromptService _buildPromptService(
  SessionRepository repository, {
  required FakeLeftBehindProcesses leftBehind,
}) {
  final database = createTestDatabase();
  addTearDown(database.close);
  final dispatcher = SessionOperationDispatcher(sessionRepository: repository);
  final service = SessionPromptService(
    leftBehindProcesses: leftBehind,
    sesoriAgents: const FakeSesoriAgents(),
    continuations: const EmptySessionContinuations(),
    mutations: const UnusedContinuationMutations(),
    views: const PassThroughSessionViews(),
    sessionRepository: repository,
    acceptedPromptsRepository: AcceptedPromptsRepository(dao: AcceptedPromptsDao(database: database)),
    dispatcher: dispatcher,
    archivedSessionValidator: ArchivedSessionValidator(sessionRepository: repository),
    sessionOptionsService: FakeSessionOptionsService(),
    promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
    chatHistory: createTestChatHistory().service,
    scheduledTasks: ScheduledTaskRepository(dao: ScheduledTaskDao(database: database)),
  );
  addTearDown(dispatcher.dispose);
  addTearDown(service.dispose);
  return service;
}

Future<void> _insertStoredSession({
  required AppDatabase db,
  required String sessionId,
  required String backendSessionId,
  required String pluginId,
  required String? agent,
  required AgentModel? agentModel,
}) {
  return insertTestSession(
    db: db,
    sessionId: sessionId,
    backendSessionId: backendSessionId,
    pluginId: pluginId,
    projectId: "/repo",
    isDedicated: false,
    createdAt: 1,
    worktreePath: null,
    baseBranch: null,
    baseCommit: null,
    agent: agent,
    agentModel: agentModel,
  );
}

class _ThrowingSendPromptPlugin() extends FakeBridgePlugin {
  @override
  Future<void> sendPrompt({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) {
    throw StateError("sendPrompt failed");
  }
}

class _ThrowingSendCommandPlugin() extends FakeBridgePlugin {
  @override
  Future<void> sendCommand({
    required String? accountId,
    required String promptId,
    required String sessionId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) {
    throw StateError("sendCommand failed");
  }
}

class _ThrowingUpdateSessionRepository({
  required BridgePluginApi plugin,
  required AppDatabase database,
  required super.unseenCalculator,
}) extends SessionRepository {
  int updatePromptDefaultsCallCount = 0;

  this
    : super(
        runtime: createTestPluginRuntime(plugins: [plugin]),
        sessionDao: database.sessionDao,
        projectsDao: database.projectsDao,
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        aggregateSourceDeadline: const Duration(seconds: 5),
      );

  @override
  Future<void> updateRequestedPromptDefaults({
    required String sessionId,
    required String? agent,
    required AgentModel? agentModel,
    required bool fastMode,
  }) {
    updatePromptDefaultsCallCount++;
    throw StateError("updateRequestedPromptDefaults failed");
  }

  @override
  Future<String> resolveProjectDirectory({required String projectId}) async => projectId;
}
