import "dart:async";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/api/database/daos/accepted_prompts_dao.dart";
import "package:sesori_bridge/src/api/database/daos/projects_dao.dart";
import "package:sesori_bridge/src/api/database/daos/session_dao.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/projects_table.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart";
import "package:sesori_bridge/src/repositories/models/deliverable_prompt_part.dart";
import "package:sesori_bridge/src/repositories/models/project_not_found_exception.dart";
import "package:sesori_bridge/src/repositories/models/session_abort_result.dart";
import "package:sesori_bridge/src/repositories/models/session_compaction_result.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/session_quietness.dart";
import "package:sesori_bridge/src/repositories/project_catalog_identity_calculator.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/repositories/trackers/prompt_stamp.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/fakes/fake_bridge_plugin.dart";
import "../../helpers/fakes/fake_derived_bridge_plugin.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/test_database.dart";

void main() {
  group("SessionRepository", () {
    late _FakeBridgePlugin plugin;

    setUp(() {
      plugin = _FakeBridgePlugin()
        ..createSessionResult = const PluginSession(
          id: "created-session",
          projectID: "/repo",
          directory: "/repo",
          parentID: null,
          title: null,
          time: null,
        );
    });

    test("resolves stable root families and rejects malformed ancestry", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const projectId = "family-project";
      await db.projectsDao.insertProjectsIfMissing(projectIds: [projectId]);
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "root",
        backendSessionId: "backend-root",
        projectId: projectId,
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: plugin.id,
      );
      await db.sessionDao.insertObservedChild(
        sessionId: "child",
        backendSessionId: "backend-child",
        projectId: projectId,
        parentSessionId: "root",
        directory: projectId,
        catalogTitle: null,
        archivedAt: null,
        createdAt: 1,
        updatedAt: 1,
        projectionUpdatedAt: 1,
        pluginId: plugin.id,
      );
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      expect(
        await repository.resolveSessionFamily(
          sessionId: "child",
          operation: SessionOperation.sendPrompt,
        ),
        (rootSessionId: "root", pluginId: plugin.id),
      );
      await expectLater(
        repository.resolveSessionFamily(
          sessionId: "missing",
          operation: SessionOperation.sendPrompt,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 404)),
      );

      await db.sessionDao.insertObservedChild(
        sessionId: "foreign-child",
        backendSessionId: "foreign-child",
        projectId: projectId,
        parentSessionId: "root",
        directory: projectId,
        catalogTitle: null,
        archivedAt: null,
        createdAt: 1,
        updatedAt: 1,
        projectionUpdatedAt: 1,
        pluginId: "other",
      );
      await expectLater(
        repository.resolveSessionFamily(
          sessionId: "foreign-child",
          operation: SessionOperation.abortSession,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 409)),
      );

      final root = await db.sessionDao.getSession(sessionId: "root") ?? fail("the root session row is missing");
      await db.sessionDao.upsertSessionRows(rows: [root.copyWith(parentSessionId: "child")]);
      await expectLater(
        repository.resolveSessionFamily(
          sessionId: "child",
          operation: SessionOperation.sendPrompt,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 409)),
      );
    });

    test("deleteSession removes the stored row including its prompt defaults", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["proj-tomb"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "sess-tomb",
        backendSessionId: "sess-tomb",
        projectId: "proj-tomb",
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
      );
      expect(await repository.isSessionTombstoned(sessionId: "sess-tomb"), isFalse);

      final deleted = await repository.deleteSession(sessionId: "sess-tomb");

      expect(deleted.session.pluginId, equals(plugin.id));
      expect(deleted.sessionIds, contains("sess-tomb"));
      expect(await repository.isSessionTombstoned(sessionId: "sess-tomb"), isTrue);
      expect(await db.sessionDao.getSession(sessionId: "sess-tomb"), isNull);
      expect(
        await db.sessionDao.getTombstonedSessionIds(pluginId: plugin.id),
        contains("sess-tomb"),
      );
      expect(
        await db.sessionDao.getTombstonedSessionIds(pluginId: "other"),
        isNot(contains("sess-tomb")),
      );

      await expectLater(
        repository.deleteSession(sessionId: "sess-tomb"),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 404)),
      );
    });

    test("exposes tombstones only through persisted cleanup capabilities", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final cleanupPlugin = _FakePersistedCleanupPlugin();
      final repository = singlePluginSessionRepository(
        plugin: cleanupPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.sessionDao.insertSessionTombstone(
        backendSessionId: "deleted-backend-session",
        pluginId: cleanupPlugin.id,
        deletedAt: 1,
      );

      expect(await repository.persistedSessionCleanupPluginIds, [cleanupPlugin.id]);
      expect(
        await repository.getTombstonedBackendSessionIdsForCleanup(
          pluginId: cleanupPlugin.id,
        ),
        {"deleted-backend-session"},
      );

      await repository.deletePersistedSession(
        pluginId: cleanupPlugin.id,
        backendSessionId: "deleted-backend-session",
      );

      expect(cleanupPlugin.persistedDeleteCalls, ["deleted-backend-session"]);
      expect(
        await db.sessionDao.isSessionTombstoned(
          backendSessionId: "deleted-backend-session",
          pluginId: cleanupPlugin.id,
        ),
        isTrue,
      );
    });

    test("does not expose plugins without persisted cleanup support", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      expect(await repository.persistedSessionCleanupPluginIds, isEmpty);
    });

    test("isolates persisted cleanup capability probe failures", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final failingPlugin = _FakeDerivedPlugin(
        launchDirectory: "/failing",
        allSessions: const [],
      );
      final cleanupPlugin = _FakePersistedCleanupPlugin();
      final repository = SessionRepository(
        runtime: _CapabilityProbeFailingRuntime(
          plugins: [failingPlugin, cleanupPlugin],
          failingPluginId: failingPlugin.id,
        ),
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        acceptedPromptsDao: AcceptedPromptsDao(database: db),
        unseenCalculator: const SessionUnseenCalculator(),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        aggregateSourceDeadline: const Duration(seconds: 5),
      );

      expect(await repository.persistedSessionCleanupPluginIds, [cleanupPlugin.id]);
    });

    test("coalesces tombstone loading and serves later lookups from memory", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final readBlock = Completer<void>();
      final sessionDao = _CountingSessionDao(tombstones: {"gone"}, readBlock: readBlock);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final first = repository.isSessionTombstoned(sessionId: "gone");
      final second = repository.isSessionTombstoned(sessionId: "live");
      await Future<void>.delayed(Duration.zero);
      expect(sessionDao.bulkReadCount, 1);

      readBlock.complete();
      expect(await first, isTrue);
      expect(await second, isFalse);
      expect(await repository.isSessionTombstoned(sessionId: "gone"), isTrue);
      expect(sessionDao.bulkReadCount, 1);
    });

    test("retries tombstone loading after a database failure", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final sessionDao = _CountingSessionDao(tombstones: {"gone"}, readBlock: null)..failuresRemaining = 1;
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await expectLater(repository.isSessionTombstoned(sessionId: "gone"), throwsStateError);
      expect(await repository.isSessionTombstoned(sessionId: "gone"), isTrue);
      expect(sessionDao.bulkReadCount, 2);
    });

    test("updatePromptDefaults writes latest nullable prompt defaults", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await insertTestSession(
        db: db,
        sessionId: "s-update",
        backendSessionId: "s-update",
        pluginId: plugin.id,
        projectId: "p-update",
        isDedicated: false,
        createdAt: 123,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: "old-agent",
        agentModel: const AgentModel(
          providerID: "old-provider",
          modelID: "old-model",
          variant: "old-variant",
        ),
      );

      await repository.updatePromptDefaults(
        sessionId: "s-update",
        agent: null,
        agentModel: const AgentModel(
          providerID: "new-provider",
          modelID: "new-model",
          variant: null,
        ),
      );

      final row = await db.sessionDao.getSession(sessionId: "s-update");
      if (row == null) fail("the updated session row is missing");
      expect(row.lastAgent, isNull);
      expect(row.lastAgentModel?.providerID, equals("new-provider"));
      expect(row.lastAgentModel?.modelID, equals("new-model"));
      expect(row.lastAgentModel?.variant, isNull);
    });

    test("renameSession delegates to plugin", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p1"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        projectId: "p1",
        isDedicated: true,
        createdAt: 10,
        worktreePath: "/tmp/worktree",
        baseBranch: null,
        baseCommit: null,

        lastAgent: null,
        lastAgentModel: null,
      );
      await repository.renameSession(sessionId: "s1", title: "Renamed");

      expect(plugin.lastRenameSessionId, equals("backend-s1"));
      expect(plugin.lastRenameSessionTitle, equals("Renamed"));
    });

    test("compactSession sends the backend id and maps the plugin result", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p1"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        projectId: "p1",
        isDedicated: false,
        createdAt: 10,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
      );

      for (final (pluginResult, expected) in [
        (PluginCompactionResult.accepted, SessionCompactionResult.accepted),
        (PluginCompactionResult.sessionBusy, SessionCompactionResult.sessionBusy),
        (PluginCompactionResult.unsupported, SessionCompactionResult.unsupported),
      ]) {
        plugin.compactionResult = pluginResult;
        expect(await repository.compactSession(sessionId: "s1", promptId: "compact-1"), expected);
      }
      expect(plugin.compactSessionCalls.last, (sessionId: "backend-s1", promptId: "compact-1"));
      await expectLater(
        repository.compactSession(sessionId: "missing", promptId: "compact-2"),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 404)),
      );
      expect(plugin.compactSessionCalls, hasLength(3));
    });

    test("sendCommand names nothing for a plugin that does not name its runs", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final runtime = createTestPluginRuntime(plugins: [plugin])..invocationNamingPluginIds.clear();
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
        runtime: runtime,
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p1"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        projectId: "p1",
        isDedicated: true,
        createdAt: 10,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
      );
      await repository.sendCommand(
        hold: null,
        origin: PluginPromptOrigin.user,
        sessionId: "s1",
        promptId: "sent",
        command: "review",
        commandSource: CommandSource.skill,
        arguments: "",
        userVisibleArguments: null,
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
      );
      const echo = Message.user(
        id: "m1",
        sessionID: "s1",
        agent: null,
        time: null,
        promptId: "sent",
        invocation: null,
        handoff: null,
      );

      expect(repository.stampLiveMessage(message: echo), echo);
    });

    test("getQueuedPrompts names the source of each command this bridge sent, not a definitely refused one", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p1"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        projectId: "p1",
        isDedicated: true,
        createdAt: 10,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
      );
      await repository.sendCommand(
        hold: null,
        origin: PluginPromptOrigin.user,
        sessionId: "s1",
        promptId: "sent",
        command: "review",
        commandSource: CommandSource.mcp,
        arguments: "",
        userVisibleArguments: null,
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
      );
      // A definite refusal forgets the command; an unknown outcome keeps it, as the harness may have run it.
      final failures = <String, Object>{
        "refused": PluginApiException(endpoint: "command", statusCode: 400),
        "timed-out": PluginApiException(endpoint: "command", statusCode: 504),
        "crashed": StateError("connection dropped"),
      };
      for (final MapEntry(key: promptId, value: error) in failures.entries) {
        plugin.sendCommandError = error;
        await expectLater(
          repository.sendCommand(
            hold: null,
            origin: PluginPromptOrigin.user,
            sessionId: "s1",
            promptId: promptId,
            command: "review",
            commandSource: CommandSource.skill,
            arguments: "",
            userVisibleArguments: null,
            variant: null,
            fastMode: false,
            agent: null,
            model: null,
          ),
          throwsA(same(error)),
        );
      }
      PluginQueuedPrompt queued({required String id}) => PluginQueuedPrompt(
        id: id,
        dispatchState: PluginQueuedPromptDispatchState.queued,
        text: null,
        command: "review",
        attachmentCount: 0,
        createdAt: 1,
      );
      plugin.queuedPrompts.addAll([
        for (final id in ["sent", "elsewhere", ...failures.keys]) queued(id: id),
      ]);

      final prompts = await repository.getQueuedPrompts(sessionId: "s1");

      expect(
        [for (final prompt in prompts) prompt.commandSource],
        [
          CommandSource.mcp,
          null,
          null,
          CommandSource.skill,
          CommandSource.skill,
        ],
      );
    });

    test("a notice's live echo becomes a Sesori row with its detail and never lists as queued", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p1"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        projectId: "p1",
        isDedicated: true,
        createdAt: 10,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
      );
      await repository.sendPrompt(
        hold: null,
        origin: PluginPromptOrigin.user,
        sessionId: "s1",
        promptId: "notice",
        parts: const [DeliverablePromptPart.text(text: "Fixture notice")],
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
        mark: const PromptStampNotice(
          detail: SesoriNotice.harnessSet(pluginId: "fixture-plugin", harnessName: "Fixture"),
        ),
      );
      Message echo({required String promptId}) => Message.user(
        id: "m-$promptId",
        sessionID: "s1",
        agent: "build",
        time: const MessageTime(created: 1234, completed: null),
        promptId: promptId,
        invocation: null,
        handoff: null,
      );

      expect(
        repository.stampLiveMessage(message: echo(promptId: "notice")),
        const Message.assistant(
          id: "m-notice",
          sessionID: "s1",
          agent: null,
          modelID: null,
          providerID: null,
          sender: MessageSender.sesori,
          time: MessageTime(created: 1234, completed: null),
          notice: SesoriNotice.harnessSet(pluginId: "fixture-plugin", harnessName: "Fixture"),
        ),
      );
      expect(repository.stampLiveMessage(message: echo(promptId: "typed")), echo(promptId: "typed"));

      QueuedSessionPrompt queued({required String id}) => QueuedSessionPrompt(
        id: id,
        text: "Fixture prompt",
        command: null,
        commandSource: null,
        handoff: null,
        createdAt: 1,
      );
      expect(
        repository.stampQueuedPrompts(
          sessionId: "s1",
          prompts: [
            queued(id: "notice"),
            queued(id: "typed"),
          ],
        ),
        [queued(id: "typed")],
      );
    });

    test("sendPrompt stamps its handoff on the live echo unless the send was definitely refused", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p1"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        projectId: "p1",
        isDedicated: true,
        createdAt: 10,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
      );
      const sent = MessageHandoff.sent(targetSessionId: "target", targetTitle: "Target");
      Future<void> sendPrompt({required String promptId}) => repository.sendPrompt(
        hold: null,
        origin: PluginPromptOrigin.user,
        sessionId: "s1",
        promptId: promptId,
        parts: const [DeliverablePromptPart.text(text: "Fixture request")],
        variant: null,
        fastMode: false,
        agent: null,
        model: null,
        mark: const PromptStampHandoff(handoff: sent),
      );
      MessageHandoff? stampedHandoff({required String promptId}) => switch (repository.stampLiveMessage(
        message: Message.user(
          id: "m-$promptId",
          sessionID: "s1",
          agent: null,
          time: null,
          promptId: promptId,
          invocation: null,
          handoff: null,
        ),
      )) {
        MessageUser(:final handoff) => handoff,
        _ => fail("expected a user message"),
      };

      await sendPrompt(promptId: "accepted");
      final failures = <String, Object>{
        "refused": PluginApiException(endpoint: "prompt", statusCode: 409),
        "timed-out": PluginApiException(endpoint: "prompt", statusCode: 504),
      };
      for (final MapEntry(key: promptId, value: error) in failures.entries) {
        plugin.sendPromptError = error;
        await expectLater(sendPrompt(promptId: promptId), throwsA(same(error)));
      }

      expect(stampedHandoff(promptId: "accepted"), sent);
      expect(stampedHandoff(promptId: "refused"), isNull);
      expect(stampedHandoff(promptId: "timed-out"), sent);
      expect(stampedHandoff(promptId: "unrelated"), isNull);

      repository
        ..markHandoffNotSent(sessionId: "s1", promptId: "timed-out")
        ..markHandoffNotSent(sessionId: "s1", promptId: "refused");
      expect(
        stampedHandoff(promptId: "timed-out"),
        const MessageHandoff.notSent(targetSessionId: "target", targetTitle: "Target"),
      );
      expect(stampedHandoff(promptId: "refused"), isNull);
      expect(stampedHandoff(promptId: "accepted"), sent);

      // A request the harness stored without its echo is reported later with
      // no prompt id, and keeps the not-sent stamp by its message id.
      const notSent = MessageHandoffNotSent(targetSessionId: "target", targetTitle: "Target");
      repository.markRequestNotSent(sessionId: "s1", messageId: "unechoed", notSent: notSent);
      MessageHandoff? promptlessHandoff({required String messageId, MessageHandoff? handoff}) =>
          switch (repository.stampNotSentRequest(
            message: Message.user(
              id: messageId,
              sessionID: "s1",
              agent: null,
              time: null,
              promptId: null,
              invocation: null,
              handoff: handoff,
            ),
          )) {
            MessageUser(:final handoff) => handoff,
            _ => fail("expected a user message"),
          };
      expect(promptlessHandoff(messageId: "unechoed"), notSent);
      expect(promptlessHandoff(messageId: "other"), isNull);
      // An echo stamped sent before the stop marked it, delivered after.
      expect(promptlessHandoff(messageId: "unechoed", handoff: sent), notSent);

      // The queued prompt waiting for that echo carries the same stamp.
      QueuedSessionPrompt queued({required String id}) => QueuedSessionPrompt(
        id: id,
        text: "Fixture request",
        command: null,
        commandSource: null,
        handoff: null,
        createdAt: 1,
      );
      final stampedQueue = repository.stampQueuedPrompts(
        sessionId: "s1",
        prompts: [
          for (final id in ["accepted", "timed-out", "refused", "unrelated"]) queued(id: id),
        ],
      );
      expect(
        [for (final prompt in stampedQueue) prompt.handoff],
        [sent, const MessageHandoff.notSent(targetSessionId: "target", targetTitle: "Target"), null, null],
      );

      // A held request stays listed once the harness drops it from its queue,
      // and is not listed twice while the harness still has it.
      final held = queued(id: "held").copyWith(handoff: notSent);
      repository.holdRequest(sessionId: "s1", request: held);
      expect(repository.stampQueuedPrompts(sessionId: "s1", prompts: const []), [held]);
      expect(repository.stampQueuedPrompts(sessionId: "s2", prompts: const []), isEmpty);
      expect(repository.stampQueuedPrompts(sessionId: "s1", prompts: [held]), [held]);
      repository.releaseRequest(sessionId: "s1");
      expect(repository.stampQueuedPrompts(sessionId: "s1", prompts: const []), isEmpty);
    });

    test("getCatalogSession returns the stored project without scanning the plugin", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p-stored"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: plugin.id,
        sessionId: "s-target",
        backendSessionId: "s-target",
        projectId: "p-stored",
        isDedicated: true,
        createdAt: 1,
        worktreePath: "/tmp",
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
      );

      final result = await repository.getCatalogSession(sessionId: "s-target");

      expect(result?.projectID, equals("p-stored"));
      expect(plugin.getProjectsCallCount, isZero);
      expect(plugin.getSessionsCalls, isZero);
    });

    test("getCatalogSession keeps a missing binding missing without plugin discovery", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final result = await repository.getCatalogSession(sessionId: "s-target");

      expect(result, isNull);
      expect(plugin.getProjectsCallCount, isZero);
      expect(plugin.getSessionsCalls, isZero);
    });

    test("createSession commits under the reserved id with canonical facts and is immediately queryable", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      plugin.createSessionResult = const PluginSession(
        id: "backend-created",
        projectID: "plugin-project",
        directory: "/plugin/directory",
        parentID: null,
        title: "Backend title",
        time: PluginSessionTime(created: 10, updated: 20, archived: 30),
      );
      final committed = repository.bindingCommits.first.then((commit) async {
        final binding =
            await db.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "backend-created") ??
            fail("the created session binding is missing");
        return (commit: commit, session: await repository.getCatalogSession(sessionId: binding.sessionId));
      });
      const lastAgentModel = AgentModel(
        providerID: "provider",
        modelID: "model",
        variant: "high",
      );

      final created = await repository.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        reservedSessionId: "ses_reserved",
        fastMode: false,
        pluginId: plugin.id,
        projectId: "stable-project",
        directory: "/repo/.worktrees/blue-otter",
        parentSessionId: null,
        parts: const [DeliverablePromptPart.text(text: "Ship it")],
        userVisibleText: "Ship it",
        variant: null,
        agent: "agent",
        model: const PromptModel(providerID: "provider", modelID: "model"),
        isDedicated: true,
        worktreePath: "/repo/.worktrees/blue-otter",
        baseBranch: "main",
        baseCommit: "abc123",
        lastAgent: "agent",
        lastAgentModel: lastAgentModel,
        scheduledRun: null,
        completeInTransaction: null,
      );
      final publication = await committed;
      final row = await db.sessionDao.getSession(sessionId: created.id);
      final detail = await repository.getCatalogSession(sessionId: created.id);

      expect(created.id, "ses_reserved");
      expect(created.pluginId, plugin.id);
      expect(created.projectID, "stable-project");
      expect(created.directory, "/repo/.worktrees/blue-otter");
      expect(created.parentID, isNull);
      expect(created.title, "Backend title");
      expect(created.time, const SessionTime(created: 10, updated: 20, archived: null));
      expect(created.branchName, isNull);
      expect(created.hasWorktree, isTrue);
      expect(created.promptDefaults, const SessionPromptDefaults(agent: "agent", model: lastAgentModel));
      expect(row?.backendSessionId, "backend-created");
      expect(row?.branchName, isNull);
      expect(row?.baseBranch, "main");
      expect(row?.baseCommit, "abc123");
      expect(publication.commit.kind, SessionBindingCommitKind.sessionCreation);
      expect(publication.session, created);
      expect(detail, created);
    });

    test("createSession primes a derived parent directory and forwards its backend id", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final derivedPlugin = _FakeDerivedPlugin(launchDirectory: "/child", allSessions: const []);
      final repository = singlePluginSessionRepository(
        plugin: derivedPlugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.recordOpenedProject(
        projectId: "parent-project",
        path: "/parent",
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "stable-parent",
        backendSessionId: "backend-parent",
        projectId: "parent-project",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: derivedPlugin.id,
      );

      final created = await repository.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        reservedSessionId: "ses_reserved",
        fastMode: false,
        pluginId: derivedPlugin.id,
        projectId: "child-project",
        directory: "/child",
        parentSessionId: "stable-parent",
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        scheduledRun: null,
        completeInTransaction: null,
      );

      expect(
        derivedPlugin.primedDirectories,
        [(sessionId: "backend-parent", directory: "/parent")],
      );
      expect(derivedPlugin.lastCreateParentSessionId, "backend-parent");
      expect(created.parentID, "stable-parent");
      expect((await db.sessionDao.getSession(sessionId: created.id))?.parentSessionId, "stable-parent");
    });

    test("createSession keeps an already bound id over the reserved one, with bridge title precedence", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["stable-project"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "stable-session",
        backendSessionId: "created-session",
        projectId: "stable-project",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: plugin.id,
      );
      await db.sessionDao.setTitle(
        sessionId: "stable-session",
        title: "Bridge title",
        updatedAt: 2,
        projectionUpdatedAt: 2,
      );
      plugin.createSessionResult = const PluginSession(
        id: "created-session",
        projectID: "plugin-project",
        directory: "/plugin/directory",
        parentID: null,
        title: "Backend title",
        time: PluginSessionTime(created: 10, updated: 20, archived: null),
      );

      final created = await repository.createSession(
        accountId: null,
        origin: PluginPromptOrigin.user,
        reservedSessionId: "ses_reserved",
        fastMode: false,
        pluginId: plugin.id,
        projectId: "stable-project",
        directory: "/stable/project",
        parentSessionId: null,
        parts: const [],
        userVisibleText: null,
        variant: null,
        agent: null,
        model: null,
        isDedicated: false,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        scheduledRun: null,
        completeInTransaction: null,
      );

      expect(created.id, "stable-session");
      expect(await db.sessionDao.getSession(sessionId: "ses_reserved"), isNull);
      expect(created.title, "Bridge title");
      expect((await db.sessionDao.getSession(sessionId: "stable-session"))?.catalogTitle, "Backend title");
      expect(await repository.getCatalogSession(sessionId: "stable-session"), created);
    });

    test("createSession passes variant directly to plugin", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final cases = <SessionVariant?>[const SessionVariant(id: "low"), const SessionVariant(id: "xhigh"), null];
      final commitsFuture = repository.bindingCommits.take(cases.length).toList();

      for (final variant in cases) {
        await repository.createSession(
          accountId: null,
          origin: PluginPromptOrigin.user,
          reservedSessionId: await repository.reserveSessionId(),
          fastMode: false,
          pluginId: plugin.id,
          projectId: "/repo",
          directory: "/repo",
          parentSessionId: null,
          parts: const [DeliverablePromptPart.text(text: "Ship it")],
          userVisibleText: "Ship it",
          variant: variant,
          agent: null,
          model: null,
          isDedicated: false,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          scheduledRun: null,
          completeInTransaction: null,
        );

        expect(plugin.lastCreateSessionVariant, equals(variant?.id));
      }
      final commits = await commitsFuture;
      expect(commits.map((commit) => commit.kind), everyElement(SessionBindingCommitKind.sessionCreation));
      expect(commits.map((commit) => commit.projectId), everyElement("/repo"));
      expect(commits.map((commit) => commit.generation), everyElement(1));
    });

    test("createSession rejects a plugin mismatch before plugin I/O", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await expectLater(
        repository.createSession(
          accountId: null,
          origin: PluginPromptOrigin.user,
          reservedSessionId: "ses_reserved",
          fastMode: false,
          pluginId: "other-plugin",
          projectId: "/repo",
          directory: "/repo",
          parentSessionId: null,
          parts: const [],
          userVisibleText: null,
          variant: null,
          agent: null,
          model: null,
          isDedicated: false,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          scheduledRun: null,
          completeInTransaction: null,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 503)),
      );
      expect(plugin.lastCreateSessionDirectory, isNull);
    });

    group("moved project (stable id, new live path)", () {
      test("getSessionsForProject reads stored bindings without plugin enumeration", () async {
        final db = createTestDatabase();
        addTearDown(db.close);
        await db.projectsDao.recordOpenedProject(
          projectId: "/projects/a",
          path: "/moved/a",
          displayName: null,
          createdAt: 1,
          updatedAt: 1,
        );
        plugin.sessionsByWorktree = {
          "/moved/a": const [
            PluginSession(
              id: "backend-live",
              // The plugin can only echo the directory it was asked about —
              // it has no notion of the bridge's stable identifier.
              projectID: "/moved/a",
              directory: "/moved/a",
              parentID: null,
              title: "Session",
              time: null,
            ),
          ],
        };

        final repository = singlePluginSessionRepository(
          plugin: plugin,
          sessionDao: db.sessionDao,
          projectsDao: db.projectsDao,
          unseenCalculator: const SessionUnseenCalculator(),
        );
        await insertTestSession(
          db: db,
          sessionId: "stable-live",
          backendSessionId: "backend-live",
          pluginId: plugin.id,
          projectId: "/projects/a",
          isDedicated: false,
          createdAt: 1,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          agent: null,
          agentModel: null,
        );

        final sessions = await repository.getSessionsForProject(
          projectId: "/projects/a",
          start: null,
          limit: null,
        );
        final binding = await db.sessionDao.getSession(sessionId: "stable-live");

        expect(plugin.lastGetSessionsWorktree, isNull);
        expect(sessions.single.id, equals("stable-live"));
        expect(sessions.single.pluginId, equals(plugin.id));
        expect(sessions.single.projectID, equals("/projects/a"));
        expect(binding?.backendSessionId, equals("backend-live"));
        expect(binding?.directory, equals("/moved/a"));
      });

      test("getCommands resolves the project id to the live directory", () async {
        final db = createTestDatabase();
        addTearDown(db.close);
        await db.projectsDao.recordOpenedProject(
          projectId: "/projects/a",
          path: "/moved/a",
          displayName: null,
          createdAt: 1,
          updatedAt: 1,
        );

        final repository = singlePluginSessionRepository(
          plugin: plugin,
          sessionDao: db.sessionDao,
          projectsDao: db.projectsDao,
          unseenCalculator: const SessionUnseenCalculator(),
        );

        await repository.getCommands(projectId: "/projects/a", pluginId: plugin.id);
        expect(plugin.lastGetCommandsProjectId, equals("/moved/a"));

        // Null/blank keeps the plugin's own fallback untouched.
        await repository.getCommands(projectId: "  ", pluginId: plugin.id);
        expect(plugin.lastGetCommandsProjectId, isNull);
      });

      test("getProjectPath returns the stored live directory without probing the plugin", () async {
        final db = createTestDatabase();
        addTearDown(db.close);
        await db.projectsDao.recordOpenedProject(
          projectId: "/projects/a",
          path: "/moved/a",
          displayName: null,
          createdAt: 1,
          updatedAt: 1,
        );

        final repository = singlePluginSessionRepository(
          plugin: plugin,
          sessionDao: db.sessionDao,
          projectsDao: db.projectsDao,
          unseenCalculator: const SessionUnseenCalculator(),
        );

        final path = await repository.getProjectPath(projectId: "/projects/a");

        expect(path, equals("/moved/a"));
        expect(plugin.lastGetCurrentProjectProjectId, isNull);
      });

      test("resolveProjectDirectory rejects an unknown project id", () async {
        final db = createTestDatabase();
        addTearDown(db.close);

        final repository = singlePluginSessionRepository(
          plugin: plugin,
          sessionDao: db.sessionDao,
          projectsDao: db.projectsDao,
          unseenCalculator: const SessionUnseenCalculator(),
        );

        await expectLater(
          () => repository.resolveProjectDirectory(projectId: "/projects/a"),
          throwsA(isA<ProjectNotFoundException>()),
        );
      });
    });

    test("sendPrompt and sendCommand pass variant directly to plugin", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await insertTestSession(
        db: db,
        sessionId: "stable-s1",
        backendSessionId: "backend-s1",
        pluginId: plugin.id,
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );

      final cases = <SessionVariant?>[const SessionVariant(id: "low"), const SessionVariant(id: "xhigh"), null];

      for (final variant in cases) {
        await repository.sendPrompt(
          hold: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "stable-s1",
          parts: const [DeliverablePromptPart.text(text: "Prompt")],
          variant: variant,
          agent: null,
          model: null,
          mark: null,
        );
        expect(plugin.lastSendPromptVariant, equals(variant?.id));
        expect(plugin.lastSendPromptSessionId, equals("backend-s1"));

        await repository.sendCommand(
          hold: null,
          origin: PluginPromptOrigin.user,
          commandSource: null,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "stable-s1",
          command: "review",
          arguments: "Prompt",
          userVisibleArguments: "Prompt",
          variant: variant,
          agent: null,
          model: null,
        );
        expect(plugin.lastSendCommandVariant, equals(variant?.id));
        expect(plugin.lastSendCommandSessionId, equals("backend-s1"));
      }
    });

    test("session operations reject missing and mismatched bindings before plugin I/O", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await expectLater(
        repository.sendPrompt(
          hold: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "missing",
          parts: const [],
          variant: null,
          agent: null,
          model: null,
          mark: null,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 404)),
      );
      await insertTestSession(
        db: db,
        sessionId: "wrong-plugin",
        backendSessionId: "backend-wrong-plugin",
        pluginId: "other-plugin",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await expectLater(
        repository.sendPrompt(
          hold: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "wrong-plugin",
          parts: const [],
          variant: null,
          agent: null,
          model: null,
          mark: null,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 503)),
      );
      expect(plugin.lastSendPromptSessionId, isNull);
    });

    test("history defaults preserve stored fast mode and fall back when history has no selection", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await insertTestSession(
        db: db,
        sessionId: "stable-s1",
        backendSessionId: "backend-s1",
        pluginId: plugin.id,
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      const storedModel = AgentModel(providerID: "provider", modelID: "stored-model", variant: "high");
      await repository.updateRequestedPromptDefaults(
        sessionId: "stable-s1",
        agent: "stored-agent",
        agentModel: storedModel,
        fastMode: true,
      );
      expect(
        (await repository.getSessionMessages(sessionId: "stable-s1")).promptDefaults,
        const SessionPromptDefaults(agent: "stored-agent", model: storedModel, fastMode: true),
      );
      plugin.messagesResult = const [
        PluginMessageWithParts(
          info: PluginMessageAssistant(
            id: "message-1",
            sessionID: "backend-s1",
            agent: "native-agent",
            modelID: "native-model",
            providerID: "provider",
            variant: "low",
            sender: PluginMessageSender.agent,
            time: null,
          ),
          parts: [],
        ),
      ];
      expect(
        (await repository.getSessionMessages(sessionId: "stable-s1")).promptDefaults,
        const SessionPromptDefaults(
          agent: "native-agent",
          model: AgentModel(providerID: "provider", modelID: "native-model", variant: "low"),
          fastMode: true,
        ),
      );
    });

    test("messages and statuses map backend identities back to stable session ids", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await insertTestSession(
        db: db,
        sessionId: "stable-s1",
        backendSessionId: "backend-s1",
        pluginId: plugin.id,
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      plugin.messagesResult = const [
        PluginMessageWithParts(
          info: PluginMessageUser(
            promptId: null,
            invocation: null,
            id: "message-1",
            sessionID: "backend-s1",
            agent: null,
            time: null,
          ),
          parts: [
            PluginMessagePart.text(
              id: "part-1",
              sessionID: "backend-s1",
              messageID: "message-1",
              text: "hello",
            ),
          ],
        ),
      ];
      plugin.sessionStatusesResult = const {
        "backend-s1": PluginSessionStatus.busy(),
        "unknown-backend": PluginSessionStatus.idle(),
      };

      final messages = await repository.getSessionMessages(sessionId: "stable-s1");
      final statuses = await repository.getSessionStatuses();

      expect(plugin.lastGetMessagesSessionId, equals("backend-s1"));
      expect(messages.messages.single.info.sessionID, equals("stable-s1"));
      expect(messages.messages.single.parts.single.sessionID, equals("stable-s1"));
      expect(statuses.statuses, equals({"stable-s1": const SessionStatus.busy(since: null)}));
    });

    group("busy time", () {
      const busy = SessionStatus.busy(since: null);
      const retry = SessionStatus.retry(attempt: 1, message: "overloaded", next: 9, since: null);
      late AppDatabase db;
      late SessionRepository repository;

      setUp(() {
        db = createTestDatabase();
        addTearDown(db.close);
        repository = singlePluginSessionRepository(
          plugin: plugin,
          sessionDao: db.sessionDao,
          projectsDao: db.projectsDao,
          unseenCalculator: const SessionUnseenCalculator(),
        );
      });

      SessionStatus stampAt({required int now, required SessionStatus status}) => withClock(
        Clock.fixed(DateTime.fromMillisecondsSinceEpoch(now)),
        () => repository.stampLiveStatus(sessionId: "s1", status: status),
      );

      Future<void> insertSessions({required List<String> ids}) async {
        for (final id in ids) {
          await insertTestSession(
            db: db,
            sessionId: id,
            backendSessionId: "backend-$id",
            pluginId: plugin.id,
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
      }

      test("starts when a session seen idle goes busy, and holds through the run", () {
        expect(stampAt(now: 100, status: const SessionStatus.idle()), const SessionStatus.idle());

        expect(stampAt(now: 200, status: busy), const SessionStatus.busy(since: 200));
        expect(stampAt(now: 300, status: busy), const SessionStatus.busy(since: 200));
        expect(
          stampAt(now: 400, status: retry),
          const SessionStatus.retry(attempt: 1, message: "overloaded", next: 9, since: 200),
        );

        stampAt(now: 500, status: const SessionStatus.idle());
        expect(stampAt(now: 600, status: busy), const SessionStatus.busy(since: 600));
      });

      test("stays unknown for a session first seen busy", () {
        expect(stampAt(now: 100, status: busy), busy);
        expect(stampAt(now: 200, status: retry), retry);
      });

      test("starts after an idle event as after an idle status", () {
        repository.markSessionIdle(sessionId: "s1");

        expect(stampAt(now: 200, status: busy), const SessionStatus.busy(since: 200));
      });

      test("snapshots carry a tracked start and never invent one", () async {
        await insertSessions(ids: ["s1", "s2", "s3"]);
        repository.markSessionIdle(sessionId: "s1");
        stampAt(now: 200, status: busy);
        repository.markSessionIdle(sessionId: "s3");
        plugin.sessionStatusesResult = const {
          "backend-s1": PluginSessionStatus.retry(attempt: 1, message: "overloaded", next: 9),
          "backend-s2": PluginSessionStatus.busy(),
          "backend-s3": PluginSessionStatus.busy(),
        };

        final statuses = await withClock(
          Clock.fixed(DateTime.fromMillisecondsSinceEpoch(300)),
          repository.getSessionStatuses,
        );

        expect(statuses.statuses, {
          "s1": const SessionStatus.retry(attempt: 1, message: "overloaded", next: 9, since: 200),
          "s2": busy,
          "s3": busy,
        });
      });

      test("a snapshot idle times the next live busy without replacing a live start", () async {
        await insertSessions(ids: ["s1", "s2"]);
        repository.markSessionIdle(sessionId: "s2");
        withClock(
          Clock.fixed(DateTime.fromMillisecondsSinceEpoch(100)),
          () => repository.stampLiveStatus(sessionId: "s2", status: busy),
        );
        plugin.sessionStatusesResult = const {
          "backend-s1": PluginSessionStatus.idle(),
          "backend-s2": PluginSessionStatus.idle(),
        };

        await repository.getSessionStatuses();

        expect(stampAt(now: 200, status: busy), const SessionStatus.busy(since: 200));
        expect(
          repository.stampLiveStatus(sessionId: "s2", status: busy),
          const SessionStatus.busy(since: 100),
        );
      });
    });

    test("replayed subtask child references map to stable ids, and unbound ones to null", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      for (final (sessionId, backendSessionId) in [("stable-s1", "backend-s1"), ("stable-child", "backend-child")]) {
        await insertTestSession(
          db: db,
          sessionId: sessionId,
          backendSessionId: backendSessionId,
          pluginId: plugin.id,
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
      plugin.messagesResult = const [
        PluginMessageWithParts(
          info: PluginMessageAssistant(
            id: "message-1",
            sessionID: "backend-s1",
            agent: null,
            modelID: null,
            providerID: null,
            variant: null,
            sender: PluginMessageSender.agent,
            time: null,
          ),
          parts: [
            PluginMessagePart.subtask(
              id: "part-bound",
              sessionID: "backend-s1",
              messageID: "message-1",
              prompt: "explore",
              description: "Explore",
              agent: "explore",
              taskState: null,
              childSessionID: "backend-child",
            ),
            PluginMessagePart.subtask(
              id: "part-unbound",
              sessionID: "backend-s1",
              messageID: "message-1",
              prompt: "review",
              description: "Review",
              agent: "explore",
              taskState: null,
              childSessionID: "backend-unpublished",
            ),
          ],
        ),
      ];

      final parts = (await repository.getSessionMessages(sessionId: "stable-s1")).messages.single.parts;

      expect((parts.first as MessagePartSubtask).childSessionID, equals("stable-child"));
      expect((parts.last as MessagePartSubtask).childSessionID, isNull);
      expect((parts.last as MessagePartSubtask).description, equals("Review"));
    });

    test("session statuses report eligible inactive plugins as unavailable", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
        eligiblePluginIds: {plugin.id, "setup-blocked"},
      );

      final statuses = await repository.getSessionStatuses();

      expect(statuses.unavailablePluginIds, ["setup-blocked"]);
    });

    test("abort forwards one recursive backend descendant snapshot and acknowledgment", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const projectId = "abort-project";
      await db.projectsDao.insertProjectsIfMissing(projectIds: [projectId]);
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "root",
        backendSessionId: "backend-root",
        projectId: projectId,
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: plugin.id,
      );
      for (final child in const [
        (id: "child", backendId: "backend-child", parentId: "root"),
        (id: "grandchild", backendId: "backend-grandchild", parentId: "child"),
      ]) {
        await db.sessionDao.insertObservedChild(
          sessionId: child.id,
          backendSessionId: child.backendId,
          projectId: projectId,
          parentSessionId: child.parentId,
          directory: projectId,
          catalogTitle: null,
          archivedAt: null,
          createdAt: 1,
          updatedAt: 1,
          projectionUpdatedAt: 1,
          pluginId: plugin.id,
        );
      }
      plugin.abortResult = const PluginAbortAccepted(workKept: true, subAgentsHandled: true);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final result = await repository.abortSession(
        sessionId: "root",
        subAgents: SessionAbortSubAgentPolicy.stop,
        subAgentsResumable: false,
        useAtomicStop: true,
      );

      expect(plugin.lastAbortSessionId, "backend-root");
      expect(plugin.lastAbortUseAtomicStop, isTrue);
      expect(plugin.lastAbortKnownSubAgentSessionIds, {"backend-child", "backend-grandchild"});
      expect(
        result,
        isA<SessionAborted>()
            .having((result) => result.workKept, "kept", true)
            .having((result) => result.subAgentsHandled, "handled", true),
      );

      plugin.abortResult = const PluginAbortNotPerformed(
        reason: PluginAbortRefusalReason.subAgentStopUnsupported,
      );
      final refusalResult = await repository.abortSession(
        sessionId: "root",
        subAgents: SessionAbortSubAgentPolicy.confirm,
        subAgentsResumable: false,
        useAtomicStop: true,
      );
      expect(
        (refusalResult as SessionAbortNotPerformed).refusal,
        const SessionAbortNotPerformedRefusal(
          reason: SessionAbortRefusalReason.subAgentStopUnsupported,
        ),
      );
    });

    test("unknown sessions reject message and abort operations", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await expectLater(
        repository.getSessionMessages(sessionId: "unknown"),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );
      await expectLater(
        repository.abortSession(
          sessionId: "unknown",
          subAgents: SessionAbortSubAgentPolicy.stop,
          subAgentsResumable: false,
          useAtomicStop: false,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );
      expect(plugin.lastGetMessagesSessionId, isNull);
      expect(plugin.lastAbortSessionId, isNull);
    });

    test("getProjectActivitySummaries hydrates an active root without a catalog binding", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const directory = "/projects/active";
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: directory,
            activeSessions: [
              PluginActiveSession(id: "backend-root", awaitingInput: true),
            ],
          ),
        ]
        ..sessionsByWorktree = const {
          directory: [
            PluginSession(
              id: "backend-root",
              projectID: directory,
              directory: directory,
              parentID: null,
              title: "Active root",
              time: PluginSessionTime(created: 1, updated: 2, archived: null),
            ),
          ],
        };
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final bindingCommit = repository.bindingCommits.first;
      final summaries = await repository.getProjectActivitySummaries();
      final commit = await bindingCommit;

      final active = summaries.single.activeSessions.single;
      expect(active.id, matches(RegExp(r"^ses_[0-9a-f]{32}$")));
      expect(active.awaitingInput, isTrue);
      expect(plugin.lastGetCurrentProjectProjectId, directory);
      expect(plugin.lastGetSessionsWorktree, directory);
      expect(commit.pluginId, plugin.id);
      expect(commit.projectId, directory);
      expect(commit.backendSessionIds, ["backend-root"]);
      expect(commit.kind, SessionBindingCommitKind.catalogSync);
      expect(commit.generation, 1);
      expect((await db.projectsDao.getProject(projectId: directory))?.hidden, isFalse);
      expect([for (final project in await db.projectsDao.getCatalogProjects()) project.projectId], [directory]);
      expect(
        (await db.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "backend-root",
        ))?.sessionId,
        active.id,
      );
    });

    test("getSessionQuietness reads live activity first, then the session's readiness", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["/repo"]);
      for (final id in ["a", "b", "c"]) {
        await db.sessionDao.insertSession(
          fastMode: false,
          sessionId: "ses_$id",
          backendSessionId: "backend-$id",
          projectId: "/repo",
          isDedicated: false,
          createdAt: 1,
          worktreePath: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          pluginId: plugin.id,
        );
      }
      plugin.activitySummaries = const [
        PluginProjectActivitySummary(
          id: "/repo",
          activeSessions: [
            PluginActiveSession(id: "backend-a", awaitingInput: true),
            PluginActiveSession(id: "backend-b", awaitingInput: false),
          ],
        ),
      ];
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      Future<SessionQuietness> quietness(String sessionId) => repository.getSessionQuietness(sessionId: sessionId);

      expect(await quietness("ses_a"), SessionQuietness.awaitingUser);
      expect(await quietness("ses_b"), SessionQuietness.working);
      expect(await quietness("ses_c"), SessionQuietness.quiet);
      plugin.readiness = PluginSessionReadiness.queued;
      expect(await quietness("ses_c"), SessionQuietness.working);
      plugin.readiness = PluginSessionReadiness.awaitingInput;
      expect(await quietness("ses_c"), SessionQuietness.awaitingUser);
      plugin.readiness = PluginSessionReadiness.unknown;
      expect(await quietness("ses_c"), SessionQuietness.unknown);
      expect(await quietness("ses_gone"), SessionQuietness.unknown);
    });

    test("active-root hydration binds a scratch-folder root to No project and inserts no project", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const folder = "/scratch/2026-10-25-abc";
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: folder,
            activeSessions: [PluginActiveSession(id: "scratch-root", awaitingInput: true)],
          ),
        ]
        ..sessionsByWorktree = const {
          folder: [
            PluginSession(
              id: "scratch-root",
              projectID: folder,
              directory: folder,
              parentID: null,
              title: "Scratch root",
              time: PluginSessionTime(created: 1, updated: 2, archived: null),
            ),
          ],
        };
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      // Without the No project row the root stays unbound.
      expect(await repository.getProjectActivitySummaries(), isEmpty);
      expect(await db.projectsDao.getAllProjects(), isEmpty);
      expect(await db.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "scratch-root"), isNull);

      await db.projectsDao.insertProjectIfMissing(
        projectId: "/scratch",
        path: "/scratch",
        hidden: false,
        displayName: "No project",
      );
      final summaries = await repository.getProjectActivitySummaries();

      expect(summaries.single.id, "/scratch");
      final row = await db.sessionDao.getSessionByBinding(pluginId: plugin.id, backendSessionId: "scratch-root");
      expect(row?.projectId, "/scratch");
      expect(row?.directory, folder);
      expect((await db.projectsDao.getAllProjects()).map((project) => project.projectId), ["/scratch"]);
    });

    test("active-root hydration is not persisted after generation replacement", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const directory = "/projects/stale";
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: directory,
            activeSessions: [PluginActiveSession(id: "stale-root", awaitingInput: true)],
          ),
        ]
        ..sessionsByWorktree = const {
          directory: [
            PluginSession(
              id: "stale-root",
              projectID: directory,
              directory: directory,
              parentID: null,
              title: "Stale root",
              time: PluginSessionTime(created: 1, updated: 2, archived: null),
            ),
          ],
        };
      final runtime = _GenerationReplacingRuntime(plugin: plugin);
      final repository = SessionRepository(
        runtime: runtime,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        acceptedPromptsDao: AcceptedPromptsDao(database: db),
        unseenCalculator: const SessionUnseenCalculator(),
        projectCatalogIdentityCalculator: ProjectCatalogIdentityCalculator(
          scratchRoot: "/scratch",
          scratchRootRealPath: "/scratch",
          pathContext: p.context,
        ),
        aggregateSourceDeadline: const Duration(seconds: 5),
      );

      final summaries = repository.getProjectActivitySummaries();
      await runtime.observationCollected.future;
      runtime.replaceGeneration();

      expect(await summaries, isEmpty);
      expect(await db.projectsDao.getAllProjects(), isEmpty);
      expect(
        await db.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "stale-root",
        ),
        isNull,
      );
    });

    test("active native-root hydration reuses the normalized-path catalog row", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const directory = "/projects/shared";
      const nativeProjectId = "native-project-id";
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: directory,
            activeSessions: [PluginActiveSession(id: "backend-root", awaitingInput: true)],
          ),
        ]
        ..projectsByDirectory = const {
          directory: PluginProject(id: nativeProjectId, directory: "$directory/."),
        }
        ..sessionsByWorktree = const {
          "$directory/.": [
            PluginSession(
              id: "backend-root",
              projectID: nativeProjectId,
              directory: "$directory/.",
              parentID: null,
              title: "Active root",
              time: PluginSessionTime(created: 1, updated: 2, archived: null),
            ),
          ],
        };
      await db.projectsDao.recordOpenedProject(
        projectId: directory,
        path: directory,
        displayName: null,
        createdAt: 1,
        updatedAt: 1,
      );
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final summaries = await repository.getProjectActivitySummaries();

      expect(summaries.single.id, directory);
      expect(
        (await db.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "backend-root",
        ))?.projectId,
        directory,
      );
      expect((await db.projectsDao.getAllProjects()).map((project) => project.projectId), [directory]);
    });

    test("active native-root hydration atomically rechecks identity against catalog import", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const directory = "/projects/racing-shared";
      const normalizedAlias = "$directory/.";
      const nativeProjectId = "native-project-id";
      const importedProjectId = "catalog-project-id";
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: directory,
            activeSessions: [PluginActiveSession(id: "backend-root-one", awaitingInput: true)],
          ),
          PluginProjectActivitySummary(
            id: normalizedAlias,
            activeSessions: [PluginActiveSession(id: "backend-root-two", awaitingInput: false)],
          ),
        ]
        ..projectsByDirectory = const {
          directory: PluginProject(id: nativeProjectId, directory: normalizedAlias),
          normalizedAlias: PluginProject(id: nativeProjectId, directory: normalizedAlias),
        }
        ..sessionsByWorktree = const {
          normalizedAlias: [
            PluginSession(
              id: "backend-root-one",
              projectID: nativeProjectId,
              directory: normalizedAlias,
              parentID: null,
              title: "Active root one",
              time: PluginSessionTime(created: 1, updated: 2, archived: null),
            ),
            PluginSession(
              id: "backend-root-two",
              projectID: nativeProjectId,
              directory: normalizedAlias,
              parentID: null,
              title: "Active root two",
              time: PluginSessionTime(created: 3, updated: 4, archived: null),
            ),
          ],
        };
      final projectsDao = _BlockingSnapshotProjectsDao(database: db);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final hydration = repository.getProjectActivitySummaries();
      await projectsDao.snapshotTaken.future;
      await db.projectsDao.recordOpenedProject(
        projectId: importedProjectId,
        path: directory,
        displayName: null,
        createdAt: 1,
        updatedAt: 2,
      );
      projectsDao.releaseSnapshot.complete();

      final summaries = await hydration;
      final projects = await db.projectsDao.getAllProjects();
      final bindings = await db.sessionDao.getSessionsByBackendIds(
        pluginId: plugin.id,
        backendSessionIds: const ["backend-root-one", "backend-root-two"],
      );

      expect(projects.map((project) => project.projectId), [importedProjectId]);
      expect(summaries.single.id, importedProjectId);
      expect(summaries.single.activeSessions, hasLength(2));
      expect(bindings.keys, {"backend-root-one", "backend-root-two"});
      expect(bindings.values.map((binding) => binding.projectId), everyElement(importedProjectId));
      expect(plugin.getSessionsCalls, 1, reason: "normalized summaries must hydrate their shared project once");
    });

    test("active native-root hydration retries an alias after session collection fails", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const directory = "/projects/retry";
      const alias = "$directory/.";
      const nativeProjectId = "native-project-id";
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: directory,
            activeSessions: [PluginActiveSession(id: "backend-root", awaitingInput: true)],
          ),
          PluginProjectActivitySummary(
            id: alias,
            activeSessions: [PluginActiveSession(id: "backend-root", awaitingInput: true)],
          ),
        ]
        ..projectsByDirectory = const {
          directory: PluginProject(id: nativeProjectId, directory: alias),
          alias: PluginProject(id: nativeProjectId, directory: alias),
        }
        ..getSessionsFailuresRemaining = 1
        ..sessionsByWorktree = const {
          alias: [
            PluginSession(
              id: "backend-root",
              projectID: nativeProjectId,
              directory: alias,
              parentID: null,
              title: "Recovered root",
              time: PluginSessionTime(created: 1, updated: 2, archived: null),
            ),
          ],
        };
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final summaries = await repository.getProjectActivitySummaries();

      expect(plugin.getSessionsCalls, 2);
      expect(
        summaries.expand((summary) => summary.activeSessions).map((session) => session.id),
        isNotEmpty,
      );
      expect(
        summaries.expand((summary) => summary.activeSessions).map((session) => session.id),
        everyElement(matches(RegExp(r"^ses_[0-9a-f]{32}$"))),
      );
      expect(
        await db.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "backend-root",
        ),
        isNotNull,
      );
    });

    test("getProjectActivitySummaries isolates a failed active-root hydration", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      const failedDirectory = "/projects/failed";
      const healthyDirectory = "/projects/healthy";
      plugin
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: failedDirectory,
            activeSessions: [PluginActiveSession(id: "failed-root", awaitingInput: true)],
          ),
          PluginProjectActivitySummary(
            id: healthyDirectory,
            activeSessions: [PluginActiveSession(id: "healthy-root", awaitingInput: true)],
          ),
        ]
        ..failingProjectIds = {failedDirectory}
        ..sessionsByWorktree = const {
          healthyDirectory: [
            PluginSession(
              id: "healthy-root",
              projectID: healthyDirectory,
              directory: healthyDirectory,
              parentID: null,
              title: "Healthy root",
              time: PluginSessionTime(created: 1, updated: 2, archived: null),
            ),
          ],
        };
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final summaries = await repository.getProjectActivitySummaries();

      expect(summaries.map((summary) => summary.id), isNot(contains(failedDirectory)));
      final healthy = summaries.singleWhere((summary) => summary.id == healthyDirectory).activeSessions.single;
      expect(healthy.id, matches(RegExp(r"^ses_[0-9a-f]{32}$")));
      expect(healthy.awaitingInput, isTrue);
    });
  });

  group("SessionRepository (bridge-derived)", () {
    PluginSession pluginSession(String directory, {required String id}) => PluginSession(
      id: id,
      projectID: directory,
      directory: directory,
      parentID: null,
      title: null,
      time: const PluginSessionTime(created: 1, updated: 1, archived: null),
    );

    Future<void> recordWorktreeSession(
      AppDatabase db, {
      required String parent,
      required String worktree,
      required String sessionId,
    }) async {
      // Mirror what SessionCreationService persists: the session's owning
      // project plus the worktree the bridge created for it.
      await db.projectsDao.insertProjectsIfMissing(projectIds: [parent]);
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: sessionId,
        backendSessionId: sessionId,
        projectId: parent,
        isDedicated: true,
        createdAt: 1,
        worktreePath: worktree,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: "codex",
      );
    }

    test("getSessionsForProject lists the durable worktree session under its parent project", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const parent = "/tmp/proj/alpha";
      const worktree = "/tmp/proj/alpha/.worktrees/session-001";
      final plugin = _FakeDerivedPlugin(
        launchDirectory: parent,
        allSessions: [
          pluginSession(parent, id: "s1"),
          pluginSession(worktree, id: "w1"),
        ],
      );
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await recordWorktreeSession(db, parent: parent, worktree: worktree, sessionId: "w1");

      final sessions = await repository.getSessionsForProject(
        projectId: parent,
        start: null,
        limit: null,
      );

      expect(sessions.map((s) => s.id).toSet(), {"w1"});
      // Catalog mapping already uses the stored parent attribution while the
      // session directory remains its real worktree cwd.
      final worktreeSession = sessions.singleWhere((s) => s.id == "w1");
      expect(worktreeSession.projectID, parent);
      expect(worktreeSession.directory, worktree);
      expect(plugin.receivedKnownDirectories, isNull);
    });

    test("getCatalogSession resolves a recorded worktree session to its stored parent", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const parent = "/tmp/proj/alpha";
      const worktree = "/tmp/proj/alpha/.worktrees/session-001";
      // The bridge recorded a1 under its parent project at creation; the stored
      // row is authoritative even though the plugin reports the session under
      // its worktree cwd.
      final plugin = _FakeDerivedPlugin(
        launchDirectory: parent,
        allSessions: [pluginSession(worktree, id: "a1")],
      );
      final repository = singlePluginSessionRepository(
        unseenCalculator: const SessionUnseenCalculator(),
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
      );
      await recordWorktreeSession(db, parent: parent, worktree: worktree, sessionId: "a1");

      final result = await repository.getCatalogSession(sessionId: "a1");

      expect(result?.projectID, equals(parent));
    });

    test("getCatalogSession keeps a rowless derived session missing", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const directory = "/tmp/proj/beta";
      final plugin = _FakeDerivedPlugin(
        launchDirectory: "/tmp/proj/alpha",
        allSessions: [pluginSession(directory, id: "b1")],
      );
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      final result = await repository.getCatalogSession(sessionId: "b1");

      expect(result, isNull);
      expect(plugin.listAllSessionsCalls, isZero);
    });

    test("sendPrompt/sendCommand/getSessionMessages prime a derived plugin with the stored directory", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const parent = "/tmp/proj/alpha";
      const worktree = "/tmp/proj/alpha/.worktrees/session-001";
      final plugin = _FakeDerivedPlugin(launchDirectory: parent, allSessions: const []);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      // One dedicated-worktree session and one plain in-project session.
      await recordWorktreeSession(db, parent: parent, worktree: worktree, sessionId: "w1");
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "p1",
        backendSessionId: "p1",
        projectId: parent,
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: "codex",
      );

      // The worktree session primes with its worktree path...
      await repository.sendPrompt(
        hold: null,
        origin: PluginPromptOrigin.user,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "w1",
        parts: const [],
        variant: null,
        agent: null,
        model: null,
        mark: null,
      );
      expect(plugin.primedDirectories.last, (sessionId: "w1", directory: worktree));

      // ...a plain session primes with the owning project directory...
      await repository.getSessionMessages(sessionId: "p1");
      expect(plugin.primedDirectories.last, (sessionId: "p1", directory: parent));

      await repository.sendCommand(
        hold: null,
        origin: PluginPromptOrigin.user,
        commandSource: null,
        fastMode: false,
        promptId: "prompt-1",
        sessionId: "w1",
        command: "review",
        arguments: "",
        userVisibleArguments: null,
        variant: null,
        agent: null,
        model: null,
      );
      expect(plugin.primedDirectories.last, (sessionId: "w1", directory: worktree));

      // A rowless session is rejected before plugin access.
      final primesBefore = plugin.primedDirectories.length;
      final sendsBefore = plugin.sendPromptCalls;
      await expectLater(
        repository.sendPrompt(
          hold: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "ghost",
          parts: const [],
          variant: null,
          agent: null,
          model: null,
          mark: null,
        ),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 404)),
      );
      expect(plugin.primedDirectories.length, primesBefore);
      expect(plugin.sendPromptCalls, sendsBefore);
    });

    test("getProjectActivitySummaries maps stored sessions and drops rowless activity", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const parent = "/tmp/proj/alpha";
      const worktree = "/tmp/proj/alpha/.worktrees/session-001";
      final plugin = _FakeDerivedPlugin(launchDirectory: parent, allSessions: const []);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await recordWorktreeSession(db, parent: parent, worktree: worktree, sessionId: "w1");
      await db.sessionDao.setUserMessageAt(sessionId: "w1", userMessageAt: 7);
      // The plugin groups the active worktree session under its own cwd (the
      // worktree) — exactly what the ACP plugin reports — plus a rowless
      // session under its own directory.
      plugin.activitySummaries = const [
        PluginProjectActivitySummary(
          id: worktree,
          activeSessions: [
            PluginActiveSession(
              id: "w1",
              mainAgentRunning: true,
              awaitingInput: false,
              isRetrying: false,
              childSessionIds: [],
            ),
          ],
        ),
        PluginProjectActivitySummary(
          id: "/tmp/proj/beta",
          activeSessions: [
            PluginActiveSession(
              id: "b1",
              mainAgentRunning: false,
              awaitingInput: true,
              isRetrying: false,
              childSessionIds: [],
            ),
          ],
        ),
      ];

      final summaries = await repository.getProjectActivitySummaries();

      // The worktree session's badge lands on the stored parent project — the
      // id the phone's project list actually shows.
      final byId = {for (final s in summaries) s.id: s};
      expect(byId.keys, [parent]);
      expect(byId.keys, isNot(contains(worktree)));
      expect(byId[parent]?.activeSessions.single.id, "w1");
      expect(byId[parent]?.activeSessions.single.mainAgentRunning, isTrue);
      expect(byId[parent]?.activeSessions.single.updatedAt, 1);
      expect(byId[parent]?.activeSessions.single.lastUserActivityAt, 7);
    });

    test("getProjectActivitySummaries excludes tombstoned backend sessions", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const project = "/tmp/proj/alpha";
      final plugin = _FakeDerivedPlugin(launchDirectory: project, allSessions: const [])
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: project,
            activeSessions: [
              PluginActiveSession(
                id: "gone",
                mainAgentRunning: true,
                awaitingInput: false,
                isRetrying: false,
                childSessionIds: [],
              ),
            ],
          ),
        ];
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.sessionDao.insertSessionTombstone(
        backendSessionId: "gone",
        pluginId: plugin.id,
        deletedAt: 1,
      );

      expect(await repository.getProjectActivitySummaries(), isEmpty);
    });

    test("getProjectActivitySummaries excludes archived sessions and children", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const project = "/tmp/proj/alpha";
      final plugin = _FakeDerivedPlugin(launchDirectory: project, allSessions: const [])
        ..activitySummaries = const [
          PluginProjectActivitySummary(
            id: project,
            activeSessions: [
              PluginActiveSession(
                id: "archived",
                mainAgentRunning: true,
                awaitingInput: true,
                isRetrying: false,
                childSessionIds: [],
              ),
              PluginActiveSession(
                id: "live",
                mainAgentRunning: false,
                awaitingInput: true,
                isRetrying: false,
                childSessionIds: ["archived"],
              ),
            ],
          ),
        ];
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await recordWorktreeSession(db, parent: project, worktree: "$project/.worktrees/a", sessionId: "archived");
      await recordWorktreeSession(db, parent: project, worktree: "$project/.worktrees/l", sessionId: "live");
      await db.sessionDao.setArchived(sessionId: "archived", archivedAt: 2, updatedAt: 2, projectionUpdatedAt: 2);

      final summaries = await repository.getProjectActivitySummaries();

      expect(summaries.single.id, project);
      expect(summaries.single.activeSessions.map((session) => session.id), ["live"]);
      expect(summaries.single.activeSessions.single.childSessionIds, isEmpty);

      // Auto-approval still reaches an archived root, whose row can carry an
      // active sub-agent's request.
      final withArchived = await repository.getProjectActivitySummaries(includeArchived: true);
      expect(withArchived.single.activeSessions.map((session) => session.id), ["archived", "live"]);
    });

    test("setSessionTitleIfStored makes a derived title win over enumeration", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const parent = "/tmp/proj/alpha";
      final plugin = _FakeDerivedPlugin(
        launchDirectory: parent,
        // The backend keeps reporting its own auto-generated title — a rename
        // never reaches it (ACP has no rename RPC).
        allSessions: [
          const PluginSession(
            id: "s1",
            projectID: parent,
            directory: parent,
            parentID: null,
            title: "Backend auto-title",
            time: PluginSessionTime(created: 1, updated: 1, archived: null),
          ),
        ],
      );
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: [parent]);
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "s1",
        backendSessionId: "s1",
        projectId: parent,
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: "codex",
      );

      expect(
        await repository.setSessionTitleIfStored(sessionId: "s1", title: "My rename"),
        isTrue,
      );

      // The next enumeration keeps serving the rename, not the backend's
      // auto-title: the stored copy wins for derived plugins.
      final sessions = await repository.getSessionsForProject(
        projectId: parent,
        start: null,
        limit: null,
      );
      expect(sessions.single.title, "My rename");
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.title, "My rename");
    });

    test("setGeneratedSessionTitleIfAbsent returns only its successful conditional update", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final plugin = _FakeDerivedPlugin(launchDirectory: "p1", allSessions: const []);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await insertTestSession(
        db: db,
        sessionId: "s1",
        backendSessionId: "backend-s1",
        pluginId: plugin.id,
        projectId: "p1",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await db.sessionDao.updateObservedSessionProjection(
        sessionId: "s1",
        directory: "p1",
        catalogTitle: "Catalog title",
        updateCatalogTitle: true,
        updatedAt: 2,
        projectionUpdatedAt: 2,
      );

      final updated = await repository.setGeneratedSessionTitleIfAbsent(
        sessionId: "s1",
        title: "Generated title",
      );
      final blocked = await repository.setGeneratedSessionTitleIfAbsent(
        sessionId: "s1",
        title: "Replacement title",
      );
      final deleted = await repository.setGeneratedSessionTitleIfAbsent(
        sessionId: "missing",
        title: "Missing title",
      );

      expect(updated?.title, "Generated title");
      expect(blocked, isNull);
      expect(deleted, isNull);
      expect((await db.sessionDao.getSession(sessionId: "s1"))?.title, "Generated title");
    });

    test("renameSession rejects a tombstoned session before plugin access", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final plugin = _FakeDerivedPlugin(
        launchDirectory: "/repo",
        allSessions: const [],
      );
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.sessionDao.insertSessionTombstone(
        backendSessionId: "gone",
        pluginId: plugin.id,
        deletedAt: 1,
      );

      await expectLater(
        repository.renameSession(sessionId: "gone", title: "Resurrected"),
        throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
      );
      expect(plugin.lastRenameSessionId, isNull);

      final guardedOperations = <Future<void> Function()>[
        () => repository.sendCommand(
          hold: null,
          origin: PluginPromptOrigin.user,
          commandSource: null,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "gone",
          command: "test",
          arguments: "",
          userVisibleArguments: null,
          variant: null,
          agent: null,
          model: null,
        ),
        () => repository.sendPrompt(
          hold: null,
          origin: PluginPromptOrigin.user,
          fastMode: false,
          promptId: "prompt-1",
          sessionId: "gone",
          parts: const [],
          variant: null,
          agent: null,
          model: null,
          mark: null,
        ),
        () async => await repository.getSessionMessages(sessionId: "gone"),
        () => repository.notifySessionArchived(sessionId: "gone"),
        () => repository.abortSession(
          sessionId: "gone",
          subAgents: SessionAbortSubAgentPolicy.stop,
          subAgentsResumable: false,
          useAtomicStop: false,
        ),
        () async => await repository.getChildSessions(sessionId: "gone"),
      ];
      for (final operation in guardedOperations) {
        await expectLater(
          operation(),
          throwsA(isA<PluginOperationException>().having((error) => error.isNotFound, "isNotFound", isTrue)),
        );
      }
    });

    test("getChildSessions serves durable history without backend discovery", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final plugin = _FakeDerivedPlugin(launchDirectory: "/repo", allSessions: const [])
        ..childSessions = const [
          PluginSession(
            id: "new-backend-child",
            projectID: "/repo",
            directory: "/repo/new-child",
            parentID: "live-parent",
            title: "New child",
            time: PluginSessionTime(created: 3, updated: 4, archived: null),
          ),
        ];
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["/repo"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        sessionId: "stable-parent",
        backendSessionId: "live-parent",
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        lastAgent: null,
        lastAgentModel: null,
        pluginId: plugin.id,
      );
      await db.sessionDao.insertObservedChild(
        sessionId: "stable-child",
        backendSessionId: "live-child",
        projectId: "/repo",
        parentSessionId: "stable-parent",
        directory: "/repo",
        catalogTitle: "Child",
        archivedAt: null,
        createdAt: 2,
        updatedAt: 2,
        projectionUpdatedAt: 2,
        pluginId: plugin.id,
      );

      final children = await repository.getChildSessions(sessionId: "stable-parent");

      expect(plugin.lastGetChildSessionsParentId, isNull);
      expect(children.map((session) => session.id), ["stable-child"]);
      expect(
        await db.sessionDao.getSessionByBinding(
          pluginId: plugin.id,
          backendSessionId: "new-backend-child",
        ),
        isNull,
      );
      final childDetail = await repository.getCatalogSession(sessionId: "stable-child");
      expect(childDetail?.id, "stable-child");
      expect(childDetail?.parentID, "stable-parent");

      plugin.getChildSessionsError = const PluginOperationException(
        operation: "getChildSessions",
        statusCode: 503,
        message: "backend unavailable",
      );
      final offlineChildren = await repository.getChildSessions(sessionId: "stable-parent");
      expect(offlineChildren.map((session) => session.id), ["stable-child"]);
    });

    test("deleteSession rejects a rowless session without plugin discovery", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final plugin = _FakeDerivedPlugin(
        launchDirectory: "/repo",
        allSessions: const [],
      )..listAllSessionsError = StateError("enumeration failed");
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );

      await expectLater(
        repository.deleteSession(sessionId: "rowless"),
        throwsA(isA<PluginOperationException>().having((error) => error.statusCode, "statusCode", 404)),
      );
      expect(plugin.deleteCalls, isZero);
      expect(plugin.listAllSessionsCalls, isZero);
    });

    test("deleteSession tombstones the stored backend identity", () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final plugin = _FakeDerivedPlugin(launchDirectory: "/repo", allSessions: const []);
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await insertTestSession(
        db: db,
        sessionId: "sesori-id",
        backendSessionId: "backend-id",
        pluginId: plugin.id,
        projectId: "/repo",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await repository.deleteSession(sessionId: "sesori-id");

      expect(await db.sessionDao.isSessionTombstoned(backendSessionId: "backend-id", pluginId: plugin.id), isTrue);
      expect(await db.sessionDao.isSessionTombstoned(backendSessionId: "sesori-id", pluginId: plugin.id), isFalse);
    });

    test("tombstones do not enumerate or manufacture catalog sessions", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const parent = "/tmp/proj/alpha";
      final plugin = _FakeDerivedPlugin(
        launchDirectory: parent,
        // The backend has no session deletion, so it keeps enumerating the
        // deleted session forever.
        allSessions: [
          pluginSession(parent, id: "deleted-s"),
          pluginSession(parent, id: "kept-s"),
        ],
      );
      final repository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      await db.sessionDao.insertSessionTombstone(
        backendSessionId: "deleted-s",
        pluginId: "codex",
        deletedAt: 1,
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: [parent]);

      final sessions = await repository.getSessionsForProject(
        projectId: parent,
        start: null,
        limit: null,
      );
      expect(sessions, isEmpty);

      expect(await repository.getCatalogSession(sessionId: "deleted-s"), isNull);
      expect(await repository.getCatalogSession(sessionId: "kept-s"), isNull);
      expect(plugin.listAllSessionsCalls, 0);
    });

    test("getSessionsForProject rejects a worktree path without a durable project row", () async {
      final db = createTestDatabase();
      addTearDown(db.close);

      const parent = "/tmp/proj/alpha";
      const worktree = "/tmp/proj/alpha/.worktrees/session-001";
      final plugin = _FakeDerivedPlugin(
        launchDirectory: parent,
        allSessions: [pluginSession(worktree, id: "w1")],
      );
      final repository = singlePluginSessionRepository(
        unseenCalculator: const SessionUnseenCalculator(),
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
      );
      await recordWorktreeSession(db, parent: parent, worktree: worktree, sessionId: "w1");

      await expectLater(
        repository.getSessionsForProject(
          projectId: worktree,
          start: null,
          limit: null,
        ),
        throwsA(isA<ProjectNotFoundException>()),
      );
    });
  });
}

