import "dart:async";
import "dart:convert";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/new_session_defaults_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart" show SessionDto;
import "package:sesori_bridge/src/api/git_cli_api.dart";
import "package:sesori_bridge/src/foundation/streaming_process_runner.dart";
import "package:sesori_bridge/src/repositories/models/project_not_found_exception.dart";
import "package:sesori_bridge/src/repositories/new_session_defaults_repository.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/routing/create_session_handler.dart";
import "package:sesori_bridge/src/services/session_creation_service.dart";
import "package:sesori_bridge/src/services/session_deletion_service.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_view_service.dart";
import "package:sesori_bridge/src/services/stale_session_prompt_options_exception.dart";
import "package:sesori_bridge/src/services/worktree_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_left_behind_processes.dart";
import "../../helpers/fake_process_runner.dart";
import "../../helpers/fake_session_options_service.dart";
import "../../helpers/fakes/fake_account_sign_in.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

String _expectedWorktreeSystemPrompt({
  required String worktreePath,
  required String baseBranch,
}) {
  return '''
[SYSTEM CONTEXT — IMPORTANT]
A dedicated git worktree has been created for this session:
- Worktree path: $worktreePath
- Based on: $baseBranch

This worktree is on a detached HEAD at the latest commit of $baseBranch. Before your first commit, create a branch for this task, named as this repository's instructions say, or after the work.

IMPORTANT: Perform all work for this task in this dedicated worktree. You may switch branches or create additional branches here as needed. Do NOT create another worktree or working directory — even if other instructions suggest it.

---
''';
}

void _expectRandomSesoriId({required String sessionId, required String backendSessionId}) {
  expect(sessionId, matches(RegExp(r"^ses_[0-9a-f]{32}$")));
  expect(sessionId, isNot(backendSessionId));
}

Future<SessionDto> _expectStoredBinding({
  required AppDatabase database,
  required String sessionId,
  required String backendSessionId,
  required String pluginId,
}) async {
  final row = await database.sessionDao.getSession(sessionId: sessionId) ?? fail("session $sessionId is not stored");
  expect(row.backendSessionId, backendSessionId);
  expect(row.pluginId, pluginId);
  return row;
}

