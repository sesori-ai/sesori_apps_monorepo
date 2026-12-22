import "dart:async";

import "package:sesori_bridge/src/repositories/filesystem_repository.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/prompt_upload_repository.dart";
import "package:sesori_bridge/src/repositories/scratch_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/session_abort_service.dart";
import "package:sesori_bridge/src/services/session_cleanup_result.dart";
import "package:sesori_bridge/src/services/session_deletion_service.dart";
import "package:sesori_bridge/src/services/session_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_bridge/src/services/worktree_service.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fake_waiting_prompts.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_chat_history.dart";

void main() {
  group("session family mutations", () {
    late _Fixture fixture;

    setUp(() {
      fixture = _Fixture();
    });

    tearDown(() => fixture.dispose());

    test("earlier child rename finishes before root deletion", () async {
      final renameStarted = Completer<void>();
      final releaseRename = Completer<void>();
      fixture.repository
        ..renameStarted["child"] = renameStarted
        ..renameGates["child"] = releaseRename.future;

      final rename = fixture.mutations.renameSession(sessionId: "child", title: "renamed");
      await renameStarted.future;
      final deletion = fixture.deleteRoot();
      await _flushEvents();

      expect(fixture.repository.deleteStarted.isCompleted, isFalse);
      releaseRename.complete();
      await Future.wait([rename, deletion]);
      expect(fixture.repository.contains(sessionId: "child"), isFalse);
    });

    test("earlier root deletion prevents a later child rename", () async {
      final releaseDelete = Completer<void>();
      fixture.repository.deleteGate = releaseDelete.future;

      final deletion = fixture.deleteRoot();
      await fixture.repository.deleteStarted.future;
      final rename = fixture.mutations.renameSession(sessionId: "child", title: "too late");
      await _flushEvents();

      expect(fixture.repository.renameCalls, isZero);
      releaseDelete.complete();
      await deletion;
      await expectLater(rename, throwsA(_isNotFound));
      expect(fixture.repository.renameCalls, isZero);
    });

    test("earlier deletion prevents a later generated title", () async {
      final releaseDelete = Completer<void>();
      fixture.repository
        ..clearTitle(sessionId: "child")
        ..deleteGate = releaseDelete.future;

      final deletion = fixture.deleteRoot();
      await fixture.repository.deleteStarted.future;
      final generated = fixture.mutations.applyGeneratedTitle(
        sessionId: "child",
        title: "Generated title",
      );
      await _flushEvents();

      expect(fixture.repository.generatedTitleCalls, isZero);
      releaseDelete.complete();
      await deletion;
      expect(await generated, isNull);
      expect(fixture.repository.generatedTitleCalls, 1);
      expect(fixture.repository.renameCalls, isZero);
    });

    test("earlier user rename prevents a later generated title", () async {
      final renameStarted = Completer<void>();
      final releaseRename = Completer<void>();
      fixture.repository
        ..clearTitle(sessionId: "child")
        ..renameStarted["child"] = renameStarted
        ..renameGates["child"] = releaseRename.future;

      final rename = fixture.mutations.renameSession(sessionId: "child", title: "User title");
      await renameStarted.future;
      final generated = fixture.mutations.applyGeneratedTitle(
        sessionId: "child",
        title: "Generated title",
      );
      await _flushEvents();

      expect(fixture.repository.generatedTitleCalls, isZero);
      releaseRename.complete();
      await rename;
      expect(await generated, isNull);
      expect(fixture.repository.generatedTitleCalls, 1);
      expect(fixture.repository.renameCalls, 1);
      expect((await fixture.repository.getCatalogSession(sessionId: "child"))?.title, "User title");
    });

    test("earlier child action finishes before root deletion", () async {
      final actionStarted = Completer<void>();
      final releaseAction = Completer<void>();
      fixture.repository
        ..actionStarted = actionStarted
        ..actionGate = releaseAction.future;

      final action = fixture.dispatchAction(sessionId: "child");
      await actionStarted.future;
      final deletion = fixture.deleteRoot();
      await _flushEvents();

      expect(fixture.repository.deleteStarted.isCompleted, isFalse);
      releaseAction.complete();
      await Future.wait([action, deletion]);
    });

    test("earlier root deletion prevents a later child action", () async {
      final releaseDelete = Completer<void>();
      fixture.repository.deleteGate = releaseDelete.future;

      final deletion = fixture.deleteRoot();
      await fixture.repository.deleteStarted.future;
      final action = fixture.dispatchAction(sessionId: "child");
      releaseDelete.complete();

      await deletion;
      await expectLater(action, throwsA(_isNotFound));
      expect(fixture.repository.actionCalls, isZero);
    });

    test("earlier archive finishes before deletion", () async {
      fixture.repository.setArchived(sessionId: "root", archived: false);
      final lifecycleStarted = Completer<void>();
      final releaseLifecycle = Completer<void>();
      fixture.repository
        ..archiveStarted = lifecycleStarted
        ..archiveGate = releaseLifecycle.future;

      final lifecycle = fixture.updateArchiveStatus(archived: true);
      await lifecycleStarted.future;
      final deletion = fixture.deleteRoot();
      await _flushEvents();

      expect(fixture.repository.deleteStarted.isCompleted, isFalse);
      releaseLifecycle.complete();
      await Future.wait([lifecycle, deletion]);
    });

    test("earlier deletion prevents later archive", () async {
      fixture.repository.setArchived(sessionId: "root", archived: false);
      final releaseDelete = Completer<void>();
      fixture.repository.deleteGate = releaseDelete.future;

      final deletion = fixture.deleteRoot();
      await fixture.repository.deleteStarted.future;
      final lifecycle = fixture.updateArchiveStatus(archived: true);
      releaseDelete.complete();

      await deletion;
      await expectLater(lifecycle, throwsA(_isNotFound));
    });

    test("cleanup rejection releases the family without deleting", () async {
      fixture.worktree.safetyResult = WorktreeUnsafe(issues: [UnstagedChanges()]);

      final result = await fixture.deletions.deleteSession(
        sessionId: "root",
        deleteWorktree: true,
        force: false,
        deleteSessionFolder: false,
      );

      expect(result, isA<CleanupRejected>());
      expect(fixture.repository.deleteCalls, isZero);
      expect(fixture.repository.contains(sessionId: "root"), isTrue);
    });

    test("unrelated roots and plugins execute while one family is blocked", () async {
      final childStarted = Completer<void>();
      final releaseChild = Completer<void>();
      final otherStarted = Completer<void>();
      final pluginTwoStarted = Completer<void>();
      fixture.repository
        ..renameStarted["child"] = childStarted
        ..renameGates["child"] = releaseChild.future
        ..renameStarted["other"] = otherStarted
        ..renameStarted["plugin-two"] = pluginTwoStarted;

      final child = fixture.mutations.renameSession(sessionId: "child", title: "child");
      await childStarted.future;
      final other = fixture.mutations.renameSession(sessionId: "other", title: "other");
      final pluginTwo = fixture.mutations.renameSession(sessionId: "plugin-two", title: "plugin two");

      await Future.wait([otherStarted.future, pluginTwoStarted.future, other, pluginTwo]);
      releaseChild.complete();
      await child;
    });

    test("failure releases the lane for later family work", () async {
      fixture.repository.titleWriteError = StateError("title write failed");

      await expectLater(
        fixture.mutations.renameSession(sessionId: "child", title: "fails"),
        throwsStateError,
      );
      await fixture.dispatchAction(sessionId: "root");

      expect(fixture.repository.actionCalls, 1);
    });

    test("drain waits for accepted work, rejects new work, and disposes once", () async {
      final actionStarted = Completer<void>();
      final releaseAction = Completer<void>();
      fixture.repository
        ..actionStarted = actionStarted
        ..actionGate = releaseAction.future;
      final action = fixture.dispatchAction(sessionId: "child");
      await actionStarted.future;

      final drain = fixture.operations.drain();
      var drained = false;
      unawaited(drain.then<void>((_) => drained = true));
      await _flushEvents();
      expect(drained, isFalse);
      expect(
        () => fixture.mutations.renameSession(sessionId: "root", title: "closed"),
        throwsStateError,
      );

      releaseAction.complete();
      await Future.wait([action, drain]);
      expect(identical(drain, fixture.operations.dispose()), isTrue);
    });
  });
}

