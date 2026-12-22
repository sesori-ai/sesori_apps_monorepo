import "dart:async";
import "dart:io";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/foundation/session_archived_read_only_exception.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/sesori_session_protected_exception.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_cleanup_result.dart";
import "package:sesori_bridge/src/services/session_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/worktree_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/fakes/deletion_worktree_service_fake.dart";
import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_drive_roots_api.dart";

void main() {
  group("SessionLifecycleService cleanup", () {
    late AppDatabase db;
    late DeletionWorktreeServiceFake worktreeService;
    late _FakeSessionRepository sessionRepository;
    late SessionOperationDispatcher operationDispatcher;
    late SessionLifecycleService service;

    setUp(() {
      db = createTestDatabase();
      worktreeService = DeletionWorktreeServiceFake();
      sessionRepository = _FakeSessionRepository();
      operationDispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      service = SessionLifecycleService(
        sesoriAgents: const FakeSesoriAgents(),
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
        filesystemRepository: FilesystemRepository(
          filesystemApi: const FilesystemApi(),
          permissionValidator: const FilesystemPermissionValidator(),
          driveRootsApi: windowsDriveRootsApi,
        ),
        sessionOperationDispatcher: operationDispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
        chatHistoryService: createTestChatHistory().service,
      );
    });

    tearDown(() async {
      await operationDispatcher.dispose();
      await db.close();
    });

    test("no cleanup requested returns success and runs no git ops", () async {
      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s1",
        worktreePath: "/repo/.worktrees/session-001",
        branchName: "session-001",
        deleteWorktree: false,
        force: false,
      );

      expect(result, isA<CleanupSuccess>());
      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(0));
    });

    test("missing root binding is an explicit not-found failure", () async {
      await expectLater(
        service.cleanupAlreadyReserved(
          sessionId: "missing",
          purpose: SessionCleanupPurpose.deletion,
          deleteWorktree: true,
          force: false,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );

      expect(worktreeService.checkCallCount, isZero);
      expect(worktreeService.removeCallCount, isZero);
    });

    test("plugin mismatch is rejected before archive cleanup or plugin I/O", () async {
      sessionRepository.storedSession = const StoredSession(
        id: "s-mismatch",
        backendSessionId: "backend-mismatch",
        pluginId: "other",
        projectId: "/repo",
        parentSessionId: null,
        directory: "/repo/.worktrees/mismatch",
        worktreePath: "/repo/.worktrees/mismatch",
        branchName: "mismatch",
        isDedicated: true,
        archivedAt: null,
        baseBranch: "main",
        baseCommit: "abc123",
      );

      await expectLater(
        service.updateArchiveStatus(
          sessionId: "s-mismatch",
          archived: true,
          deleteWorktree: true,
          force: true,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 503)),
      );

      expect(worktreeService.checkCallCount, isZero);
      expect(worktreeService.removeCallCount, isZero);
    });

    test("clean worktree removes worktree and returns success", () async {
      worktreeService.safetyResult = WorktreeSafe();

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s2",
        worktreePath: "/repo/.worktrees/session-002",
        branchName: "session-002",
        deleteWorktree: true,
        force: false,
      );

      expect(result, isA<CleanupSuccess>());
      expect(worktreeService.checkCallCount, equals(1));
      expect(worktreeService.removeCallCount, equals(1));
      expect(worktreeService.lastRemoveWorktreePath, equals("/repo/.worktrees/session-002"));
    });

    test("failed worktree removal throws instead of reporting success", () async {
      worktreeService.safetyResult = WorktreeSafe();
      worktreeService.removeResult = false;
      final worktree = Directory.systemTemp.createTempSync("cleanup_failure_");
      addTearDown(() {
        if (worktree.existsSync()) worktree.deleteSync(recursive: true);
      });

      await expectLater(
        () => _cleanup(
          purpose: SessionCleanupPurpose.deletion,
          service: service,
          sessionRepository: sessionRepository,
          sessionId: "s2-failed",
          worktreePath: worktree.path,
          branchName: "session-002-failed",
          deleteWorktree: true,
          force: false,
        ),
        throwsA(
          isA<SessionCleanupFailedException>().having(
            (error) => error.operation,
            "operation",
            SessionCleanupOperation.removeWorktree,
          ),
        ),
      );
    });

    group("the removed worktree's HEAD", () {
      Future<CleanupResult> cleanup({required SessionCleanupPurpose purpose, required bool deleteWorktree}) => _cleanup(
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s-head",
        worktreePath: "/worktrees/repo/blue-otter",
        branchName: "unused",
        deleteWorktree: deleteWorktree,
        force: false,
        purpose: purpose,
      );

      test("is kept by archive before removal, with its branch recorded", () async {
        worktreeService.keptBranch = "agent/feature";

        await cleanup(purpose: SessionCleanupPurpose.archive, deleteWorktree: true);

        expect(worktreeService.keptHeads, ["/worktrees/repo/blue-otter"]);
        expect(sessionRepository.recordedBranches, [
          (worktreePath: "/worktrees/repo/blue-otter", branchName: "agent/feature"),
        ]);
        expect(worktreeService.releasedHeads, isEmpty);
      });

      test("that cannot be kept does not stop the archive", () async {
        worktreeService.keepError = StateError("no HEAD");

        expect(await cleanup(purpose: SessionCleanupPurpose.archive, deleteWorktree: true), isA<CleanupSuccess>());

        expect(worktreeService.removeCallCount, 1);
        expect(sessionRepository.recordedBranches, isEmpty);
      });

      test("is not kept when the archive keeps the worktree, or when it is deleted", () async {
        await cleanup(purpose: SessionCleanupPurpose.archive, deleteWorktree: false);
        await cleanup(purpose: SessionCleanupPurpose.deletion, deleteWorktree: true);

        expect(worktreeService.keptHeads, isEmpty);
      });

      Future<void> releaseDeleted() => service.releaseDeletedWorktreeHead(
        sessionId: "s-head",
        projectId: "/repo",
        worktreePath: "/worktrees/repo/blue-otter",
      );

      test("is not released by a deletion's cleanup, which runs before the row goes", () async {
        await cleanup(purpose: SessionCleanupPurpose.deletion, deleteWorktree: true);

        expect(worktreeService.releasedHeads, isEmpty);
      });

      test("is released once the last session naming the worktree is deleted", () async {
        await releaseDeleted();

        expect(worktreeService.releasedHeads, ["/worktrees/repo/blue-otter"]);
      });

      test("stays while another session, such as an archived fork, names the worktree", () async {
        sessionRepository.namedByOtherSessions = true;

        await releaseDeleted();

        expect(worktreeService.releasedHeads, isEmpty);
      });
    });

    test("dirty worktree without force rejects with mapped issues", () async {
      worktreeService.safetyResult = WorktreeUnsafe(
        issues: [
          UnstagedChanges(),
        ],
      );

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s3",
        worktreePath: "/repo/.worktrees/session-003",
        branchName: "session-003",
        deleteWorktree: true,
        force: false,
      );

      expect(result, isA<CleanupRejected>());
      final rejection = (result as CleanupRejected).rejection;
      expect(
        rejection.issues,
        equals(
          const [
            CleanupIssue.unstagedChanges(),
          ],
        ),
      );
      expect(worktreeService.removeCallCount, equals(0));
    });

    test("dirty worktree with force skips safety check and succeeds", () async {
      worktreeService.safetyResult = WorktreeUnsafe(
        issues: [UnstagedChanges()],
      );

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s4",
        worktreePath: "/repo/.worktrees/session-004",
        branchName: "session-004",
        deleteWorktree: true,
        force: true,
      );

      expect(result, isA<CleanupSuccess>());
      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(1));
      expect(worktreeService.lastRemoveForce, isTrue);
    });

    test("commits on no branch reject together with unstaged changes, checked against the stored base", () async {
      worktreeService.safetyResult = WorktreeUnsafe(issues: [UnstagedChanges(), CommitsOnNoBranch()]);
      sessionRepository.storedSession = const StoredSession(
        id: "s5",
        backendSessionId: "backend-s5",
        pluginId: "fake",
        projectId: "/repo",
        parentSessionId: null,
        directory: "/repo/.worktrees/session-005",
        worktreePath: "/repo/.worktrees/session-005",
        branchName: null,
        isDedicated: true,
        archivedAt: null,
        baseBranch: "main",
        baseCommit: "abc123",
      );

      final result = await service.cleanupAlreadyReserved(
        sessionId: "s5",
        purpose: SessionCleanupPurpose.deletion,
        deleteWorktree: true,
        force: false,
      );

      expect(worktreeService.lastCheckBaseCommit, "abc123");
      expect(
        (result as CleanupRejected).rejection.issues,
        const [CleanupIssue.unstagedChanges(), CleanupIssue.commitsOnNoBranch()],
      );
      expect(worktreeService.removeCallCount, equals(0));
    });

    test("commits on no branch with force skip the safety check and remove the worktree", () async {
      worktreeService.safetyResult = WorktreeUnsafe(issues: [CommitsOnNoBranch()]);

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s5b",
        worktreePath: "/repo/.worktrees/session-005b",
        branchName: "session-005b",
        deleteWorktree: true,
        force: true,
      );

      expect(result, isA<CleanupSuccess>());
      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(1));
      expect(worktreeService.lastRemoveForce, isTrue);
    });

    test("shared worktree rejected when force=false", () async {
      sessionRepository.hasSharingResult = true;

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s6",
        worktreePath: "/repo/.worktrees/session-006",
        branchName: "session-006",
        deleteWorktree: true,
        force: false,
      );

      expect(result, isA<CleanupRejected>());
      final rejection = (result as CleanupRejected).rejection;
      expect(rejection.issues, equals(const [CleanupIssue.sharedWorktree()]));
      expect(sessionRepository.hasSharingCallCount, equals(1));
      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(0));
    });

    test("force=true bypasses shared-worktree check and proceeds with cleanup", () async {
      sessionRepository.hasSharingResult = true;

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s6b",
        worktreePath: "/repo/.worktrees/session-006b",
        branchName: "session-006b",
        deleteWorktree: true,
        force: true,
      );

      // force=true skips both the shared-worktree check and the safety check;
      // cleanup proceeds so the user can resolve the stalemate.
      expect(result, isA<CleanupSuccess>());
      expect(sessionRepository.hasSharingCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(1));
    });

    test("no rejection when no other sessions share worktree", () async {
      sessionRepository.hasSharingResult = false;
      worktreeService.safetyResult = WorktreeSafe();

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s7",
        worktreePath: "/repo/.worktrees/session-007",
        branchName: "session-007",
        deleteWorktree: true,
        force: false,
      );

      expect(result, isA<CleanupSuccess>());
      expect(sessionRepository.hasSharingCallCount, equals(1));
      expect(worktreeService.removeCallCount, equals(1));
    });

    test("no rejection when other session is archived (hasSharingResult=false)", () async {
      // hasSharingResult=false simulates the DAO returning empty (archived sessions excluded)
      sessionRepository.hasSharingResult = false;
      worktreeService.safetyResult = WorktreeSafe();

      final result = await _cleanup(
        purpose: SessionCleanupPurpose.deletion,
        service: service,
        sessionRepository: sessionRepository,
        sessionId: "s8",
        worktreePath: "/repo/.worktrees/session-008",
        branchName: "session-008",
        deleteWorktree: true,
        force: false,
      );

      expect(result, isA<CleanupSuccess>());
      expect(sessionRepository.hasSharingCallCount, equals(1));
      expect(worktreeService.removeCallCount, equals(1));
    });
  });

  group("SessionLifecycleService archive binding", () {
    late AppDatabase db;
    late _FakeBridgePlugin plugin;
    late SessionOperationDispatcher operationDispatcher;
    late SessionLifecycleService service;
    late RecordingSessionContinuations continuations;
    late SessionAbortService abortService;
    late DeletionWorktreeServiceFake worktrees;
    late Map<String, SesoriAgentRole> roles;

    setUp(() async {
      db = createTestDatabase();
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["/repo"]);
      plugin = _FakeBridgePlugin();
      worktrees = DeletionWorktreeServiceFake();
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      operationDispatcher = SessionOperationDispatcher(sessionRepository: repository);
      continuations = RecordingSessionContinuations();
      abortService = SessionAbortService(
        waitingPrompts: createTestWaitingPromptService(sessions: repository),
        sessionRepository: repository,
        dispatcher: operationDispatcher,
        continuations: continuations,
        views: const PassThroughSessionViews(),
        mutations: const UnusedContinuationMutations(),
      );
      service = SessionLifecycleService(
        sesoriAgents: FakeSesoriAgents(roles: roles = {}),
        continuations: continuations,
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        abortService: abortService,
        stopDeadline: const Duration(milliseconds: 50),
        worktreeService: worktrees,
        sessionRepository: repository,
        filesystemRepository: FilesystemRepository(
          filesystemApi: const FilesystemApi(),
          permissionValidator: const FilesystemPermissionValidator(),
          driveRootsApi: windowsDriveRootsApi,
        ),
        sessionOperationDispatcher: operationDispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: repository),
        chatHistoryService: createTestChatHistory().service,
      );
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "root-session",
        backendSessionId: "backend-session",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: "build",
        lastAgentModel: const AgentModel(
          providerID: "provider",
          modelID: "model",
          variant: "high",
        ),
        pluginId: "fake",
      );
    });

    tearDown(() async {
      await abortService.dispose();
      await operationDispatcher.dispose();
      await db.close();
    });

    test("failed durable cancellation blocks archive; a projection failure does not", () async {
      Future<ArchiveStatusUpdate> archive() => service.updateArchiveStatus(
        sessionId: "root-session",
        archived: true,
        deleteWorktree: false,
        force: false,
      );
      continuations.cancellationError = StateError("fixture persistence failure");
      await expectLater(archive(), throwsStateError);
      expect(plugin.lastArchivedSessionId, isNull);
      expect((await db.sessionDao.getSession(sessionId: "root-session"))?.archivedAt, isNull);
      continuations
        ..cancellationError = null
        ..changed = true;
      await archive();
      expect(continuations.cancellations, ["root-session"]);
      expect(plugin.lastArchivedSessionId, "backend-session");
      expect((await db.sessionDao.getSession(sessionId: "root-session"))?.archivedAt, isNotNull);
    });

    test("an archive refuses a session Sesori took over while it waited for the session", () async {
      final handOver = Completer<void>();
      final heldLane = operationDispatcher.dispatch(
        sessionId: "root-session",
        operation: SessionOperation.setApprovalOverride,
        body: () => handOver.future,
      );
      final archive = service.updateArchiveStatus(
        sessionId: "root-session",
        archived: true,
        deleteWorktree: false,
        force: false,
      );
      roles["root-session"] = SesoriAgentRole.agent;
      handOver.complete();
      await heldLane;
      await expectLater(archive, throwsA(isA<SesoriSessionProtectedException>()));
      expect((await db.sessionDao.getSession(sessionId: "root-session"))?.archivedAt, isNull);
    });

    test("archive routes plugin I/O through the stored backend id", () async {
      final update = await service.updateArchiveStatus(
        sessionId: "root-session",
        archived: true,
        deleteWorktree: false,
        force: false,
      );
      await Future<void>.delayed(Duration.zero);

      expect(update.session.id, "root-session");
      expect(update.session.promptDefaults, isNull);
      expect(update.changed, isTrue);
      expect(plugin.lastArchivedSessionId, "backend-session");
      final stored = await db.sessionDao.getSession(sessionId: "root-session");
      expect(stored?.archivedAt, isNotNull);
      expect(stored?.lastAgent, isNull);
      expect(stored?.lastAgentModel, isNull);
    });

    test("archived: false on an archived session is refused and keeps it archived", () async {
      await db.sessionDao.setArchived(
        sessionId: "root-session",
        archivedAt: 2,
        updatedAt: 2,
        projectionUpdatedAt: 2,
      );

      await expectLater(
        service.updateArchiveStatus(
          sessionId: "root-session",
          archived: false,
          deleteWorktree: false,
          force: false,
        ),
        throwsA(
          isA<SessionArchivedReadOnlyException>().having(
            (e) => e.rejection,
            "rejection",
            const SessionArchivedRejection(
              sessionId: "root-session",
              reason: SessionArchivedReason.archivedReadOnly,
            ),
          ),
        ),
      );
      expect((await db.sessionDao.getSession(sessionId: "root-session"))?.archivedAt, 2);
    });

    test("archived: false on a non-archived session stays an unchanged no-op", () async {
      final update = await service.updateArchiveStatus(
        sessionId: "root-session",
        archived: false,
        deleteWorktree: false,
        force: false,
      );

      expect(update.session.id, "root-session");
      expect(update.changed, isFalse);
      expect((await db.sessionDao.getSession(sessionId: "root-session"))?.archivedAt, isNull);
    });

    Future<int?> storedArchivedAt() async => (await db.sessionDao.getSession(sessionId: "root-session"))?.archivedAt;

    Future<ArchiveStatusUpdate> archive() => service.updateArchiveStatus(
      sessionId: "root-session",
      archived: true,
      deleteWorktree: false,
      force: false,
    );

    test("an idle session archives without a stop", () async {
      await archive();

      expect(plugin.abortCalls, isEmpty);
      expect(await storedArchivedAt(), isNotNull);
    });

    group("a running session", () {
      setUp(() {
        plugin.activeSummaries = const [
          PluginProjectActivitySummary(
            id: "/repo",
            activeSessions: [PluginActiveSession(id: "backend-session", mainAgentRunning: true)],
          ),
        ];
      });

      test("is stopped, sub-agents included, before it is archived", () async {
        final stateWhenStopped = <({int? archivedAt, String? archiveNotified})>[];
        plugin.onAbort = () async {
          stateWhenStopped.add((archivedAt: await storedArchivedAt(), archiveNotified: plugin.lastArchivedSessionId));
        };
        // Stop's own announcement applies too.
        final started = <String>[];
        abortService.abortStartedSessions.listen(started.add);

        final update = await archive();

        expect(started, ["root-session"]);
        expect(plugin.abortCalls, [
          (sessionId: "backend-session", subAgents: PluginAbortSubAgentPolicy.stop, useAtomicStop: true),
        ]);
        expect(stateWhenStopped, [(archivedAt: null, archiveNotified: null)]);
        expect(update.changed, isTrue);
        expect(await storedArchivedAt(), isNotNull);
        expect(plugin.lastArchivedSessionId, "backend-session");
      });

      test("is archived when its stop fails", () async {
        plugin.abortError = const PluginOperationException(operation: "abortSession", message: "fixture stop failure");

        final update = await archive();

        expect(plugin.abortCalls, hasLength(1));
        expect(update.changed, isTrue);
        expect(await storedArchivedAt(), isNotNull);
        expect(plugin.lastArchivedSessionId, "backend-session");
      });

      test("is archived with a warning when its stop leaves work running", () async {
        plugin.abortResult = const PluginAbortAccepted(workKept: true, subAgentsHandled: true);
        final log = _StderrBuffer();

        final update = await IOOverrides.runZoned(archive, stderr: () => log);

        expect(log.text, contains("[archive] session root-session did not fully stop; archiving it anyway"));
        expect(update.changed, isTrue);
        expect(await storedArchivedAt(), isNotNull);
      });

      test("is archived when its stop does not finish within the deadline", () async {
        final stopHeld = Completer<void>();
        addTearDown(stopHeld.complete);
        plugin.onAbort = () => stopHeld.future;

        final update = await archive();

        expect(plugin.abortCalls, hasLength(1));
        expect(stopHeld.isCompleted, isFalse);
        expect(update.changed, isTrue);
        expect(await storedArchivedAt(), isNotNull);
        expect(plugin.lastArchivedSessionId, "backend-session");
      });
    });

    group("a running session with a worktree to delete", () {
      Future<ArchiveStatusUpdate> archiveWorktreeSession({required bool force}) => service.updateArchiveStatus(
        sessionId: "worktree-session",
        archived: true,
        deleteWorktree: true,
        force: force,
      );

      setUp(() async {
        await db.sessionDao.insertSession(
          fastMode: false,
          sessionId: "worktree-session",
          backendSessionId: "backend-worktree",
          projectId: "/repo",
          isDedicated: true,
          createdAt: 1,
          worktreePath: "/repo-worktrees/fixture",
          baseBranch: "main",
          baseCommit: "base",
          lastAgent: null,
          lastAgentModel: null,
          pluginId: "fake",
        );
        plugin.activeSummaries = const [
          PluginProjectActivitySummary(
            id: "/repo",
            activeSessions: [PluginActiveSession(id: "backend-worktree", mainAgentRunning: true)],
          ),
        ];
        worktrees.safetyResult = WorktreeUnsafe(issues: [UnstagedChanges()]);
      });

      test("keeps running when the cleanup is refused", () async {
        await expectLater(
          archiveWorktreeSession(force: false),
          throwsA(isA<SessionArchiveConflictException>()),
        );

        expect(plugin.abortCalls, isEmpty);
        expect(worktrees.removeCallCount, 0);
        expect((await db.sessionDao.getSession(sessionId: "worktree-session"))?.archivedAt, isNull);
      });

      test("is stopped and archived on a forced retry", () async {
        await archiveWorktreeSession(force: true);

        expect(plugin.abortCalls, hasLength(1));
        expect(worktrees.removeCallCount, 1);
        expect((await db.sessionDao.getSession(sessionId: "worktree-session"))?.archivedAt, isNotNull);
      });
    });
  });
}

