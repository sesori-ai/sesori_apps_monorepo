import "dart:async";
import "dart:convert";
import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/routing/update_session_archive_status_handler.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_unseen_service.dart";
import "package:sesori_bridge/src/services/worktree_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/fakes/deletion_worktree_service_fake.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_drive_roots_api.dart";
import "routing_test_helpers.dart";

void main() {
  group("UpdateSessionArchiveStatusHandler", () {
    late AppDatabase db;
    late FakeBridgePlugin plugin;
    late DeletionWorktreeServiceFake worktreeService;
    late SessionOperationDispatcher operationDispatcher;
    late SessionUnseenService unseenService;
    late UpdateSessionArchiveStatusHandler handler;

    setUp(() {
      db = createTestDatabase();
      plugin = FakeBridgePlugin();
      worktreeService = DeletionWorktreeServiceFake();
      final sessionRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final filesystemRepository = FilesystemRepository(
        filesystemApi: const FilesystemApi(),
        permissionValidator: const FilesystemPermissionValidator(),
        driveRootsApi: windowsDriveRootsApi,
      );
      operationDispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      handler = UpdateSessionArchiveStatusHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionLifecycleService: SessionLifecycleService(
          sesoriAgents: const FakeSesoriAgents(roles: {"sesori": SesoriAgentRole.orchestrator}),
          continuations: const EmptySessionContinuations(),
          mutations: const UnusedContinuationMutations(),
          views: const PassThroughSessionViews(),
          abortService: SessionAbortService(
            waitingPrompts: createTestWaitingPromptService(sessions: sessionRepository),
            sessionRepository: sessionRepository,
            dispatcher: operationDispatcher,
            continuations: const EmptySessionContinuations(),
            views: const PassThroughSessionViews(),
            mutations: const UnusedContinuationMutations(),
          ),
          stopDeadline: Duration.zero,
          worktreeService: worktreeService,
          sessionRepository: sessionRepository,
          filesystemRepository: filesystemRepository,
          sessionOperationDispatcher: operationDispatcher,
          archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
          chatHistoryService: createTestChatHistory().service,
        ),
        sessionUnseenService: unseenService = buildTestSessionUnseenService(db, plugin),
      );
    });

    tearDown(() async {
      await operationDispatcher.dispose();
      await plugin.close();
      await db.close();
    });

    test("canHandle PATCH /session/update/archive", () {
      expect(handler.canHandle(makeRequest("PATCH", "/session/update/archive")), isTrue);
    });

    test("does not handle GET /session/update/archive", () {
      expect(handler.canHandle(makeRequest("GET", "/session/update/archive")), isFalse);
    });

    test("throws 400 on empty session id", () async {
      expect(
        () => handler.handle(
          request: makeRequest("PATCH", "/session/update/archive"),
          body: const UpdateSessionArchiveRequest(
            sessionId: "",
            archived: true,
            deleteWorktree: false,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(isA<RelayResponse>().having((r) => r.status, "status", equals(400))),
      );
    });

    test("archive without cleanup sets archivedAt and skips git cleanup", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: "/repo/.worktrees/session-001",
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo/.worktrees/session-001",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(0));
      final persisted = await db.sessionDao.getSession(sessionId: "s1");
      expect(persisted?.archivedAt, isNotNull);
      expect(result.id, equals("s1"));
      expect(result.time?.archived, equals(persisted?.archivedAt));
    });

    test("archiving an already-archived session emits no unseen change", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: null,
        baseBranch: null,
        archivedAt: 12345,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: 12345),
        ),
      ];

      final emitted = <UnseenChange>[];
      final sub = unseenService.unseenChanges.listen(emitted.add);

      await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );
      // Allow any fire-and-forget notify to run.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();

      expect(emitted, isEmpty);
    });

    test("archive with cleanup on clean worktree removes worktree", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: "/repo/.worktrees/session-001",
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo/.worktrees/session-001",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];
      worktreeService.safetyResult = WorktreeSafe();

      await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: true,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(worktreeService.checkCallCount, equals(1));
      expect(worktreeService.removeCallCount, equals(1));
      expect(worktreeService.lastRemoveWorktreePath, equals("/repo/.worktrees/session-001"));
      final persisted = await db.sessionDao.getSession(sessionId: "s1");
      expect(persisted?.archivedAt, isNotNull);
    });

    test("archiving one of Sesori's sessions is refused with 403", () async {
      await _insertSession(
        db: db,
        sessionId: "sesori",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );

      await expectLater(
        () => handler.handle(
          request: makeRequest("PATCH", "/session/update/archive"),
          body: _archiveRequest(
            sessionId: "sesori",
            archived: true,
            deleteWorktree: false,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(
          isA<RelayResponse>()
              .having((response) => response.status, "status", 403)
              .having((response) => response.body, "body", contains("belongs to Sesori")),
        ),
      );

      final persisted = await db.sessionDao.getSession(sessionId: "sesori");
      expect(persisted?.archivedAt, isNull);
    });

    test("legacy deleteBranch=true is rejected before archiving", () async {
      await _insertSession(
        db: db,
        sessionId: "s1-legacy",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: "/repo/.worktrees/session-001-legacy",
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );

      await expectLater(
        () => handler.handle(
          request: makeRequest("PATCH", "/session/update/archive"),
          body: _archiveRequest(
            sessionId: "s1-legacy",
            archived: true,
            deleteWorktree: false,
            deleteBranch: true,
            force: false,
          ),
        ),
        throwsA(isA<RelayResponse>().having((response) => response.status, "status", 422)),
      );

      final persisted = await db.sessionDao.getSession(sessionId: "s1-legacy");
      expect(persisted?.archivedAt, isNull);
      expect(worktreeService.checkCallCount, isZero);
      expect(worktreeService.removeCallCount, isZero);
    });

    test("archive with cleanup on dirty worktree throws 409", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: "/repo/.worktrees/session-001",
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      worktreeService.safetyResult = WorktreeUnsafe(
        issues: [
          UnstagedChanges(),
        ],
      );

      await expectLater(
        () => handler.handle(
          request: makeRequest("PATCH", "/session/update/archive"),
          body: _archiveRequest(
            sessionId: "s1",
            archived: true,
            deleteWorktree: true,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(isA<RelayResponse>().having((r) => r.status, "status", equals(409))),
      );

      final persisted = await db.sessionDao.getSession(sessionId: "s1");
      expect(persisted?.archivedAt, isNull);
    });

    test("archived: false on an archived session throws 409 with the archived rejection body", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: 123,
        baseCommit: null,
      );

      final response = await handler.routeForTest(
        makeRequest(
          "PATCH",
          "/session/update/archive",
          body: jsonEncode(
            _archiveRequest(
              sessionId: "s1",
              archived: false,
              deleteWorktree: false,
              deleteBranch: false,
              force: false,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 409);
      expect(
        SessionArchivedRejection.fromJson(jsonDecodeMap(response.body ?? "")),
        const SessionArchivedRejection(sessionId: "s1", reason: SessionArchivedReason.archivedReadOnly),
      );

      expect((await db.sessionDao.getSession(sessionId: "s1"))?.archivedAt, 123);
    });

    test("archived: false still returns 409 when the session's plugin is stopped", () async {
      await _insertSession(
        db: db,
        sessionId: "stale-plugin-session",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: 123,
        baseCommit: null,
        pluginId: "stopped-plugin",
      );

      final response = await handler.routeForTest(
        makeRequest(
          "PATCH",
          "/session/update/archive",
          body: jsonEncode(
            _archiveRequest(
              sessionId: "stale-plugin-session",
              archived: false,
              deleteWorktree: false,
              deleteBranch: false,
              force: false,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 409);
      expect(
        SessionArchivedRejection.fromJson(jsonDecodeMap(response.body ?? "")),
        const SessionArchivedRejection(
          sessionId: "stale-plugin-session",
          reason: SessionArchivedReason.archivedReadOnly,
        ),
      );
    });

    test("archive with force skips safety check", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: "/repo/.worktrees/session-001",
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo/.worktrees/session-001",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];

      await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: true,
          deleteBranch: false,
          force: true,
        ),
      );

      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(1));
      expect(worktreeService.lastRemoveForce, isTrue);
    });

    test("missing binding returns 404 before plugin or cleanup calls", () async {
      final response = await handler.routeForTest(
        makeRequest(
          "PATCH",
          "/session/update/archive",
          body: jsonEncode(
            _archiveRequest(
              sessionId: "missing",
              archived: true,
              deleteWorktree: true,
              deleteBranch: false,
              force: false,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 404);
      expect(plugin.lastArchiveSessionId, isNull);
      expect(worktreeService.checkCallCount, 0);
      expect(worktreeService.removeCallCount, 0);
    });

    test("stored plugin mismatch returns 503 before plugin I/O or cleanup", () async {
      await _insertSession(
        db: db,
        sessionId: "stale-plugin-session",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: "/repo/.worktrees/stale",
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
        pluginId: "stopped-plugin",
      );

      final response = await handler.routeForTest(
        makeRequest(
          "PATCH",
          "/session/update/archive",
          body: jsonEncode(
            _archiveRequest(
              sessionId: "stale-plugin-session",
              archived: true,
              deleteWorktree: true,
              deleteBranch: false,
              force: false,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 503);
      expect(plugin.lastArchiveSessionId, isNull);
      expect(worktreeService.checkCallCount, 0);
      expect(worktreeService.removeCallCount, 0);
      expect((await db.sessionDao.getSession(sessionId: "stale-plugin-session"))?.archivedAt, isNull);
    });

    test("archive fires plugin archiveSession", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];

      await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      // Fire-and-forget — give the microtask a chance to run.
      await Future<void>.delayed(Duration.zero);
      expect(plugin.lastArchiveSessionId, equals("s1"));
    });

    test("archive succeeds even when plugin archiveSession throws", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];
      plugin.throwOnArchiveSessionError = Exception("OpenCode unavailable");

      final result = await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      final persisted = await db.sessionDao.getSession(sessionId: "s1");
      expect(persisted?.archivedAt, isNotNull);
      expect(result.time?.archived, equals(persisted?.archivedAt));
    });

    test("archive holds its family operation through plugin notification", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];
      final archiveGate = Completer<void>();
      plugin.archiveSessionCompleter = archiveGate;

      final resultFuture = handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );
      var completed = false;
      unawaited(resultFuture.then<void>((_) => completed = true));
      while (plugin.lastArchiveSessionId == null) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(completed, isFalse);

      archiveGate.complete();
      final result = await resultFuture;

      expect(result.id, equals("s1"));
      expect(result.time?.archived, isNotNull);
    });

    test("archive simple session sets archivedAt and skips cleanup", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo",
          parentID: null,
          title: "Simple Session",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];

      await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: true,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(0));
      final persisted = await db.sessionDao.getSession(sessionId: "s1");
      expect(persisted?.archivedAt, isNotNull);
    });

    test("archiving a scratch session keeps its folder", () async {
      final scratchRoot = Directory.systemTemp.createTempSync("archive-scratch-");
      addTearDown(() => scratchRoot.delete(recursive: true));
      final folder = Directory(p.join(scratchRoot.path, "2026-10-25-abc"))..createSync();
      File(p.join(folder.path, "notes.txt")).writeAsStringSync("keep me");
      await insertTestSessionInDirectory(
        db: db,
        sessionId: "s1",
        pluginId: "fake",
        projectId: scratchRoot.path,
        directory: folder.path,
      );

      await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: true,
          deleteBranch: false,
          force: false,
        ),
      );

      expect((await db.sessionDao.getSession(sessionId: "s1"))?.archivedAt, isNotNull);
      expect(File(p.join(folder.path, "notes.txt")).readAsStringSync(), "keep me");
    });

    test("archive response has hasWorktree true when session has worktreePath", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: true,
        worktreePath: "/repo/.worktrees/session-001",
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo/.worktrees/session-001",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(result.hasWorktree, isTrue);
    });

    test("archive response has hasWorktree false when session has no worktreePath", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        archivedAt: null,
        baseCommit: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "/repo",
          directory: "/repo",
          parentID: null,
          title: "Session 1",
          time: PluginSessionTime(created: 10, updated: 20, archived: null),
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("PATCH", "/session/update/archive"),
        body: _archiveRequest(
          sessionId: "s1",
          archived: true,
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(result.hasWorktree, isFalse);
    });
  });
}

