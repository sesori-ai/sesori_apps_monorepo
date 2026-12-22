import "dart:async";
import "dart:convert";
import "dart:io";

import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/filesystem_api.dart";
import "package:sesori_bridge/src/foundation/filesystem_permission_validator.dart";
import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/scratch_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/routing/delete_session_handler.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_deletion_service.dart";
import "package:sesori_bridge/src/services/session_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/worktree_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/fakes/deletion_worktree_service_fake.dart";
import "../../helpers/log_capture.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_chat_history.dart";
import "../../helpers/test_database.dart";
import "../../helpers/test_drive_roots_api.dart";
import "routing_test_helpers.dart";

void main() {
  group("DeleteSessionHandler", () {
    late AppDatabase db;
    late _TrackingFakeBridgePlugin plugin;
    late DeletionWorktreeServiceFake worktreeService;
    late SessionOperationDispatcher sessionOperationDispatcher;
    late SessionMutationDispatcher sessionMutationDispatcher;
    late DeleteSessionHandler handler;
    late List<String> operationLog;
    late TestChatHistory chatHistory;
    late Directory scratchParent;
    late String scratchRoot;
    late _RecordingScratchRepository scratchRepository;
    late _RecordingPromptUploadRepository promptUploadRepository;
    late _RecordingPromptUploadRepository transcriptRepository;
    late _RecordingPromptUploadRepository pageImageRepository;
    late _RecordingPromptUploadRepository commandOutputRepository;

    setUp(() {
      db = createTestDatabase();
      scratchParent = Directory.systemTemp.createTempSync("delete-session-scratch-");
      scratchRoot = p.join(scratchParent.path, "scratch");
      scratchRepository = _RecordingScratchRepository(
        delegate: testScratchRepository(db: db, scratchRoot: scratchRoot),
      );
      promptUploadRepository = _RecordingPromptUploadRepository(
        delegate: PromptUploadRepository(
          filesystemApi: const FilesystemApi(),
          uploadsRoot: p.join(scratchParent.path, "uploads"),
        ),
      );
      transcriptRepository = _RecordingPromptUploadRepository(
        delegate: PromptUploadRepository(
          filesystemApi: const FilesystemApi(),
          uploadsRoot: p.join(scratchParent.path, "transcripts"),
        ),
      );
      pageImageRepository = _RecordingPromptUploadRepository(
        delegate: PromptUploadRepository(
          filesystemApi: const FilesystemApi(),
          uploadsRoot: p.join(scratchParent.path, "page-images"),
        ),
      );
      commandOutputRepository = _RecordingPromptUploadRepository(
        delegate: PromptUploadRepository(
          filesystemApi: const FilesystemApi(),
          uploadsRoot: p.join(scratchParent.path, "command-output"),
        ),
      );
      operationLog = [];
      plugin = _TrackingFakeBridgePlugin(operationLog: operationLog);
      worktreeService = DeletionWorktreeServiceFake(operationLog: operationLog);
      final sessionRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      chatHistory = createTestChatHistory();
      sessionOperationDispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      sessionMutationDispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: sessionRepository,
        sessionOperationDispatcher: sessionOperationDispatcher,
      );
      final sessionLifecycleService = SessionLifecycleService(
        sesoriAgents: const FakeSesoriAgents(roles: {"sesori": SesoriAgentRole.orchestrator}),
        continuations: const EmptySessionContinuations(),
        mutations: const UnusedContinuationMutations(),
        views: const PassThroughSessionViews(),
        abortService: SessionAbortService(
          waitingPrompts: createTestWaitingPromptService(sessions: sessionRepository),
          sessionRepository: sessionRepository,
          dispatcher: sessionOperationDispatcher,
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
        sessionOperationDispatcher: sessionOperationDispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
        chatHistoryService: chatHistory.service,
      );
      handler = DeleteSessionHandler(
        sessionDeletionService: SessionDeletionService(
          sessionLifecycleService: sessionLifecycleService,
          sessionMutationDispatcher: sessionMutationDispatcher,
          chatHistoryService: chatHistory.service,
          scratchRepository: scratchRepository,
          promptUploadRepository: promptUploadRepository,
          transcriptRepository: transcriptRepository,
          pageImageRepository: pageImageRepository,
          commandOutputRepository: commandOutputRepository,
          workEndDeadline: const Duration(milliseconds: 50),
        ),
      );
    });

    tearDown(() async {
      await sessionOperationDispatcher.dispose();
      await sessionMutationDispatcher.dispose();
      await plugin.close();
      await db.close();
      await scratchParent.delete(recursive: true);
    });

    group("scratch session folder", () {
      late Directory folder;

      setUp(() async {
        folder = Directory(p.join(scratchRoot, "2026-10-25-abc"))..createSync(recursive: true);
        File(p.join(folder.path, "notes.txt")).writeAsStringSync("draft");
        await insertTestSessionInDirectory(
          db: db,
          sessionId: "s1",
          pluginId: "fake",
          projectId: scratchRoot,
          directory: folder.path,
        );
      });

      Future<void> delete({required bool deleteSessionFolder}) async {
        await handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: DeleteSessionRequest(
            sessionId: "s1",
            deleteWorktree: false,
            deleteBranch: false,
            force: false,
            deleteSessionFolder: deleteSessionFolder,
          ),
        );
        await Future.wait(scratchRepository.deletions);
      }

      test("is deleted with the session when the request asks for it", () async {
        await delete(deleteSessionFolder: true);

        expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
        expect(folder.existsSync(), isFalse);
        expect(Directory(scratchRoot).existsSync(), isTrue);
      });

      test("goes only after a running turn ended", () async {
        final workEnded = Completer<void>();
        plugin
          ..runningSessionId = "s1"
          ..workEnded = workEnded.future;

        await delete(deleteSessionFolder: true);
        expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
        expect(folder.existsSync(), isTrue);

        workEnded.complete();
        await pumpEventQueue();
        await Future.wait(scratchRepository.deletions);
        expect(folder.existsSync(), isFalse);
      });

      test("is kept when the request does not ask for it", () async {
        await delete(deleteSessionFolder: false);

        expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
        expect(scratchRepository.deletions, isEmpty);
        expect(File(p.join(folder.path, "notes.txt")).readAsStringSync(), "draft");
      });

      test("is kept while another session still runs in it", () async {
        await insertTestSessionInDirectory(
          db: db,
          sessionId: "s2",
          pluginId: "fake",
          projectId: scratchRoot,
          directory: folder.path,
        );

        await delete(deleteSessionFolder: true);

        expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
        expect(scratchRepository.deletions, hasLength(1));
        expect(File(p.join(folder.path, "notes.txt")).readAsStringSync(), "draft");
      });
    });

    // The prompt uploads, the transcripts sent into a session, the images
    // its agents sent on pages and its wake-up command output share one
    // folder layout and are deleted the same way.
    final repositories = {
      "uploads": () => promptUploadRepository,
      "transcripts": () => transcriptRepository,
      "page-images": () => pageImageRepository,
      "command-output": () => commandOutputRepository,
    };
    for (final MapEntry(key: folder, value: repositoryOf) in repositories.entries) {
      List<_RecordingPromptUploadRepository> otherRepositoriesOf() => [
        for (final MapEntry(:key, :value) in repositories.entries)
          if (key != folder) value(),
      ];
      group("session files in $folder", () {
        late _RecordingPromptUploadRepository repository;

        setUp(() async {
          repository = repositoryOf();
          await _insertSession(db: db, sessionId: "s1", projectId: "/repo", worktreePath: null);
          await _insertSession(db: db, sessionId: "s2", projectId: "/repo", worktreePath: null);
          await db.sessionDao.setParentSessionId(sessionId: "s2", parentSessionId: "s1");
          await _insertSession(db: db, sessionId: "other", projectId: "/repo", worktreePath: null);
          for (final sessionId in ["s1", "s2", "other"]) {
            await repository.save(sessionId: sessionId, bytes: [1], filename: "notes.txt");
          }
        });

        Future<void> delete({required bool deleteSessionFolder}) async {
          await handler.handle(
            request: makeRequest("DELETE", "/session/delete"),
            body: DeleteSessionRequest(
              sessionId: "s1",
              deleteWorktree: false,
              deleteBranch: false,
              force: false,
              deleteSessionFolder: deleteSessionFolder,
            ),
          );
        }

        for (final deleteSessionFolder in [false, true]) {
          test("are deleted for every family member with deleteSessionFolder=$deleteSessionFolder", () async {
            await delete(deleteSessionFolder: deleteSessionFolder);
            await Future.wait(repository.deletions);

            expect(repository.deletedSessionIds.single, unorderedEquals(["s1", "s2"]));
            expect(
              Directory(p.join(scratchParent.path, folder)).listSync().map((entry) => p.basename(entry.path)),
              ["other"],
            );
          });
        }

        test("a failed delete is logged with the ids and does not fail the session delete", () async {
          final logs = captureLogOutput();
          repository.failure = const FileSystemException("Device busy");

          await delete(deleteSessionFolder: false);
          await pumpEventQueue();

          expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
          final deletedSessionIds = repository.deletedSessionIds.single;
          expect(deletedSessionIds, unorderedEquals(["s1", "s2"]));
          expect(logs.text, allOf(contains(deletedSessionIds.join(", ")), contains("Device busy")));
          // The other stores' cleanup still runs.
          for (final other in otherRepositoriesOf()) {
            expect(other.deletedSessionIds.single, unorderedEquals(["s1", "s2"]));
          }
        });
      });
    }

    test("throws 400 on empty session id", () async {
      expect(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "",
            deleteWorktree: false,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(isA<RelayResponse>().having((r) => r.status, "status", equals(400))),
      );
    });

    test("deleting one of Sesori's sessions is refused with 403", () async {
      await _insertSession(db: db, sessionId: "sesori", projectId: "/repo", worktreePath: null);

      await expectLater(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "sesori",
            deleteWorktree: false,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(
          isA<RelayResponse>()
              .having((r) => r.status, "status", 403)
              .having((r) => r.body, "body", contains("belongs to Sesori")),
        ),
      );

      expect(plugin.lastDeleteSessionId, isNull);
      expect(await db.sessionDao.getSession(sessionId: "sesori"), isNotNull);
    });

    test("deleteWorktree=false: plugin+db delete, no worktree git ops", () async {
      await _insertSession(
        db: db,
        sessionId: "s1",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-001",
      );

      final response = await handler.handle(
        request: makeRequest("DELETE", "/session/delete"),
        body: const DeleteSessionRequest(
          sessionId: "s1",
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(response, isA<SuccessEmptyResponse>());
      expect(plugin.lastDeleteSessionId, equals("s1"));
      expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(0));
      expect(operationLog, equals(["pluginDelete", "releaseHead"]));
    });

    test("missing binding returns 404 before plugin or cleanup calls", () async {
      final response = await handler.routeForTest(
        makeRequest(
          "DELETE",
          "/session/delete",
          body: jsonEncode(
            const DeleteSessionRequest(
              sessionId: "ghost",
              deleteWorktree: true,
              deleteBranch: false,
              force: false,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 404);
      expect(plugin.lastDeleteSessionId, isNull);
      expect(worktreeService.checkCallCount, 0);
      expect(worktreeService.removeCallCount, 0);
    });

    test("2) deleteWorktree=true on clean worktree: safety check then plugin then worktree", () async {
      await _insertSession(
        db: db,
        sessionId: "s2",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-002",
      );
      worktreeService.safetyResult = WorktreeSafe();

      final response = await handler.handle(
        request: makeRequest("DELETE", "/session/delete"),
        body: const DeleteSessionRequest(
          sessionId: "s2",
          deleteWorktree: true,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(response, isA<SuccessEmptyResponse>());
      expect(worktreeService.checkCallCount, equals(1));
      expect(worktreeService.lastCheckWorktreePath, equals("/repo/.worktrees/session-002"));
      expect(worktreeService.removeCallCount, equals(1));
      expect(worktreeService.lastRemoveProjectId, equals("/repo"));
      expect(worktreeService.lastRemoveWorktreePath, equals("/repo/.worktrees/session-002"));
      expect(worktreeService.lastRemoveForce, isFalse);
      expect(plugin.lastDeleteSessionId, equals("s2"));
      expect(await db.sessionDao.getSession(sessionId: "s2"), isNull);
      expect(operationLog, equals(["checkSafety", "removeWorktree", "pluginDelete", "releaseHead"]));
    });

    test("failed worktree removal preserves the session for retry", () async {
      final worktree = Directory.systemTemp.createTempSync("delete_cleanup_failure_");
      addTearDown(() {
        if (worktree.existsSync()) worktree.deleteSync(recursive: true);
      });
      await _insertSession(
        db: db,
        sessionId: "s2-failed",
        projectId: "/repo",
        worktreePath: worktree.path,
      );
      worktreeService.safetyResult = WorktreeSafe();
      worktreeService.removeResult = false;

      await expectLater(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "s2-failed",
            deleteWorktree: true,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(isA<SessionCleanupFailedException>()),
      );

      expect(plugin.lastDeleteSessionId, isNull);
      expect(await db.sessionDao.getSession(sessionId: "s2-failed"), isNotNull);
      expect(operationLog, equals(["checkSafety", "removeWorktree"]));

      // The session takes work again, and a second delete goes through.
      expect(
        await sessionOperationDispatcher.dispatch(
          sessionId: "s2-failed",
          operation: SessionOperation.sendPrompt,
          body: () async => "sent",
        ),
        "sent",
      );
      worktreeService.removeResult = true;
      await handler.handle(
        request: makeRequest("DELETE", "/session/delete"),
        body: const DeleteSessionRequest(
          sessionId: "s2-failed",
          deleteWorktree: true,
          deleteBranch: false,
          force: false,
        ),
      );
      expect(await db.sessionDao.getSession(sessionId: "s2-failed"), isNull);
    });

    group("with a running turn", () {
      late Directory worktree;
      late Completer<void> workEnded;

      setUp(() async {
        worktree = Directory.systemTemp.createTempSync("delete_running_");
        workEnded = Completer();
        plugin
          ..runningSessionId = "s1"
          ..workEnded = workEnded.future;
        await _insertSession(db: db, sessionId: "s1", projectId: "/repo", worktreePath: worktree.path);
      });

      tearDown(() {
        if (worktree.existsSync()) worktree.deleteSync(recursive: true);
      });

      Future<void> delete({required bool force}) async {
        await handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: DeleteSessionRequest(sessionId: "s1", deleteWorktree: true, deleteBranch: false, force: force),
        );
        expect(await db.sessionDao.getSession(sessionId: "s1"), isNull);
      }

      Future<void> passDeadline() => Future<void>.delayed(const Duration(milliseconds: 100));

      test("the worktree goes only after the turn ended, and the delete does not wait for it", () async {
        await delete(force: false);
        expect(operationLog, ["checkSafety", "pluginDelete", "releaseHead"]);

        workEnded.complete();
        await pumpEventQueue();

        expect(operationLog, ["checkSafety", "pluginDelete", "releaseHead", "checkSafety", "removeWorktree"]);
        expect(worktreeService.lastRemoveWorktreePath, worktree.path);
        expect(worktreeService.lastRemoveForce, isFalse);
      });

      test("a refused cleanup leaves the session and its turn alone", () async {
        worktreeService.safetyResult = WorktreeUnsafe(issues: [UnstagedChanges()]);

        await expectLater(
          delete(force: false),
          throwsA(isA<RelayResponse>().having((response) => response.status, "status", 409)),
        );

        expect(operationLog, ["checkSafety"]);
        expect(await db.sessionDao.getSession(sessionId: "s1"), isNotNull);
      });

      for (final force in [false, true]) {
        test("a stuck turn does not keep the worktree; force=$force", () async {
          await delete(force: force);
          await passDeadline();
          expect(worktreeService.removeCallCount, 1);
          expect(worktreeService.leftoverRemovals, isEmpty);

          // The fake leaves the folder in place, like a turn that wrote files
          // back after the removal.
          workEnded.complete();
          await pumpEventQueue();

          // The user was never warned about those files, so only a forced
          // delete drops them.
          expect(worktreeService.leftoverRemovals, force ? [worktree.path] : isEmpty);
        });
      }

      for (final (name, issue) in [
        ("unstagedChanges", UnstagedChanges()),
        ("commitsOnNoBranch", CommitsOnNoBranch()),
      ]) {
        test("$name made while the turn ended keeps the worktree", () async {
          final logs = captureLogOutput();
          await delete(force: false);
          worktreeService.safetyResult = WorktreeUnsafe(issues: [issue]);

          workEnded.complete();
          await pumpEventQueue();

          expect(worktreeService.removeCallCount, 0);
          expect(logs.text, allOf(contains(worktree.path), contains(name)));
        });
      }

      test("a session that took the worktree meanwhile keeps it, even with force", () async {
        final logs = captureLogOutput();
        await delete(force: true);
        await _insertSession(db: db, sessionId: "s2", projectId: "/repo", worktreePath: worktree.path);

        workEnded.complete();
        await pumpEventQueue();

        expect(worktreeService.removeCallCount, 0);
        expect(logs.text, allOf(contains(worktree.path), contains("another session uses it now")));
      });

      test("a failed removal is logged with the path and does not fail the delete", () async {
        final logs = captureLogOutput();
        worktreeService.removeResult = false;
        await delete(force: false);

        workEnded.complete();
        await pumpEventQueue();

        expect(worktreeService.removeCallCount, 1);
        expect(logs.text, allOf(contains(worktree.path), contains("session cleanup failed")));
      });
    });

    test("legacy deleteBranch=true is rejected before deletion", () async {
      await _insertSession(
        db: db,
        sessionId: "s3",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-003",
      );

      await expectLater(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "s3",
            deleteWorktree: false,
            deleteBranch: true,
            force: false,
          ),
        ),
        throwsA(isA<RelayResponse>().having((response) => response.status, "status", 422)),
      );

      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(0));
      expect(plugin.lastDeleteSessionId, isNull);
      expect(await db.sessionDao.getSession(sessionId: "s3"), isNotNull);
      expect(operationLog, isEmpty);
    });

    test("legacy combined cleanup is rejected before worktree removal", () async {
      await _insertSession(
        db: db,
        sessionId: "s4",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-004",
      );
      worktreeService.safetyResult = WorktreeSafe();

      await expectLater(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "s4",
            deleteWorktree: true,
            deleteBranch: true,
            force: false,
          ),
        ),
        throwsA(isA<RelayResponse>().having((response) => response.status, "status", 422)),
      );

      expect(worktreeService.checkCallCount, isZero);
      expect(worktreeService.removeCallCount, isZero);
      expect(plugin.lastDeleteSessionId, isNull);
      expect(await db.sessionDao.getSession(sessionId: "s4"), isNotNull);
      expect(operationLog, isEmpty);
    });

    test("5) deleteWorktree=true on dirty worktree, force=false: returns 409 rejection", () async {
      await _insertSession(
        db: db,
        sessionId: "s5",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-005",
      );
      worktreeService.safetyResult = WorktreeUnsafe(
        issues: [
          UnstagedChanges(),
        ],
      );

      await expectLater(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "s5",
            deleteWorktree: true,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(isA<RelayResponse>().having((r) => r.status, "status", equals(409))),
      );
      expect(worktreeService.removeCallCount, equals(0));
      expect(plugin.lastDeleteSessionId, isNull);
      expect(await db.sessionDao.getSession(sessionId: "s5"), isNotNull);
      expect(operationLog, equals(["checkSafety"]));
    });

    test("6) force=true on dirty worktree: cleanup proceeds", () async {
      await _insertSession(
        db: db,
        sessionId: "s6",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-006",
      );
      worktreeService.safetyResult = WorktreeUnsafe(
        issues: [UnstagedChanges()],
      );

      final response = await handler.handle(
        request: makeRequest("DELETE", "/session/delete"),
        body: const DeleteSessionRequest(
          sessionId: "s6",
          deleteWorktree: true,
          deleteBranch: false,
          force: true,
        ),
      );

      expect(response, isA<SuccessEmptyResponse>());
      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(1));
      expect(worktreeService.lastRemoveForce, isTrue);
      expect(plugin.lastDeleteSessionId, equals("s6"));
      expect(await db.sessionDao.getSession(sessionId: "s6"), isNull);
      expect(operationLog, equals(["removeWorktree", "pluginDelete", "releaseHead"]));
    });

    test("7) null worktreePath: skips git ops", () async {
      await _insertSession(
        db: db,
        sessionId: "s7",
        projectId: "/repo",
        worktreePath: null,
      );

      final response = await handler.handle(
        request: makeRequest("DELETE", "/session/delete"),
        body: const DeleteSessionRequest(
          sessionId: "s7",
          deleteWorktree: true,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(response, isA<SuccessEmptyResponse>());
      expect(worktreeService.checkCallCount, equals(0));
      expect(worktreeService.removeCallCount, equals(0));
      expect(plugin.lastDeleteSessionId, equals("s7"));
      expect(await db.sessionDao.getSession(sessionId: "s7"), isNull);
      expect(operationLog, equals(["pluginDelete"]));
    });

    test("unreachable backend still deletes the session and its worktree", () async {
      await _insertSession(
        db: db,
        sessionId: "s9",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-009",
        pluginId: "uninstalled-plugin",
      );

      final response = await handler.routeForTest(
        makeRequest(
          "DELETE",
          "/session/delete",
          body: jsonEncode(
            const DeleteSessionRequest(
              sessionId: "s9",
              deleteWorktree: true,
              deleteBranch: false,
              force: false,
            ).toJson(),
          ),
        ),
      );

      expect(response.status, 200);
      expect(plugin.lastDeleteSessionId, isNull);
      expect(worktreeService.removeCallCount, equals(1));
      expect(await db.sessionDao.getSession(sessionId: "s9"), isNull);
      expect(
        await db.sessionDao.getTombstonedSessionIds(pluginId: "uninstalled-plugin"),
        contains("s9"),
      );
      expect(operationLog, equals(["checkSafety", "removeWorktree", "releaseHead"]));
    });

    test("10) plugin delete non-404 failure: cleanup already ran, DB row and kept HEAD remain", () async {
      await _insertSession(
        db: db,
        sessionId: "s10",
        projectId: "/repo",
        worktreePath: "/repo/.worktrees/session-010",
      );
      worktreeService.safetyResult = WorktreeSafe();
      plugin.throwOnDeleteSessionError = PluginApiException(endpoint: "/session/s10", statusCode: 500);

      await expectLater(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "s10",
            deleteWorktree: true,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(isA<PluginApiException>()),
      );

      expect(worktreeService.checkCallCount, equals(1));
      expect(worktreeService.removeCallCount, equals(1));
      expect(await db.sessionDao.getSession(sessionId: "s10"), isNotNull);
      // The session stays, so the HEAD its archive kept stays for a fork.
      expect(operationLog, equals(["checkSafety", "removeWorktree", "pluginDelete"]));
    });

    test("backend that answers 503 keeps the session for retry", () async {
      await _insertSession(
        db: db,
        sessionId: "s10-unavailable",
        projectId: "/repo",
        worktreePath: null,
      );
      plugin.throwOnDeleteSessionError = PluginApiException(endpoint: "/session/s10-unavailable", statusCode: 503);

      await expectLater(
        () => handler.handle(
          request: makeRequest("DELETE", "/session/delete"),
          body: const DeleteSessionRequest(
            sessionId: "s10-unavailable",
            deleteWorktree: false,
            deleteBranch: false,
            force: false,
          ),
        ),
        throwsA(isA<PluginApiException>()),
      );

      expect(await db.sessionDao.getSession(sessionId: "s10-unavailable"), isNotNull);
    });

    test("11) plugin delete 404: tolerated, DB row still removed", () async {
      await _insertSession(
        db: db,
        sessionId: "s11",
        projectId: "/repo",
        worktreePath: null,
      );
      plugin.throwOnDeleteSessionError = PluginApiException(endpoint: "/session/s11", statusCode: 404);

      final response = await handler.handle(
        request: makeRequest("DELETE", "/session/delete"),
        body: const DeleteSessionRequest(
          sessionId: "s11",
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(response, isA<SuccessEmptyResponse>());
      expect(await db.sessionDao.getSession(sessionId: "s11"), isNull);
    });

    test("12) plugin delete not-found from a non-HTTP plugin: tolerated, DB row still removed", () async {
      await _insertSession(
        db: db,
        sessionId: "s12",
        projectId: "/repo",
        worktreePath: null,
      );
      plugin.throwOnDeleteSessionError = const PluginOperationException.notFound(operation: "deleteSession");

      final response = await handler.handle(
        request: makeRequest("DELETE", "/session/delete"),
        body: const DeleteSessionRequest(
          sessionId: "s12",
          deleteWorktree: false,
          deleteBranch: false,
          force: false,
        ),
      );

      expect(response, isA<SuccessEmptyResponse>());
      expect(await db.sessionDao.getSession(sessionId: "s12"), isNull);
    });
  });
}

Future<void> _insertSession({
  required AppDatabase db,
  required String sessionId,
  required String projectId,
  required String? worktreePath,
  String pluginId = "fake",
}) async {
  await db.projectsDao.insertProjectsIfMissing(projectIds: [projectId]); // satisfy v5 FK constraint
  await db.sessionDao.insertSession(
    fastMode: false,
    pluginId: pluginId,
    sessionId: sessionId,
    backendSessionId: sessionId,
    projectId: projectId,
    isDedicated: true,
    createdAt: 1,
    worktreePath: worktreePath,
    baseBranch: null,
    baseCommit: null,

    lastAgent: null,
    lastAgentModel: null,
  );
}

/// Records each folder deletion so a test can await the work the deletion
/// service leaves running.
class _RecordingScratchRepository({required final ScratchRepository _delegate}) implements ScratchRepository {
  final List<Future<void>> deletions = [];

  @override
  Future<void> ensureScratchProject() => _delegate.ensureScratchProject();

  @override
  Future<String> createSessionDirectory() => _delegate.createSessionDirectory();

  @override
  Future<void> deleteSessionDirectoryIfUnused({required String path}) {
    final deletion = _delegate.deleteSessionDirectoryIfUnused(path: path);
    deletions.add(deletion);
    return deletion;
  }
}

/// Records each session-files deletion so a test can await the work the deletion
/// service leaves running, and fails it with [failure] when that is set.
class _RecordingPromptUploadRepository({required final PromptUploadRepository _delegate})
    implements PromptUploadRepository {
  final List<Future<void>> deletions = [];
  final List<List<String>> deletedSessionIds = [];
  Object? failure;

  @override
  Future<String> save({required String sessionId, required List<int> bytes, required String filename}) =>
      _delegate.save(sessionId: sessionId, bytes: bytes, filename: filename);

  @override
  Future<String> reserveFolder({required String sessionId}) => _delegate.reserveFolder(sessionId: sessionId);

  @override
  Future<void> deleteSaved({required String path}) => _delegate.deleteSaved(path: path);

  @override
  Future<void> deleteSessions({required List<String> sessionIds}) {
    deletedSessionIds.add(sessionIds);
    final failure = this.failure;
    final deletion = failure == null ? _delegate.deleteSessions(sessionIds: sessionIds) : Future<void>.error(failure);
    deletions.add(deletion);
    return deletion;
  }

  @override
  Future<void> deleteFileFoldersDatedBefore({required DateTime cutoff}) =>
      _delegate.deleteFileFoldersDatedBefore(cutoff: cutoff);

  @override
  Future<Map<String, String>> moveFiles({required Set<String> paths, required String to}) =>
      _delegate.moveFiles(paths: paths, to: to);

  @override
  Future<void> moveBack({required Map<String, String> moved}) => _delegate.moveBack(moved: moved);
}

class _TrackingFakeBridgePlugin({required final List<String> operationLog})
    extends FakeBridgePlugin
    implements DeletedSessionWorkPluginApi {
  /// The session whose turn runs until it is deleted.
  String? runningSessionId;
  Future<void> workEnded = Future.value();

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => [
    if (runningSessionId case final id?)
      PluginProjectActivitySummary(
        id: "/repo",
        activeSessions: [PluginActiveSession(id: id, mainAgentRunning: true)],
      ),
  ];

  @override
  Future<void> deletedSessionWorkEnded({required String sessionId}) => workEnded;

  @override
  Future<void> deleteSession(String sessionId) async {
    operationLog.add("pluginDelete");
    await super.deleteSession(sessionId);
  }
}