void main() {
  group("CreateSessionHandler", () {
    late _OpenCodeFakeBridgePlugin plugin;
    late FakeSessionMetadataRepository metadataRepository;
    late _FakeWorktreeService worktreeService;
    late SessionRepository sessionRepository;
    late NewSessionDefaultsRepository defaultsRepository;
    late SessionOperationDispatcher sessionOperationDispatcher;
    late SessionMutationDispatcher sessionMutationDispatcher;
    late SessionCreationService sessionCreationService;
    late FakeSessionOptionsService sessionOptionsService;
    late CreateSessionHandler handler;
    late AppDatabase db;

    setUp(() async {
      db = createTestDatabase();
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["/repo", "/tmp"]);
      plugin = _OpenCodeFakeBridgePlugin();
      metadataRepository = FakeSessionMetadataRepository();
      sessionOptionsService = FakeSessionOptionsService();
      worktreeService = _FakeWorktreeService(database: db);
      defaultsRepository = NewSessionDefaultsRepository(
        dao: NewSessionDefaultsDao(database: db),
      );
      sessionRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      sessionOperationDispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      sessionMutationDispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: sessionRepository,
        sessionOperationDispatcher: sessionOperationDispatcher,
      );
      sessionCreationService = SessionCreationService(
        harnessAccountService: harnessAccountServiceForTest(database: db),
        sessionMetadataRepository: metadataRepository,
        worktreeService: worktreeService,
        sessionRepository: sessionRepository,
        prompts: buildTestSessionPromptService(sessionRepository, leftBehind: FakeLeftBehindProcesses()),
        newSessionDefaultsRepository: defaultsRepository,
        sessionMutationDispatcher: sessionMutationDispatcher,
        sessionOptionsService: sessionOptionsService,
        scratchRepository: testScratchRepository(db: db, scratchRoot: "/scratch"),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        sessionDeletionService: _UnusedSessionDeletionService(),
      );
      handler = CreateSessionHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionCreationService: sessionCreationService,
      );
    });

    tearDown(() async {
      await sessionCreationService.drain();
      await sessionOperationDispatcher.dispose();
      await sessionMutationDispatcher.dispose();
      await plugin.close();
      await db.close();
    });

    test("canHandle POST /session/create", () {
      expect(handler.canHandle(makeRequest("POST", "/session/create")), isTrue);
    });

    test("does not handle GET /session/create", () {
      expect(handler.canHandle(makeRequest("GET", "/session/create")), isFalse);
    });

    test("keeps the created session response when continuation projection fails", () async {
      final localHandler = CreateSessionHandler(
        sessionViews: const _FailingSessionViews(),
        sessionCreationService: sessionCreationService,
      );
      final response = await localHandler.routeForTest(
        makeRequest(
          "POST",
          "/session/create",
          body: jsonEncode(
            const CreateSessionRequest(
              commandSource: null,
              projectId: "/repo",
              pluginId: legacyMissingPluginId,
              dedicatedWorktree: false,
              parts: [PromptPart.text(text: "Start")],
              variant: null,
              agent: null,
              model: null,
              command: null,
              accountId: null,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 200);
      final created = Session.fromJson(jsonDecodeMap(response.body ?? fail("missing body")));
      expect(await db.sessionDao.getSession(sessionId: created.id), isNotNull);
      expect(created.autoContinuation, isNull);
      expect(plugin.lastSendPromptParts, [const PluginPromptPart.text(text: "Start")]);
    });

    test("accepts a request body without pluginId", () async {
      final response = await handler.routeForTest(
        makeRequest(
          "POST",
          "/session/create",
          body: jsonEncode({
            "projectId": "/repo",
            "parts": <Object>[],
            "agent": null,
            "model": null,
            "command": null,
            "variant": null,
            "dedicatedWorktree": false,
          }),
        ),
      );

      expect(response.status, equals(200));
      expect(plugin.lastCreateSessionDirectory, equals("/repo"));
    });

    test("dedicated=true and WorktreeSuccess injects system prompt and stores worktree metadata", () async {
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo/.worktrees/session-001",
        parentID: null,
        title: "Created",
        time: null,
      );
      worktreeService.prepareResult = WorktreeSuccess(
        path: "/repo/.worktrees/session-001",
        baseBranch: "main",
        baseCommit: "abc123def456",
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: true,
          parts: [PromptPart.text(text: "Start")],
          variant: SessionVariant(id: "xhigh"),
          fastMode: true,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "s1");
      expect(worktreeService.prepareCallCount, equals(1));
      expect(plugin.lastSendPromptFastMode, isTrue);
      expect(plugin.lastCreateSessionDirectory, equals("/repo/.worktrees/session-001"));
      final createParts = plugin.lastSendPromptParts ?? fail("createSession received no parts");
      expect(createParts, hasLength(2));
      expect(plugin.lastSendPromptVariant, equals("xhigh"));
      expect(
        createParts[0],
        equals(
          PluginPromptPart.text(
            text: _expectedWorktreeSystemPrompt(
              worktreePath: "/repo/.worktrees/session-001",
              baseBranch: "main",
            ),
          ),
        ),
      );
      expect(createParts[1], equals(const PluginPromptPart.text(text: "Start")));

      final dbSession = await _expectStoredBinding(
        database: db,
        sessionId: result.id,
        backendSessionId: "s1",
        pluginId: plugin.id,
      );
      expect(dbSession.projectId, equals("/repo"));
      expect(dbSession.isDedicated, isTrue);
      expect(dbSession.worktreePath, equals("/repo/.worktrees/session-001"));
      expect(dbSession.branchName, isNull);
      expect(dbSession.baseBranch, equals("main"));
      expect(dbSession.baseCommit, equals("abc123def456"));
      expect(dbSession.fastMode, isTrue);
      expect(dbSession.createdAt, greaterThan(0));
    });

    test("stores prompt defaults from creation request", () async {
      plugin.createSessionResult = const PluginSession(
        id: "defaults-1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Defaults",
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Start")],
          variant: SessionVariant(id: "xhigh"),
          agent: "architect",
          model: PromptModel(providerID: "anthropic", modelID: "claude-sonnet"),
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "defaults-1");
      final dbSession = await _expectStoredBinding(
        database: db,
        sessionId: result.id,
        backendSessionId: "defaults-1",
        pluginId: plugin.id,
      );
      expect(dbSession.lastAgent, equals("architect"));
      expect(dbSession.lastAgentModel?.providerID, equals("anthropic"));
      expect(dbSession.lastAgentModel?.modelID, equals("claude-sonnet"));
      expect(dbSession.lastAgentModel?.variant, equals("xhigh"));
    });

    test("dedicated=false skips worktree prep", () async {
      plugin.createSessionResult = const PluginSession(
        id: "simple-1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Simple",
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Start")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "simple-1");
      expect(worktreeService.prepareCallCount, equals(0));
      expect(plugin.lastCreateSessionDirectory, equals("/repo"));
      expect(plugin.lastSendPromptParts, equals(const [PluginPromptPart.text(text: "Start")]));

      final dbSession = await _expectStoredBinding(
        database: db,
        sessionId: result.id,
        backendSessionId: "simple-1",
        pluginId: plugin.id,
      );
      expect(dbSession.projectId, equals("/repo"));
      expect(dbSession.isDedicated, isFalse);
      expect(dbSession.worktreePath, isNull);
      expect(dbSession.branchName, isNull);
      expect(dbSession.baseBranch, isNull);
      expect(dbSession.baseCommit, isNull);
      expect(dbSession.createdAt, greaterThan(0));
    });

    test("moved project: session cwd is the live directory, stored attribution keeps the id", () async {
      // The folder moved from /repo to /moved/repo and was re-opened there.
      await db.projectsDao.recordOpenedProject(
        projectId: "/repo",
        path: "/moved/repo",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      plugin.createSessionResult = const PluginSession(
        id: "moved-1",
        projectID: "p1",
        directory: "/moved/repo",
        parentID: null,
        title: "Moved",
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Start")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "moved-1");
      // The backend gets the live directory as the session cwd...
      expect(plugin.lastCreateSessionDirectory, equals("/moved/repo"));
      // ...while the stored session→project attribution stays keyed on the
      // stable identifier.
      final dbSession = await _expectStoredBinding(
        database: db,
        sessionId: result.id,
        backendSessionId: "moved-1",
        pluginId: plugin.id,
      );
      expect(dbSession.projectId, equals("/repo"));
      // The response is re-keyed to the stable id too — the plugin can only
      // echo the directory it created the session in.
      expect(result.projectID, equals("/repo"));
    });

    test(
      "dedicated=true and WorktreeFallback persists an in-place session",
      () async {
        plugin.createSessionResult = const PluginSession(
          id: "fallback-1",
          projectID: "p1",
          directory: "/repo",
          parentID: null,
          title: "Fallback",
          time: null,
        );
        worktreeService.prepareResult = WorktreeFallback(
          originalPath: "/repo",
          reason: "not git",
        );

        final result = await handler.handle(
          request: makeRequest("POST", "/session/create"),
          body: const CreateSessionRequest(
            commandSource: null,
            projectId: "/repo",
            pluginId: legacyMissingPluginId,
            dedicatedWorktree: true,
            parts: [PromptPart.text(text: "Start")],
            variant: null,
            agent: null,
            model: null,
            command: null,
            accountId: null,
          ),
        );

        _expectRandomSesoriId(sessionId: result.id, backendSessionId: "fallback-1");
        expect(worktreeService.prepareCallCount, equals(1));
        expect(plugin.lastCreateSessionDirectory, equals("/repo"));
        expect(plugin.lastSendPromptParts, equals(const [PluginPromptPart.text(text: "Start")]));

        final dbSession = await _expectStoredBinding(
          database: db,
          sessionId: result.id,
          backendSessionId: "fallback-1",
          pluginId: plugin.id,
        );
        expect(dbSession.projectId, equals("/repo"));
        expect(dbSession.isDedicated, isFalse);
        expect(dbSession.worktreePath, isNull);
        expect(dbSession.branchName, isNull);
        expect(dbSession.baseBranch, isNull);
        expect(dbSession.baseCommit, isNull);
        expect(dbSession.createdAt, greaterThan(0));
      },
    );

    test("empty parts keep dedicated worktree metadata but skip system prompt injection", () async {
      plugin.createSessionResult = const PluginSession(
        id: "empty-1",
        projectID: "p1",
        directory: "/repo/.worktrees/session-empty",
        parentID: null,
        title: "Empty",
        time: null,
      );
      worktreeService.prepareResult = WorktreeSuccess(
        path: "/repo/.worktrees/session-empty",
        baseBranch: "main",
        baseCommit: "abc123def456",
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: true,
          parts: <PromptPart>[],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "empty-1");
      expect(plugin.lastCreateSessionDirectory, equals("/repo/.worktrees/session-empty"));
      expect(plugin.lastCreateSessionParts, isEmpty);

      final dbSession = await _expectStoredBinding(
        database: db,
        sessionId: result.id,
        backendSessionId: "empty-1",
        pluginId: plugin.id,
      );
      expect(dbSession.isDedicated, isTrue);
      expect(dbSession.worktreePath, equals("/repo/.worktrees/session-empty"));
      expect(dbSession.branchName, isNull);
      expect(dbSession.baseBranch, equals("main"));
      expect(dbSession.baseCommit, equals("abc123def456"));
    });

    test("worktree system prompt requires the worktree and asks the agent to create a branch", () {
      final prompt = _expectedWorktreeSystemPrompt(
        worktreePath: "/repo/.worktrees/session-017",
        baseBranch: "develop",
      );

      expect(prompt, contains("/repo/.worktrees/session-017"));
      expect(prompt, contains("detached HEAD at the latest commit of develop"));
      expect(prompt, contains("Perform all work for this task in this dedicated worktree"));
      expect(prompt, contains("create a branch for this task"));
      expect(prompt, contains("Do NOT create another worktree or working directory"));
    });

    test("stale plugin selection invalidates options and no session row is inserted", () async {
      final failingPlugin = _ThrowingCreateSessionPlugin(
        error: const PluginStaleOptionsException(operation: "createSession"),
      );
      final localRepository = singlePluginSessionRepository(
        plugin: failingPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final localOperationDispatcher = SessionOperationDispatcher(sessionRepository: localRepository);
      final localMutationDispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: localRepository,
        sessionOperationDispatcher: localOperationDispatcher,
      );
      final localCreationService = SessionCreationService(
        harnessAccountService: harnessAccountServiceForTest(database: db),
        sessionMetadataRepository: metadataRepository,
        worktreeService: worktreeService,
        sessionRepository: localRepository,
        prompts: buildTestSessionPromptService(localRepository, leftBehind: FakeLeftBehindProcesses()),
        newSessionDefaultsRepository: defaultsRepository,
        sessionMutationDispatcher: localMutationDispatcher,
        sessionOptionsService: sessionOptionsService,
        scratchRepository: testScratchRepository(db: db, scratchRoot: "/scratch"),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        sessionDeletionService: _UnusedSessionDeletionService(),
      );
      final localHandler = CreateSessionHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionCreationService: localCreationService,
      );
      worktreeService.prepareResult = WorktreeSuccess(
        path: "/repo/.worktrees/session-001",
        baseBranch: "main",
        baseCommit: "abc123def456",
      );

      await expectLater(
        () => localHandler.handle(
          request: makeRequest("POST", "/session/create"),
          body: const CreateSessionRequest(
            commandSource: null,
            projectId: "/repo",
            pluginId: legacyMissingPluginId,
            dedicatedWorktree: true,
            parts: [PromptPart.text(text: "Start")],
            variant: null,
            agent: null,
            model: null,
            command: null,
            accountId: null,
          ),
        ),
        throwsA(isA<StaleSessionPromptOptionsException>()),
      );
      expect(sessionOptionsService.explicitInvalidations, [
        (pluginId: legacyMissingPluginId, projectId: "/repo"),
      ]);

      final dbSession = await db.sessionDao.getSession(sessionId: "s1");
      expect(dbSession, isNull);
      await localCreationService.drain();
      await localOperationDispatcher.dispose();
      await localMutationDispatcher.dispose();
      await failingPlugin.close();
    });

    test("a refused first prompt answers 409 with the plugin's reason and stores no session", () async {
      const reason = "This project sets its own Claude key, so the selected account wouldn't be used.";
      final failingPlugin = _ThrowingCreateSessionPlugin(
        error: PluginRefusalException(
          operation: "createSession",
          userFacingReason: reason,
          cause: StateError("raw backend text"),
        ),
      );
      final localRepository = singlePluginSessionRepository(
        plugin: failingPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final localOperationDispatcher = SessionOperationDispatcher(sessionRepository: localRepository);
      final localMutationDispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: localRepository,
        sessionOperationDispatcher: localOperationDispatcher,
      );
      final localCreationService = SessionCreationService(
        harnessAccountService: harnessAccountServiceForTest(database: db),
        sessionMetadataRepository: metadataRepository,
        worktreeService: worktreeService,
        sessionRepository: localRepository,
        prompts: buildTestSessionPromptService(localRepository, leftBehind: FakeLeftBehindProcesses()),
        newSessionDefaultsRepository: defaultsRepository,
        sessionMutationDispatcher: localMutationDispatcher,
        sessionOptionsService: sessionOptionsService,
        scratchRepository: testScratchRepository(db: db, scratchRoot: "/scratch"),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        sessionDeletionService: _UnusedSessionDeletionService(),
      );
      final localHandler = CreateSessionHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionCreationService: localCreationService,
      );

      final response = await localHandler.routeForTest(
        makeRequest(
          "POST",
          "/session/create",
          body: jsonEncode(
            const CreateSessionRequest(
              commandSource: null,
              projectId: "/repo",
              pluginId: legacyMissingPluginId,
              dedicatedWorktree: false,
              parts: [PromptPart.text(text: "Start")],
              variant: null,
              agent: null,
              model: null,
              command: null,
              accountId: null,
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
      expect(parsed.message, reason);
      expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
      await localCreationService.drain();
      await localOperationDispatcher.dispose();
      await localMutationDispatcher.dispose();
      await failingPlugin.close();
    });

    test("returns mapped Session fields", () async {
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Created",
        time: PluginSessionTime(created: 11, updated: 22, archived: 33),
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: "opencode",
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Start")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "s1");
      expect(result.pluginId, equals("opencode"));
      // The created session belongs to the requested project by construction,
      // so the response is re-keyed to the request's stable projectId — the
      // plugin can only echo the directory it created the session in.
      expect(result.projectID, equals("/repo"));
      expect(result.directory, equals("/repo"));
      expect(result.parentID, isNull);
      expect(result.title, equals("Created"));
      expect(result.time?.created, equals(11));
      expect(result.time?.updated, equals(22));
      expect(result.time?.archived, isNull);
    });

    test("hasWorktree is true when WorktreeSuccess", () async {
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo/.worktrees/session-001",
        parentID: null,
        title: "Created",
        time: null,
      );
      worktreeService.prepareResult = WorktreeSuccess(
        path: "/repo/.worktrees/session-001",
        baseBranch: "main",
        baseCommit: "abc123",
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: true,
          parts: [PromptPart.text(text: "Start")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      expect(result.hasWorktree, isTrue);
    });

    test("hasWorktree is false when dedicated=false", () async {
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Created",
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Start")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      expect(result.hasWorktree, isFalse);
    });

    test("hasWorktree is false when WorktreeFallback", () async {
      plugin.createSessionResult = const PluginSession(
        id: "fallback-1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Fallback",
        time: null,
      );
      worktreeService.prepareResult = WorktreeFallback(
        originalPath: "/repo",
        reason: "not git",
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: true,
          parts: [PromptPart.text(text: "Start")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      expect(result.hasWorktree, isFalse);
    });

    test("passes parts, agent, and model to plugin", () async {
      await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/tmp",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: "architect",
          model: PromptModel(providerID: "openai", modelID: "gpt-5"),
          command: null,
          accountId: null,
        ),
      );

      expect(plugin.lastCreateSessionDirectory, equals("/tmp"));
      expect(plugin.lastSendPromptParts, equals([const PluginPromptPart.text(text: "Hello")]));
      expect(plugin.lastSendPromptAgent, equals("architect"));
      expect(plugin.lastSendPromptModel, equals((providerID: "openai", modelID: "gpt-5")));
    });

    test("AI metadata updates the title after the canonical response", () async {
      metadataRepository.generateResult = "Fix Login Bug";
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo/.worktrees/fix-login-bug",
        parentID: null,
        title: "Session",
        time: null,
      );
      plugin.renameSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo/.worktrees/fix-login-bug",
        parentID: null,
        title: "Fix Login Bug",
        time: null,
      );
      worktreeService.prepareResult = WorktreeSuccess(
        path: "/repo/.worktrees/fix-login-bug",
        baseBranch: "main",
        baseCommit: "abc123",
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: true,
          parts: [PromptPart.text(text: "Fix the login bug")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "s1");
      expect(metadataRepository.lastGenerateMessage, equals("Fix the login bug"));
      expect(worktreeService.prepareCallCount, 1);
      expect(result.title, equals("Session"));
      await sessionCreationService.drain();
      expect((await db.sessionDao.getSession(sessionId: result.id))?.title, equals("Fix Login Bug"));
      expect(plugin.lastRenameSessionTitle, equals("Fix Login Bug"));
    });

    test("missing AI metadata skips the session rename", () async {
      metadataRepository.generateResult = null;
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo/.worktrees/session-001",
        parentID: null,
        title: "Session",
        time: null,
      );
      worktreeService.prepareResult = WorktreeSuccess(
        path: "/repo/.worktrees/session-001",
        baseBranch: "main",
        baseCommit: "abc123",
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: true,
          parts: [PromptPart.text(text: "Start")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "s1");
      expect(plugin.lastRenameSessionId, isNull);
    });

    test("no text parts — metadata generation skipped", () async {
      metadataRepository.lastGenerateMessage = null;
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: null,
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.fileData(mime: "image/png", base64: "abc", filename: "img.png")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "s1");
      expect(metadataRepository.lastGenerateMessage, isNull);
    });

    test("whitespace-only text parts skipped — metadata generation skipped", () async {
      metadataRepository.lastGenerateMessage = null;
      plugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: null,
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "   ")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "s1");
      expect(metadataRepository.lastGenerateMessage, isNull);
    });

    test("command dispatched after session creation with new session ID", () async {
      plugin.createSessionResult = const PluginSession(
        id: "cmd-session-1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Command Session",
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Review this code")],
          variant: SessionVariant(id: "low"),
          agent: null,
          model: null,
          command: "review",
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "cmd-session-1");
      expect(plugin.lastSendPromptAgent, isNull);
      expect(plugin.lastSendPromptModel, isNull);
      expect(plugin.lastCreateSessionParts, isEmpty);
      expect(plugin.lastCreateSessionUserVisibleText, isNull);
      expect(plugin.lastSendPromptVariant, isNull);
      expect(plugin.lastSendCommandSessionId, equals("cmd-session-1"));
      expect(plugin.lastSendCommand, equals("review"));
      expect(plugin.lastSendCommandArguments, equals("Review this code"));
      expect(plugin.lastSendCommandVariant, equals("low"));
    });

    test("slash-command acceptance gates response and late metadata", () async {
      final commandGate = Completer<void>();
      final commandStarted = Completer<void>();
      plugin
        ..createSessionResult = const PluginSession(
          id: "cmd-session-gated",
          projectID: "p1",
          directory: "/repo",
          parentID: null,
          title: "Command Session",
          time: null,
        )
        ..sendCommandStarted = commandStarted
        ..sendCommandCompleter = commandGate;
      metadataRepository.generateResult = "Generated command title";

      var responseCompleted = false;
      final response = handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Review this code")],
          variant: null,
          agent: null,
          model: null,
          command: "review",
          accountId: null,
        ),
      );
      unawaited(response.then<void>((_) => responseCompleted = true));

      await commandStarted.future;
      expect(responseCompleted, isFalse);
      expect(metadataRepository.lastGenerateMessage, isNull);

      commandGate.complete();
      final created = await response;
      expect(created.title, "Command Session");
      await sessionCreationService.drain();
      expect(metadataRepository.lastGenerateMessage, "Review this code");
    });

    test("slash-command rejection fails creation without starting metadata", () async {
      final commandGate = Completer<void>();
      final commandStarted = Completer<void>();
      plugin
        ..createSessionResult = const PluginSession(
          id: "cmd-session-rejected",
          projectID: "p1",
          directory: "/repo",
          parentID: null,
          title: "Command Session",
          time: null,
        )
        ..sendCommandStarted = commandStarted
        ..sendCommandCompleter = commandGate;
      metadataRepository.generateResult = "Must not be used";

      final response = handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Review this code")],
          variant: null,
          agent: null,
          model: null,
          command: "review",
          accountId: null,
        ),
      );
      await commandStarted.future;
      commandGate.completeError(StateError("command rejected"));

      await expectLater(response, throwsA(isA<StateError>()));
      expect(metadataRepository.lastGenerateMessage, isNull);
    });

    test("dedicated worktree command carries worktree guardrail in command arguments", () async {
      plugin.createSessionResult = const PluginSession(
        id: "cmd-dedicated-1",
        projectID: "p1",
        directory: "/repo/.worktrees/session-001",
        parentID: null,
        title: "Command Session",
        time: null,
      );
      worktreeService.prepareResult = WorktreeSuccess(
        path: "/repo/.worktrees/session-001",
        baseBranch: "main",
        baseCommit: "abc123def456",
      );

      await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: true,
          parts: [PromptPart.text(text: "Review this code")],
          variant: null,
          agent: null,
          model: null,
          command: "review",
          accountId: null,
        ),
      );

      expect(plugin.lastCreateSessionParts, isEmpty);
      expect(plugin.lastCreateSessionUserVisibleText, isNull);
      expect(plugin.lastSendCommandSessionId, equals("cmd-dedicated-1"));
      expect(plugin.lastSendCommandArguments, contains("session-001"));
      expect(plugin.lastSendCommandArguments, contains("/repo/.worktrees/session-001"));
      expect(plugin.lastSendCommandArguments, contains("Review this code"));
      expect(
        plugin.lastSendCommandUserVisibleArguments,
        equals("Review this code"),
      );
    });

    test("persists stored session before sending command", () async {
      final orderedPlugin = _OrderCheckingCommandPlugin(database: db)
        ..createSessionResult = const PluginSession(
          id: "ordered-session-1",
          projectID: "p1",
          directory: "/repo",
          parentID: null,
          title: "Ordered Session",
          time: null,
        );
      final orderedRepository = singlePluginSessionRepository(
        plugin: orderedPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final orderedOperationDispatcher = SessionOperationDispatcher(sessionRepository: orderedRepository);
      final orderedMutationDispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: orderedRepository,
        sessionOperationDispatcher: orderedOperationDispatcher,
      );
      final orderedCreationService = SessionCreationService(
        harnessAccountService: harnessAccountServiceForTest(database: db),
        sessionMetadataRepository: metadataRepository,
        worktreeService: worktreeService,
        sessionRepository: orderedRepository,
        prompts: buildTestSessionPromptService(orderedRepository, leftBehind: FakeLeftBehindProcesses()),
        newSessionDefaultsRepository: defaultsRepository,
        sessionMutationDispatcher: orderedMutationDispatcher,
        sessionOptionsService: sessionOptionsService,
        scratchRepository: testScratchRepository(db: db, scratchRoot: "/scratch"),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        sessionDeletionService: _UnusedSessionDeletionService(),
      );
      final localHandler = CreateSessionHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionCreationService: orderedCreationService,
      );

      await localHandler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Review this code")],
          variant: null,
          agent: "coder",
          model: PromptModel(providerID: "openai", modelID: "gpt-5"),
          command: "review",
          accountId: null,
        ),
      );

      expect(orderedPlugin.hadStoredRowWhenCommandSent, isTrue);
      expect(orderedPlugin.lastSendCommandAgent, equals("coder"));
      expect(orderedPlugin.lastSendCommandModel, equals((providerID: "openai", modelID: "gpt-5")));
      final dbSession =
          await db.sessionDao.getSessionByBinding(
            pluginId: orderedPlugin.id,
            backendSessionId: "ordered-session-1",
          ) ??
          fail("session ordered-session-1 is not stored");
      expect(dbSession.lastAgent, equals("coder"));
      expect(dbSession.lastAgentModel?.providerID, equals("openai"));
      expect(dbSession.lastAgentModel?.modelID, equals("gpt-5"));
      await orderedCreationService.drain();
      await orderedOperationDispatcher.dispose();
      await orderedMutationDispatcher.dispose();
      await orderedPlugin.close();
    });

    test("command-created session stores request defaults while plugin create receives null agent and model", () async {
      plugin.createSessionResult = const PluginSession(
        id: "cmd-defaults-1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Command Defaults",
        time: null,
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Review this")],
          variant: SessionVariant(id: "xhigh"),
          agent: "reviewer",
          model: PromptModel(providerID: "openai", modelID: "gpt-5"),
          command: "review",
          accountId: null,
        ),
      );

      expect(plugin.lastSendPromptAgent, isNull);
      expect(plugin.lastSendPromptModel, isNull);
      expect(plugin.lastSendCommandAgent, equals("reviewer"));
      expect(plugin.lastSendCommandModel, equals((providerID: "openai", modelID: "gpt-5")));
      final dbSession = await _expectStoredBinding(
        database: db,
        sessionId: result.id,
        backendSessionId: "cmd-defaults-1",
        pluginId: plugin.id,
      );
      expect(dbSession.lastAgent, equals("reviewer"));
      expect(dbSession.lastAgentModel?.providerID, equals("openai"));
      expect(dbSession.lastAgentModel?.modelID, equals("gpt-5"));
      expect(dbSession.lastAgentModel?.variant, equals("xhigh"));
    });

    test("rejects session creation for an unknown project id before plugin side effects", () async {
      await expectLater(
        () => handler.handle(
          request: makeRequest("POST", "/session/create"),
          body: const CreateSessionRequest(
            commandSource: null,
            projectId: "brand-new-proj",
            pluginId: legacyMissingPluginId,
            dedicatedWorktree: false,
            parts: [PromptPart.text(text: "Hello")],
            variant: null,
            agent: null,
            model: null,
            command: null,
            accountId: null,
          ),
        ),
        throwsA(isA<ProjectNotFoundException>()),
      );

      expect(plugin.lastCreateSessionDirectory, isNull);
      expect(await db.projectsDao.getProject(projectId: "brand-new-proj"), isNull);
      expect(await db.sessionDao.getSession(sessionId: "new-sess-1"), isNull);
    });

    test("no command — sendCommand not called", () async {
      plugin.createSessionResult = const PluginSession(
        id: "no-cmd-1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "No Command",
        time: null,
      );

      await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      expect(plugin.lastSendCommandSessionId, isNull);
      expect(plugin.lastSendCommand, isNull);
    });

    test("blank command is treated like no command", () async {
      plugin.createSessionResult = const PluginSession(
        id: "blank-cmd-1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Blank Command",
        time: null,
      );

      await handler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Hello")],
          variant: null,
          agent: "coder",
          model: PromptModel(providerID: "openai", modelID: "gpt-5.4"),
          command: "   ",
          accountId: null,
        ),
      );

      expect(plugin.lastSendPromptAgent, equals("coder"));
      expect(plugin.lastSendPromptModel?.providerID, equals("openai"));
      expect(plugin.lastSendCommandSessionId, isNull);
    });

    test("plugin rename failure keeps the stored generated title", () async {
      final throwingPlugin = _ThrowingRenameSessionPlugin();
      metadataRepository.generateResult = "Fix Login Bug";
      throwingPlugin.createSessionResult = const PluginSession(
        id: "s1",
        projectID: "p1",
        directory: "/repo",
        parentID: null,
        title: "Session",
        time: null,
      );
      final throwingRepository = singlePluginSessionRepository(
        plugin: throwingPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final throwingOperationDispatcher = SessionOperationDispatcher(sessionRepository: throwingRepository);
      final throwingDispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: throwingRepository,
        sessionOperationDispatcher: throwingOperationDispatcher,
      );
      final localCreationService = SessionCreationService(
        harnessAccountService: harnessAccountServiceForTest(database: db),
        sessionMetadataRepository: metadataRepository,
        worktreeService: worktreeService,
        sessionRepository: throwingRepository,
        prompts: buildTestSessionPromptService(throwingRepository, leftBehind: FakeLeftBehindProcesses()),
        newSessionDefaultsRepository: defaultsRepository,
        sessionMutationDispatcher: throwingDispatcher,
        sessionOptionsService: sessionOptionsService,
        scratchRepository: testScratchRepository(db: db, scratchRoot: "/scratch"),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        promptPartDelivery: testPromptPartDeliveryService(uploadsRoot: "/uploads"),
        sessionDeletionService: _UnusedSessionDeletionService(),
      );
      final localHandler = CreateSessionHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionCreationService: localCreationService,
      );

      final result = await localHandler.handle(
        request: makeRequest("POST", "/session/create"),
        body: const CreateSessionRequest(
          commandSource: null,
          projectId: "/repo",
          pluginId: legacyMissingPluginId,
          dedicatedWorktree: false,
          parts: [PromptPart.text(text: "Fix the login bug")],
          variant: null,
          agent: null,
          model: null,
          command: null,
          accountId: null,
        ),
      );

      _expectRandomSesoriId(sessionId: result.id, backendSessionId: "s1");
      expect(result.title, "Session");
      await localCreationService.drain();
      expect((await db.sessionDao.getSession(sessionId: result.id))?.title, "Fix Login Bug");
      await throwingOperationDispatcher.dispose();
      await throwingDispatcher.dispose();
      await throwingPlugin.close();
    });
  });
}