Future<CleanupResult> _cleanup({
  required SessionLifecycleService service,
  required _FakeSessionRepository sessionRepository,
  required String sessionId,
  required String worktreePath,
  required String branchName,
  required bool deleteWorktree,
  required bool force,
  required SessionCleanupPurpose purpose,
}) {
  sessionRepository.storedSession = StoredSession(
    id: sessionId,
    backendSessionId: "backend-$sessionId",
    pluginId: "fake",
    projectId: "/repo",
    parentSessionId: null,
    directory: worktreePath,
    worktreePath: worktreePath,
    branchName: branchName,
    isDedicated: true,
    archivedAt: null,
    baseBranch: null,
    baseCommit: null,
  );
  return service.cleanupAlreadyReserved(
    sessionId: sessionId,
    purpose: purpose,
    deleteWorktree: deleteWorktree,
    force: force,
  );
}

class _FakeSessionRepository() implements SessionRepository {
  StoredSession? storedSession;
  bool hasSharingResult = false;
  int hasSharingCallCount = 0;
  bool namedByOtherSessions = false;
  final recordedBranches = <({String worktreePath, String? branchName})>[];

  @override
  Future<bool> hasOtherSessionsNamingWorktree({
    required String sessionId,
    required String projectId,
    required String worktreePath,
  }) async => namedByOtherSessions;