class _GenerationReplacingRuntime({required BridgePluginApi plugin}) extends TestPluginRuntime {
  this : super(plugins: {plugin.id: plugin}, eligiblePluginIds: null);

  final Completer<void> observationCollected = Completer<void>();
  final Completer<void> _replacement = Completer<void>();

  void replaceGeneration() {
    generationCurrent = false;
    _replacement.complete();
  }

  @override
  Future<T?> useIfActive<T>({
    required String pluginId,
    required Enum operation,
    required Future<T> Function(BridgePluginApi api, int generation) body,
  }) async {
    final result = await super.useIfActive(pluginId: pluginId, operation: operation, body: body);
    observationCollected.complete();
    await _replacement.future;
    return result;
  }
}

class _CapabilityProbeFailingRuntime({
  required Iterable<BridgePluginApi> plugins,
  required final String _failingPluginId,
}) extends TestPluginRuntime {
  this
    : super(
        plugins: {for (final plugin in plugins) plugin.id: plugin},
        eligiblePluginIds: null,
      );

  @override
  Future<T?> useIfActive<T>({
    required String pluginId,
    required Enum operation,
    required Future<T> Function(BridgePluginApi api, int generation) body,
  }) {
    if (pluginId == _failingPluginId) {
      throw StateError("plugin generation changed");
    }
    return super.useIfActive(
      pluginId: pluginId,
      operation: operation,
      body: body,
    );
  }
}