class _FakeWorktreeService({required AppDatabase database}) extends WorktreeService {
  String? lastPrepareProjectId;
  int prepareCallCount = 0;
  WorktreeResult prepareResult = WorktreeFallback(
    originalPath: "/repo",
    reason: "default",
  );

  this
    : super(
        worktreeRepository: singlePluginWorktreeRepository(
          worktreesDirectory: "/worktrees",
          projectsDao: database.projectsDao,
          gitApi: GitCliApi(
            streamingProcessRunner: const StreamingProcessRunner(),
            processRunner: NoopProcessRunner(),
            gitPathExists: ({required String gitPath}) => true,
          ),
          plugin: _FakeBridgePlugin(),
        ),
      );

  @override
  Future<WorktreeResult> prepareWorktreeForSession({
    required String projectId,
  }) async {
    prepareCallCount++;
    lastPrepareProjectId = projectId;
    return prepareResult;
  }
}

class _OpenCodeFakeBridgePlugin() extends FakeBridgePlugin {
  @override
  String get id => "opencode";
}

class _ThrowingCreateSessionPlugin({required final Object error}) extends _OpenCodeFakeBridgePlugin {
  @override
  Future<PluginSession> createSession({
    required String? accountId,
    required String directory,
    required String? parentSessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required String? userVisibleText,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,
  }) {
    throw error;
  }
}