final _isNotFound = isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue);

Future<void> _flushEvents() => Future<void>.delayed(Duration.zero);

class _Fixture() {
  late final _FamilyRepository repository;
  late final SessionOperationDispatcher operations;
  late final SessionMutationDispatcher mutations;
  late final _FamilyWorktreeService worktree;
  late final SessionLifecycleService lifecycle;
  late final SessionDeletionService deletions;
  late final TestChatHistory chatHistory;

  this {
    repository = _FamilyRepository();
    operations = SessionOperationDispatcher(sessionRepository: repository);
    worktree = _FamilyWorktreeService();
    mutations = SessionMutationDispatcher(
      interruptions: const NoSessionInterruptions(),
      sessionRepository: repository,
      sessionOperationDispatcher: operations,
    );
    lifecycle = SessionLifecycleService(
      sesoriAgents: const FakeSesoriAgents(),
      continuations: const EmptySessionContinuations(),
      mutations: const UnusedContinuationMutations(),
      views: const PassThroughSessionViews(),
      abortService: SessionAbortService(
        waitingPrompts: createTestWaitingPromptService(sessions: repository),
        sessionRepository: repository,
        dispatcher: operations,
        continuations: const EmptySessionContinuations(),
        views: const PassThroughSessionViews(),
        mutations: const UnusedContinuationMutations(),
      ),
      stopDeadline: Duration.zero,
      worktreeService: worktree,
      sessionRepository: repository,
      filesystemRepository: _MissingFilesystemRepository(),
      sessionOperationDispatcher: operations,
      archivedSessionValidator: ArchivedSessionValidator(sessionRepository: repository),
      chatHistoryService: createTestChatHistory().service,
    );
    chatHistory = createTestChatHistory();
    deletions = SessionDeletionService(
      sessionLifecycleService: lifecycle,
      sessionMutationDispatcher: mutations,
      chatHistoryService: chatHistory.service,
      scratchRepository: _UnusedScratchRepository(),
      promptUploadRepository: _NoPromptUploadRepository(),
      transcriptRepository: _NoPromptUploadRepository(),
      pageImageRepository: _NoPromptUploadRepository(),
      workEndDeadline: const Duration(seconds: 45),
      commandOutputRepository: _NoPromptUploadRepository(),
    );
  }