class _FakeBridgePlugin() extends FakeBridgePlugin {
  Map<String, List<PluginSession>> sessionsByWorktree = const {};
  int getSessionsCalls = 0;
  int getSessionsFailuresRemaining = 0;
  List<PluginProjectActivitySummary> activitySummaries = const [];
  Set<String> failingProjectIds = const {};
  Map<String, PluginProject> projectsByDirectory = const {};
  PluginSessionReadiness readiness = PluginSessionReadiness.unavailable;

  @override
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId}) async => readiness;

  @override
  Future<List<PluginSession>> getSessions({required String projectId}) async {
    getSessionsCalls++;
    lastGetSessionsWorktree = projectId;
    if (getSessionsFailuresRemaining > 0) {
      getSessionsFailuresRemaining--;
      throw StateError("session collection unavailable");
    }
    return sessionsByWorktree[projectId] ?? sessionsResult;
  }

  @override
  Future<PluginProject> getProject(String projectId) async {
    lastGetCurrentProjectProjectId = projectId;
    if (failingProjectIds.contains(projectId)) throw StateError("project unavailable");
    return projectsByDirectory[projectId] ?? PluginProject(id: projectId, directory: projectId);
  }

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => activitySummaries;
}

class _FakePersistedCleanupPlugin() extends _FakeBridgePlugin implements PersistedSessionCleanupApi {
  final List<String> persistedDeleteCalls = [];