UpdateSessionArchiveRequest _archiveRequest({
  required String sessionId,
  required bool archived,
  required bool deleteWorktree,
  required bool deleteBranch,
  required bool force,
}) {
  return UpdateSessionArchiveRequest(
    sessionId: sessionId,
    archived: archived,
    deleteWorktree: deleteWorktree,
    deleteBranch: deleteBranch,
    force: force,
  );
}

Future<void> _insertSession({
  required AppDatabase db,
  required String sessionId,
  required String projectId,
  required bool isDedicated,
  required String? worktreePath,
  required String? baseBranch,
  required int? archivedAt,
  required String? baseCommit,
  String pluginId = "fake",
}) async {
  await db.projectsDao.insertProjectsIfMissing(projectIds: [projectId]); // satisfy v5 FK constraint
  await db.sessionDao.insertSession(
    fastMode: false,
    pluginId: pluginId,
    sessionId: sessionId,
    backendSessionId: sessionId,
    projectId: projectId,
    isDedicated: isDedicated,
    createdAt: 1,
    worktreePath: worktreePath,
    baseBranch: baseBranch,
    baseCommit: baseCommit,

    lastAgent: null,
    lastAgentModel: null,
  );
  if (archivedAt != null) {
    await db.sessionDao.setArchived(
      sessionId: sessionId,
      archivedAt: archivedAt,
      updatedAt: archivedAt,
      projectionUpdatedAt: archivedAt,
    );
  }
}