  Future<void> deleteRoot() async {
    final result = await deletions.deleteSession(
      sessionId: "root",
      deleteWorktree: false,
      force: false,
      deleteSessionFolder: false,
    );
    if (result is CleanupRejected) throw StateError("unexpected cleanup rejection");
  }

  Future<ArchiveStatusUpdate> updateArchiveStatus({required bool archived}) {
    return lifecycle.updateArchiveStatus(
      sessionId: "root",
      archived: archived,
      deleteWorktree: false,
      force: false,
    );
  }

  Future<void> dispatchAction({required String sessionId}) {
    return operations.dispatch(
      sessionId: sessionId,
      operation: SessionOperation.sendPrompt,
      body: () => repository.executeAction(sessionId: sessionId),
    );
  }

  Future<void> dispose() async {
    await operations.dispose();
    await mutations.dispose();
  }
}

class _FamilyRepository() implements SessionRepository {
  final Map<String, _SessionRecord> _sessions = {
    "root": _SessionRecord(id: "root", rootId: "root", parentId: null, pluginId: "one"),
    "child": _SessionRecord(id: "child", rootId: "root", parentId: "root", pluginId: "one"),
    "other": _SessionRecord(id: "other", rootId: "other", parentId: null, pluginId: "one"),
    "plugin-two": _SessionRecord(id: "plugin-two", rootId: "plugin-two", parentId: null, pluginId: "two"),
  };
  final Map<String, Completer<void>> renameStarted = {};
  final Map<String, Future<void>> renameGates = {};
  final Completer<void> deleteStarted = Completer<void>();
  Completer<void>? archiveStarted;
  Completer<void>? actionStarted;
  Future<void>? archiveGate;
  Future<void>? deleteGate;
  Future<void>? actionGate;
  Object? titleWriteError;
  int renameCalls = 0;
  int generatedTitleCalls = 0;
  int deleteCalls = 0;
  int actionCalls = 0;