  @override
  Future<void> recordWorktreeBranch({
    required String projectId,
    required String worktreePath,
    required String? branchName,
  }) async => recordedBranches.add((worktreePath: worktreePath, branchName: branchName));

  @override
  Future<Set<String>> getOtherActiveSessionIdsSharing({
    required String sessionId,
    required String projectId,
    required String worktreePath,
  }) async {
    hasSharingCallCount++;
    return hasSharingResult ? const {"sharer"} : const {};
  }

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => storedSession;

  @override
  Future<StoredSession> requireStoredSession({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final session = storedSession;
    if (session == null) {
      throw PluginOperationException.notFound(
        operation: operation.name,
        message: "session $sessionId was not found",
      );
    }
    return session;
  }

  @override
  Future<StoredSession> requireRoutableStoredSession({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final session = await requireStoredSession(sessionId: sessionId, operation: operation);
    await ensurePluginRoutable(pluginId: session.pluginId, operation: operation);
    return session;
  }

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final session = storedSession;
    if (session == null) {
      throw PluginOperationException.notFound(
        operation: operation.name,
        message: "session $sessionId was not found",
      );
    }
    return (rootSessionId: session.id, pluginId: session.pluginId);
  }

  @override
  Future<void> ensurePluginRoutable({required String pluginId, required SessionOperation operation}) async {
    if (pluginId == "fake") return;
    throw PluginOperationException(
      operation: operation.name,
      statusCode: 503,
      message: "plugin $pluginId is not running",
    );
  }

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => null;

  @override
  Future<SessionStatusResponse> getSessionStatuses() async => const SessionStatusResponse(statuses: {});

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<String> resolveProjectDirectory({required String projectId}) async => projectId;
}

class _StderrBuffer() implements Stdout {
  final StringBuffer _buffer = StringBuffer();

  String get text => _buffer.toString();

  @override
  bool get hasTerminal => false;

  @override
  bool get supportsAnsiEscapes => false;

  @override
  void writeln([Object? object = ""]) => _buffer.writeln(object);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBridgePlugin() extends FakeBridgePlugin {
  String? get lastArchivedSessionId => lastArchiveSessionId;

  List<PluginProjectActivitySummary> activeSummaries = const [];
  final List<({String sessionId, PluginAbortSubAgentPolicy subAgents, bool useAtomicStop})> abortCalls = [];
  Future<void> Function()? onAbort;
  Object? abortError;

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => activeSummaries;

  @override
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  }) async {
    abortCalls.add((sessionId: sessionId, subAgents: subAgents, useAtomicStop: useAtomicStop));
    await onAbort?.call();
    if (abortError case final error?) throw error;
    return abortResult;
  }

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
  }) => throw UnimplementedError();

  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) => throw UnimplementedError();

  @override
  Future<PluginProject> getProject(String projectId) => throw UnimplementedError();
}