  @override
  Future<void> deletePersistedSession({required String backendSessionId}) async {
    persistedDeleteCalls.add(backendSessionId);
  }
}

class _CountingSessionDao({required final Set<String> tombstones, required final Completer<void>? readBlock})
    implements SessionDao {
  int bulkReadCount = 0;
  int failuresRemaining = 0;

  @override
  Future<Set<String>> getTombstonedSessionIds({required String pluginId}) async {
    bulkReadCount++;
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw StateError("tombstone load failed");
    }
    if (readBlock case final block?) {
      await block.future;
    }
    return Set<String>.of(tombstones);
  }

  @override
  Future<SessionDto?> getSession({required String sessionId}) async {
    return SessionDto(
      accountId: null,
      fastMode: false,
      sessionId: sessionId,
      backendSessionId: sessionId,
      projectId: "project",
      parentSessionId: null,
      directory: "/project",
      worktreePath: null,
      branchName: null,
      isDedicated: false,
      archivedAt: null,
      baseBranch: null,
      baseCommit: null,
      lastAgent: null,
      lastAgentModel: null,
      createdAt: 1,
      updatedAt: 1,
      projectionUpdatedAt: 1,
      lastActivityAt: null,
      lastSeenAt: null,
      lastUserMessageAt: null,
      pluginId: "fake",
      title: null,
      catalogTitle: null,
      approvalOverride: null,
      pinOrder: null,
      forkedFromSessionId: null,
      forkedFromTitle: null,
      scheduledTaskId: null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BlockingSnapshotProjectsDao({required AppDatabase database}) extends ProjectsDao {
  this : super(database);

  final Completer<void> snapshotTaken = Completer<void>();
  final Completer<void> releaseSnapshot = Completer<void>();

  @override
  Future<List<ProjectDto>> getAllProjects() async {
    final projects = await super.getAllProjects();
    if (!snapshotTaken.isCompleted) {
      snapshotTaken.complete();
      await releaseSnapshot.future;
    }
    return projects;
  }
}

/// A derive-style plugin (Codex/ACP shaped): reports every session through
/// [BridgeDerivedProjectsPluginApi.listAllSessions]. `id` is "codex" so the
/// repository's stored-attribution lookup
/// (`getSessionProjectPaths(pluginId: ...)`) matches the seeded session rows.
class _FakeDerivedPlugin({
  required super.launchDirectory,
  required super.allSessions,
}) extends FakeDerivedBridgePlugin {
  this : super(id: "codex");

  String? lastRenameSessionId;
  List<PluginSession> childSessions = const [];
  Object? getChildSessionsError;
  int deleteCalls = 0;
  int sendPromptCalls = 0;
  String? lastGetChildSessionsParentId;
  String? lastCreateParentSessionId;

  /// Configurable activity summaries (the plugin's own grouping — for a
  /// worktree session that is the worktree cwd).
  List<PluginProjectActivitySummary> activitySummaries = const [];

  int get listAllSessionsCalls => listAllSessionsCallCount;

  @override
  Future<void> deleteSession(String sessionId) async {
    deleteCalls++;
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
  }) async {
    lastCreateParentSessionId = parentSessionId;
    return PluginSession(
      id: "backend-child",
      projectID: directory,
      directory: directory,
      parentID: parentSessionId,
      title: null,
      time: null,
    );
  }

  /// Echo-only rename, mirroring the ACP contract (no backend rename RPC).
  @override
  Future<PluginSession> renameSession({required String sessionId, required String title}) async {
    lastRenameSessionId = sessionId;
    return PluginSession(
      id: sessionId,
      projectID: launchDirectory,
      directory: launchDirectory,
      parentID: null,
      title: title,
      time: null,
    );
  }

  @override
  Future<List<PluginSession>> getChildSessions(String sessionId) async {
    lastGetChildSessionsParentId = sessionId;
    if (getChildSessionsError case final error?) throw error;
    return childSessions;
  }

  @override
  List<PluginProjectActivitySummary> getActiveSessionsSummary() => activitySummaries;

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
  }) async {
    sendPromptCalls++;
  }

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
  }) async {}

  @override
  Future<List<PluginMessageWithParts>> getSessionMessages(String sessionId) async => const [];
}