  bool contains({required String sessionId}) => _sessions.containsKey(sessionId);

  void clearTitle({required String sessionId}) {
    final record = _sessions[sessionId];
    if (record == null) throw StateError("missing test session $sessionId");
    record.title = null;
  }

  void setArchived({required String sessionId, required bool archived}) {
    final record = _sessions[sessionId];
    if (record == null) throw StateError("missing test session $sessionId");
    record.archivedAt = archived ? 1 : null;
  }

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final record = _sessions[sessionId];
    if (record == null) throw _notFound(sessionId: sessionId, operation: operation);
    return (rootSessionId: record.rootId, pluginId: record.pluginId);
  }

  @override
  Future<bool> setSessionTitleIfStored({required String sessionId, required String? title}) async {
    final error = titleWriteError;
    titleWriteError = null;
    if (error != null) throw error;
    final record = _sessions[sessionId];
    if (record == null) return false;
    record.title = title;
    return true;
  }

  @override
  Future<Session?> setGeneratedSessionTitleIfAbsent({required String sessionId, required String title}) async {
    generatedTitleCalls++;
    final record = _sessions[sessionId];
    if (record == null || record.title != null) return null;
    record.title = title;
    return record.session;
  }

  @override
  Future<Session?> getCatalogSession({required String sessionId}) async => _sessions[sessionId]?.session;

  @override
  Future<Session> renameSession({required String sessionId, required String title}) async {
    renameCalls++;
    renameStarted[sessionId]?.complete();
    final gate = renameGates[sessionId];
    if (gate != null) await gate;
    final record = _sessions[sessionId];
    if (record == null) throw _notFound(sessionId: sessionId, operation: SessionOperation.renameSession);
    return record.session;
  }

  @override
  Future<DeletedSessionSubtree> deleteSession({required String sessionId}) async {
    deleteCalls++;
    if (!deleteStarted.isCompleted) deleteStarted.complete();
    final snapshot = _sessions[sessionId];
    if (snapshot == null) throw _notFound(sessionId: sessionId, operation: SessionOperation.deleteSession);
    final gate = deleteGate;
    if (gate != null) await gate;
    if (!_sessions.containsKey(sessionId)) {
      throw _notFound(sessionId: sessionId, operation: SessionOperation.deleteSession);
    }
    final removed = [
      for (final record in _sessions.values)
        if (record.rootId == sessionId || record.id == sessionId) record.id,
    ];
    _sessions.removeWhere((_, record) => record.rootId == sessionId || record.id == sessionId);
    return (
      session: snapshot.session,
      sessionIds: removed,
      projectId: snapshot.session.projectID,
      worktreePath: null,
      workEnded: Future<void>.value(),
    );
  }

  @override
  Future<StoredSession> requireStoredSession({
    required String sessionId,
    required SessionOperation operation,
  }) async {
    final record = _sessions[sessionId];
    if (record == null) throw _notFound(sessionId: sessionId, operation: operation);
    return record.stored;
  }

  @override
  Future<StoredSession> requireRoutableStoredSession({
    required String sessionId,
    required SessionOperation operation,
  }) => requireStoredSession(sessionId: sessionId, operation: operation);

  @override
  Future<List<String>> getSessionSubtreeIds({required String sessionId}) async => [
    for (final record in _sessions.values)
      if (record.id == sessionId || record.rootId == sessionId) record.id,
  ];

  @override
  Future<Set<String>> getOtherActiveSessionIdsSharing({
    required String sessionId,
    required String projectId,
    required String worktreePath,
  }) async => const {};

  @override
  Future<void> archiveStoredSession({required String sessionId, required int archivedAt}) async {
    final started = archiveStarted;
    if (started != null && !started.isCompleted) started.complete();
    final gate = archiveGate;
    if (gate != null) await gate;
    final record = _sessions[sessionId];
    if (record == null) throw _notFound(sessionId: sessionId, operation: SessionOperation.archiveSession);
    record.archivedAt = archivedAt;
  }

  @override
  Future<void> notifySessionArchived({required String sessionId}) async {}

  @override
  Future<bool> isSessionRunning({required String sessionId}) async => false;

  @override
  Future<bool> sessionHasWork({required String sessionId}) async => false;

  Future<void> executeAction({required String sessionId}) async {
    final started = actionStarted;
    if (started != null && !started.isCompleted) started.complete();
    final gate = actionGate;
    if (gate != null) await gate;
    if (!_sessions.containsKey(sessionId)) {
      throw _notFound(sessionId: sessionId, operation: SessionOperation.sendPrompt);
    }
    actionCalls++;
  }

  PluginOperationException _notFound({required String sessionId, required SessionOperation operation}) {
    return PluginOperationException.notFound(operation: operation.name, message: "session $sessionId was not found");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SessionRecord({
  required final String id,
  required final String rootId,
  required final String? parentId,
  required final String pluginId,
}) {
  String? title = id;
  int? archivedAt;

  StoredSession get stored => StoredSession(
    id: id,
    backendSessionId: "backend-$id",
    pluginId: pluginId,
    projectId: "project-$rootId",
    parentSessionId: parentId,
    directory: "/repo/$id",
    worktreePath: "/repo/.worktrees/$id",
    branchName: "branch-$id",
    isDedicated: true,
    archivedAt: archivedAt,
    baseBranch: "main",
    baseCommit: "abc123",
  );

  Session get session => Session(
    approvalOverride: null,
    autoContinuation: null,
    id: id,
    pluginId: pluginId,
    projectID: "project-$rootId",
    directory: "/repo/$id",
    parentID: parentId,
    title: title,
    time: SessionTime(created: 1, updated: 1, archived: archivedAt),
    promptDefaults: null,
    lastUserActivityAt: null,
    branchName: "branch-$id",
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );
}

class _FamilyWorktreeService() implements WorktreeService {
  @override
  Future<T> holdPath<T>({required String worktreePath, required Future<T> Function() body}) => body();

  WorktreeSafetyResult safetyResult = WorktreeSafe();

  @override
  Future<WorktreeSafetyResult> checkWorktreeSafety({
    required String worktreePath,
    required String? baseCommit,
  }) async => safetyResult;

  @override
  Future<bool> removeWorktree({
    required String pluginId,
    required String projectId,
    required String worktreePath,
    required bool force,
  }) async => true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MissingFilesystemRepository() implements FilesystemRepository {
  @override
  bool directoryExists({required String path}) => false;

  @override
  FilesystemEntityKind classifyPath({required String path}) => FilesystemEntityKind.notFound;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnusedScratchRepository() implements ScratchRepository {
  @override
  Future<void> ensureScratchProject() => throw UnimplementedError();

  @override
  Future<String> createSessionDirectory() => throw UnimplementedError();

  @override
  Future<void> deleteSessionDirectoryIfUnused({required String path}) => throw UnimplementedError();
}

class _NoPromptUploadRepository() implements PromptUploadRepository {
  @override
  Future<String> save({required String sessionId, required List<int> bytes, required String filename}) =>
      throw UnimplementedError();

  @override
  Future<String> reserveFolder({required String sessionId}) => throw UnimplementedError();

  @override
  Future<void> deleteSaved({required String path}) => throw UnimplementedError();

  @override
  Future<void> deleteSessions({required List<String> sessionIds}) async {}

  @override
  Future<void> deleteFileFoldersDatedBefore({required DateTime cutoff}) => throw UnimplementedError();

  @override
  Future<Map<String, String>> moveFiles({required Set<String> paths, required String to}) => throw UnimplementedError();

  @override
  Future<void> moveBack({required Map<String, String> moved}) => throw UnimplementedError();
}