class _ThrowingRenameSessionPlugin() extends _OpenCodeFakeBridgePlugin {
  @override
  Future<PluginSession> renameSession({
    required String sessionId,
    required String title,
  }) {
    throw StateError("renameSession failed");
  }
}

class _OrderCheckingCommandPlugin({required final AppDatabase _database}) extends _OpenCodeFakeBridgePlugin {
  bool hadStoredRowWhenCommandSent = false;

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
  }) async {
    final session = await _database.sessionDao.getSessionByBinding(
      pluginId: id,
      backendSessionId: sessionId,
    );
    hadStoredRowWhenCommandSent = session != null;
    await super.sendCommand(
      accountId: null,
      origin: PluginPromptOrigin.user,
      fastMode: false,
      promptId: "prompt-1",
      sessionId: sessionId,
      command: command,
      arguments: arguments,
      userVisibleArguments: userVisibleArguments,
      variant: variant,
      agent: agent,
      model: model,
    );
  }
}

class _FakeBridgePlugin() extends _OpenCodeFakeBridgePlugin {
  @override
  Future<void> deleteWorkspace({
    required String projectId,
    required String worktreePath,
  }) async {}
}

final class const _FailingSessionViews() implements SessionViewService {
  @override
  Future<Session> enrich({required Session session}) async => throw StateError("continuation projection failed");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedSessionDeletionService() implements SessionDeletionService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
