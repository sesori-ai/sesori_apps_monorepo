import "dart:async";

import "package:sesori_bridge/src/api/database/daos/session_interruption_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/session_interruption_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/services/session_cleanup_result.dart";
import "package:sesori_bridge/src/services/session_mutation_dispatcher.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show SessionApprovalMode;
import "package:test/test.dart";

import "../../helpers/fakes/fake_derived_bridge_plugin.dart";
import "../../helpers/session_interruption_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  group("SessionMutationDispatcher", () {
    late AppDatabase db;
    late SessionRepository repository;
    late SessionOperationDispatcher operationDispatcher;
    late SessionMutationDispatcher dispatcher;
    late _FakeDerivedPlugin plugin;

    setUp(() {
      db = createTestDatabase();
      plugin = _FakeDerivedPlugin();
      repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      operationDispatcher = SessionOperationDispatcher(sessionRepository: repository);
      dispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: repository,
        sessionOperationDispatcher: operationDispatcher,
      );
    });

    tearDown(() async {
      await operationDispatcher.dispose();
      await dispatcher.dispose();
      await db.close();
    });

    Future<void> insertSession() async {
      await insertTestSession(
        db: db,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        pluginId: "codex",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
    }

    Future<void> insertChild() {
      return db.sessionDao.insertObservedChild(
        pluginId: plugin.id,
        sessionId: "child",
        backendSessionId: "backend-child",
        projectId: "/repo",
        parentSessionId: "s1",
        directory: "/repo",
        catalogTitle: null,
        archivedAt: null,
        createdAt: 1,
        updatedAt: 1,
        projectionUpdatedAt: 1,
      );
    }

    test("rejects a rename when its root binding does not exist", () async {
      await expectLater(
        dispatcher.renameSession(sessionId: "s1", title: "User rename"),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );
      expect(plugin.renameCalls, isZero);
    });

    test("holds the family operation through backend title propagation", () async {
      final renameStarted = Completer<void>();
      final releaseRename = Completer<void>();
      plugin
        ..renameStarted = renameStarted
        ..releaseRename = releaseRename.future;
      await insertSession();

      final mutations = <LocalSessionMutation>[];
      final subscription = dispatcher.mutations.listen(mutations.add);
      final rename = dispatcher.renameSession(sessionId: "s1", title: "Stored title");
      await renameStarted.future;
      var completed = false;
      unawaited(rename.then<void>((_) => completed = true));
      try {
        await Future<void>.delayed(Duration.zero);
        expect(completed, isFalse);
        expect((await db.sessionDao.getSession(sessionId: "s1"))?.title, "Stored title");
        expect(
          mutations.single,
          isA<SessionTitleUpdated>().having((mutation) => mutation.session.title, "title", "Stored title"),
        );
      } finally {
        releaseRename.complete();
      }
      expect((await rename).title, "Stored title");
      await subscription.cancel();
    });

    test("generated title emits before propagation and catalogTitle does not block", () async {
      final renameStarted = Completer<void>();
      final releaseRename = Completer<void>();
      plugin
        ..renameStarted = renameStarted
        ..releaseRename = releaseRename.future;
      await insertSession();
      await db.sessionDao.updateObservedSessionProjection(
        sessionId: "s1",
        directory: "/repo",
        catalogTitle: "Catalog title",
        updateCatalogTitle: true,
        updatedAt: 2,
        projectionUpdatedAt: 2,
      );
      final mutations = <LocalSessionMutation>[];
      final subscription = dispatcher.mutations.listen(mutations.add);

      final update = dispatcher.applyGeneratedTitle(sessionId: "s1", title: "Generated title");
      await renameStarted.future;

      expect(
        mutations.single,
        isA<SessionTitleUpdated>().having((mutation) => mutation.session.title, "title", "Generated title"),
      );
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.title, "Generated title");
      releaseRename.complete();
      expect((await update)?.title, "Generated title");
      await subscription.cancel();
    });

    test("generated title does not propagate after user rename wins", () async {
      await insertSession();
      await dispatcher.renameSession(sessionId: "s1", title: "User title");
      final mutations = <LocalSessionMutation>[];
      final subscription = dispatcher.mutations.listen(mutations.add);

      final updated = await dispatcher.applyGeneratedTitle(sessionId: "s1", title: "Generated title");

      expect(updated, isNull);
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.title, "User title");
      expect(plugin.renameCalls, 1);
      expect(mutations, isEmpty);
      await subscription.cancel();
    });

    test("generated title does not propagate when deletion wins", () async {
      await insertSession();
      await dispatcher.deleteSession(
        sessionId: "s1",
        cleanup: () async => CleanupSuccess(hadWork: false, pendingWorktree: null),
        onDeleted: ({required deleted, required cleanup}) async {},
      );
      final mutations = <LocalSessionMutation>[];
      final subscription = dispatcher.mutations.listen(mutations.add);

      await expectLater(
        dispatcher.applyGeneratedTitle(sessionId: "s1", title: "Generated title"),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );

      expect(plugin.renameCalls, isZero);
      expect(mutations, isEmpty);
      await subscription.cancel();
    });

    test("suppresses events from deletion start and restores them when cleanup fails", () async {
      await insertSession();
      await insertChild();
      final cleanupStarted = Completer<void>();
      final cleanupGate = Completer<void>();
      final deletion = dispatcher.deleteSession(
        sessionId: "s1",
        cleanup: () async {
          cleanupStarted.complete();
          await cleanupGate.future;
          throw StateError("cleanup failed");
        },
        onDeleted: ({required deleted, required cleanup}) async {},
      );
      await cleanupStarted.future;

      expect(dispatcher.shouldSuppressEventsForSession(sessionId: "s1"), isTrue);
      expect(dispatcher.shouldSuppressEventsForSession(sessionId: "child"), isTrue);

      final failure = expectLater(deletion, throwsStateError);
      cleanupGate.complete();
      await failure;

      expect(dispatcher.shouldSuppressEventsForSession(sessionId: "s1"), isFalse);
      expect(dispatcher.shouldSuppressEventsForSession(sessionId: "child"), isFalse);
      expect(await db.sessionDao.getSession(sessionId: "s1"), isNotNull);
    });

    test("rolls back root suppression when its subtree lookup fails", () async {
      final gatedRepository = _GatedSubtreeSessionRepository();
      final gatedOperationDispatcher = SessionOperationDispatcher(sessionRepository: gatedRepository);
      final gatedDispatcher = SessionMutationDispatcher(
        interruptions: const NoSessionInterruptions(),
        sessionRepository: gatedRepository,
        sessionOperationDispatcher: gatedOperationDispatcher,
      );
      final deletion = gatedDispatcher.deleteSession(
        sessionId: "s1",
        cleanup: () => throw StateError("cleanup failed"),
        onDeleted: ({required deleted, required cleanup}) async {},
      );
      await gatedRepository.lookupStarted.future;

      expect(gatedDispatcher.shouldSuppressEventsForSession(sessionId: "s1"), isTrue);

      final failure = expectLater(deletion, throwsStateError);
      gatedRepository.releaseLookup.complete();
      await failure;
      expect(gatedDispatcher.shouldSuppressEventsForSession(sessionId: "s1"), isFalse);
      await gatedOperationDispatcher.dispose();
      await gatedDispatcher.dispose();
    });

    test("keeps the generated title when plugin propagation fails", () async {
      plugin.renameError = StateError("rename failed");
      await insertSession();

      final renamed = await dispatcher.applyGeneratedTitle(sessionId: "s1", title: "Generated title");

      expect(renamed?.title, "Generated title");
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.title, "Generated title");
      expect(plugin.renameCalls, 1);
    });

    test("owns repository deletion and typed deleted mutations", () async {
      await insertSession();
      await insertChild();
      final events = expectLater(
        dispatcher.mutations,
        emitsInOrder([
          isA<SessionDeleted>().having((mutation) => mutation.session.id, "id", "s1"),
          emitsDone,
        ]),
      );

      await dispatcher.deleteSession(
        sessionId: "s1",
        cleanup: () async => CleanupSuccess(hadWork: false, pendingWorktree: null),
        onDeleted: ({required deleted, required cleanup}) async {},
      );
      await dispatcher.dispose();
      await events;
      expect(dispatcher.shouldSuppressEventsForSession(sessionId: "s1"), isTrue);
      expect(dispatcher.shouldSuppressEventsForSession(sessionId: "child"), isTrue);
      expect(
        () => dispatcher.deleteSession(
          sessionId: "after-dispose",
          cleanup: () async => CleanupSuccess(hadWork: false, pendingWorktree: null),
          onDeleted: ({required deleted, required cleanup}) async {},
        ),
        throwsStateError,
      );
    });

    test("stores an approval override and announces the updated session", () async {
      await insertSession();
      final mutations = <LocalSessionMutation>[];
      final subscription = dispatcher.mutations.listen(mutations.add);

      final updated = await dispatcher.setApprovalOverride(sessionId: "s1", approvalOverride: SessionApprovalMode.ask);

      expect(updated.approvalOverride, SessionApprovalMode.ask);
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.approvalOverride, SessionApprovalMode.ask);
      expect(
        mutations.single,
        isA<SessionApprovalOverrideUpdated>().having(
          (mutation) => mutation.session.approvalOverride,
          "approvalOverride",
          SessionApprovalMode.ask,
        ),
      );

      final cleared = await dispatcher.setApprovalOverride(sessionId: "s1", approvalOverride: null);

      expect(cleared.approvalOverride, isNull);
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.approvalOverride, isNull);
      await subscription.cancel();
    });

    test("rejects an approval override for a missing session", () async {
      await expectLater(
        dispatcher.setApprovalOverride(sessionId: "missing", approvalOverride: SessionApprovalMode.yolo),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );
    });

    test("pins a root session and announces it without moving its time", () async {
      await insertSession();
      final before = await db.sessionDao.getSession(sessionId: "s1") ?? fail("session s1 is not stored");
      final mutations = <LocalSessionMutation>[];
      final subscription = dispatcher.mutations.listen(mutations.add);

      final pinned = await dispatcher.setPinned(sessionId: "s1", pinned: true);

      expect(pinned.pinned, isTrue);
      expect(
        mutations.single,
        isA<SessionPinnedUpdated>().having((mutation) => mutation.session.pinned, "pinned", isTrue),
      );
      final after = await db.sessionDao.getSession(sessionId: "s1") ?? fail("session s1 is not stored");
      expect((after.pinOrder, after.updatedAt), (pinned.pinOrder, before.updatedAt));

      expect((await dispatcher.setPinned(sessionId: "s1", pinned: false)).pinned, isFalse);
      await subscription.cancel();
    });

    test("moves a pin and announces every session whose place changed, top first", () async {
      for (final sessionId in ["s1", "s2", "s3"]) {
        await insertTestSession(
          db: db,
          sessionId: sessionId,
          backendSessionId: "backend-$sessionId",
          pluginId: "codex",
          projectId: "/repo",
          isDedicated: false,
          createdAt: 1,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          agent: null,
          agentModel: null,
        );
        await dispatcher.setPinned(sessionId: sessionId, pinned: true);
      }
      // Listed s3, s2, s1.
      final mutations = <LocalSessionMutation>[];
      final subscription = dispatcher.mutations.listen(mutations.add);

      final moved = await dispatcher.movePin(sessionId: "s3", afterSessionId: "s2");

      expect([for (final session in moved) session.id], ["s2", "s3"]);
      expect([for (final mutation in mutations) (mutation as SessionPinnedUpdated).session.id], ["s2", "s3"]);
      await expectLater(
        dispatcher.movePin(sessionId: "s3", afterSessionId: "missing"),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );
      await subscription.cancel();
    });

    test("pinning a child or a missing session is not found", () async {
      await insertSession();
      await insertChild();

      for (final sessionId in ["child", "missing"]) {
        await expectLater(
          dispatcher.setPinned(sessionId: sessionId, pinned: true),
          throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
        );
      }
    });

    test("a child session follows its nearest ancestor's approval override", () async {
      await insertSession();
      await insertChild();

      expect(await repository.resolveApprovalOverride(sessionId: "child", alwaysYolo: _never), isNull);
      expect(await repository.hasYoloApprovalOverride(), isFalse);

      await dispatcher.setApprovalOverride(sessionId: "s1", approvalOverride: SessionApprovalMode.yolo);
      expect(
        await repository.resolveApprovalOverride(sessionId: "child", alwaysYolo: _never),
        SessionApprovalMode.yolo,
      );
      expect(await repository.hasYoloApprovalOverride(), isTrue);

      await dispatcher.setApprovalOverride(sessionId: "child", approvalOverride: SessionApprovalMode.ask);
      expect(await repository.resolveApprovalOverride(sessionId: "child", alwaysYolo: _never), SessionApprovalMode.ask);
      expect(await repository.resolveApprovalOverride(sessionId: "missing", alwaysYolo: _never), isNull);
    });

    test("an always-YOLO ancestor wins over its own stored override, but not over a child's own", () async {
      await insertSession();
      await insertChild();
      await dispatcher.setApprovalOverride(sessionId: "s1", approvalOverride: SessionApprovalMode.ask);
      bool parentAlwaysYolo({required String sessionId}) => sessionId == "s1";

      expect(
        await repository.resolveApprovalOverride(sessionId: "child", alwaysYolo: parentAlwaysYolo),
        SessionApprovalMode.yolo,
      );

      await dispatcher.setApprovalOverride(sessionId: "child", approvalOverride: SessionApprovalMode.ask);
      expect(
        await repository.resolveApprovalOverride(sessionId: "child", alwaysYolo: parentAlwaysYolo),
        SessionApprovalMode.ask,
      );
    });

    test("acknowledging an interruption announces it once", () async {
      await insertSession();
      final interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
      await interruptions.markRunning(sessionId: "s1", at: DateTime.utc(2026));
      final leftover = (await interruptions.readLeftovers(pluginId: "codex", startedBefore: DateTime.utc(2027))).single;
      await interruptions.convertLeftover(leftover: leftover, afterMessageId: "m1");
      final acknowledging = SessionMutationDispatcher(
        interruptions: interruptions,
        sessionRepository: repository,
        sessionOperationDispatcher: operationDispatcher,
      );
      final mutations = <LocalSessionMutation>[];
      final subscription = acknowledging.mutations.listen(mutations.add);

      await acknowledging.acknowledgeInterruption(sessionId: "s1");
      await acknowledging.acknowledgeInterruption(sessionId: "s1");
      await pumpEventQueue();

      expect(mutations.single, isA<SessionInterruptionUpdated>().having((m) => m.session.id, "id", "s1"));
      expect((await interruptions.readMany(sessionIds: {"s1"}))["s1"]?.acknowledged, isTrue);
      await subscription.cancel();
      await acknowledging.dispose();
    });

    test("clearing an interruption drops it and announces it once", () async {
      await insertSession();
      final interruptions = SessionInterruptionRepository(dao: SessionInterruptionDao(database: db));
      await interruptions.markRunning(sessionId: "s1", at: DateTime.utc(2026));
      final leftover = (await interruptions.readLeftovers(pluginId: "codex", startedBefore: DateTime.utc(2027))).single;
      await interruptions.convertLeftover(leftover: leftover, afterMessageId: "m1");
      final clearing = SessionMutationDispatcher(
        interruptions: interruptions,
        sessionRepository: repository,
        sessionOperationDispatcher: operationDispatcher,
      );
      final mutations = <LocalSessionMutation>[];
      final subscription = clearing.mutations.listen(mutations.add);

      await clearing.clearInterruption(sessionId: "s1");
      await clearing.clearInterruption(sessionId: "s1");
      await pumpEventQueue();

      expect(mutations.single, isA<SessionInterruptionUpdated>().having((m) => m.session.id, "id", "s1"));
      expect(await interruptions.readMany(sessionIds: {"s1"}), isEmpty);
      await subscription.cancel();
      await clearing.dispose();
    });
  });
}

class _GatedSubtreeSessionRepository() implements SessionRepository {
  final Completer<void> lookupStarted = Completer<void>();
  final Completer<void> releaseLookup = Completer<void>();

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async => (rootSessionId: sessionId, pluginId: "codex");

  @override
  Future<List<String>> getSessionSubtreeIds({required String sessionId}) async {
    lookupStarted.complete();
    await releaseLookup.future;
    throw StateError("subtree lookup failed");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDerivedPlugin() extends FakeDerivedBridgePlugin {
  this : super(id: "codex", launchDirectory: "/repo", allSessions: const []);

  Completer<void>? renameStarted;
  Future<void>? releaseRename;
  Object? renameError;
  Completer<void>? deleteStarted;
  Future<void>? releaseDelete;
  int renameCalls = 0;

  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) async {
    renameCalls++;
    if (renameStarted case final started? when !started.isCompleted) started.complete();
    if (releaseRename case final release?) await release;
    if (renameError case final error?) throw error;
    return PluginSession(
      id: sessionId,
      projectID: "/repo",
      directory: "/repo",
      parentID: null,
      title: title,
      time: null,
    );
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    deleteStarted?.complete();
    if (releaseDelete case final release?) await release;
  }
}

bool _never({required String sessionId}) => false;
